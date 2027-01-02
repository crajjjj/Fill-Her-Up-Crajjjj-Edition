#include "EngineState.h"

#include "Notify.h"
#include "Settings.h"

#include <cmath>
#include <random>

namespace EngineState
{
	namespace
	{
		constexpr std::uint32_t kPluginId = 'FHUE';
		constexpr std::uint32_t kPoolRecord = 'POOL';
		constexpr std::uint32_t kJobRecord = 'JOBS';

		std::mutex      g_lock;
		Core::PoolStore g_pools;
		Core::JobQueue  g_jobs;

		std::atomic<float> g_unit{ Core::kLegacyMl };
		std::atomic<bool>  g_unitPending{ false };

		float WantedUnit()
		{
			const double value = Settings::GetFloat("inflation.belly_ml", Core::kLegacyMl);
			return std::isfinite(value) ? static_cast<float>(std::clamp(value, static_cast<double>(kMinUnit), static_cast<double>(kMaxUnit))) : Core::kLegacyMl;
		}

		void Write(SKSE::SerializationInterface* a_intfc, std::uint32_t a_type, std::uint32_t a_version, const std::vector<std::uint8_t>& a_bytes)
		{
			if (!a_intfc->WriteRecord(a_type, a_version, a_bytes.data(), static_cast<std::uint32_t>(a_bytes.size()))) {
				logger::error("co-save: record {:08X} could not be written", a_type);
			}
		}

		void OnSave(SKSE::SerializationInterface* a_intfc)
		{
			try {
				std::vector<std::uint8_t> pools;
				std::vector<std::uint8_t> jobs;
				std::size_t               actorCount = 0;
				std::size_t               jobCount = 0;
				{
					const std::scoped_lock lock{ g_lock };
					g_pools.Save(pools);
					g_jobs.Save(jobs);
					actorCount = g_pools.Size();
					jobCount = g_jobs.Size();
				}
				Write(a_intfc, kPoolRecord, Core::PoolStore::kVersion, pools);
				Write(a_intfc, kJobRecord, Core::JobQueue::kVersion, jobs);
				logger::info("saved: {} actors, {} jobs", actorCount, jobCount);
			} catch (...) {
				logger::error("co-save: saving failed");
			}
		}

		void OnLoad(SKSE::SerializationInterface* a_intfc)
		{
			try {
				const Core::Resolver resolve = [a_intfc](Core::ActorId a_saved) -> Core::ActorId {
					RE::FormID now = 0;
					return a_intfc->ResolveFormID(a_saved, now) ? now : 0;
				};
				std::uint32_t type = 0;
				std::uint32_t version = 0;
				std::uint32_t length = 0;
				while (a_intfc->GetNextRecordInfo(type, version, length)) {
					std::vector<std::uint8_t> bytes(length);
					if (length > 0 && a_intfc->ReadRecordData(bytes.data(), length) != length) {
						logger::error("co-save: record {:08X} is cut off", type);
						continue;
					}
					const std::scoped_lock lock{ g_lock };
					if (type == kPoolRecord && version >= 1 && version <= Core::PoolStore::kVersion) {
						if (g_pools.Load(bytes, resolve, version)) {
							logger::info("loaded: {} actors{}", g_pools.Size(), version < 3 ? ", saved before 3.2.0: every 1.0 of cum is 30 ml now" : "");
						} else {
							logger::error("co-save: the pool record is damaged, the pools are taken from their StorageUtil copy again");
						}
					} else if (type == kJobRecord && version >= 1 && version <= Core::JobQueue::kVersion) {
						if (g_jobs.Load(bytes, resolve, NowMs(), version)) {
							logger::info("loaded: {} jobs", g_jobs.Size());
						} else {
							logger::error("co-save: the job record is damaged, jobs that were waiting are lost");
						}
					} else {
						logger::warn("co-save: record {:08X} version {} is not known to this build", type, version);
					}
				}
			} catch (...) {
				logger::error("co-save: loading failed");
			}
		}

		// before every load and on a new game
		void OnRevert(SKSE::SerializationInterface*)
		{
			const std::scoped_lock lock{ g_lock };
			g_pools.Clear();
			const int executors = g_jobs.Executors();
			g_jobs.Clear();
			g_jobs.SetExecutors(executors);
		}
	}

	void Install()
	{
		const auto* serialization = SKSE::GetSerializationInterface();
		if (!serialization) {
			logger::error("no serialization interface: pools will not be saved");
			return;
		}
		serialization->SetUniqueID(kPluginId);
		serialization->SetSaveCallback(OnSave);
		serialization->SetLoadCallback(OnLoad);
		serialization->SetRevertCallback(OnRevert);
	}

	std::mutex& Lock()
	{
		return g_lock;
	}

	Core::PoolStore& PoolsUnlocked()
	{
		return g_pools;
	}

	Core::JobQueue& JobsUnlocked()
	{
		return g_jobs;
	}

	float Unit()
	{
		return g_unit.load();
	}

	float AdoptUnit()
	{
		const float            wanted = WantedUnit();  // before the lock: the settings have their own
		const std::scoped_lock lock{ g_lock };
		const float            now = g_unit.load();
		if (wanted == now) {
			g_unitPending.store(false);
			return now;
		}
		if (g_jobs.AnyBusy() || g_pools.AnyLeaving()) {
			if (!g_unitPending.exchange(true)) {
				logger::info("one step of belly becomes {} ml (now {}) once the fill or expulsion that is running is over", wanted, now);
			}
			return now;
		}
		g_unit.store(wanted);
		g_unitPending.store(false);
		logger::info("one step of belly is {} ml now (was {})", wanted, now);
		return wanted;
	}

	void LatchUnit()
	{
		const float            wanted = WantedUnit();
		const std::scoped_lock lock{ g_lock };
		if (g_unit.exchange(wanted) != wanted) {
			logger::info("one step of belly is {} ml", wanted);
		}
		g_unitPending.store(false);
	}

	void UnitIdleCheck()
	{
		if (!g_unitPending.load()) {
			return;
		}
		bool idle = false;
		{
			const std::scoped_lock lock{ g_lock };
			idle = !g_jobs.AnyBusy() && !g_pools.AnyLeaving();
		}
		// once: the scripts read their settings again and adopt it. Should something have
		// started by then, AdoptUnit leaves it pending again
		if (idle && g_unitPending.exchange(false)) {
			Notify::SettingsChanged();
		}
	}

	std::uint64_t NowMs()
	{
		// well above every timeout, so a stamp of 0 always reads as "long ago"
		static const auto start = std::chrono::steady_clock::now();
		const auto        passed = std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - start);
		return 10'000'000ULL + static_cast<std::uint64_t>(passed.count());
	}

	int Roll()
	{
		static std::mutex              lock;
		static std::mt19937            engine{ std::random_device{}() };
		const std::scoped_lock         guard{ lock };
		std::uniform_int_distribution<> roll{ 0, 99 };
		return roll(engine);
	}
}
