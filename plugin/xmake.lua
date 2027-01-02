set_xmakever("3.0.0")  -- the commonlibsse-ng submodule requires 3.0

-- FillHerUp.dll: the settings store behind FillHerUp.toml, the natives the Fill
-- Her Up scripts read it through (FHUNative.psc), the race tables, the in-game
-- settings menu (SKSE Menu Framework pages), and the engine's books: every
-- actor's pools and the job queue, saved in the SKSE co-save.
--
-- Build from this folder, with XSE_TES5_MODS_PATH pointing at a scratch folder
-- (see the install note on the target):
--   xmake f -m release -y
--   xmake
--   xmake build core-tests && xmake run core-tests ..\SKSE\Plugins\FillHerUp

PROJECT_NAME = "FillHerUp"
PROJECT_VERSION = "3.0.12"  -- keep in step with skyrimse.ppj and FHUNative.psc
PROJECT_AUTHOR = "crajjjj"

set_version(PROJECT_VERSION)
set_languages("cxx23")
set_license("gplv3")
set_warnings("allextra")

-- no hooks in this plugin: off keeps MinHook's HDE64 out of the DLL and skips its
-- download at build time
set_config("skse_patch_safety", false)
includes("lib/commonlibsse-ng")
set_project(PROJECT_NAME)  -- after the include: the library names the project too, and the last one wins

add_requires("toml++")
set_policy("package.requires_lock", true)

add_rules("mode.debug", "mode.release")

if is_mode("debug") then
    add_defines("DEBUG")
    set_optimize("none")
    set_runtimes("MTd")
elseif is_mode("release") then
    add_defines("NDEBUG")
    set_optimize("fastest")
    set_symbols("debug")
    set_runtimes("MT")
end

add_defines("_SILENCE_CXX17_CODECVT_HEADER_DEPRECATION_WARNING")  -- SKSEMenuFramework.h uses <codecvt>
add_defines("NOMINMAX")  -- CommonLib headers pull in Windows.h

target(PROJECT_NAME)
    set_kind("shared")
    add_deps("commonlibsse-ng")
    add_rules("commonlibsse-ng.plugin", {
        name = PROJECT_NAME,
        author = PROJECT_AUTHOR,
        description = "Fill Her Up engine: pools, job queue, settings, race tables and in-game menu."
    })
    add_packages("toml++")
    add_files("src/**.cpp")
    add_headerfiles("src/**.h")
    add_includedirs("src", "extern/SKSEMenuFramework", "extern/PourFX")
    set_pcxxheader("src/PCH.h")

    add_cxxflags(
        "cl::/diagnostics:caret",
        "cl::/wd4200",
        "cl::/wd4201",
        "cl::/Zc:preprocessor",
        "cl::/utf-8"
    )
    if is_mode("debug") then
        add_cxxflags("cl::/bigobj")
    end

    -- NEVER install. The commonlib plugin rule runs `xmake install` after every
    -- build and aims it at $XSE_TES5_MODS_PATH\FillHerUp (a stray folder in the
    -- live Mod Organizer mods directory), or at the game's Data folder when that
    -- variable is blank. Both guards are needed; build with the variable pointed
    -- at a scratch folder anyway.
    on_config(function (target)        -- runs after the rule's on_config
        target:set("installdir", path.join(os.projectdir(), "build", "install"))
        target:set("installfiles", {})
    end)
    on_install(function (target) end)  -- a target-level on_install replaces the rule's

    after_build(function (target)
        -- the DLL only, into the mod's own SKSE\Plugins: a pdb there would ship
        local out = path.join(os.projectdir(), "..", "SKSE", "Plugins")
        os.cp(target:targetfile(), out)
    end)
target_end()

-- The pure core (no game, no SKSE): the settings file reader and writer, run
-- against the shipped FillHerUp.defaults.toml and FillHerUp_Menu.toml, and the
-- engine (pool math, job queue, hourly plan, save bytes).
target("core-tests")
    set_kind("binary")
    set_default(false)
    add_packages("toml++")
    add_files("src/core/*.cpp", "tests/*.cpp")
    add_includedirs("src")
    add_cxxflags("cl::/utf-8")
target_end()
