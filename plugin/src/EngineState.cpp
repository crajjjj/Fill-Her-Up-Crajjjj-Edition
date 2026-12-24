#include "EngineState.h"

#include <random>

namespace EngineState
{
	namespace
	{
		constexpr std::uint32_t kPluginId = 'FHUE';
		constexpr std::uint32_t kPoolRecord = 'POOL';
		constexpr std::uint32_t kJobRecord = 'JOBS';
		constexpr std::uint32_t kPoolVersion = 1;
		constexpr std::uint32_t kJobVersion = 1;

		std::mutex        g_lock;
		Core::PoolStore   g_pools;
		Core::JobQueue    g_jobs;
		std::atomic<bool> g_hasSaveData{ false };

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
				// always written, also with nobody in it: its presence is what tells
				// a load "this save's pools are here", see HasSaveData
				Write(a_intfc, kPoolRecord, kPoolVersion, pools);
				Write(a_intfc, kJobRecord, kJobVersion, jobs);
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
					if (type == kPoolRecord && version == kPoolVersion) {
						if (g_pools.Load(bytes, resolve)) {
							g_hasSaveData.store(true);
							logger::info("loaded: {} actors", g_pools.Size());
						} else {
							logger::error("co-save: the pool record is damaged, the scripts hand the pools over again");
						}
					} else if (type == kJobRecord && version == kJobVersion) {
						if (g_jobs.Load(bytes, resolve, NowMs())) {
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
			g_hasSaveData.store(false);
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

	bool HasSaveData()
	{
		return g_hasSaveData.load();
	}

	void MarkSaveData()
	{
		g_hasSaveData.store(true);
	}
}
