Fill Her Up: sounds
===================

Fill Her Up plays its sounds through AudioUtil. This file says what you hear, how to change
it, and how a voice pack adds its own lines.


FOR PLAYERS
-----------

When cum leaves the body (pushed out, leaking or absorbed) you can hear two things:

  Moans     the actor's voice
  Leaking   the sound of the cum itself, no voice. Each hole has its own.

The settings are in the SKSE Menu: Fill Her Up, page "Messages and sound".

  Moans while cum leaves               on or off
  Moans from the actor's voice pack    on: the voice pack she also has in scenes
                                       off: Fill Her Up's own recordings
  Leaking sounds                       on or off
  Voice volume, Leak volume            0 to 100 percent

Everything is on by default. The two switches work on their own: you can have moans only,
leaking only, both, or silence.

Fill Her Up's own recordings already have the leaking sound mixed in. While they play, no
second leaking sound plays with them, and the "Leaking sounds" switch cannot take it out of
them.

What plays:

  Switches on          Voice pack on               Voice pack off
  moans and leaking    pack moan + leaking sound   Fill Her Up recording
  moans only           pack moan                   Fill Her Up recording
  leaking only         leaking sound               leaking sound
  neither              nothing                     nothing

When cum is absorbed, she gives one short moan from her voice pack.
With "Play expel animations" off (page Expelling) no leak is shown, so none is heard either:
only the moans play.
In a voice pack without Fill Her Up lines she moans the way she does in scenes.


YOUR OWN SOUNDS
---------------

The files are in Data\Sound\fx\FillHerUp. Each folder is a pool: Fill Her Up picks one file
from it at random and plays every file once before it repeats one. Add your own wav, xwm or
fuz files, or delete the ones you do not like. A folder without files stays silent.

Restart the game after you add files: Skyrim finds new files only when it starts. The files
have to be loose, not packed in a BSA.

Leaking (no voice):

  Leak\Vaginal\Mild    Leak\Vaginal\Heavy
  Leak\Anal\Mild       Leak\Anal\Heavy
  Leak\Oral

  Heavy plays when she is at least half full there.

Fill Her Up's own recordings (moans with the leak mixed in):

  VaginalCumDeflate\Mild, Hard    pushing it out of the vagina
  AnalCumDeflate\Mild, Hard       pushing it out of the anus
  OralCumDeflate                  bringing it up out of the mouth
  OralCumDeflationFail            choking: it does not come out
  OralCumDeflateAfter             gasping afterwards (plays with either kind of moans)
  CumDenial                       she wants to push it out but cannot (plug or belt)

  Hard plays when she is at least half full.

Not played by Fill Her Up itself:

  CumDeflationMild, CumDeflationHard    kept for voice packs that replace them (see below)
  EggCracking, StomachRumble            ordinary game sounds of the plugin

To test a leaking sound: open the console, click an actor (or click nothing for yourself) and
type  fhu leaksound 1 0  (hole 1 vaginal, 2 anal, 4 oral; then 0 mild, 1 heavy). This needs
ConsoleUtil Extended.


FOR VOICE PACK AUTHORS
----------------------

With "Moans from the actor's voice pack" on, Fill Her Up asks the actor's AudioUtil voice slot
for these categories:

  FHU_MoanMild           pushing it out, less than half full
  FHU_MoanHard           pushing it out, at least half full
  FHU_CumDenial          she wants to push it out but cannot
  FHU_DeflateOral        bringing it up out of the mouth
  FHU_DeflateOralFail    choking: it does not come out
  FHU_DeflateOralAfter   gasping afterwards

All of them are optional. When the slot does not have one, her usual moans play instead
(PenetrativeGrunts, or NearOrgasmNoises for the hard ones), and for FHU_DeflateOralAfter Fill
Her Up's own recording.

The easiest way: put a folder with the category's name in your slot's folder, for example
  Sound\fx\MyPack\F1\FHU_MoanMild\*.wav
Or name any folder in your slot in your AudioUtil toml:
  [slot.categories]
  FHU_MoanMild = 'Sound\fx\MyPack\FHU\Mild'

With the pack moans off, Fill Her Up plays its own recordings, but it still asks the actor's
slot first. So a slot can voice those too, under the same names as the folders in
SKSE\Plugins\AudioUtil\config\FHU_sounds.toml: FHU_DeflateVaginalMild, FHU_DeflateVaginalHard,
FHU_DeflateAnalMild, FHU_DeflateAnalHard, FHU_DeflateOral, FHU_DeflateOralFail,
FHU_DeflateOralAfter and FHU_CumDenial.

Keep your files in your own folders. Files you put over Fill Her Up's own files replace them
for every actor, not only for the one your pack voices.

Some packs already ship files straight into Sound\fx\FillHerUp\CumDeflationMild,
CumDeflationHard or CumDenial. Fill Her Up does not play the two CumDeflation folders by
itself, so name them in your slot:
  FHU_MoanMild = 'Sound\fx\FillHerUp\CumDeflationMild'
  FHU_MoanHard = 'Sound\fx\FillHerUp\CumDeflationHard'
  FHU_CumDenial = 'Sound\fx\FillHerUp\CumDenial'

Leaking sounds come from Fill Her Up's folders only, the same for every actor. A pack does not
need to ship any.

No .lip files are needed: Fill Her Up moves the mouth itself, and AudioUtil leaves it alone for
these lines.

To check that AudioUtil found them: AudioUtil.log in the SKSE log folder lists every slot at
the start of the game, with each category it found and how many files, for example
fhumoanmild(5) under your slot. Files added while the game runs count only after a restart.
One typing mistake in a toml makes AudioUtil skip the whole file: the log then says "Failed
to parse" and gives the line. A name with a space needs quotes:
  "Gagged Grunt" = 'Sound\fx\MyPack\Gagged Grunt'

To see what played and why: type  autest voicelog player  in the console. AudioUtil then
writes every line the player speaks to AudioUtil_Voices.log in the SKSE log folder, with the
category asked for and the file it found.


FOR MOD AUTHORS
---------------

Sounds go through AudioUtil volume groups, so other mods can turn them up or down:

  pc_low, partner_low   moans from the voice pack (the player, everybody else)
  fhu                   Fill Her Up's own recordings, and the lines a pack voices in their place
  fhu_leak              leaking sounds

The mod events FHU_LeakStart and FHU_LeakStop tell you when a leak starts and ends (see
readme.txt).


Credits: the leaking sounds are by DuskWanderer, made for Fill Her Up.
