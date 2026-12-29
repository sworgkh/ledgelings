# Settings, the menu, and your hand

Every setting is saved as you change it and applied live; nothing needs a restart.
On macOS the window is *menu bar icon › Settings…*; on Windows it is *tray icon ›
Settings…*. A sidebar lists the pages under five headings: *Creatures &
world* (**Creatures**, **Actions**, **Sprites**, **Beds**, **Flowers**, **Calendar**), *Games* (**Chases**, **Play**,
**Ball games**, **Surfing**), *Talk & friends* (**Talk**, **Chat with you**, **Voice**, **Character voices**, **Bonds**, **Relationships**, **Plot twists**), *Tools* (**Tools screen**, **Reminders**,
**Clipboard**, **Screenshots**, **Dictation**, **Translate**) and *Money & history* (**Costs**, **Chats**); on the Mac each page is two
columns that fit in the window without scrolling (1360×880; the look is in
[DESIGN.md](DESIGN.md)). The search box at its top (⌘F) finds any setting by the words
of its label, its section or its footer, in Russian or English: click a place (⏎ for the first)
and its page opens with the section lit up; ⎋ clears it. On Windows the same sidebar and search
(Ctrl+F, Enter, Esc), twenty pages (no Screenshots yet), each page one scrolling column; the
search reads the pages themselves, so it finds every label and footer there is.

## Without a model

A fresh install talks from the **built-in lines**: no server, no key, nothing paid.
Everything works on them (talk, flowers, paper planes, tea parties, complaints,
reminders, the Mac's voices and a local speech server), with ready-made words in each
character's voice. The few things only a model can do are greyed out, each under the
same note, *Needs a model: the built-in lines have none. Choose LM Studio or
OpenRouter as the Brain in Settings › Talk.*

| Tab | Greyed out without a model | Why |
|---|---|---|
| Talk | *Room for each line* and the **Prompts** are hidden | Nothing reads them |
| Bonds | **Pairs who live together get a story** and its two numbers; the story prompt is hidden | A model writes the stories. Time together is still counted, so a pair due a story gets it at its next talk once a model is chosen |
| Calendar | **They know the time of day**, **…the day of the week and the date**, **Mention a holiday … ahead** | The built-in lines are written ahead of time; they only know today's holiday (the faith boxes still count) |
| Voice | **Cast with Model**, **Cast Everyone with Model** | A model picks the voice; the automatic casting still fits voices to each description |

An OpenRouter voice needs its key even with the built-in lines: the key field is on the
Voice tab then, and a line said without one tells you so in the Voice tab's status.

## The menu

**No icon in the menu bar?** macOS hides the icons that do not fit, and beside a notch
that is often. Press **⌃⌥L** (Control-Option-L) in any app: Creature Actions comes up,
and the same keys put it away. Or open Ledgelings again from Spotlight or Finder. The
sheet has everything this menu has: Hear Them Talk, Settings…, the chats and Quit. The
keys are yours to change: [Actions tab](#actions-tab). On Windows, where the tray tucks
icons into its overflow, it is **Ctrl+Alt+L**, or start Ledgelings again from the Start menu.

The menu holds things to do now and windows to open, in five groups; every switch and
choice is in Settings, where its search finds it. (*Cursor Revenge* and *Deeds from Talk*,
*Language*, *The Cursor Is* and *Screen* left the menu in 0.73.2: they are **Chases › Revenge**,
**Relationships › Deeds from talk**, **Creatures › Language**, **Creatures › The cursor is** and
**Creatures › Live on**; the Windows tray the same in 0.73.3, where they are on the same pages.)

| Item | What it does |
|---|---|
| *Day — they sleep in m:ss* / *Night — they wake in m:ss* | The colony's clock. Reads *Always day — night is set to 0* when the night is off, and *Hiding in the house — out in m:ss* while they hide |
| *the status line* | The last thing that happened with the model: a line, or why nothing was said |
| *Next: Call mom, Today 14:30* | The next reminder while one is waiting, *(off)* when reminders are off; opens *Tools › Reminders* |
| — | |
| **Creature Actions…** (the shortcut from any app, ⌃⌥L; ⌘A while that is off) | A sheet of the letter's pixel paper with a picture tile for everything you can ask of them, each with a letter key (below). |
| **Activities…** | The Creature Actions sheet, opened on its Activities page: the games, each with Play now, and games on or off |
| **Go Scuba Diving** / **Out of the Water** | A dive now ([Diving tab](#diving-tab)) |
| **Weather ›**, **Stop Weather** | A weather now, or clear sky; Stop Weather while one is out ([Weather page](#weather-page)) |
| **Holidays ›** | Put the hanukkiah or the tree away, bring it out, Light the Candles Now ([Holidays page](#holidays-page)) |
| **Stop Activity** (⌃⌥Q) | Ends whatever game, dive or weather is on |
| — | |
| **Chat with the Creatures…** (⌃⌥C from any app; Ctrl+Alt+C on Windows) | The chat window: write to one creature or to everyone, and they answer ([Chat with you](#chat-with-you)) |
| **Tools…** (⌃⌥K from any app) | The Tools screen: every tool on one sheet, a tile each ([Tools screen](#tools-screen); macOS) |
| **Translate…** (⌃⌥T from any app; ⌃⌥⇧T translates the last copy) | The Translate sheet: type in any language that is on, the translation appears beside it ([Translate](#translate); macOS) |
| **Read Aloud…** (⌃⌥R from any app; Ctrl+Alt+Shift+R on Windows) | The Read aloud sheet with the clipboard's text, read out in a preset's voice ([Read aloud](#read-aloud)) |
| **Stop Reading** (only while it reads) | Ends a reading the sheet let go on when it closed |
| **Dictate** / **Stop Dictating** (⌃⌥D from any app) | Starts listening, or stops and writes it down onto the clipboard ([Dictation](#dictation)) |
| **Take a Screenshot…** (⌃⌥S from any app) | Freezes the screens with the screenshot toolbar ([Screenshots](#screenshots)) |
| **Screenshot the Full Screen** (⌘⇧8, the `*` key, from any app) | All screens in one picture (or the one under the cursor), straight to the clipboard or folder |
| **Screenshot the Last Rectangle** (⌘⇧\\ from any app) | The same area as the last rectangle again, straight out; the toolbar while there is none yet |
| **Clipboard History…** (⌃⌥V from any app) | The clipboard picker on your recent copies ([Clipboard](#clipboard)) |
| **Paste a Snippet…** (⌃⌥B from any app) | The same picker, snippets first |
| **Edit Snippets…** | The snippet editor: folders, snippets, protected ones, import and export |
| — | |
| **Hear Them Talk** (⌘V on macOS) | Voice on or off: every bubble read out loud (Voice page). Ticked while on. The one switch kept in the menu: it is flipped often, as talk out loud stops and starts being welcome |
| — | |
| **Chat History…** | The Chats page |
| **Relationships…** | The Relationships window |
| *Spent: $a today, $b this month* | Shown once there is a record; opens the Costs page |
| **Settings…** | The settings window |
| — | |
| **About Ledgelings** | The version, whose work is inside, under which licences, and where the source is |
| **Quit** | Everyone vanishes; nothing is persisted about the hide |

### Creature Actions

Eight tiles, four to a row, each a picture cut from the game's own sprites. Click one,
or press its letter while the sheet is up; Esc or **Done** puts it away. A tile with
nothing to do is greyed, with a small line saying why. The line under the tiles says
what the last press did (*A paper plane goes up.*, *No plane: nobody free…*).

| Tile | Key | What it does |
|---|---|---|
| **Make Them Jump** | J | Every creature startles and jumps to another edge |
| **Make Someone Talk** | T | A random awake creature says something to the nearest one |
| **Have a Tea Party** | E | The closest two awake creatures on the same edge sit down to tea now; if nobody shares an edge, one jumps over to another first. Greyed while tea parties are off or one is on |
| **Send a Paper Plane** | P | One free creature throws a paper plane to another now, whatever the setting below says. Greyed while one is in the air |
| **Add a Reminder** | R | Puts the sheet away and opens the paper note (below); with *Add a Reminder… opens a paper note* off, *Tools › Reminders*. On Windows, Ctrl+Alt+R from anywhere |
| **Hide Them for a While** | H | A row comes up under the tiles: 5, 15, 30 minutes; 1, 2, 4 hours; till 08:00 tomorrow. Pick one and everyone goes into the house. While they are away the tile reads **Bring Them Back**, with the time left, and ends it early |
| **Put Them to Sleep** / **Wake Them Up** | S | Skips to the next dusk or dawn; the tile shows how long until it would come anyway. Greyed when the night is 0 |
| **Clear N Flowers** | F | Pulls up every flower the creatures planted, at once ([Flowers tab](#flowers-tab)). Greyed while none are planted |

While they hide, jumping, talking, tea and planes are greyed: there is nobody outside.

Under the tiles, two rows of buttons, so a hidden icon loses nothing. The switches say how
they stand and flip at a click; the sheet stays up. Every other switch and choice is in
Settings, as in the menu.

| Button | What it does |
|---|---|
| **TALK ON / OFF** | Whether they talk at all (Talk page) |
| **VOICE ON / OFF** | *Hear Them Talk*: bubbles read out loud |
| *the wrench picture* (K; top right, on the title line) | The Tools screen ([Tools screen](#tools-screen)); its tag names the key, and the shortcut from any app. Hidden while the screen is off. macOS |
| **ACTIVITIES…** (A), **STYLES…** (Y), **WEATHER…** (W) | The sheet's inner pages, below |
| **SETTINGS** (⌘, · Ctrl+, on Windows), **CHATS** | Puts the sheet away and opens the settings window, or its Chats page |
| **QUIT** (⌘Q · Ctrl+Q) | Quits Ledgelings |

## What your hand can do

The overlay is click-through: clicks land on whatever is under the creatures. It
becomes clickable only while the cursor is on something you can act on, and it never
takes focus from the app you are in.

| You do | What happens |
|---|---|
| Move the cursor within ~90 points of a creature | It jumps to a random spot on a different edge, on any monitor |
| Hold **Shift** | Nobody flees, so you can get the cursor onto one |
| **Shift-click** a creature (press and release without moving) | A poke: it says a line to whoever is nearest, and both stop to talk |
| **Shift-drag** a creature | It comes along, awake or asleep, dangling upright under the cursor, and lands the same way it left on the nearest edge of whichever monitor it is over |
| **Drag** a sleeper (no Shift) | The same; a sleeper never notices the cursor, so it can be picked up as it is. Its bed folds away, and comes out again where it lands |
| **Drag a sleeper's bed** (press on the bed beside or under it, not on the body) | Bed and sleeper go together and land on the nearest edge, still asleep: that is its favourite place from now on. Not a chase: nothing is counted, nobody complains |
| **Shift-right-click** (or Shift-Control-click) a creature | A nap: it lies down on the spot, day or night. The same again wakes it; the next dawn also ends a nap |
| Click a speech bubble | Closes it |
| Click a reminder's letter | Folds it back into a plane, which flies away |

Two creatures that are talking (stopped face to face) can still be startled away
by the cursor, which ends the chat.

## Languages

The app speaks English or Russian (more can be added: CONTRIBUTING.md › *Adding a language*).
Switch in the menu (**Language ›**) or on the Creatures tab; nothing needs a relaunch.

| What | In Russian |
|---|---|
| Menu, settings window, statuses, notes | Russian |
| Built-in lines (Talk tab), letters, tea stories, complaints, reminder notes, flower and holiday names | Written anew in Russian, per character, in its own voice |
| Prompts sent to a model | Russian prompts that ask for Russian answers: talk, plots, planes, tea parties, complaints, reminders |
| Prompts and lines you edited | **Kept as you wrote them.** Only text still exactly as shipped switches language; **Reset Prompts** / **Reset Lines** give you the current language's |
| Character names | Kept as they are (Blocky, Pip, Unit 7): they are names, and voice and bond settings are filed under them |
| Personas and species descriptions | Stay English in the Sprites tab (they are the data; voice casting reads them). A Russian prompt carries their Russian version; a persona you wrote yourself goes as written, in any language. Casting reads Russian words too (старый, медленный, крошечный, он/она…) |
| Mac voices | Only voices of the app's language are handed out (on most Macs that is **Milena**; more in System Settings › Accessibility › Spoken Content › System Voice › Manage Voices). A character's own chosen voice of another language is skipped while it cannot speak the line. No Russian voice installed: English voices, as before |
| Windows voices | Only voices of the app's language: **Microsoft Irina Desktop**, once the Russian speech pack is installed (Settings › Time & language › Speech). Narrator's newer voices (Pavel, Svetlana) are not open to apps. A character's own voice of another language is skipped; with no Russian voice, English voices (David, Zira) read it badly |
| OpenRouter voices | Most speech models speak Russian with any voice; voices whose names mark a language (`ru_…`, `en_…`) are filtered to Russian when there are any |
| Local speech server | Depends on the server. Kokoro has no Russian voices: it reads Russian badly or not at all; use the system's voices or OpenRouter for Russian |
| Saved line voices | Filed by the line's text, so a Russian line never plays an English recording |
| Chat history, bonds' stories already written | Stay in the language they were written in |

## Creatures tab

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Language** (`language`) | the system's language if the app has it, else English | English, Русский | Menus, settings, statuses and everything the creatures say or write: built-in lines, letters, tea stories, complaints, reminders, and the prompts that ask a model for them. Applies at once. See *Languages* below |
| **Remember where windows were moved** (`rememberWindowPlaces`) | on | | Every window and sheet the app opens can be dragged: Settings, Relationships and Snippets by the title bar; Creature Actions and the reminder note by their paper; the Tools screen, Translate, Read aloud and the clipboard picker by any part of the paper that is not a control. On, each opens next time where you last let go of it (`windowPlaces`, a top-left corner per window); if that spot is on no screen now, it opens where it always did. Off, they open where they always did. The creatures' layer and the screenshot tool's frozen screens and toolbar do not move. On Windows the same, places counted in screen pixels |
| **How many** | 3 | 1 to 24 | Creatures are added at the end and removed from the end, so the first ones keep their colours and characters |
| **Live on** (`homeScreen`) | All screens | All screens, or one attached monitor by name | With more than one monitor, keep them all on one. Choose another and whoever is not on it springs up out of the top of its screen and comes down on the new one by parachute, one after another; from then on they walk, jump, play, take tea, sleep, plant and throw planes there only, the house stands there, and they grab the cursor only while it is on that monitor (riding it off, they let go). Unplug that monitor and they live on every screen; plug it back in and they go back to it. On Windows the same; a monitor Windows knows only as *Generic PnP Monitor* is listed as *Display 2* |
| **Smallest** / **Largest** | 1.5× / 3× | 1× to 5× in half steps | Screen points per sprite pixel. Every creature is born with a place between the two and keeps it, so moving the sliders resizes everyone without reshuffling who is big. Set them equal and they all match. Dragging one past the other drags the other along. On Windows the scale is multiplied by the primary monitor's dpi factor |
| **Colours** | 6 swatches | 1 to 12 | Creature 1 wears colour 1, creature 2 colour 2, and so on, starting over when the colours run out. The body, its highlight, shade and outline are all shades of the one colour; eyes stay black. A species with its own colour (frog, ghost, slime, robot, mushroom, cactus, beetle, crystal, sprout) ignores the slot. **Add Colour**, **Remove Last**, **Reset** restore the six defaults |
| **Day lasts** | 3 min | 0.5 to 60 | |
| **Night lasts** | 5 min | 0 to 60 | 0 means they never sleep. At dusk each creature wanders 0.5 to 7 more seconds, then lies down; at dawn each gets up within 3 seconds |
| **The cursor is** (`cursorMood`) | A menace | A playmate, Just there, A menace | What the creatures make of the cursor. *A playmate*: being chased is a game of tag, and their lines, stories, letters and complaints say so. *Just there*: it comes and goes, nothing to have feelings about; a chase gets a passing remark. *A menace*: a grudge, as they were first written. Applies at once, to built-in lines and to what a model is asked for (through each persona, so an edited prompt follows it while it keeps `{speakerPersona}`). |
| **Complain when pushed around** (`complainEnabled`) | on | | Chasing a creature off its edge with the cursor, or picking it up, bothers it. Bothered more than *Puts up with* times in a row, it tells you about it in a bubble, in its own voice: off when the cursor is a menace, a tease when it is a playmate, a shrug when it is just there (a model writes it when one is set up and talk is on; that call is priced under *Complaints* in Costs). The count then starts over |
| **Puts up with** (`complainAfter`) | 4 in a row | 1 to 20 | The 5th chase in a row, by default, gets the complaint |
| **Calms down after** (`complainCalmSeconds`) | 20 s | 5 to 120 | Leave it alone this long and its count starts again from zero |
| **Tea parties** (`teaPartiesEnabled`) | on | | Now and then two creatures who bump into each other step apart, a little table with a teapot and two cups comes up between them, and they sit down to tea, taking turns to tell each other a story from their lives and answer it. One party at a time; *Have a Tea Party* in Creature Actions… starts one now. With talk off they just sip. A model writes the stories when one is set up (priced under *Tea parties* in Costs); otherwise every built-in character has its own. Chasing one of them off, picking one up or hiding them all ends the party |
| **Share of bumps** (`teaPartyChance`) | 10 % | 1 to 100 | How many bumps become a tea party. A flower's bump never does, and a pair near a corner, with no room for the table, just talks |
| **Lasts** (`teaPartyMinutes`) | 3 min | 1 to 10, in half minutes | A story being told when the time is up is let finish |
| **Sip between stories** (`teaSipSeconds`) | 6 s | 0 to 30 | The quiet between one story and its answer being over and the next story |
| **Start at login** | off | | macOS: the system's Login Items (only an installed app can register). Windows: the per-user Startup list |

## Actions tab

The Creature Actions sheet, and the way to it when the menu bar icon is hidden.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Keep the sheet up after an action** (`actionsStayOpen`) | on | | Creature Actions… stays up after a tile, for another go, until Done or Esc. Off: it folds away after one. Add a Reminder always puts it away |
| **Shortcut from any app** (`shortcutEnabled`) | on | | One shortcut that works whichever app is in front, for when the menu bar has no room for the icon: it brings Creature Actions… up, and pressed again puts it away. The menu shows it beside *Creature Actions…*, the sheet in its hint line. Off: the keys go to the app in front again |
| **Shortcut** (`shortcutKeyCode`, `shortcutModifiers`) | ⌃⌥L; Ctrl+Alt+L on Windows | a key with ⌘, ⌃ or ⌥ held; on Windows Ctrl, Alt or the Windows key | Click the button and press the new keys; Esc or a second click keeps the old ones, a key with none of ⌘ ⌃ ⌥ beeps. The label is the key as the Latin layout prints it, so it reads the same in any typing language. If macOS refuses the keys, a red line says so. macOS cannot tell when another app uses the same keys: if the shortcut does nothing, record another. Windows can, and the red line says so. No permission is asked |
| **Opening Ledgelings again shows the sheet** (`reopenShowsActions`) | on | | Open the app from Spotlight, Finder or the Dock (Windows: the Start menu or Explorer) while it already runs and Creature Actions… comes up: the way in that needs no keys at all |

## Chases tab

How often the cursor hunts each creature, and what they make of it (SPEC §4.7.2).
A hunt is what bothers a creature: the cursor chasing it off its edge, or picking it
up (a plain press on a sleeper, or a Shift-drag).

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Count chases and pick-ups** (`huntCountEnabled`) | on | | Counted per character, by your calendar: today, this week (from the first day of the week your system's region uses) and in all. Off: nothing is counted, and the numbers stay as they are |
| **They know their count** (`huntTalkEnabled`) | on | | With a model, the numbers go into the prompt beside where they are and the time, compared with yesterday and this week, with a record day and who is the most hunted on screen. With the built-in lines, each character has two lines per cursor mood that say its count. A complaint always knows the numbers. A round number today (10, 25, 50…) or in all (100, 250…), or a new record day, is said at once. How they take it follows *The cursor is*: a game's score, a plain fact, or a list of grievances. No extra model calls |
| **How often it comes up** (`huntTalkChance`) | 25 % | 0 to 100 | Share of conversations, tea stories, paper planes and built-in complaints that bring the count up. Milestones are said whatever this is |
| **Much-chased creatures keep their distance** (`huntWary`) | on | | Only when the cursor is a menace: a creature hunted *After* times today jumps away from 35 % further off, until tomorrow |
| **After** (`huntWaryAfter`) | 20 in a day | 5 to 200, in fives | |
| **Grab the cursor in revenge** (`revengeEnabled`) | on | | Chased or picked up *After* times *Within* that time, a creature jumps on the cursor and rides along on it while it tells you off, in its own words and the cursor mood (with a model, priced as *Revenge* in Costs; the first line only). Shake the mouse back and forth to throw it off. |
| **After** (`revengeAfter`) | 10 times | 3 to 50 | Counted per creature, even with complaints off |
| **Within** (`revengeWindowSeconds`) | 120 s | 30 to 600, in 30s | |
| **Holds on for at most** (`revengeHoldSeconds`) | no limit | 0 to 30 s; 0 is *no limit*: until shaken off | Then it lets go by itself. Holding the pointer still, never past 10 s. Escape lets go at once (outside Ledgelings only with Accessibility allowed); so does the screen sleeping or locking |
| **Tells you off again every** (`revengeTauntSeconds`) | 15 s | 0 to 60, in fives; 0 is *never* | While it holds on, another of its built-in lines, once the last one has faded. No more model calls |
| **Holds the pointer still** (`revengePinsCursor`) | off | | Off: the pointer stays yours and the creature rides along on it. On: every move is put straight back, so you cannot move the pointer until it lets go (10 s at most). Moving the pointer needs no permission; if it cannot be moved, the creature only rides along |
| **Shakes to break free** (`revengeShakes`) | 4 | 2 to 16 | In its own group, *Shaking it off*, in the left column. Turns back after a long enough stroke, within *Shakes within*. Small jitters and slow moves never count |
| **Each shake at least** (`revengeShakeStroke`) | 20 pt | 10 to 60, in fives | How far the mouse must travel one way before turning back counts. Lower is gentler |
| **Shakes within** (`revengeShakeWindowSeconds`) | 2 s | 1 to 4, in halves | Longer is gentler |
| **Then peace for** (`revengeCooldownMinutes`) | 10 min | 1 to 120 | Nobody grabs again for this long |

Until 0.39.0 the creature always held the pointer still, for 10 s at most, and took 6 turns of 30 points within 1.5 s. Saved values carry over (a saved hold of 3–30 s stays a limit); unsaved ones take the new defaults. Windows has the same settings and defaults since 0.39.0.

On Windows the Revenge group sits after Wariness, and *Shaking it off* right after it. Holding the pointer still uses `SetCursorPos`, which needs no permission either. Escape lets go whichever app is in front: while a creature holds on, Escape is a system-wide hotkey, so for those seconds it goes to Ledgelings rather than the app in front. If the pointer cannot be moved (a UAC prompt or the lock screen is up), the creature only clings to it. Locking the session or putting the PC to sleep lets go at once.

**The count**, on the right: every creature on screen, then anyone else ever
counted, with today, this week and in all, and **Reset** for each; **Everyone**,
the total; since when it has been counting. Kept by name: rename a character and
it starts from zero. **Reset All…** (asks first) clears everyone. The count is
in `hunts.json` beside the chats, path shown. On Windows the tab is one column, in the same order, with **Show in Explorer** beside the file, and the week starts on the first day of the week of the system's region format.

**Activities** (the sheet's one inner page): a row per game, each with its picture,
its name, a line on what happens and **PLAY NOW**. Click a row, or press its letter.
**BACK** (or ← or Esc) returns to the sheet; **PLAY ON / OFF** turns games on or off.

| Row | Key | What it does |
|---|---|---|
| **Catch me if you can** | C | The closest two free creatures on one screen outline play tag now |
| **Ninja rope** | W | One free creature swings on a ninja rope now (it hops down to a floor first if it is on a wall) |
| **Parachute** | U | One free creature jumps up to the ceiling and comes down under a parachute |
| **Basketball** | B | One free creature hangs a hoop on a wall and throws; with a close friend free, they take turns |

A row is greyed, saying why, while play or that game is off, while a game is on, and
while they hide ([Play tab](#play-tab)).

## Beds tab

Every character has a bed of its own (SPEC §7.9), picked for who it is: Blocky a
crate full of straw, Pip a striped hammock, Mortimer a patchwork quilt, Zed an
enormous pillow, Dot a matchbox, Ruth a neatly made little bed; Whiskers a cardboard
box, Mittens a cat basket, Sir Pounce a royal cushion; Hopper a lily pad, Mossy a
mound of moss, Croak a puddle; Boo a little cloud, Wisp an autumn leaf, Sheet a
folded blanket; Morel a slice of log, Puff a tuft of grass, Cap a flowerpot; Unit 7
a charging dock, Sprocket a toolbox, Glitch a spacebar keycap; Goop a sponge,
Puddle a teacup, Blorp bubble wrap; Spike a pincushion, Wedge a stack of books,
Delta a striped sock; Prickles a heap of warm sand, Saguaro a sun-warmed stone, Tumble
a beach towel; Click half a walnut shell, Scarab a velvet ring box, Crumb a crust of
bread; Shard a little mirror, Quartz a geode, Prism a box of crayons; Sprout a seed
packet, Fern a patch of clover, Bud a toy bucket. A character of your own gets one from
its persona and its species' words (a cat a basket, a robot a dock, a cactus sand, a
beetle a walnut shell, a gem a geode, a plant a seed packet, anything small a matchbox),
else a tuft of grass.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Each one sleeps in its own bed** (`bedsEnabled`) | on | | Falling asleep, a creature puts its bed down and sleeps on it, raised onto the mattress; waking, the bed fades. Off: they sleep on the bare edge |
| **Pull of the favourite place** (`bedPull`) | 80 % | 0 to 100, in fives | The chance it walks back to its favourite at nightfall is this times 1 − ½ⁿ after n nights there: 40 % after one night, 60 % after two, 75 % after five. 0: they sleep where night finds them |
| **Walks to it at most** (`bedWalkDistance`) | 2000 pt | 100 to 6000, in hundreds | Along its own edge, the short way round. Further, or on another screen outline, and it sleeps where it is |
| **Say something about it now and then** (`bedTalk`) | on | | One night in three, a line as it lies down, in its own voice; always a mumble when you move its bed. Built-in lines, needs *Talk* on, no model calls |

How a place is learned: the first night a creature walks to a place its character
likes, the way it picks where to plant a flower (Blocky the bottom edge, Pip the
ceiling, Unit 7 a corner). Every night it sleeps within 48 points of its favourite
the habit grows, up to 12 nights; a night slept elsewhere takes one off, and at 0
that place is the new favourite. Dragging the bed makes the drop point the favourite
at once, with at least 3 nights behind it. Nobody sleeps on top of anybody else: a
creature whose place is taken lies down a bed's width along. A nap you ask for
(Shift-right-click) is slept where it is and teaches nothing.

**Who sleeps where**, on the right: every creature on screen with a picture of its
bed, what it is, where it likes to sleep ("on the ceiling, 4 nights") and **Forget**
for each. **Forget All Places…** (asks first) forgets everyone's. Kept by name in
`beds.json` beside the chats, path shown: rename a character and it looks for a
place afresh. A place that is no longer on any screen (a monitor unplugged) is only
reached when it is near the creature's own edge; otherwise it sleeps where it is,
and the habit moves in a few nights.

Not on the Creature Actions sheet or in the menu: it is set once, not flipped often.

On Windows the tab is one column, in the same order, with **Show in Explorer** beside the file; the beds, the walk to bed, the drag and the lines are the same, and `beds.json` has the Mac's shape, so a file copied across reads on either.

## Play tab

Now and then a creature stops walking and plays a game, the way the worms in Worms
fool about between turns, with nobody hurt (SPEC §7.10). One game at a time, never in
the middle of a talk, a tea party, a flower, a plane, a cursor grab or sleep; nothing
else starts with the players until it is over.

- **Catch me if you can**: two chase each other round the edges; a touch makes the
  other one "it", who counts a second before running after. When time is up both
  stand puffing, a drop of sweat by each head.
- **Ninja rope**: it fires a grappling hook into the ceiling, is reeled up off the
  floor, swings through, lets go at the top of the swing and turns a somersault down.
- **Parachute**: it jumps up to the ceiling, lets go, and floats down under a red
  and white parachute, swaying, to land softly.
- **Basketball**: it hangs a hoop on the wall at the end of its floor and throws a few
  times; the ball bounces off the floor, the board and the rim, and sometimes goes in
  (stars, and the net swishes). Two friends take turns.
- **Soccer**: whoever is free, closest friends first, on the widest floor there is,
  a little net at each end. One plays keepy-uppy and shoots at an empty goal; two
  have a goal each; three play one goal, a keeper and two attackers, the keeper
  changing after every goal; four or more split into two teams of friends, with a
  keeper each from six. They dribble, pass, slide in to steal the ball (nobody is
  knocked down), head it, dive to save; a ball over the bar bounces off the wall
  behind, or, where the floor just ends, falls off and is thrown back in. GOAL! and
  the scorer's own cheer.
- **Baseball**: on every edge: home where the batter stands, the bases on the three
  edges furthest apart (on one screen the right wall, the ceiling and the left
  wall), the pitcher on the batter's floor. Hit, foul or miss (friends pitch kinder
  balls, a playful cursor helps), the ball arcs to some edge, fielders hop edge to
  edge to catch it or throw it in, the batter hops base to base as far as it dares.
  Out through the top of the screen: HOME RUN! and fireworks. One takes practice
  swings and fetches the ball itself; two to five bat in turn (a runner who must bat
  again leaves a pennant on its base, a ghost runner); six or more play two teams.
  A turn at bat ends at two outs (three for teams) or three runs (five for teams).

A scoreboard in pixel letters sits at the top of the screen while a ball game lasts
and fades a few seconds after. Ball-game lines (a goal, a home run, a silly miss,
wandering off mid-game) are in each character's own voice.

Close friends play more: the wait between games shrinks with how close the closest
pair on screen is (their shared talks, tea parties, flowers, planes, games), and only
pairs who have shared at least 3 such moments play tag or take turns at the hoop.
Strangers play alone. A game two played together goes into their storyline (Bonds tab),
so their next story can bring it up.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **They play now and then** (`playEnabled`) | on | | Also **PLAY ON / OFF** on the sheet's Activities page (*Activities…* in the menu). Off: no games, and one going on stops at once |
| **Catch me if you can (two)** (`playTagEnabled`), **Ninja rope swing** (`playRopeEnabled`), **Parachute jump** (`playParachuteEnabled`), **Basketball** (`playBasketballEnabled`) | all on | | Each game on or off; off, its row on the Activities page is greyed |
| **A game about every** (`playEveryMinutes`) | 5 min | 1 to 60 | The wait, give or take 40 %, before closeness shortens it |
| **Friends play more often by** (`playBondBoost`) | 100 % | 0 to 300, in tens | At 100 % the best of friends play twice as often as strangers; 0: closeness does not change how often |
| **Tag lasts** (`tagSeconds`) | 25 s | 10 to 120, in fives | Then 3.5 s puffing |
| **Parachute comes down at** (`parachuteFallSpeed`) | 70 pt/s | 30 to 200, in fives | About ten seconds down a laptop screen |
| **Ball keeps on each bounce** (`ballBounce`) | 60 % | 0 to 90, in fives | 0: it drops dead; 90: it bounces for a long time |
| **Throws at the hoop each** (`basketballThrows`) | 3 | 1 to 10 | Two players take turns, so twice as many throws |
| **Say something as a game starts and ends** (`playTalk`) | on | | The one who starts says so in its own voice; someone has the last word. With a model set up the first line is written by it, counted as **Plays** (or **Soccer and baseball**, or **Surfing**) on the Costs tab, and so is a goal's or a home run's cheer, and a surfing win's; the last word and the small moments are built-in lines. Needs *Talk* on |

The props (ball, hoop, parachute, hook and rope, the drop of sweat) are drawn in
Blocky's pixel style and are the same for every species, your own imported ones too.
A game needs room: the rope a ceiling over a floor wide enough to swing across, the
hoop a wall rising from the end of a floor (a screen's side, or the step up to a
taller monitor beside it). Window edges are not walked, so neither is played on them.


## Ball games tab

Soccer and baseball (described under Play above) in detail: soccer on the left,
baseball on the right. Each is switched on or off on the Play tab too, with the other
games.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Soccer (anyone free, in teams)** (`playSoccerEnabled`), **Baseball (anyone free, round every edge)** (`playBaseballEnabled`) | on | | Each ball game on or off; also on the Activities page (*SOCCER*, key G; *BASEBALL*, key I) |
| **Soccer at most every** (`soccerEveryMinutes`), **Baseball at most every** (`baseballEveryMinutes`) | 20 min | 2 to 240 | A ball game may be picked only this long after the last one ended; when one is due the chance is 30 % alone, up to 75 % with a crowd free |
| **A match lasts up to** (`soccerMinutes`) | 2 min | 0.5 to 10, in halves | Or until someone has **Goals to win** |
| **Goals to win** (`soccerGoals`) | 3 | 1 to 10 | A side's goals; for one alone or three at one goal, a player's |
| **Innings** (`baseballInnings`) | 2 | 1 to 9 | Each side bats once an inning; alone, 4 practice swings an inning |
| **Soccer players at most** (`soccerPlayers`), **Baseball players at most** (`baseballPlayers`) | 6 | 1 to 10 | Who joins: the one who starts it, then the closest friends, then anyone free |

## Effects page

Pixel effects the creatures wear and the moments they mark (SPEC §7.19), drawn in their own square pixels and
click-through. Every switch is on by default; **Play** beside each puts it on a creature now. The twenty moments
have their own page, Moments, so neither page scrolls.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Effects on** (`effectsEnabled`) | on | | Everything on this page and on Moments |
| **Reduce motion** (`effectsReduceMotion`) | as the system | as the system, on, off | On turns the busy ones off: sparks, flames, confetti, the blinks, the falling particles. As the system: Accessibility's Reduce motion on the Mac, Show animations on Windows |
| **Styles play on their own** (`effectsFrequency`) | sometimes | rarely, sometimes, often | The chance something puts a style on (25, 50, 100 %), and how long before the same creature wears it again (30, 10, 3 min) |
| **A style lasts** (`effectStyleSeconds`) | 12 s | 4 to 60 s | Then it fades |
| **Frost, Smitten, Charged, Fired up, Haunted** (`effectsOff`) | on | | Each style's switch |
| **Left alone for** (`effectsAloneMinutes`) | 30 min | 5 to 240 | Met by nobody that long, a creature may frost over |
| **A fast hour of typing** (`effectsTypingKeys`) | 5000 keys | 1000 to 20000 | A whole hour with that many keys: someone gets charged. The Mac's own count, a keyboard hook that only counts on Windows; nothing is recorded, no permission |

## Moments page

A switch and **Play** for each moment, grouped by the feature it belongs to: Screens (leaving, arriving),
Moving about (a hard landing), Cursor grab (dizzy), Ball games (goal), Bonds (friends for real), Sprite kit (a new
arrival), Creatures (poof), Garden (a flower comes up), Beds (fast asleep), Reminders (hey, look!), Calendar (clock
ticking), Dictation (listening), Translate (translating), Clipboard (copied!), Costs (money spent). All are kept in
`effectsOff`. The winter snow moved to the Snow page (it was on Weather & Sky from 0.73.0); one line here points
there. Night falls (fireflies), Autumn and Spring were taken out in 0.75.0.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Look at my calendar** (`effectsCalendar`) | off | | Clock ticking five minutes before a meeting; **Allow…** asks the Mac for the calendar. Only start times are read, on the Mac. Not on Windows, which gives the creatures no calendar: there Clock ticking plays by hand only |
| **Daily budget** (`effectsDailyBudget`) | $1 | $0.10 to $50 | Money spent: when today's spend (Costs) passes it, the coins drop, once a day |

## Snow page

Snow is the only weather since 0.75.0: rain, wind, storms, puddles, umbrellas, the autumn leaves, the spring petals
and the fireflies were taken out, with their settings (an older version's keys are deleted once, on load; snow switched
off on its own then, `weatherSnow`, is snow switched off now). The page was **Weather & Sky**, with a window of its own;
now the page holds everything, in two columns, no scrolling. Its key is still `weather` (`--settings weather`, or
`--settings snow`). The menu's Weather submenu has **Snow**, **Clear sky**, **Pause Snow for Today** and
**Snow Settings…**.

Snow over the creatures' monitors when the screen is quiet (SPEC §7.20), and, apart from it, the winter's light snow.
Every flake starts above the top edge and falls the whole height, a sparse few at a time. Only drawn, click-through.
**Play now** shows it at once, quiet or not.

**Stop now** (and Stop activity, ⌃⌥Q, the Stop button in the bottom-right corner, and the menu's **Stop Snow**, shown
only while something is out) fades the snow and the winter snow out in about a second, and the snow lying goes with
them. Nothing is switched off: the next snow comes when the screen is next quiet, the winter snow at its next time out.
**Pause for today** (also in the menu's Weather submenu) stops what is out and keeps everything away until tomorrow; by
hand still works.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Snow on a quiet screen** (`weatherEnabled`) | on | | Off, none comes by itself (by hand still works), and snow falling eases off |
| **Reduce motion** (`weatherReduceMotion`) | as the system | as the system, on, off | Half the flakes |
| **The creatures talk about it** (`weatherTalk`) | on | | Built-in lines in each character's voice; no model, no cost |
| **Pause for today** (`weatherPausedDay`) | not paused | | The day it was paused for; any other day it is not |
| **How quiet the screen must be** (`weatherQuietMinutes`) | 5 min | 1 to 60 | No typing and the cursor moving under 150 points for that long, nothing full screen, no game, surf or dive, no meeting (calendar, or a microphone in use) |
| **How often** (`weatherFrequency`) | sometimes | rarely, sometimes, often | About once every 60, 20 or 5 quiet minutes, in winter |
| **How long it lasts** (`weatherMinutes`) | 3 min | 1 to 20 | Then it eases off over 8 s; coming back eases it off too; snow left lying melts slowly |
| **Follow the season** (`weatherFollowSeason`) | on | | December to February as often as set, a twentieth as often in the autumn and spring months, never in summer; off, all year alike |
| **How many at once** (`weatherSnowCount`) | 24 | 2 to 300 | Flakes on a whole 1512-point monitor at once; a wider monitor gets more. It was over 1100 before 0.73.0 |
| **Flake size** (`weatherFlakeSize`) | medium | small, medium, large | The share drawn as a bigger cross: none, a quarter, most |
| **Speed** (`weatherSnowSpeed`) | 1× | 0.5× to 2× | 1× is 32 points a second: about 30 s top to bottom |
| **Piles up** (`weatherSnowPiles`) | on | | Off, snow falls and is gone: no piles, no snowmen |
| **How deep** (`weatherSnowDepth`) | medium | low, medium, high | Up to 4, 8 or 13 pixels (×2 points) along the bottom, half that on window tops |
| **On window tops too** (`weatherWindowTops`) | on | | A window that moves or closes drops its snow |
| **Winter snow** (`skyWinterSnow`) | on | | A few light flakes from the top, December to February, quiet screen or not; they pile nowhere. Was the Moments page's Winter (`effectMoment.winter` in `effectsOff`, moved on first launch) |
| **How many at once** (`skyWinterCount`) | 10 | 2 to 100 | On a monitor at once |
| **Out for** (`effectsAmbientSeconds`) | 60 s | 10 to 600 | How long the winter snow is out |
| **Once every** (`effectsAmbientEveryMinutes`) | 10 min | 1 to 120 | The first time one whole wait after launch |

On Windows the same settings and keys; a meeting there is only an app using the microphone, since Windows gives
the creatures no calendar, and the tray's Weather submenu shows no hover tips (the page and Creature Actions do).

## Holidays page

Hanukkah and Christmas (SPEC §7.22), in the *Creatures & world* group. The creatures carry out a hanukkiah on the
first day of Hanukkah and light it at local sunset each of the eight nights (the shamash, then that night's candles,
added from the right and lit newest first), and put up a Christmas tree whose lights twinkle in the evening. Both stay
until put away, and can be dragged along the floor. Putting them away, bringing them out and **Light the Candles Now**
(a one-minute preview that is never saved as lit) are in the menu's **Holidays** submenu, not here; a right-click on a
prop puts it away too. Built-in lines only: no model, no cost.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Light a hanukkiah at sunset** (`hanukkahEnabled`) | on | | Off, it is not drawn and nothing is lit |
| **Who lights** (`hanukkahLighter`) | anyone | anyone, or a character on screen | Anyone: the nearest free creature |
| **Candles burn** (`hanukkahBurn`) | until an hour | until an hour, for a while | Never less than half an hour |
| **Out at** (`hanukkahUntilHour`) | 23:00 | 18:00 to 02:00 | In half hours |
| **Burn for** (`hanukkahMinutes`) | 60 min | 30 to 360 | |
| **City** (`holidayCity`) | guessed from the Mac's time zone | 37 cities, or Other | Asia/Jerusalem → Tel Aviv. The sunset is worked out on the Mac (NOAA formula): no network, no Location Services |
| **Latitude**, **Longitude** (`holidayLatitude`, `holidayLongitude`) | the city's | −90 to 90, −180 to 180 | Typed by hand with Other |
| **Put up a Christmas tree** (`christmasEnabled`) | on | | |
| **Goes up on** (`christmasUpMonth`, `christmasUpDay`) | 1 December | | Carried out from that day until 7 January |
| **Comes down by itself** (`christmasComesDown`, `christmasDownMonth`, `christmasDownDay`) | off, 7 January | | Off, it stays until put away |
| **Lights twinkle until** (`christmasLightsUntilHour`) | 23:00 | 18:00 to 02:00 | From sunset |
| **Presents under it on 24 and 25 December** (`christmasPresents`) | on | | |
| **They say something as they do it** (`holidayTalk`) | on | | A line in each one's voice as it sets up and lights |

On Windows the same settings and keys.

## Diving tab

Scuba diving, which only ever starts by hand (the Activities page's *SCUBA DIVING*, key D; the
Tools screen; the menu's *Go Scuba Diving*; or *Start a dive now* here), on the left; Stop
activity, the way to end a dive, a surf or a game from any app, on the right.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Water height** (`diveWaterShare`) | ⅓ of the screen | 15 to 60 % of its height | From the bottom edge up; it is only drawn, so clicks go through it |
| **Water shows** (`diveWaterOpacity`) | 30 % | 10 to 70 % | Lower: more of the apps under it show through |
| **Water on** (`diveAllScreens`) | the creatures' home monitor | or every monitor | The home one is the monitor most of them are on |
| **A dive lasts** (`diveMinutes`) | 3 min | 0.5 to 15, in halves | Once the water is up; then it drains and they climb out dripping |
| **Divers at most** (`diveDivers`) | 3 | 1 to 8 | Whoever is free, on the water's monitor first |
| **Fish** (`diveSeaLife`) | 12 | 3 to 40 | In schools of 2–4; a jellyfish, a crab, a turtle and an octopus always come |
| **The divers say what they see** (`diveTalk`) | on | | Built-in lines, each in its own voice; needs Talk on |
| **Stop activity** (`stopActivityShortcutEnabled`, `stopActivityShortcutKeyCode`, `stopActivityShortcutModifiers`) | on, Control + Option + Q (⌃⌥Q) | any key with ⌘, ⌃ or ⌥ | From any app: whatever runs (a dive, a surf, a game) stops at once; also the menu's *Stop Activity* and the Stop button. Clicks and keys in other apps never stop it. A saved ⌃⌥⎋, the old default, becomes ⌃⌥Q |
| **Show the Stop button** (`stopButtonShown`) | on | | While something runs, a small stop sign in the bottom-right corner of its monitor, above the Dock and clear of the creatures; hovering it says *Stop the activity (Control + Option + Q)*; a click on it stops it |

## Surfing page

The tide comes in along the widest floor (the screen's bottom edge) and waves roll
along it; whoever is free paddles out on its own board, waits, and rides them. Two ride
a wave at most, the others wait their turn. Ten points a second on a wave, 20 for a hop
and 35 for a spin landed; a wipe-out (a splash, a tumble under) loses that ride's points.
It ends after the waves set here or when the time is up, and the tide goes out. Switched
on or off on the Play tab too, and on the Activities page (*SURFING*, key V). **Stop
activity** (its shortcut or the menu) clears the water, the boards and the score at once.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Surfing (anyone free, on the bottom edge)** (`playSurfEnabled`) | on | | Surfing on or off |
| **Surfing at most every** (`surfEveryMinutes`) | 30 min | 2 to 240 | It may be picked only this long after the last session ended, as a ball game |
| **A session lasts up to** (`surfMinutes`) | 2 min | 0.5 to 10, in halves | No wave starts after that; the last one is ridden out |
| **Waves in a session** (`surfWaves`) | 5 | 1 to 20 | Or until the time is up |
| **Surfers at most** (`surfPlayers`) | 5 | 1 to 10 | Who joins: the one who starts it, then the closest friends, then anyone free |
| **Wave height** (`surfWaveHeight`) | 2 creatures | 1 to 4, in halves | Over calm water a little over one creature deep |
| **Water opacity** (`surfWaterOpacity`) | 55 % | 20 to 90, in fives | How solid the water is drawn; the windows under it show through, every click goes through to them. Creatures and boards stay solid |

## Sprites tab

Every species the app knows, built in or imported, as a card showing its idle pose.
Click a card to put that species in the colony or take it out; a check marks the
ones in use. Creature 1 wears the first species chosen, creature 2 the second, and
so on, starting over when they run out; with nothing chosen everyone is Blocky.

| Control | What it does |
|---|---|
| **Open Folder** | The folder imported creatures live in |
| 🗑 on an imported card | Deletes that creature's folder |

### Sprite kit: the new creature

A small form for the creature you want next. Anything left empty is the model's to
choose. The form is kept (`spriteKitForm`) until **Clear**.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **What it is** (`spriteKitForm.kind`) | empty | free text | A few words: "a fat green frog with big eyes". Goes into the prompt and becomes the species' description, which its characters talk as |
| **Name** (`spriteKitForm.name`) | empty | lowercase Latin letters, digits, dashes | The species' name. Anything else is made safe ("Moss Ball" → `moss-ball`); empty takes the picture's file name |
| **Own colour** (`spriteKitForm.colour`) | off | a colour | On: the species always wears it, and the prompt asks for it. Off: the model picks, and the import keeps the colour it painted |
| **Character 1–3** (`spriteKitForm.cast`) | empty | name + personality | Who the creatures of this kind are. Say how they sound (old, slow, tiny, grumpy, he/she) and their voices are cast from it. Empty ones are left out |
| **Refine with AI** | | | Only with an OpenRouter key (OpenRouter as the brain or the voice); greyed out otherwise, with a footer saying why. Turns your words into a whole creature in Blocky's style, a colour and three characters who say how they sound, and fills the form for you to edit. One call with the Talk tab's OpenRouter model, priced under *Sprite kit: Refine with AI* in Costs |

### Ask an image model

| Control | What it does |
|---|---|
| **Copy Prompt** | A prompt for an image model (ChatGPT, Gemini…), built from the form. It asks for a picture, never for text |
| **Show** | The prompt, to read before copying |
| **Save Images…** | Writes the two pictures the prompt talks about into a folder: `1-poses.png` (Blocky's nine poses, the style and order to copy) and `2-template.png` (the empty sheet to paint on). 1728×288, the same grid |
| **Copy Images** | Both pictures on the clipboard as files, for pasting into a chat |
| **Import…** | The picture the model sends back, at any size: the app finds the nine creatures, brings them down to pixels, cuts the magenta and the blur away, and gives them the form's name, colour and characters. A hand-written text sheet (`.txt`) or a 288×96 PNG painted on magenta imports too. The new species joins the colony at once |

How a picture is read, the text format and what a species can declare are in
[SPRITES.md](SPRITES.md).

On Windows the tab is one column, in the same order: the colour is a switch and a swatch that opens the colour dialog, **Show** unfolds the prompt under the buttons, and **Copy Images** copies the two files as Explorer does. The pictures are the same bytes as the Mac's.

## Talk tab

### Talking

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Creatures talk when they bump into each other** | on | | Off: they still stop, face each other, throw stars and give flowers, but say nothing. *Make Someone Talk* and pokes still work |
| **Bubble stays** | 14 s | 4 to 60 | For a line of about eight words. Longer lines stay a little longer, never past twice this. The reply appears while the first bubble is still up |
| **Not repeating their last** (`lineMemory`) | 12 lines | 0 to 40 | Each creature remembers its last lines and says something else until it has run through the rest, so a line comes back once in a while, not every round. Built-in letters pick one it has not said lately; a model is shown them and asked for something new (a few more words in each call). Remembered across relaunches from the chat log. 0: off |
| **Paper planes** | on | | Every so often one creature throws a paper plane to another across the screen, swirling in its own wind. The catcher stops, reads the note out, thinks aloud about it and throws one answer back, which is read but never answered. Everything goes in the chat history. With talk off they read in silence |
| **A paper plane every** | 3 min | 0.5 to 60 | Minutes from one plane to the next, whatever the meetings. Nothing is sent at night or while they are hidden |

A pair of creatures meets at most once a minute; passing each other in between is
just passing. Every third meeting of the same pair is a gift: one hands the other
one of ten flowers (poppy, tulip, daisy, sunflower, rose, bluebell, dandelion,
lavender, lily, forget-me-not), and the conversation is about it
(the [Flowers tab](#flowers-tab)).

A paper plane's words come from the brain. With the built-in lines, every character
of every built-in cast has its own notes, thoughts and answers, about the topics its
personality keeps returning to; a character you wrote yourself uses a few general
ones. With a model, the sender writes the note in its persona while the plane is in
the air, and the catcher's thought comes from a second call; both are priced like
any other call.

## Chat with you

*Talk & friends › Chat with you* (`--settings chatwithyou`). **Control + Option + C** in any app (also
*Chat with the Creatures…* in the menu, the chat tile on the Tools screen, or the speech-bubble button at the
top of Creature Actions, key C) opens a window of the letter's pixel paper. **To:** is *Everyone* or one
creature on screen, by its sprite and name (⌘0, ⌘1–9). Type and press ⏎; ⇧⏎ makes a new line, ⎋ closes,
⌘, opens this page. Each answer shows in the window, in a bubble over the creature (dots while it thinks),
and in its voice when voice is on; it turns to face the window while it talks. Without a model the window
says so in one line, with a button to the settings.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Chat with the creatures** (`chatEnabled`) | on | | Off: the shortcut is let go, the menu item and the Creature Actions button go, the tile goes grey |
| **Open the chat** (`chatShortcutEnabled`, `chatShortcutKeyCode`, `chatShortcutModifiers`) | on, Control + Option + C | any key with ⌘, ⌃ or ⌥ | Click the keys to record others. Refused by the system: a red line says so |
| **How many answer Everyone** (`chatEveryone`) | 3 | 1 to 8 | One after another, each hearing the ones before, so they react rather than repeat; the awake ones first |
| **Reply length** (`chatLength`) | short | short (25 words), medium (60), long (120) | What the prompt asks for; a longer answer is cut on a whole sentence |
| **Speak replies aloud** (`chatSpeak`) | on | | Only when voice is on too (Voice page); each in its own voice |
| **Show bubbles on screen** (`chatBubbles`) | on | | Off: the answers are only in the window (and in the voice) |
| **Remember talks** (`chatRemember`) | on | | Each creature keeps its last talks with you and a summary of the older ones, sent with its next answer. Off: nothing new is kept or sent |
| **Past exchanges kept word for word** (`chatMemoryExchanges`) | 10 | 0 to 50 | An exchange that falls out is folded into the summary by one call |

On Windows since 0.70.0, the same, keys the Windows way round: **Ctrl+Alt+C**, Enter sends, Shift+Enter makes
a new line, Ctrl+0 / Ctrl+1–9 pick who, Ctrl+, opens this page, Esc closes; the tray's *Chat with the
Creatures…* in place of the menu item. The page is one column. The same `owner-chats.json`, in `%APPDATA%`.

**Right column**, under *Memory*: who remembers what (the count kept and the summary), **Forget this one**
and **Forget everyone's**. The memory is `owner-chats.json` beside `bonds.json`; `--memory` prints it.
Every answer and every summary is one call on *Costs* as **Chat with you** (an empty answer too), and each
talk is on *Chats* with its cost and its voice's.

## Flowers tab

### Wearing

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Flower lasts** | 2 min | 0.5 to 30 | How long a gifted flower sits on the head before it wilts |
| **The one with the flower follows the giver while it lasts** | on | | The wearer trails the giver around the edge, stopping about a body behind, until the flower wilts or it goes off to plant it. It still sleeps and flees the cursor. A flower wearer never bumps into anyone, so a crowd of followers does not meet non-stop; it still answers a poke |

### Planting

| Setting | Default | Range | Notes |
|---|---|---|---|
| **They plant their flowers where they like** (`plantFlowers`) | on | | After wearing it a while, a creature stops following its giver, looks for the kind of spot its character likes and plants the flower in the edge there. If nowhere suits before it would wilt, it plants it where it stands. Off: the flower is worn until it wilts |
| **A planted flower lasts** (`gardenMinutes`) | 60 min | 1 to 240 | Then it fades away. Planted flowers are not kept when the app quits |
| **Clear Planted Flowers** (button) | | | Pulls up every planted flower at once and says how many went. The same is a tile in Creature Actions…, *Clear N Flowers*, while any are planted |
| **Flowers in the ground at most** (`gardenSize`) | 12 | 1 to 40 | Planting one more wilts the oldest |

**Who plants where** (right column) lists every creature on screen with its way of
planting in a sentence. It is read from the character's description and its
species' kind on the Talk tab, by words, the way voices are cast:

| Words in the description | Plants |
|---|---|
| bottom, floor, ground; damp, pond, earth, moss, mud | on the bottom edge |
| ceiling, top, sky, high; hover, float, fly, ghost | on the top edge |
| wall, climb, cling, sideways | on a side edge |
| corner, nook; stable, stubborn, precise, literal, anxious, worried, scared, stepped on, sharp, point | in a corner |
| aloof, quiet, shy, deadpan, grumpy, gruff, lonely, wistful, hates, suspects | where nobody is |
| cheerful, friend, social, giggly, laughs, playful, sweet, simple, pleased, loud | next to someone |
| garden, row, neat, tidy; counts, organised, bossy, maintenance, bolts, differences, changes, notices | beside the flowers already planted |
| night, dark, moon; sleepy, naps, drowsy, yawns, bed, scary, spooky, haunts | after dark |
| sun, warm, light, daylight | in daylight |

Words that name a place outright (the first group in each row) beat temperament,
the description beats the species, and otherwise what is said first comes first.
How long it wears the flower before planting: at once if it is fast, quick, hyper,
bouncy, excited, enthusiastic or impatient; most of the flower's time if it is
sweet, adorable, wistful, poetic, dreamy, sentimental, romantic or proud; a good
while if it is slow, patient, calm, old, wise, philosophical or sleepy; otherwise a
little while. While wearing it, it walks toward the edge or corner it wants;
company, being alone and the time of day it comes across as it wanders.

## Bonds tab

Creatures who share the screen for a long time get to know each other. Every pair
of characters on screen at the same time adds up time together, kept by name in
`bonds.json` beside the chats. Once a pair has lived side by side long enough, the
model writes them a **story** (a rivalry, a secret, a favour owed, a shared plan, a
crush) and a **bond**, one line on how they get on. Both go into their prompts, a few
dozen words, with which part of the story this conversation is, so the next
conversations follow it and the last one wraps it up. When a story has run its
course the next one grows from the bond, the last story and the last four lines they
said, and from their **storyline** (below). One short call per story (about 600
tokens), shown as *Relationship plots* on the Costs tab. With the built-in lines there
is no model: the story is made from what they lived through ("Since Pip gave Blocky the
poppy yesterday, Blocky has been looking for a gift to give back"), at no cost, and the
story prompt is hidden.

**Storylines.** Every talk, tea party, flower, paper plane and cursor grab two
characters share is kept as a moment. When a new story is written, the model gets
their story so far (a short chronicle) and the latest moments, and sends back, in the
same call, the chronicle rewritten to take them in. A new story can therefore bring back
something from weeks ago and never contradicts it, while the prompt stays a few hundred
tokens however long the friendship. Without a model the moments are folded into the
chronicle plainly. Each pair's chronicle shows under it on the right (*So far: …*);
**Reset Story** starts one pair's story over (time together stays), **Reset All
Stories** everyone's. A pair from before storylines reads its past from the chat log
once. Windows has the same section, settings and file since 0.42.0 (sliders for the
two numbers).

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Pairs who live together get a story** | on | | Off: time together is still counted, but nothing goes into the prompts and no story is written |
| **First story after** | 1 h | 0.25 to 72 h | Time both must have been on screen together before their first story |
| **A story lasts** | 6 conversations | 2 to 20 | Conversations with a model between the two; a paper plane uses the story but does not count |
| **Each story grows from their whole history** | on | | Off: stories grow only from the bond, the last story and the last lines, as before; moments are still kept for later |
| **Their story so far is kept to** | 80 words | 30 to 200, steps of 10 | The chronicle's length; longer remembers more and costs a little more per story |
| **Latest moments told one by one** | 8 | 2 to 20 | Moments since the last story listed in the prompt; older ones are folded into the chronicle first |
| **The prompt that writes a story** | the built-in one | | Placeholders `{speaker}` `{speakerKind}` `{speakerPersona}` `{listener}` `{listenerKind}` `{listenerPersona}` `{together}` `{bond}` `{lastPlot}` `{recent}` `{length}` `{today}` `{story}` `{since}` `{storyWords}`. The answer must have a line starting `PLOT:` and may have ones starting `BOND:` and `STORY:` (the chronicle rewritten). **Reset Prompt** brings the built-in one back |

On the right, every pair, the longest together first: time together, conversations,
stories so far and what they cost, the bond, and the story with its part (or the last
one). **Forget** clears one pair; **Forget All** and **Reveal in Finder** act on the
file. A renamed character starts again as a stranger. The Chats tab shows the story
under each conversation that played part of it.

To place the story yourself in the talk prompt, write `{relationship}` in *Who is
speaking* on the Talk tab; without it, the story is added at the end.

## Relationships tab

What creatures say can turn into what they do, and every pair keeps a small
long-term memory of the other. Settings on the left are **deeds**, on the right
**memory**; **Open Relationships** (also *Relationships…* in the menu) shows each
pair's memory: how close they have grown day by day, their story, what they
remember, their games, a line a day, and exactly what each carries into a conversation.

**Deeds.** A line or a letter may end in a deed the prompt offered: a letter "soccer?"
answered "yes" starts the match with both of them (and anyone else free, for soccer and
baseball); a "no" is remembered. The prompt only offers what is possible right now
(no games at night, no second tea party), so anything else, and anything over the
limits, is simply not done. With the built-in lines each character invites and answers
in its own words. Deeds make no calls of their own; they add about 40 tokens to a line.
**What they say can turn into what they do**, above, turns them on and off.

**Memory.** Every conversation, letter and tea party carries what the two remember:
their story so far, their facts (a promise, a debt, a rivalry), today, yesterday and
their games record, cut to the budget in that order. At the colony's nightfall the model writes each
active pair's memory down (*the diary*: one call a pair, Costs › Long-term memory). **Their
past** reads the chat log of the last days into every pair's memory once (one call a pair,
Costs › Memory: reading the past); **Check First** says what would be sent and sends
nothing; `bonds.json` is copied to `bonds.before-seed.json` first. Only the creatures'
own lines and what kind of moment each was are sent.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **What they say can turn into what they do** | on | | `deedsEnabled`; off: lines carry no menu and tags are ignored |
| **Invite to a game / Invite to tea / Give a flower / Send a letter / Walk over to someone / Follow someone / Go to sleep** | all on | | `deedGames` `deedTea` `deedFlower` `deedLetter` `deedVisit` `deedFollow` `deedSleep`: which deeds may be offered |
| **After a deed, the next waits** | 4 min | 0 to 60 min | `deedGapMinutes`; 0: no wait |
| **Most deeds an hour** | 8 | 0 to 120 | `deedsPerHour`; 0: no limit |
| **Same pair, same deed again after** | 20 min | 0 to 240 min | `deedPairGapMinutes`; 0: no wait. Whatever is set, the same two never do two deeds within 15 s |
| **An invitation stays open** | 10 min | 1 to 60 min | `inviteOpenMinutes` |
| **A yes waits for both to be free** | 3 min | 0.5 to 15 min | `deedWaitMinutes`; then it is remembered as never got to |
| **Following lasts** | 30 s | 5 to 300 s | `followSeconds` |
| **Built-in letters and talks that invite** | 20 % | 0 to 100 % | `builtInInviteShare` |
| **Built-in answers that say yes** | 65 % | 0 to 100 % | `builtInAcceptChance`; close friends more often, strangers less |
| **Pairs remember each other** | on | | `memoryEnabled` |
| **Memory sent with each line** | 600 tokens | 0 to 2000 | `memoryTokens`; 0: none. 600 holds the busiest pair's whole story, five facts, today and yesterday in Russian (558 tokens in October 2026). Over the budget their story stays first, then the newest facts, then today, yesterday, their games and how they met. Each line carries it: with Claude Haiku about 2 cents a day for some 430 lines, against under 1 cent at 150. A 150 saved by an older version moves to 600 once; anything else you chose stays |
| **Facts kept per pair** | 5 | 0 to 20 | `memoryFacts` |
| **Days of timeline kept** | 60 | 0 to 365 | `memoryDays`; for you to read, only today and yesterday are sent |
| **The model may note facts as it speaks** | on | | `memoryNotes`: a line may add `NOTE:` |
| **Each knows what it did today** | on | | `dayContextEnabled` |
| **Things from today it mentions** | 4 | 0 to 10 | `dayContextItems` |
| **At nightfall the model writes their memory down** | on | | `diaryEnabled` |
| **A pair's memory at most every** | 8 h | 1 to 48 h | `diaryEveryHours` |
| **Pairs a night** | 8 | 0 to 50 | `diaryPairsPerNight` |
| **Days read back** | 14 | 1 to 60 | `seedDays` |
| **Lines shown per pair** | 40 | 5 to 200 | `seedLines`; about 2 500 tokens a pair at 40 |

Flags: `--invite-film out.mp4 [soccer|tag|basketball|baseball|surf|tea]` films a letter
invitation, the yes and the game offscreen; `--converse --invite soccer` opens a real
conversation with that invitation and waits for the deed; `--memory [name]` prints every
pair's memory and the block each carries; `--memory-seed [--dry-run]` reads the past in;
`--diary` writes every due pair's diary now; `--relationships --snapshot out.png`.

## Plot twists tab

When a character new to the gang turns up — a species switched on, more creatures,
an imported sprite, a new species in an update — or one leaves, the others talk about
it for a few days: a welcome, suspicion, gossip, missing someone, a rumour about where
it went; the newcomer shy or showing off, as its persona goes. Someone who left and
comes back is news too: "Boo's back!", with what the others remember of Boo.

A change counts once it has held two minutes, so dragging the count up and down is
nobody's arrival. Sleeping, hiding in the house or moving to another monitor is not
leaving. On the first launch with this version everyone already on screen, and everyone
the bonds remember, counts as known: no twist about the whole gang.

The news rides in the prompts already sent (talk, tea, letters, stories, the diary): a
few tokens, no call of its own. Without a model each character has its own line about
someone new, someone gone and someone back. A newcomer's first meeting with each of
the others goes into their storyline and memory; a departure into the memory of the
leaver's three closest friends. The right side lists the fresh news and the gang;
**Forget the News** ends every topic now.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **A newcomer or a departure is news for days** | on | | `twistsEnabled` |
| **Someone leaving is news too** | on | | `twistDepartures`; off: only newcomers are news |
| **The news stays a topic for** | 3 days | 1 to 14 | `twistDays` |
| **Conversations that bring it up at first** | 35 % | 5 to 100 % | `twistChance`: the chance on the day it happens, fading to none by the last day |

Flag: `--twist join|leave|back <name>` makes that change by hand and has every
conversation bring it up; add `--converse` to hear it, `--memory` to see the roster.

## Calendar tab

The creatures know your day: the time on your Mac's clock, the date, and the
holidays of the faiths you tick. It goes into every conversation and paper plane
as one or two sentences, for example *For the person at this computer it is
Saturday, 26 September 2026, late evening (22:40). Today is day 1 of Sukkot, a
Jewish holiday.* This is apart from the colony's own day and night (Creatures tab),
which only says when they sleep.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **They know the time of day** | on | | The part of the day (early morning, morning, midday, afternoon, evening, late evening, the middle of the night) and the time |
| **They know the day of the week and the date** | on | | "Saturday, 26 September 2026" |
| **Jewish holidays** | on | | From the Hebrew calendar: Rosh Hashanah, Yom Kippur, Sukkot, Simchat Torah, Hanukkah, Tu BiShvat, Purim, Passover, Lag BaOmer, Shavuot, Tisha B'Av |
| **Christian holidays** | on | | Epiphany, Orthodox Christmas, Ash Wednesday, Palm Sunday, Good Friday, Easter and Orthodox Easter, Ascension Day, Pentecost, All Saints' Day, Christmas Eve, Christmas |
| **Muslim holidays** | on | | From the Islamic (Umm al-Qura) calendar: Islamic New Year, Ashura, the Prophet's Birthday, Isra and Mi'raj, Ramadan (every day of it), Laylat al-Qadr, Eid al-Fitr, the Day of Arafah, Eid al-Adha. Where the new moon is sighted locally, a date can fall a day apart |
| **Mention a holiday** | 3 days ahead | 0 to 14 days | How early they start saying a holiday is coming ("Hanukkah is in 3 days"). 0: only on the day. A Jewish or Muslim holiday tomorrow "begins this evening" from 17:00 |

On the right, what they know right now, word for word, and the ticked holidays in
the next 60 days. Everything is worked out on your computer; nothing is looked up online.
With the built-in lines, one conversation in three on a holiday is a `[holiday]`
block about it (`{holiday}` is its name). They know a holiday only on the day, and
nothing of the clock or the date, so those two boxes and *Mention a holiday* are
greyed out under a *Needs a model* note.

## Tools

Tools the creatures run for you rather than for themselves, a page each under the
sidebar's *Tools* heading: **Tools screen**, **Reminders**, **Clipboard**, **Screenshots**, **Dictation**, **Translate**, **Saved translations**, **Read aloud**, **Fatigue meter**.
`--settings tools` opens the first, `--settings reminders` the next (`productivity` too, the old tab's name);
`--settings clipboard`, `--settings screenshots`, `--settings dictation`, `--settings translate`, `--settings savedtranslations`, `--settings readaloud`, `--settings fatigue` the others.
On Windows the same pages, but Screenshots, under the same heading.

### Tools screen

On Windows since 0.62.0: **Ctrl+Alt+K**, the tray's **Tools…**, the wrench (K); six tiles since 0.63.0
(Read aloud the sixth, given once to a list arranged before), as Windows has no screenshot tool yet. A Mac's
saved screenshot tiles are skipped. The order is changed with **Move up** and **Move down** rather than by dragging.

**⌃⌥K** from any app (or **Tools…** in the menu, or the wrench on the Creature Actions
sheet, K): a sheet of pixel paper with a big picture tile for each tool: **Translate**,
**Dictate**, **Screenshot**, **Full screen**, **Last rectangle**, **Clipboard history**,
**Snippets**, **Add a reminder**, **Read aloud** (9th, so the older tiles keep their numbers; a list
you arranged before 0.63 gets it once at its end). Each tile shows its own shortcut and its number. Click one,
press its number, or move with the arrows and press ⏎; ⎋ closes. A tool switched off is greyed:
its tag says where to switch it on, and choosing it opens that page. On hover each tile names
what it does and its keys. The app you were in keeps the keyboard, so a tool that pastes
pastes there.

**Left column**:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Tools screen** (`toolsScreenEnabled`) | on | | Off: the shortcut is let go, the menu item and the Actions sheet's wrench hide |
| **Open it from any app** (`toolsScreenShortcut…`) | on, ⌃⌥K | | Click the keys to record others. Refused by the system: a red line says so |

**Right column**:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **On the screen** (`toolsScreenTools`) | all eight | any, in any order | Untick to hide a tile; drag to reorder. The first nine get the number keys |

### Reminders

Things you want to be reminded of. When the time comes, a free creature stops,
folds the reminder into a paper plane and throws it at you: the plane swirls to the
middle of the screen your cursor is on, growing as it comes, turns to face you,
rushes at you and unfolds into a letter. On it: your reminder in big letters, a
note from whoever threw it in its own voice ("Stop staring at the cursor. It's
time: call mom." — Blocky), its signature and its face. With voice on, it reads the
note out loud. Click the letter to fold it away; it flies off over the top.

**New reminder** (left):

| Field | Default | Notes |
|---|---|---|
| **Remind me to** | empty | Your words, shown as they are on the letter. Return adds it |
| **When** | the top of the next hour | Date and time. A time already past is delivered straight away. **In 5 min**, **In 30 min**, **In 1 hour** set it from now |
| **Repeat** | Once | **Every day**, **Every weekday** (Monday to Friday) or **Every week** (the same weekday). A repeat keeps its hour and minute; if the computer was off or asleep through several, you get one letter, late, and the next one is on schedule |

**Delivery** (left):

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Reminders arrive by paper plane** | on | | Off: nothing is delivered. Whatever comes due meanwhile arrives, late, when you turn it back on |
| **Letter stays open** | 60 s | 10 to 600 s | Then it folds itself away. The time only counts while you are at the computer (you touched the mouse or keyboard in the last 30 s), so a letter that arrives while you are away waits for you |
| **The thrower reads its note out loud** | on | | Only when voice is on (Voice tab) |
| **Add a Reminder… opens a paper note** | on | | *Add a Reminder* in Creature Actions… (R; Ctrl+Alt+R on Windows) opens the paper note below. Off: it opens this tab |
| **Send a Test Letter** | | | A sample reminder, delivered now |

**The paper note** (Add a Reminder, R in Creature Actions…): a sheet of the letter's own pixel paper in
the middle of your screen, with one of the creatures peeking over its top edge.
**Remind me to** takes your words; **When** has a day (◀ ▶ one day) and a time
(◀ ▶ to the next quarter hour), starting at the top of the next hour, plus **In 5 min**,
**In 30 min**, **In 1 hour** and **Tomorrow 9:00**; **Repeat** is Once, Every day, Every
weekday or Every week. Return or **Fold it into a plane** saves it and the sheet flies
off; Esc or **Never mind** throws it away. Drag the paper to move it.

**Your reminders** (right): waiting ones by time ("Every day, next Tomorrow 09:00"),
then sent one-offs, greyed, until **Clear Sent**. Each has **Send Now** (deliver it
now; its schedule does not change) and **Delete**. They are kept in `reminders.json`
in `~/Library/Application Support/Ledgelings`, not with the other settings.

With a model chosen on the Talk tab, the thrower's note is written for the moment,
while the plane is in the air (one short call, Costs › Reminders); with the built-in
lines every character has two notes of its own. A letter late by more than two
minutes says so: *REMINDER · for Today 14:30*. Every letter is also in the Chats tab.

### Clipboard

A clipboard manager like Clipy, drawn like the game. Everything you copy goes into
a history; texts you paste often live as **snippets**; one picker searches both.
Press **⌃⌥V** in any app (Ctrl+Alt+V on Windows): a sheet of the letter's pixel paper
opens in the middle of the screen you are typing on. Type to search your recent
copies and your snippets at once, ↑↓ to choose, ⏎ to paste it where you were typing.
**⌃⌥B** opens it with the snippets first. The sheet collapses into your text cursor as
the words go in. One of the creatures brings it: it leaps to the middle of the screen
and holds the sheet by its corner, then leaps back. Nothing you copy ever leaves the
computer on its own.

| Key in the picker | What it does |
|---|---|
| typing | Searches copies and snippets together: every word, any order, accents ignored |
| ↑ ↓ (⌃N ⌃P), PageUp PageDown | Choose |
| ⏎ / ⌥⏎ | Paste / paste the other way (plain text or with its formatting) |
| ⌘1 – ⌘9 | Paste the row with that number |
| ⇥ | Jump between **Recent** and **Snippets** |
| ⌘P | Pin a copy: it stays whatever the limits say, and sits on top |
| ⌫ (with nothing typed), ⌘⌫ | Forget a copy. Snippets are only deleted in Edit Snippets |
| ⌘E | Edit Snippets |
| ⎋, or a click off the paper | Close, nothing pasted |
| Command + K | Tick the chosen row to paste with others; it wears its turn (1, 2, 3…). Again unticks it |
| Command + Return | Paste the ticked rows as one text, in the order ticked |

**History** (left):

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Clipboard manager** (`clipboardEnabled`) | on | | Off: nothing is watched, the clipboard shortcuts are let go, the menu items hide |
| **Keep a history of what is copied** (`clipHistoryEnabled`) | on | | Off: only snippets |
| **Copies kept** (`clipHistoryLimit`) | 200 | 10 to 2000 | Pinned copies come on top of these |
| **Kept for** (`clipKeepDays`) | 30 d | 0 to 365 d | *always* at 0: only the limit pushes copies out |
| **Keep formatting (rich text)** (`clipKeepFormatting`) | on | | The copy's formatting is kept beside its words and pasted back |
| **Keep files copied in Finder** (`clipKeepFiles`) | on | | Kept as their paths; pasted back as files |
| **Keep images** (`clipKeepImages`) | on | | Screenshots to the clipboard, images copied from a browser or Preview. Shown in the picker as a tiny pixel thumbnail and *Image 1280×720* with the app; searching "image" or the app's name finds them. Pasted back as the same picture, in the types it was copied as. Each one counts as one copy in **Copies kept** |
| **Largest image kept** (`clipLargestImageMB`) | 20 MB | 1 to 100 MB | All of a picture's types together. A type that would go over is left out (a huge TIFF goes, its PNG stays); a picture none of whose types fits is not kept |

Copying the same thing again moves it to the top; for a picture, the same bytes. A copy
with words and a picture of them (cells from Numbers or Excel) is kept as words. History
and snippets live in `clipboard.json` and `snippets.json` in
`~/Library/Application Support/Ledgelings`; pictures in `clipboard-images` there, one file
per clip and type, deleted when their copy is forgotten, cleared or pushed out.

**Shortcuts** (left):

| Setting | Default | Notes |
|---|---|---|
| **History picker** (`clipHistoryShortcut…`) | on, ⌃⌥V | Click the keys to record others, as on the Actions tab. Not ⌘⇧V: Chrome, Slack and Google Docs use that to paste without formatting |
| **Snippets picker** (`clipSnippetsShortcut…`) | on, ⌃⌥B | |
| **A snippet's own shortcut pastes it at once** (`clipSnippetShortcutsEnabled`) | on | Give a snippet its own keys in Edit Snippets; pressing them pastes it with no picker |

A shortcut another app already holds is refused, and the line under the shortcuts says which.

**Snippets** (right): how many there are and **Edit Snippets…**, then how protected snippets unlock:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Protected ones unlock for** (`clipUnlockFor`) | 30 days | every time, 5 minutes, 1 hour, 1, 7, 30 or 90 days | One check unlocks every protected snippet for this long: pasting and **Show…** need nothing more, through relaunches and updates. *Every time* asks before each one |
| **Unlock with** (`clipUnlockCheck`) | Touch ID or your password | | One sheet either way, never two in a row: Touch ID with **Use Password…** in it (and the password alone when Touch ID cannot be asked, the lid closed), or Touch ID only |
| **Lock again when the Mac locks or sleeps** (`clipLockOnSleep`) | off | | On: locking the screen or sleep locks them, and the next paste asks again |
| **Lock Now** | | | Shows *Unlocked until …* or *Locked*; locks them at once |

Touch ID only and none to ask (no sensor, the lid closed with no Magic Keyboard with Touch
ID, no finger set up, or locked after five wrong tries): it is refused, and a line says
why; after a lockout, lock the Mac and unlock it with your password once. The words are
sealed by the Mac's Secure Enclave in `secrets.sealed`, so a new build reads them without
the keychain's "enter your login password" dialog; a secret left in the keychain by a build
before 0.74.0 costs that dialog once more, then moves over. On Windows there is no
fingerprint: Windows Hello does the same job (below).

⚠️ **The sealed words belong to this Mac.** The key that opens them lives in this Mac's Secure
Enclave and can never be copied out. On a new Mac (Migration Assistant, a Time Machine restore
onto other hardware) or after erasing this one, `secrets.sealed` opens nothing: the protected
snippets keep their titles but their words are gone, and the OpenRouter key must be pasted
again. Keep the passwords themselves in a password manager; a protected snippet is a quick way
to paste them, not their only copy.

**Never kept** (left, under the shortcuts): apps whose copies are never kept (`clipExcludedApps`): 1Password,
Bitwarden, KeePassXC, Keychain Access, Passwords, LastPass, Dashlane, Enpass and
Strongbox to begin with. **Add App…**, **Remove ▾**, and **Clear History (n)**, which
keeps pinned copies. Anything a password manager marks as secret on the clipboard is
never kept either, whichever app it came from.

**Edit Snippets…** is a window of its own: folders and snippets on the left (**+ Folder**,
**+ Snippet**, delete, move up and down, **File ›** *Import Clipy Snippets…* and *Export
as Clipy XML…*), the chosen one on the right: its title, its words, **Protected**, and
its own shortcut. A **protected** snippet is for passwords: its words are sealed by
the Secure Enclave, never in a file as they are; it shows as dots until you press **Show…** (the same check as pasting, remembered), is never kept in
the history, and is taken off the clipboard again a second after it is pasted. An export
leaves protected snippets' words out. If the same words reach the history another way
(copied from a note or a web page), the picker shows that copy as `PWD:Wi-Fi: [16] chars`
on a faintly tinted row, and searching finds it by "pwd" or the snippet's name, never by
the words. It is only hidden on screen: choosing it pastes the real words at once, with no
check. To tell copies apart without the words in a file, `snippets.json` keeps a
salted fingerprint of each protected snippet's words.

On Windows the tool is one column, in the same order, with the same keys: Ctrl+Alt+V and
Ctrl+Alt+B, Enter and Alt+Enter, Ctrl+1–9, Ctrl+P, Delete, Ctrl+E; the tray has
**Clipboard History…**, **Paste a Snippet…** and **Edit Snippets…**. Pasting needs no
permission: the picker takes the keyboard while it is up, then puts the window you were
in back in front and presses Ctrl+V. *Keep files copied in Explorer* replaces *…in Finder*;
**Keep images** keeps a picture in the clipboard formats it came in that fit the cap, best first: PNG (Snipping
Tool, browsers, Office), JPEG, GIF, and the bitmap (`DeviceIndependentBitmap`) every picture on Windows' clipboard
has, so a big screenshot keeps its PNG and drops the bitmap; it is pasted back in those formats;
**Never kept** lists programs by their .exe (**Add App…** picks one), KeePass, KeePassXC,
1Password, Bitwarden and the like by default, and copies a program marks with
`ExcludeClipboardContentFromMonitorProcessing` or `CanIncludeInClipboardHistory` = 0 are
skipped. Protected snippets live in Credential Manager (`Ledgelings Snippets`), shown as
dots until **Show…**. Pasting or showing one asks **Windows Hello** once (face, finger or PIN, in Windows' own
dialog), and that one check lasts **Protected ones unlock for** (`clipUnlockFor`, 30 days by default, the same
choices as on the Mac); **Lock again when Windows locks or sleeps** (`clipLockOnSleep`, off) and **Lock Now** sit
under it. There is no *Unlock with* choice: Windows Hello always offers its PIN. Without Windows Hello set up,
a protected snippet is refused with a note to add a PIN in Settings › Accounts › Sign-in options. A pasted
secret is also kept out of Windows' own clipboard history (Win+V) and cloud clipboard. A copy of a
protected snippet's words in the history shows as `PWD:{Name}: [N] chars` on a faint tint, as on the
Mac, and pastes its real words.

#### Suggested snippets

Text you copy again and again (an address, a command, a reply, a sign-off, a link) is offered as a snippet, with why:
*copied 14 times in 9 days*. The first two are on this page with **Add** and **Dismiss**; all of them (up to ten) are in the
snippets picker (⌃⌥B) under **SUGGESTED SNIPPETS**: Command + S or the page with a plus adds one, Delete or the bin turns it down
for good, ⏎ just pastes it. **Find snippets now** looks at once; **Forget dismissed** lets the turned-down ones come back.

It runs only on this computer, whatever the Brain is. Passwords, tokens, API keys, private keys, hashes, card numbers, one-time codes,
links with a key in them, protected snippets' words and whatever a password manager marks are left out before anything counts them or any
model sees them. It cannot know a password made of ordinary words with nothing beside it saying so. Copies are counted from
version 0.80.0 on: the history before that kept only the last time of each.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Suggest snippets from what I copy often** (`snippetSuggestEnabled`) | on | | Off: nothing is looked for or shown |
| **Copied in the last** (`snippetSuggestDays`) | 30 d | 1–365 | No further back than the history itself reaches (**Copies kept**, **Kept for**) |
| **At least this many times** (`snippetSuggestMinCount`) | 3 | 2–30 | The same words give or take case, spaces and punctuation; a command or a link exactly. Two copies within 10 seconds are one; picking a copy from the history counts too |
| **Shortest, in characters** (`snippetSuggestMinLength`) | 10 | 4–100 | A single word is never suggested, unless it is an address, a link or a path |
| **Named by** (`snippetSuggestModel`) | Apple's, on this Mac (`apple`) | or LM Studio on this computer (`lmStudio`), or counting only (`off`) | Names each one and joins near doubles; never changes the words. Without Apple Intelligence, LM Studio is tried; without that, the first words are the name. LM Studio must be at this computer's own address, have Talk's model, and not be linked to another machine (LM Link). Its calls are in Costs at $0. Windows: LM Studio or off, LM Studio by default |
| **Look once a day, while I am away** (`snippetSuggestDaily`) | on | | After 3 minutes without a key or the mouse; coming back stops it, and it tries again later |

What it found is in `snippet-suggestions.json` beside the history; dismissed ones are kept there as fingerprints, not words.

### Clipboard pasting

How a pick from the clipboard picker is pasted, and pasting several at once. Split from
**Clipboard** once the protected snippets' unlock settings filled that page.

**Pasting** (left):

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Paste into the app I was in** (`clipAutoPaste`) | on | | Ledgelings presses ⌘V for you. On macOS that needs **Accessibility** (System Settings › Privacy & Security › Accessibility); until it is allowed, a line in the picker and here says so, with **Allow…**, and choosing only copies: *Copied. Press ⌘V to paste.* **Allow…** first clears a switch an older build left on (it no longer matched), so turn Ledgelings on in the list once more; from 0.54.0 on, the grant survives updates. Off: always only copies |
| **Paste as plain text** (`clipPlainText`) | off | | ⌥⏎ in the picker does the other one for that paste |
| **Unfold and collapse the picker** (`clipAnimate`) | on | | Off: it simply appears and goes |
| **Animation speed** (`clipAnimationSpeed`) | 1× | 0.5× to 3× | The paste never waits for the animation |
| **Who brings it** (`clipHelperEnabled`, `clipHelper`) | whoever is nearest the middle | anyone on screen by name, or *Nobody* | One of the creatures leaps from its edge to the sheet's top-left corner in about a quarter of a second, the sheet unfolds out of it, and it holds that corner while you choose. Once you pick, the sheet collapses into your text cursor (or into the creature, when the app does not say where the cursor is) and the creature leaps back to its place. Someone busy playing or talking stays put and another comes. *Nobody*: the sheet unfolds by itself |
| **It says a line as the sheet unfolds** (`clipHelperTalks`) | on | | One short line in its own voice ("Fine. Pick one." — Blocky), when talk is on |

**Paste several** (right):

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Tick several and paste them as one** (`clipMultiSelect`) | on | | Every row of the picker gets a tick box. **Command + K** (or a click on the box) ticks the chosen row, which wears its turn: 1, 2, 3… Unticking one renumbers the rest. **Command + Return** (or the orange **PASTE n** button) pastes them all as one text, in the order they were ticked. Pictures have no words, so they have no box. A protected snippet asks for the one unlock check (unless unlocked already, see Snippets) and joins with its own words, never shown; the joined text is taken off the clipboard a second after pasting |
| **Between them** (`clipJoinWith`) | New line | New line, Space, Comma and space, Nothing, My own | What goes between two ticked entries |
| **My own separator** (`clipJoinCustom`) | ` \| ` | | Shown when *My own* is chosen. `\n` in it is a new line, `\t` a tab |
| **Untick them once pasted** (`clipClearTicks`) | on | | Off: the ticks stay, to paste the same set again |

On Windows the keys are **Ctrl + K** and **Ctrl + Enter**, a new line is CR LF, and the section sits on the Clipboard tab.


### Screenshots

Pictures of the screen, marked up, in the game's style. macOS for now; Windows follows.

**The toolbar shot** (⌃⌥S): every screen freezes as it was and dims, the cursor becomes a
pixel crosshair, and a pixel toolbar comes up at the top of the screen under the cursor.
Its buttons are pixel pictures of what they do; rest the pointer on one for its name and
key ("Blur rectangle (X)"). The keys below do the same without the mouse.

| Key | What it does |
|---|---|
| `R` | Rectangle: drag an area (the default). Its size in pixels shows beside it |
| `L` | Lasso: draw a loop; outside it the PNG is see-through |
| `W` | The whole screen under the cursor |
| `A` | All monitors in one picture, each at its own sharpness (a Retina screen beside a plain one keeps both as they are) |
| `B` · `→` · `H` | Once there is an area: a box, an arrow, a translucent highlight |
| `X` · `F` | Blur a rectangle, or blur by hand with a brush four times the line's width. The blur is big square blocks baked into the picture: what was under it cannot be read back |
| `T` | Text: click where the words go and type, in the mark colour. ⏎ ends it, ⇧⏎ starts a new line, ⎋ drops it; a click elsewhere ends it too. While a text is typed every key goes into it |
| ⌘F · ⌘− ⌘+ · ⌘[ ⌘] | The text's next font · a size down or up (12 to 96 pt) · a turn left or right by the step set below. They work while typing, and on a text clicked or dragged |
| `1`–`6` | Red, yellow, green, blue, white, black; the toolbar remembers the last one. With a text picked out, it changes colour too |
| ⌘Z · ⇧⌘Z | Undo the last change (a mark, a text placed, typed, moved, turned, sized or given a font) · redo it |
| ⏎ | Take it: to the clipboard and/or the folder, as set below. With no area chosen, the whole screen under the cursor |
| ⌘C · ⌘S | Copy only · save (and copy, if copying is on) |
| ⎋ | Let go, at any step; ⌃⌥S again does the same |

**Texts** stay changeable until the shot is taken. With the Text tool, click a text to type
into it again, or drag it to move it; picked out, it shows a rim, a handle on a stalk above
it that turns it (hold ⇧ to turn in steps) and a handle at its bottom-right corner that
sizes it; ⌫ deletes it, ⎋ lets it go. The toolbar's text buttons are a font button (its
name in its own font; click it for a row of the Mac's fonts under the toolbar: System,
Rounded, Monospaced, Serif and, where the Mac has one, Handwriting), smaller, the size,
bigger, and a turn either way. Words are always drawn over every other mark, so a blur
goes under a text and never over it. In the picture they are drawn at the screen's own
sharpness, turned exactly as shown.

A toast says what happened (*Copied 1280×720*, *Saved Screenshot 2026-10-18 14.03.22.png*)
and a creature hops up to where the toolbar was and carries a tiny picture of the shot
back to its edge. A copy also lands in the clipboard history as a picture.

**Left column**:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Screenshot tool** (`shotEnabled`) | on | | Off: the shortcuts are let go and the menu items hide. Needs **Screen Recording** (System Settings › Privacy & Security); until it is allowed a line here says so, with **Allow…**, and a shot only shows a toast |
| **Capture with the toolbar** (`shotCaptureShortcut…`) | on, ⌃⌥S | | Click the keys to record others |
| **Full screen at once** (`shotFullShortcut…`) | on, ⌘⇧8 | | ⌘⇧\* on the keyboard. Straight to the output, no toolbar |
| **Full screen takes** (`shotFullScope`) | All screens, in one picture | or *The screen under the cursor* | With one monitor they are the same |
| **The last rectangle again** (`shotLastShortcut…`) | on, ⌘⇧\\ | | The same screen area as the last rectangle dragged on the toolbar, straight out. Safari uses ⌘⇧\\ for its tab overview: while this is on, it is ours |
| **Hide the creatures while capturing** (`shotHideCreatures`) | on | | Hidden from the screen and left out of the picture |
| **A creature brings the shot home** (`shotCreatureBrings`) | on | | One hops to the toolbar's spot, picks up an 18×14-pixel picture of the shot and carries it home |

A shortcut another app already holds is refused, and a red line under the shortcuts says which.

**Right column**:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Copy to the clipboard** (`shotCopy`) | on | | As a PNG |
| **Save to a folder** (`shotSave`) | off | | Both off: ⏎ still copies |
| **Folder** (`shotFolder`) | `~/Desktop/Screenshots` | **Choose…**, **Show** | Made on the first save. Files are named for their time: `Screenshot 2026-10-18 14.03.22.png`, then ` (2)`… if taken |
| **Line thickness** (`shotThickness`) | 3 pt | 1 to 8 pt | Boxes and arrows; the hand blur is four times as wide |
| **Colour** (`shotColour`) | red | six squares | The toolbar starts on it; picking one on the toolbar changes it |
| **Font** (`shotTextFont`) | Rounded | System, Rounded, Monospaced, Serif, Handwriting | A new text starts in it; picking a font on the toolbar changes it. Handwriting is the Mac's Bradley Hand (else Noteworthy, Chalkboard or Marker Felt); a Mac with none of them has no Handwriting |
| **Size** (`shotTextSize`) | 24 pt | 12 to 96 pt | A new text's size; the last size used on the toolbar changes it |
| **An outline, so it reads on any background** (`shotTextOutline`) | on | | A rim round the letters: dark round light colours, white round dark ones |
| **Turn in steps of** (`shotTextSnap`) | 15° | 5° to 90°, in fives | How far ⌘[ ⌘] and the turn buttons turn a text, and the steps it turns in while ⇧ is held on its handle |
| **Resize the selection with handles** (`shotHandles`) | on | | A rectangle taken gets a square on each corner and edge: drag one to resize (⇧ keeps its shape, ⌥ from the middle). It stops at 8 × 8 pt and stays on its monitor. Marks stay put; what falls outside is left out until it grows back. ⌘Z undoes it. The Move tool (M) drags the area about either way |
| **Handle size** (`shotHandleSize`) | 10 pt | 6 to 16 pt | The handles' side |

The last rectangle (`shotLastRect`) is remembered across relaunches; it has no switch.

### Dictation

Speak, and the words land on the clipboard. On Windows the shortcut is **Ctrl+Alt+D**, Enter
stops and Esc lets go; the tray has **Dictate**; Windows asks no microphone question, so
**Allow…** opens Settings › Privacy › Microphone (switched off there, a recording is silence).

**⌃⌥D** from any app starts listening: a creature leaps to the middle of the screen holding
a pixel microphone, its green bars rising with your voice and the clock over its head.
Press ⌃⌥D again (or ⏎) and it stops: the creature thinks (*Hmm… writing it down*, three dots
on the microphone) while an OpenRouter model that listens to sound writes it down; then it
says *Copied: …the first words…* and hops home. The words are on the clipboard and in the
clipboard history (as copied from *Dictation (cloud)* or *Dictation (on device)*). **⎋** while it listens lets it go and sends
nothing; under 0.3 s is a slip and nothing is sent either.

**Written down by › On device (TinyASR)** has Telegram's TinyASR, inside the app, do
it instead: free, offline, the sound goes nowhere, and no key is needed. It hears one language at a
time (English, Russian or Hebrew), does no tidying, and is weaker on foreign terms inside a
sentence. English and Russian share a language pack, Hebrew has its own; each is fetched once
from Hugging Face (35 and 40 MB with the voice detector both need), here or at the first
dictation, when the creature says so and tells you once it can listen. A file that is not
the published one is refused. They live in Application Support › Ledgelings › `tinyasr` (`%APPDATA%\Ledgelings\tinyasr` on Windows).

The sound is 16 kHz mono, kept in memory only, sent once (to a cloud model) and never saved. Every
recording a cloud model hears is priced on the Costs tab as **Dictation**, even one where no words came back.
Trouble is said by the creature in plain words: no OpenRouter key, no microphone, the
microphone not allowed, no network, OpenRouter refusing.

**Left column**:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Dictation** (`dictationEnabled`) | on | | Off: the shortcut is let go and the menu item hides. Needs the **microphone** (macOS asks once; **Allow…** here asks, or opens System Settings once refused) and, for a cloud model, the OpenRouter key from the Talk tab |
| **Start and stop** (`dictationShortcut…`) | on, ⌃⌥D | | Click the keys to record others. Refused by the system: a red line says so |
| **Hold to talk** (`dictationHoldToTalk`) | off | | On: it listens only while the keys are held, and writes it down when you let go |
| **Longest recording** (`dictationMaxSeconds`) | 120 s | 10 to 600 s | At the end it stops by itself and sends what it heard |

**Right column**:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Written down by** (`dictationEngine`) | Cloud model | Cloud model, On device (TinyASR) | The rows below change with it. Greyed on Windows in a build made without TinyASR |
| **Spoken in**, on device (`dictationDeviceLanguage`) | English | English, Russian, Hebrew | TinyASR never guesses the language. Under it, each language pack: **Download**, or its size on disk and **Remove** |
| **Model** (`dictationModel`) | `google/gemini-2.5-flash-lite` | OpenRouter's models that take audio | Listed from OpenRouter, cheapest a minute first (about $0.0007 a minute for the default); the price of each call comes back with it |
| **Spoken in** (`dictationLanguage`) | Any (the model hears it) | English, Russian, Hebrew, Ukrainian, German, French, Spanish, Italian, Portuguese, Chinese, Japanese | Told to the model; mixed languages are kept each in its own |
| **Tidy it up** (`dictationCleanUp`) | on | | Leaves out um and uh, stutters and false starts, adds punctuation; in the same call. Off: every word as said |
| **Paste into the app I was in** (`dictationPaste`) | off | | Presses ⌘V into the app in front when it started. Needs **Accessibility**, as the clipboard picker does |
| **Who holds the microphone** (`dictationCreature`, `dictationHelper`) | Anyone free, by chance | a creature on screen, or *Nobody* | Nobody: a small note says how it went instead |

### Translate

On Windows since 0.62.0, the same sheet, keys the Windows way round: **Ctrl+Alt+T** and
**Ctrl+Alt+Shift+T** from any app (and the tray's **Translate…**); Enter copies, Ctrl+Enter pastes,
Ctrl+S swaps, Ctrl+1–4 the source, Alt+1–3 the target, **Ctrl+Shift+Backspace** clears (Ctrl+Backspace
deletes a word in a Windows text box), Esc closes. In the picker **Ctrl+T**, **Ctrl+Tab** for the next
language (Alt+Tab is Windows'), **Ctrl+Shift+T** into the sheet. The sheet takes the keyboard, as the
picker does, and puts the window you were in back before Ctrl+V. The settings are one column.

**⌃⌥T** from any app: a creature leaps to the middle of the screen with a sheet of pixel paper.
Type on the left in English, Russian or Hebrew; 400 ms after you stop, the translation appears
on the right, and the rest of your phrase is guessed in grey after the cursor (**⇥** takes it).
The language is told by its letters, for free; each goes into its own language (Hebrew and
Russian into English, English into Russian), or pick one: ⌘1 Detect, ⌘2–4 the source, ⌥1–3 the
target. **⏎** copies the translation and closes, **⌘⏎** pastes it into the app you were in,
**⌘S** swaps the languages and turns the translation into the text, to check it backwards,
**⌘⌫** clears, **⎋** closes. Hebrew runs right to left. Each picture names its key on hover.

**⌃⌥⇧T** translates the newest text you copied: in the sheet, or (*The last copy*: quietly)
straight onto the clipboard with a note by the text cursor. In the **clipboard picker** every
row with words has a translate picture: **⌘T** opens its translation under it, **⏎** pastes the
translation, **⌥⏎** the original, **⌥⇥** the next language, **⌘⇧T** opens it in the sheet.

Text is sent to a model only when you translate it, never on its own. Protected snippets and
copies of their words never are, and have no button; nor do pictures, files or a lone link.
Links, e-mails, code, numbers and paths are swapped for markers and put back, so the model
cannot change them. Over 5 000 characters it waits for ⏎ and says the parts and price first;
never more than 50 000. Every call is priced on the Costs tab as **Translation**, every guess as
**Autocomplete**: about a cent a day. The last 200 translations are remembered in memory, so
retyping costs nothing. A copied or pasted translation is kept in the clipboard history, from
*Translate*.

**Left column**:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Translator** (`translateEnabled`) | on | | Off: both shortcuts are let go, the picker has no button, the menu item hides |
| **Type to translate** (`translateShortcut…`) | on, ⌃⌥T | | Click the keys to record others. Refused by the system: a red line says so |
| **Translate the last copy** (`translateClipShortcut…`) | on, ⌃⌥⇧T | | The newest text copy; pictures and files are skipped |
| **The last copy** (`translateClipMode`) | Opens the sheet, already translated | or *Puts it on the clipboard quietly* | Quietly: the translation replaces the clipboard; the original stays in the history |
| **English / Russian / Hebrew** (`translateLanguages`) | all on | at least two | The languages in the chips |
| **… goes into** (`translateTargets`) | Hebrew → English, Russian → English, English → Russian | any other language on | Where a text goes when you pick no target |

**Right column**:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Model** (`translateModel`) | `google/gemini-2.5-flash-lite` | any OpenRouter model, searched below | Uses the Talk tab's key. With no key and LM Studio as the brain, its model, free |
| **Guess the rest of the phrase** (`translateAutocomplete`) | on | | Up to six grey words after the cursor; only for left-to-right text |
| **Guess model** (`translateAutocompleteModel`) | the same model | any | |
| **Wait after typing** (`translateDelayMs`) | 400 ms | 200 to 1 500 ms | Shorter is livelier and costs a little more |
| **Translate button in the clipboard picker** (`translatePickerButton`) | on | | The picture on each row and ⌘T |
| **Keep translations in the clipboard history** (`translateKeepInHistory`) | on | | |
| **Ask before sending more than** (`translateLiveLimit`) | 5 000 | 1 000 to 20 000 characters | Longer waits for ⏎ |
| **Who brings the sheet** (`translateHelperEnabled`, `translateHelper`) | Whoever is nearest the middle | a creature on screen, or *Nobody* | It thinks (dots) while the model answers, shrugs (?) at trouble |

### Saved translations

Settings › Tools › *Saved translations* (§7.14.3 of SPEC): the star in the Translate sheet (⌘D)
and the drawer of saved ones beside it (⌘L), with a search, load back (free), copy and delete.
Kept in `translations.json` beside the clipboard history.

**Left column**:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Saved translations** (`translateSavedEnabled`) | on | | Off: no star, no drawer, ⌘D and ⌘L beep |
| **How many to keep** (`translateSavedLimit`) | 500 | 50 to 5 000 | The oldest beyond it are dropped |
| **Open the drawer with the sheet** (`translateSavedOpenDrawer`) | off | | Else only ⌘L opens it |

**Right column**: how many are saved, and **Delete All Saved…**, which asks first.

On Windows since 0.69.0, the same, keys the Windows way round: **Ctrl+D** saves, **Ctrl+L** opens the
drawer; in it Up and Down move, Enter loads, **Delete** deletes (Backspace too while the search is empty),
Ctrl+C copies, Esc closes it. The same `translations.json` format, beside the clipboard history in
`%APPDATA%`. The page is one column, and Delete All asks in a message box.

### Read aloud

On Windows since 0.63.0, the same sheet and presets, keys the Windows way round: **Ctrl+Alt+Shift+R**
from any app (Ctrl+Alt+R is already Add a Reminder there; and the tray's **Read Aloud…**, with **Stop
Reading** while it reads, and the sixth tile of the Tools screen); Enter reads, pauses and goes on,
Shift+Enter a new line, **Ctrl+.** stops, **Ctrl+-** / **Ctrl+=** the pace, Ctrl+1–9 a preset, **Ctrl+R**
the next reader, **Ctrl+S** saves, **Ctrl+Shift+C** copies the file, **Ctrl+Shift+Backspace** clears
(Ctrl+Backspace deletes a word in a Windows text box), Esc closes; **Ctrl+R** in the clipboard picker. The
Mac's own voices are Windows' own (SAPI), one that speaks each part's language (David or Zira for English,
Irina for Russian once Windows has the Russian speech pack; Hebrew only where a desktop voice for it is
installed); a part in a language Windows has no voice for is skipped and the status says so. Windows has
no time-stretch for a .NET app, so a new pace starts with the next part asked for, not at once. **Save** writes WAV only (Windows has no AAC encoder
without a new dependency; an M4A choice is kept but writes WAV too), and a part a model sent only as MP3
plays but is left out of the file. The file goes to the Desktop by default, the copy to
`%LOCALAPPDATA%\Ledgelings\Read aloud\`. The sheet takes the keyboard, as the picker does. The settings are one column.

**⌃⌥R** from any app (or **Read Aloud…** in the menu, or its tile on the Tools screen): a creature
leaps to the middle of the screen with a sheet of pixel paper holding the clipboard's text, and
reads it out, nodding over the page with a dot running along its bubble. The text is cut into
parts at paragraph and sentence ends; the first is short, so the first sound comes in a second or
two, and the rest play as they arrive, with a rest after each paragraph. The bar under the text
shows what is heard and what has come; the clock says how long.

Keys: **⏎** reads, pauses and goes on, **⇧⏎** a new line, **⌘.** stops, **⌘−** / **⌘=** the pace
(it changes at once while reading, the pitch kept), **⌘1–9** a preset, **⌘R** the next reader
(the narrator, then every character of every species), **⌘S** saves the sound as one file in the
save folder, **⌘⇧C** puts that file on the clipboard (⌘V drops it into a chat or a mail), **⌘⌫**
clears, **⎋** closes. With *Keep reading* on, closing the sheet lets the reading go on; the menu's
**Stop Reading** ends it, and the shortcut brings the sheet back with it. Each picture names its key
on hover. In the **clipboard picker** every row with words has a loudspeaker picture: it, or **⌘R**,
reads that row.

**Who reads.** A preset says: an OpenRouter speech model (the Talk page's key; priced on Costs as
**Read aloud**, a stopped reading's calls too), the Mac's own voices (free) or a speech server on this
computer (free); a voice, or the one chosen for the reader; a character from any species or a
narrator; the pace; the rest after a paragraph; and a language, or each part's own told by its
letters. A character reads in the voice it has on the Voice page (same model), else one cast from
its persona and species, as the Voice page casts. A part in a language the model has no voice for
(Kokoro has no Russian or Hebrew) is read by the Mac's voice for it, and the status line says so.
With no OpenRouter key the Mac's own voice reads everything, free, and says so.

Shipped presets, all editable: **Narrator** (Charon, 1×), **Quick skim** (Puck, 1.6×, short
rests), **Bedtime** (Zed, cast from his sleepy persona, 0.8×, long rests), **Robot** (Unit 7,
1.1×), **Russian** (Kore, everything read as Russian). Add copies the one chosen; Delete keeps at
least one; *Start with* makes it the sheet's first. At most nine, one per number key.

Never sent: empty text, a protected snippet or a copy of its words, more than 50 000 characters.
Over 3 000 characters a paid reading first says its parts and price and waits for ⏎.

**Left column**:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Read aloud** (`readAloudEnabled`) | on | | Off: the shortcut is let go, the picker has no button, the menu item and the tile go grey |
| **Open the sheet** (`readAloudShortcut…`) | on, ⌃⌥R (Windows Ctrl+Alt+Shift+R) | | Click the keys to record others. Refused by the system: a red line says so |
| **Start with the clipboard's text** (`readAloudFromClipboard`) | on | | A protected snippet on the clipboard is not put in; the sheet says why |
| **Start reading at once** (`readAloudStartAtOnce`) | on | | Only with the clipboard's text; a long paid text still waits for ⏎ |
| **Keep reading when the sheet closes** (`readAloudKeepReading`) | on | | Off: ⎋ stops it. A paused reading always stops |
| **Save in** (`readAloudFolder`) | `~/Desktop` | any folder | Choose… picks one; the file is named by the time and the first words |
| **Format** (`readAloudFormat`) | M4A | or WAV | M4A is AAC at 64 kbit/s, about 0.5 MB a minute; WAV is 16-bit, about 2.9 MB a minute. On Windows WAV either way |
| **Ask before sending more than** (`readAloudLongLimit`) | 3 000 | 500 to 20 000 characters | Paid readings only; the Mac's voices never ask |
| **Read-aloud button in the clipboard picker** (`readAloudPickerButton`) | on | | The loudspeaker on each row and ⌘R |
| **Who brings the sheet** (`readAloudHelperEnabled`, `readAloudHelper`) | Whoever is nearest the middle | a creature on screen, or *Nobody* | It thinks (dots) while the first part comes, reads (a running dot) while it plays, shrugs (?) at trouble |

**Right column**, *Presets* (`readAloudPresets`, `readAloudDefaultPreset`): the list, Add, Delete,
Start with, Try it (a line in the chosen preset), and the chosen one's fields:

| Field | Default (Narrator) | Range | Notes |
|---|---|---|---|
| **Name** | Narrator | any | The shipped names are translated; your own are shown as written |
| **Reads with** | OpenRouter speech model | the Mac's own voices, a local speech server | The local server is the Voice page's |
| **Model** | `google/gemini-3.8-flash-lite-tts` | any OpenRouter speech model | Gemini: one voice list for English, Russian and Hebrew |
| **Voice** | Charon | the model's voices, or *Chosen for the reader* | A Mac voice for the Mac |
| **Reader** | A narrator | any character of any species | |
| **Pace** | 1× | 0.5× to 2× | Asked of the model; a model that refuses a pace is stretched on this Mac, the pitch kept. On Windows a model that refuses reads at its own, and the sheet's new pace starts with the next part |
| **Rest after a paragraph** | 0.6 s | 0 to 3 s | |
| **Language** | Told by its letters | English, Russian, Hebrew | Forced: every part is read as that language |

### Fatigue meter

A daily check of about four minutes against your own usual (SPEC §7.21): a few questions, how sleepy you feel
(the Karolinska Sleepiness Scale), and a reaction test after PVT-B: a counter starts at random moments in the
middle of a dark screen, and Space, a click or a tap stops it. The first days only learn your usual; after them
each check gets a verdict (Sharp, Normal for you, Below your usual, Significantly impaired) with the raw numbers
beside it. A check where the window lost focus, the screen locked or another app came to the front is kept,
marked invalid, and never counts. Opened by **Fatigue Check…** in the menu, the Tools screen's 12th tile,
**Check Now** here, or the shortcut once switched on; **Fatigue Stats…** in the menu and **Open the Stats** open
the trend, every check, the week with its links, and *How this works*, with export and import (CSV, JSON). No
model is called and nothing is sent anywhere: every check stays in `fatigue.json` on this Mac. `--settings fatigue`.
On Windows (0.77.0) the same keys and defaults, the shortcut **Ctrl+Alt+F**, the items in the tray, the file in
`%APPDATA%\Ledgelings\fatigue.json` (the Mac's format: one exports, the other imports).

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Fatigue meter** (`fatigueEnabled`) | on | | Off: the shortcut is let go, the menu items go, the tile goes grey, no reminder |
| **Start the check** (`fatigueShortcutEnabled`, `fatigueShortcutKeyCode`, `fatigueShortcutModifiers`) | **off**, Control + Option + F | any key with ⌘, ⌃ or ⌥ | Free in the system and among ours. Refused by the system: a red line says so |
| **Test length** (`fatigueMinutes`) | 3 min | 1 to 10 | 3 is the published PVT-B. A different length is another measure: it calibrates again and keeps its own baseline |
| **A lapse is a reaction of** (`fatigueLapseMs`) | 355 ms | 250 to 700, step 5 | Every past check is recounted from its raw times |
| **Ask about sleep and caffeine first** (`fatigueContext`) | on | | Hours slept, sleep quality, caffeine in the last 4 hours, the tags |
| **Days before a verdict** (`fatigueCalibrationDays`) | 5 | 2 to 14 | Days with a valid check; people get faster with practice at first |
| **Baseline from the last** (`fatigueBaselineSessions`) | 14 | 5 to 60 | Valid checks the median and spread come from |
| **Remind me each day** (`fatigueReminderEnabled`) | off | | A paper plane on a day with no check yet, once |
| **At** (`fatigueReminderMinute`) | 09:00 | any time of day | Saved as minutes after midnight |
| **Tags** (`fatigueTags`) | alcohol last night, hard workout, sick, stressed | at most 12, 30 characters each | Separated by commas; **Reset tags** puts these back |

Not on the page: `fatigueNoteSeen` (the one-time note was read), `fatigueReminderDay` (the day the reminder was last
thrown). Mac only for now; Windows follows.

## Voice tab

The left column is the engine and its voice (**Voice**); the right column is how they
all sound (**How they sound**: speed, pitch, the pause, the volume, Test). The cards,
one per character on screen, are on their own page, **Character voices** (below), across
both its columns. Every line that appears in a bubble, from a meeting, a poke, a
paper plane or the built-in lines, is also read out loud, one line at a time in the
order they came. When the talk runs far ahead of the voice (four lines waiting),
new lines are skipped rather than read long after their bubble is gone. Emoji and
`*stage directions*` are not read.

Out loud there is **one conversation at a time**: while a pair is talking, another
pair that meets only bumps (stars, and the flower if one is due), and a paper plane
that lands is held until the talk ends (a minute at most) before it is read.

With voice on, a bubble first shows `...`, a dot more every third of a second, while
its sound is on its way (an OpenRouter line can take a second or two). When the
voice starts, the line types itself out in step with it: word by word with the
Mac's voices, which say where they are, and evenly over the clip's length with
OpenRouter. The bubble is sized for the whole line from the start, so it does not
grow as the words come in. A line that cannot be said (stopped, failed, skipped)
shows in full at once. A bubble gives up waiting after 45 s.

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Hear them talk out loud** | off | | Also in the menu as **Hear Them Talk**. Turning it off stops the voice mid-word |
| **Voices** | Built-in voices | | or OpenRouter, or Local server. Switching stops whatever is being said |
| **Every character gets a voice of their own** | on | | Each name gets its own voice, the same one every launch; two share only once the voices run out. Off: everyone uses the **Voice** below |
| **Cartoon voices: squeakier, sillier** | on | | Every character speaks 1.15 to 1.6 times higher (its own height, on top of **Pitch**), and the playful voices go first: on the Mac the character voices (Grandma, Grandpa, Rocko, Shelley, Eddy…) and the talking novelty ones (Zarvox, Bubbles, Junior, Trinoids, Boing…), never the singing ones (Bells, Cellos, Organ, Good News, Bad News, Superstar); on OpenRouter voice names such as `English_AnimeCharacter`, `English_PlayfulGirl`, `en_paul_excited`, when a model has at least two. Off: plain voices, each nudged only slightly. Acting directions in the text ("say it squeaky") do not work: Gemini reads them out |
| **Voice** (Built-in) | System default | | Every voice the Mac has in your language, novelty voices (Bells, Zarvox…) included. With a voice each, novelty voices are left out and every character also gets a slightly different pitch. More voices: System Settings › Accessibility › Spoken Content › System Voice › Manage Voices |
| **API key** (OpenRouter) | | | The brain's key, shown here only when the brain is not OpenRouter |
| **Model** (OpenRouter) | `hexgrad/kokoro-82m` | | Every OpenRouter speech model, with its price, fetched live. Kokoro costs about $0.00003 a line. The free models have daily limits the creatures would hit |
| **Voice** (OpenRouter) | the model's first | | That model's voices. With a voice each, the English ones are used when the model's voice names say which they are |
| **Keep every line it says** (OpenRouter) | on | | Each line is saved as a WAV file in `~/Library/Application Support/Ledgelings/voices/<day>/<time>-<speaker>-<key>.wav`, beside the chats, and listed in `voices/voices.jsonl` (time, speaker, text, model, voice, speed, file). **Reveal in Finder** opens the folder. A line already kept in the same model, voice and speed is played from there, free, whether or not this is on |
| **Server** / **Model** / **Voice** (Local server) | `http://localhost:8880`, `kokoro`, the server's first | | Any speech server on this Mac that answers like OpenAI's `/v1/audio/speech` and lists voices at `/v1/audio/voices`: Kokoro-FastAPI, LMS Speaks. Free; nothing priced, and only the built-in lines are kept (below). **Check** lists the voices; **Copy Setup Command** puts Kokoro-FastAPI's install-and-start line on the clipboard (`[ -d ~/Kokoro-FastAPI ] || git clone https://github.com/remsky/Kokoro-FastAPI.git ~/Kokoro-FastAPI; cd ~/Kokoro-FastAPI && { [ -d .venv ] || uv venv; } && HOST=127.0.0.1 ./start-gpu_mac.sh`, needs git and uv, downloads about a gigabyte once). LM Studio cannot speak itself, but it can run **Orpheus** for [Orpheus-FastAPI](https://github.com/Lex-au/Orpheus-FastAPI): load `lex-au/Orpheus-3b-FT-Q4_K_M.gguf` in LM Studio, point Orpheus-FastAPI's `ORPHEUS_API_URL` at `http://127.0.0.1:1234/v1/completions`, then use server `http://127.0.0.1:5005`, model `orpheus`. Eight English voices (tara, leah, jess, leo, dan, mia, zac, zoe; the others are other languages and are skipped for a voice each). On an Apple Silicon Mac it makes speech at about a third of real time: a 3 s line takes about 8 s |
| **Save the built-in lines' voices** (OpenRouter, Local server) | on | | Every built-in line (the script's conversations, the ready-made paper-plane notes and thoughts, the Test lines) is saved once said, in `~/Library/Application Support/Ledgelings/line-voices/`, laid out like `voices/` with its own `voices.jsonl`, and played from there the next time the same words come in the same model, voice and speed: made once, never paid for or waited on again. A built-in line goes here instead of the kept lines above. **Saved** counts them; **Reveal in Finder** opens the folder; **Clear** deletes them all, and each is made again when next said. Off: every line is made each time it is said (on OpenRouter, still found among the kept lines above) |
| **Speed** | 1× | 0.5 to 2 | Every engine |
| **Pitch** | 1× | 0.5 to 2 | Both engines. An OpenRouter line is asked for that much slower and played that much faster, like a tape sped up: higher, at the usual pace, with no echo. Kokoro and Gemini honour the slower speed; Voxtral ignores it and Qwen refuses it (the app then leaves it out), so with them a raised pitch also talks faster |
| **Speed follows pitch** | on | | A raised voice also talks a little faster, by the square root of its lift (1.18× at 1.4×), so no voice is ever asked to drawl, which smears into an echo. The Mac's voices are then rendered and sped up like a tape instead of using their own pitch shifter, and the bubble types over the clip's length. Off: the pace stays exact, with some smear on big lifts |
| **Pause before the answer** | 0.35 s | 0 to 2 | Out loud, each line of a conversation or a paper plane waits for the one before to be said, then follows after this pause; its sound is fetched while the other was talking, so it starts at once. The silent bubble timing is not used |
| **Volume** | 0.8 | 0 to 1 | |
| **Test** / **Stop** | | | The first three creatures on screen introduce themselves in their voices, voice on or off |

### Character voices page

One card per character on screen, half in each column; under them, in **Cast with
the model**, **Cast Everyone with Model**. Every character starts automatic. With **Voices fit each character's
personality** (on by default, left column), its description and its species are
read for words that say how it should sound, and the voice, pitch and speed follow:

| Words in the description or species | Voice |
|---|---|
| old, ancient, wise, philosophical, "in my day", proverb | an old voice (Grandpa, Grandma, George…), lower, slower |
| slow, sleepy, nap, lazy, calm, damp, purr | softer, slower |
| fast, quick, speed · tiny, small, little | younger, quicker · higher |
| cheerful, giggly, laughs, bouncy, excited, sweet, adorable | a bright voice, a little higher and quicker |
| grumpy, stubborn, stern, proud, fat, big | a deep voice, lower |
| anxious, worried, nervous | a little higher and quicker |
| robot, antenna, bolts, status, glitch | a robot voice (Zarvox, Trinoids, Fred) |
| ghost, spirit, haunt, hovering | the whisper (only for these) |
| he, sir, grandpa… · she, lady, grandma… | a male · female voice |

Voices are tagged from their names: the Mac reports each one's sex, Kokoro's start
`af_`/`am_`, Orpheus's are known by name, MiniMax's describe themselves
(`English_ManWithDeepVoice`). The characters with the strongest wishes choose first,
each taking the best-fitting voice still free. Words the rules do not know leave a
neutral voice; **Cast with Model** understands any description.

Off, voices are handed out by name only, to differ, with the cartoon lift or a small nudge for pitch.

**Cast with Model** (on a card) and **Cast Everyone with Model** (under the cards) ask
the brain model (LM Studio or OpenRouter; with the built-in lines both are greyed out
under a *Needs a model* note) to choose a voice
from the engine's list and a pitch and speed, given the character's name, species and
description. Its choice is kept as the character's own, as if picked by hand, with its
reason shown under the card. One call per character, priced into the spend file.

On its card:

| Setting | Default | Range | Notes |
|---|---|---|---|
| **Voice** | Automatic (shows which) | | Any Mac voice, any of the chosen OpenRouter model's voices, or any of the local server's, depending on the engine. With the Local server, **Custom blend…** opens a field for a Kokoro blend: voices joined by `+`, each with an optional weight, `af_bella(2)+am_puck(1)` being two parts Bella to one of Puck. A blend naming a voice the server lacks is flagged in red and the automatic voice is used until it is fixed. OpenRouter's Kokoro refuses blends. A voice picked by hand is that character's alone; the automatic voices are handed out around it. An OpenRouter voice the current model does not have is ignored |
| **Speed** | 1× | 0.5 to 2 | Times the overall Speed |
| **Pitch** | its automatic pitch | 0.5 to 2 | Times the overall Pitch, instead of the automatic lift |
| **Speed follows pitch** | As overall | | On, Off, or as the overall checkbox. On: this character talks a little faster when higher, never smeared. Off: exact pace |
| **Test** / **Auto** | | | Test: it introduces itself. Auto: back to automatic |

Settings follow the character's name, so they survive restarts and species changes,
and apply to both engines (the voice is kept per engine).

### Spend and the archive

Each OpenRouter line goes to the spend file under the speech model's id, priced a
few seconds after it is said, when OpenRouter reports the cost (it sends audio,
not a bill, with the line itself).

### Brain

| Setting | Default | Notes |
|---|---|---|
| **Brain** | Built-in lines | or LM Studio, or OpenRouter. When the model cannot be reached (LM Studio not running, the internet down), the creatures say built-in lines instead and the status line in the menu says why. An install that had set up a model before v0.15 keeps LM Studio |
| **Lines** (Built-in lines) | ~100 conversations | The script itself, editable in place. One conversation per block, a blank line between blocks; the lines alternate between the one who bumped and the one bumped into, two to four per block. A block may start with `[flower]`, `[night]`, `[day]`, `[holiday]` or `[night, flower]` and is then used only for that moment, in preference to untagged blocks; untagged blocks fit any moment. `[holiday]` blocks come up one conversation in three on a holiday the Calendar tab knows. `{speaker}`, `{listener}`, `{flower}` and `{holiday}` are filled in; `*asterisks*` show as italics; `#` starts a comment. The status line counts the blocks, or names the line with a problem, and the creatures stay quiet until it is fixed. The same conversation is not repeated until half the fitting ones have been heard |
| **Import… / Export…** | | A plain text file in the same format, whole-script in and out |
| **Copy Agent Prompt** | | Puts a request on the clipboard: the format, the rules and the cast in use, asking for 40 more blocks. Paste it into any chat model and paste the answer into the editor |
| **Reset Lines** | | Brings the built-in script back |
| **Server** (LM Studio) | `http://localhost:1234` | Must be a URL with a host. LM Studio's own default |
| **Model** (LM Studio) | `google/gemma-3-1b` | Any model the server has installed. **Check** fetches the list; **Installed** appears next to the field to pick one. The app refuses a model the server does not have, because LM Studio would otherwise silently answer with whatever is loaded |
| **API key** (OpenRouter) | empty | Kept in the keychain on macOS and the Credential Manager on Windows, never in the settings file. Empty means no brain. On macOS the app only reads it once OpenRouter is the chosen brain and something needs it. It is sealed by the Mac's Secure Enclave (`secrets.sealed`), so no build ever asks to read it; a key saved by a build before 0.74.0 is read from the keychain once (macOS asks that one last time) and moved. The Credential Manager never prompts, so Windows reads it at launch |
| **Model** (OpenRouter) | `anthropic/claude-haiku-4.5` | Any id from openrouter.ai/models. The catalogue below is fetched live: type words from the id or name, cheapest first, free models in green, click a row to pick. 60 rows at a time; add a word to narrow it |
| **Room for each line** (`lineTokens`) | 600 tokens | 100 to 4000, steps of 100. Shown for LM Studio and OpenRouter. The most a model may spend on one line, its thinking included; thinking models are also asked to think only a little. Too few and a thinking model stops mid-sentence (80, the old fixed value, cut two lines in three); an unfinished line is never shown. Only the tokens used are paid for |
| **Check** | | LM Studio: is the server up, is the model installed. OpenRouter: is the key valid, what it has spent and its limit, does the model exist |

Costs moved to their own tab in v0.18; see [Costs tab](#costs-tab).

### Characters

Every species has a **cast**: names and personalities that go into the prompt.
Blocky's six come built in (Blocky, Pip, Mortimer, Zed, Dot, Ruth); the other
built-ins carry three each in their sheet; an imported sheet without any gets one
placeholder. The first creature wearing a species is its first character, the
second its second, and so on, starting over when the cast runs out. The species
itself (its `kind`, e.g. "a fat green frog with big eyes") is described to the
model, so a frog talks like a frog.

Pick a species, edit names and personalities in place (changes save when a field
loses focus), **Add Character**, remove one with **−** (a cast keeps at least one),
**Reset Cast** to go back to the sheet's own.

### Prompts

Three templates with `{placeholders}`, editable; **Reset Prompts** restores them.

| Template | Used for |
|---|---|
| **Who is speaking** (system prompt) | Both calls: who the speaker is, who it is talking to |
| **Opening line** | The first line of a meeting |
| **Reply** | The answer, with `{line}` being what was just said |

Placeholders: `{speaker}` `{speakerKind}` `{speakerPersona}` `{listener}`
`{listenerKind}` `{listenerPersona}` `{situation}` `{line}`. An unknown placeholder
is left as written. `{situation}` is written by the app: the time of day, where each
creature is ("Dot is on the bottom edge", "asleep on the ceiling", "dangling from the
user's cursor", "mid-jump") and, for a meeting, "They just walked into each other."
or "Pip just walked into Dot and gave Dot a poppy."

The model's answer is cleaned before it is shown: anything before a `</think>` tag
is dropped, the first non-empty line is taken, a leading "Name:" and wrapping quotes
or asterisks are stripped, and a line over 160 characters ends on its last whole
sentence (or word, and "…"). Calls use temperature 0.9 and at most **Room for each
line** tokens. A reply that ran out of room is kept up to its last whole sentence,
or dropped for a built-in line: a bubble never stops mid-word.

## Costs tab

Every call to a model, text or voice, whether or not its answer was usable, is
appended to `spend.jsonl` with its tokens, the feature that made it and, for
OpenRouter, the price OpenRouter itself reports (for speech, looked up a few seconds
after the line). LM Studio calls are recorded at $0; a local speech server and the
Mac's own voices are free and record nothing.

| Column | What it shows |
|---|---|
| **Spent** (left) | Today, this month, all time: cost, calls, tokens |
| **By feature** (left) | Talk, Paper planes, Voice, Voice casting, Relationship plots; calls from before v0.18 as *Earlier, unlabelled* |
| **By model** (left) | The ten dearest models |
| **Latest calls** (right) | The last 200, newest first: model, time, feature, tokens, cost (*no price* in orange) |
| **The file** (right) | `spend.jsonl`'s path and Reveal in Finder |

A `+` after a total means some of its calls came back without a price. Money reads
`$0.00`, `<$0.001`, three decimals under ten cents, else two.

## Chats tab

Every conversation that produced at least one line is written when it ends, to one
JSON-lines file per local calendar day. The tab lists the days on the left (today
and yesterday by name) and each exchange on the right: time, model, cost and tokens
when known, the situation, then each line. When the lines were said out loud by an
OpenRouter voice, the header also shows **voice $x (n lines)**, with `+` if a
price never came back and **n replayed free** for lines played from the voice
archive; hover it for the speech model. Those prices are kept beside the day's
file in `YYYY-MM-DD.voice.jsonl`, one line per spoken line (time, speaker, words,
model, cost, kept), because OpenRouter reports them seconds after the conversation
is written down; each goes to the latest conversation with that speaker saying
those words. The built-in voices are free and write nothing. Buttons open the folder in Finder or
Explorer and in a terminal. The files are plain text on purpose; one line looks like:

```json
{"time": "2026-09-18T14:03:11Z",
 "situation": "For the person at this computer it is Friday, 18 September 2026, afternoon (17:03). On the edge it is day. Dot is on the bottom edge. Blocky is on the bottom edge. They just walked into each other.",
 "provider": "LM Studio", "model": "google/gemma-3-1b",
 "lines": [{"speaker": "Dot", "text": "Move, boulder."}, {"speaker": "Blocky", "text": "Says the pebble."}],
 "cost": 0.00084, "tokens": 660}
```

Where the files live on each platform is in [INSTALL.md](INSTALL.md).
