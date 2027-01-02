#include "EngineState.h"
#include "Env.h"
#include "Leaks.h"
#include "Menu.h"
#include "Papyrus.h"
#include "Pour.h"
#include "Races.h"
#include "Settings.h"

// FillHerUp.dll - the settings of Fill Her Up (FillHerUp.toml), the natives its
// scripts read them through (Papyrus.h), the race tables, the optional in-game
// menu, and the engine's books: every actor's pools and the job queue, kept in
// the co-save (EngineState.h). Nothing in here may take the game down: a step
// that fails only switches its own feature off.

namespace
{
	void OnMessage(SKSE::MessagingInterface::Message* a_msg)
	{
		try {
			switch (a_msg->type) {
			case SKSE::MessagingInterface::kPostPostLoad:
				// every SKSE plugin is loaded, nothing draws yet: the safe moment to
				// hand pages to SKSE Menu Framework. Only files are read here.
				Env::DetectModules();
				Leaks::Detect();
				Pour::Detect();
				Settings::Init(Env::Get().configDir);
				EngineState::LatchUnit();
				Menu::Register();
				break;
			case SKSE::MessagingInterface::kDataLoaded:
				Races::Scan();
				break;
			case SKSE::MessagingInterface::kPostLoadGame:
			case SKSE::MessagingInterface::kNewGame:
				// a hand edit made since the file was last read; the scripts read
				// every setting again on each game load
				Settings::Reload();
				EngineState::LatchUnit();  // what one step of belly is, before a script counts with it
				break;
			default:
				break;
			}
		} catch (...) {
			logger::error("message {} failed", a_msg ? a_msg->type : 0);
		}
	}
}

SKSEPluginLoad(const SKSE::LoadInterface* a_skse)
{
	SKSE::Init(a_skse);  // also opens <SKSE logs>\FillHerUp.log

	if (const auto* papyrus = SKSE::GetPapyrusInterface(); !papyrus || !papyrus->Register(Papyrus::Register)) {
		logger::error("Papyrus natives could not be registered: the Fill Her Up scripts keep the settings they have");
	}
	EngineState::Install();
	if (const auto* messaging = SKSE::GetMessagingInterface()) {
		messaging->RegisterListener(OnMessage);
	}
	return true;
}
