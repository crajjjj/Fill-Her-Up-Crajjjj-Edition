V3.2.0 (crajjj edition)
- Cum is measured in millilitres. The menu, the Races page, the Debug page, the settings
  file and the fhu console commands all show and take ml. With the shipped settings the
  playable races add 6 to 12 ml per orgasm and a dragon 120 ml, the belly holds 180 ml
  and the stomach 60 ml
- New setting "Cum that grows the belly by one step" (page Cum and capacity, 30 ml): how
  much cum it takes to grow the belly by one step. Lower it for a bigger belly from the
  same cum, raise it for a smaller one. At 30 everything looks as it did before
- What leaks out by itself, is absorbed or is digested is set in ml per hour, for each
  hole. New setting for the expel key: the ml per second it pushes out (5, as before)
- With PourFX, what pours out is the amount that leaves her, whatever a step of belly is
  set to. "Leak strength" still makes it look like more or less
- Updating: nothing to do. Saves and settings are carried over at 30 ml for every 1.0 of
  before, so a game looks the same after the update. FillHerUp.toml gets the new ml lines
  beside the old ones, which are no longer used
- Other mods that fill or read Fill Her Up work as before: for them 1.0 is still one step
  of belly

V3.1.0 (crajjj edition)
- Widgets of other mods that show how full she is (SL Widgets) now go down while the cum
  is leaving. They stood still until the expulsion was over and dropped in one step
- A full stomach now counts as full. The fullness rank of swallowed cum that other mods can
  read goes from 0 to 100, like the belly's; it was 0 or 1. With voice pack moans, throwing
  up from a stomach that is at least half full gets the stronger moan when the pack has no
  line of its own for it

V3.0.11 (crajjj edition)
- With PourFX, cum that leaks from the mouth now starts at the lips. It started on the
  chin. Women and men, Khajiit and Argonians each have their own spot

V3.0.10 (crajjj edition)
- PourFX no longer comes with Fill Her Up. For cum that falls from the hole in spurts and
  leaves a puddle, install PourFX as a mod of its own:
  https://github.com/crajjjj/PourFX/releases - any version works. Fill Her Up brings the
  cum liquids it asks PourFX for (SKSE\Plugins\PourFX\FillHerUp.toml)
- If an older Fill Her Up installed PourFX for you, let this version replace it (in MO2:
  Replace, not Merge). Otherwise the PourFX 0.1.0 from the old installer stays in Fill Her
  Up's folder and can hide the PourFX you installed

V3.0.9 (crajjj edition)
- Followers and weapons, a follow-up to 3.0.8: once the expel animation is about to hold
  her, FHU looks at her weapon once more. If she has begun to draw again she is let go
  and leaks without the animation. Before, a draw begun in that moment, or a rare wrong
  reading of her weapon, could still leave her unable to draw or fight
- And if a follower still comes out of the expel animation stuck "drawing", FHU now frees
  her by itself a few seconds later
- Console: fhu weapon fix is gone, since FHU now does it by itself. fhu weapon still says
  what her weapon is doing. A follower who got stuck before this version: click her in the
  console and type disable, then enable
- A new game could leave FHU stuck for good: no inflation at all, the debug page's test
  getting no answer, or the whole MCM list going blank. It happened when something reached
  FHU while it started up, for example the expel key typed into the character's name.
  FHU now starts once character creation is over. A save that is already stuck stays
  stuck, because the stuck scripts are stored in it: start a new game
- A crash when the expel animation started on the player, with a controller connected and
  the keyboard used last (seen with Auto Input Switch)

V3.0.8 (crajjj edition)
- A follower who expelled while weapons were out could be left unable to draw her weapon
  or to fight, until she was disabled and enabled again. She now puts it away before the
  animation holds her. One who will not put it away, because she draws again while the
  player has weapons out, leaks without the animation
- Console: fhu weapon says what the game thinks her weapon is doing, and fhu weapon fix
  frees one who no longer draws (click her first)

V3.0.7 (crajjj edition)
- With the leaks drawn by Accurate Penetration, she dresses sooner after a leak: 10 seconds
  after it at the latest (it could take a minute), and at once when nothing comes out any more
- Clothes that came off for a leak could stay off when another leak began while she dressed

V3.0.6 (crajjj edition)
- A long expel is heard to its end: when a leaking sound is over, the next one starts at
  once. Before, it came back only with the next moan, so a long push went quiet
- Sounds readme: how a voice pack author checks that AudioUtil found the pack's lines

V3.0.5 (crajjj edition)
- In a scene, what a full pool cannot hold leaks out of the other end right away: oral cum
  from the anus, anal cum from the mouth. An anal plug, a belt or a gag stops it; then it moves
  into the other pool as before (SKSE Menu: Expelling, "Overflow leaks out of the other end")
- Leaking sounds play under the voice pack's moans (SKSE Menu: Messages and sound), each hole
  its own. Moans and leaking sounds have a switch each, both on by default: with the moans
  off you still hear the leak. The files are in Sound\fx\FillHerUp\Leak: Vaginal and Anal
  (each Mild, and Heavy for at least half full) and Oral. Add your own wav, xwm or fuz files
  there, or delete the ones you do not like
- Leaking sounds by DuskWanderer
- Sound\fx\FillHerUp\Sounds readme.txt: what plays when, how to change the sounds, and how
  a voice pack adds its own lines
- With the moans of the voice pack, a pack can give its own moans for expelling: categories
  FHU_MoanMild, FHU_MoanHard and FHU_CumDenial (a failed expel), FHU_DeflateOral and
  FHU_DeflateOralFail for the mouth. A pack without them plays its usual moans as before
- Two volume sliders on the same page: one for the voice, one for the leaking sounds. They
  replace the volume "fhu" in FHU_sounds.toml
- Khajiit and Argonians drain from the lips: the leak from the mouth started inside the muzzle
- While it leaks, a female body opens there and closes when the leak ends: BodySlide morphs
  for 3BA and UBE bodies, built with Build Morphs (SKSE Menu: Expelling, "Body morphs while
  leaking")
- New page "Debug" in the SKSE Menu: sliders that set how full you are, and how full the actor is
  you look at (or have selected in the console). The two log settings of the General page
  are there now
- For mod authors: the mod events FHU_LeakStart and FHU_LeakStop, sent by the actor who
  leaks. strArg is "Vaginal", "Anal" or "Oral", numArg how full the actor is there (0.0 to
  1.0, 0.0 with the stop). Every start gets its stop. None are sent with "Play expel
  animations" off

V3.0.4 (crajjj edition)
- The installer can bring Accurate Penetration (PPA) 0.0.45b, a newer build that can draw the
  leaks (page "Leaks", not ticked by default). It is an update for 0.0.45: PPA 0.0.45 itself has to be
  installed, Fill Her Up has to overwrite it (in MO2: place it below PPA), and PPA's cum
  system has to be switched on in PPA's own menu. PPA is by asdt123123, included with
  permission: https://www.nexusmods.com/skyrimspecialedition/mods/172002
- To change how the cum poured by PourFX looks, put your values in
  SKSE\Plugins\PourFX_User.toml. An update replaces PourFX.toml

V3.0.3 (crajjj edition)
- Soft dependency: Accurate Penetration (PPA), a version that can draw leaks, with its cum
  system switched on (its own menu, page Cum). It then draws the leaks: cum runs out of the
  hole and down the skin (SKSE Menu: Expelling, "Accurate Penetration draws the leaks")
- PourFX 0.1.0 comes with it (a page of the installer). It pours the leaks: cum falls from
  the hole in spurts and leaves a puddle, for every actor. The first spurts are the
  strongest, more so the fuller she is. If you have PourFX as a mod of its own, untick it in
  the installer. PourFX is GPL-3.0, its source is at https://github.com/crajjjj/PourFX
- With both installed, both draw the leak. Accurate Penetration skips clothed actors, male
  bodies, and draugr and spriggan cum. Fill Her Up's own leak effects stay for what neither
  can draw
- "Leak strength" (SKSE Menu: Expelling) sets how much cum they let out
- Undressing while expelling works again (SKSE Menu: Expelling, "Undress while expelling")
  and is on by default, also if you come from a 3.0 beta. It takes off only what covers the
  opening the cum runs out of, and puts it back on afterwards: when PPA draws the leak, once
  the cum has run out. Devious Devices, NoStrip items and pubic hair stay on
- The 32 armor slot switches are gone: they are not needed any more. To keep any other item
  on, give it a NoStrip keyword
- "Leave puddles" moved to the Expelling page and is on by default too. It is for the puddles
  PourFX leaves: Fill Her Up's own flat stain is gone
- Bursting ends as soon as the cum is back under the limit, also when another mod uses it up,
  in combat, or with both holes plugged. Before, it stayed (and kept hurting) until some
  was pushed out

V3.0.2 (crajjj edition)
- The installer asks which mod plays your scenes: SexLab (with or without OStim), or OStim only
- "OStim only" needs neither SexLab nor SexLab Aroused
- To change the choice later, install again and pick the other one

V3.0.1 (crajjj edition)
- Soft dependency: OStim Standalone. Its scenes fill like SexLab scenes do, for the player
  and for NPCs. SexLab stays required
- "No Auto Deflation" is now SKSE Menu: Expelling, "No automatic expelling"

V3.0.0
- Hard dependencies: SLIF NG (shapes the belly) and AudioUtil (plays the moans)
- The old SL Inflation Framework is no longer supported: SLIF NG replaces it
- Hours spent waiting, sleeping or travelling count: cum leaves, is absorbed or digested
  for each of them (SKSE Menu: Expelling, "Count hours you wait, sleep or travel")

V1.96.2 & 2.0.3.2
- Hard Dependency: MfgFix NG

V1.96.1 & V2.0.3.1 (vs 2.03)
- Soft dependency: Hentairim
- Various typo fixes

-------------------------
(Some features dropped whem moving to 2.0.3.1)

V1.1
1. Changed the inflate value is sent to SLIF for the amount of two pools "oral" and "anal+vag". 

V1
1. Added code to clear list of injectors "Sperm inside Player" when PC womb is empty, 
   it must suppressed annoying message "Some NPC came inside PC";
2. Changed menu, set max value of "Maximum oral inflation amount" from 5 to 20;
3. Changed menu, set "Inflate Morth Oral" to BigBelly (a new game needs);
4. Changed oralcum multiplier from 0.75 to 1.0;
5. Changed slot 54 (stockings) to 60 for vagleaks, conflict with stockings from mod "Immersive Hair Growth and Styling",
   just delete esp file from the patch if not needed;
6. Changed "no auto deflation" behavior when it off, actor can autodeflate (more probably at high fullness value)
   or absorb (more probably at low fullness value) cum;
7. Plugs do not prevent absorbation;
8. Fixed vagcum in male body, vagcum value move to analcum value;
9. Sanitized list of inflated actors from empty actors.

V0
1. changed messagebox "Fill Her Up Update" to notification;
2. in menu "Total amount" show: vag + anal + oral;
3. fix with SLSO oral sex inflate too;
4. for FertilityMode and BeeingFemale message "AddSperm" send only for first man, he will be a daddy;
5. set always animate deflation;
6. fix bug toggle SLIF in menu;
7. add femboy support: 
  - vaginal sex treat as anal sex;
  - can have vag cum, bc her female body has a womb, if she had OralBursting or random from anal and oral sex;
  - could not deflate vag cum only absorb, bc she has not a hole.

So PC can be femboy (has female body and male gender in sexlab).
Checked on this body (separate morphs + BOSSE) https://www.loverslab.com/files/file/18587-dws-vaginaless-cbbe-3ba/
