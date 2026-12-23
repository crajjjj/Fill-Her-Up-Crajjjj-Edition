#include "Notify.h"

#include "Settings.h"

namespace Notify
{
	namespace
	{
		std::atomic<bool> g_queued{ false };
	}

	void SettingsChanged()
	{
		if (g_queued.exchange(true)) {
			return;  // the task that is already on its way reports this change too
		}
		const auto* tasks = SKSE::GetTaskInterface();
		if (!tasks) {
			g_queued.store(false);
			return;
		}
		tasks->AddTask([]() {
			g_queued.store(false);
			if (auto* source = SKSE::GetModCallbackEventSource()) {
				SKSE::ModCallbackEvent event{ "FHU_SettingsChanged", "", static_cast<float>(Settings::Generation() % 1000000), nullptr };
				source->SendEvent(&event);
			}
		});
	}
}
