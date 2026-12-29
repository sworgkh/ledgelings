# Ledgelings

Tiny pixel creatures crawl around the **edges of your screens**: along the borders,
over the corners, from one monitor onto the next. They sleep at night, bump into
each other and trade a line written by a language model, give each other flowers,
and go home to a little house when you ask them to.

Ambient, click-through, living in the menu bar or the tray. Not a game, not a widget.

**Two native apps, one spec, one set of art:**

| Platform | Stack | Where |
|---|---|---|
| macOS 26+ | Swift 6, AppKit overlays, SwiftUI settings | [Sources/](Sources), [Package.swift](Package.swift) |
| Windows 10/11 | C# / .NET 10, Win32 layered overlays, WPF settings | [win/](win), [win/README.md](win/README.md) |

Everything the app does is written down once, platform-neutrally, in
[SPEC.md](SPEC.md); both apps implement it and both run the same acceptance tests.

**Status:** v0.62 — eight creatures with their own personalities, on every monitor or on
the one you choose, talking when they meet (out loud, each in a voice of its own) from a
hundred built-in lines or through a model of your choice, in English or Russian. They do
what they talk about, remember each other, grow little stories from everything they have
lived through together, know your time of day and your holidays, give each other flowers
and plant them, send paper planes and throw your reminders at you, sit down to tea,
sleep in beds of their own, light a hanukkiah at sunset and put up a Christmas tree, play tag, ninja rope, parachute, basketball, soccer and
baseball, and take the cursor as a friend or a nemesis, counting every hunt and riding
it in revenge. They bring you a clipboard manager, a screenshot tool, dictation and a
translator (English, Russian, Hebrew), all on one Tools screen, go home when asked, and
wear creatures you describe to any image model. Every chat is kept and every model call
priced.

**See it move:** the [new promo](https://youtu.be/kdwEVjqn3NI) (84 seconds, also [as an mp4](https://github.com/sworgkh/ledgelings/releases/download/v0.62.0/Ledgelings-promo-motion-v2.mp4)) shows everything since 0.18: the sprite kit, monitors, beds, six games, the cursor's revenge, deeds and memory, and the tools. It is a motion infographic with music, made from [promo-video/](promo-video). The [first promo](https://github.com/sworgkh/ledgelings/releases/download/v0.18.0/Ledgelings-promo-motion.mp4) (78 seconds) covers the features up to 0.18, and the older [50-second screen recording](https://github.com/sworgkh/ledgelings/releases/download/v0.14.0/Ledgelings-promo-0.14.0.mp4) (no sound) is rendered by the app itself, `scripts/make-promo.sh`.

**Download:** the newest macOS `.pkg` and `.dmg` are on the [latest release](https://github.com/sworgkh/ledgelings/releases/latest).

## Quick start

macOS, from a terminal (Xcode 26 / Swift 6 installed):

```bash
swift run Ledgelings
```

Windows, from a terminal (.NET 10 SDK installed):

```bash
dotnet run --project win/Ledgelings
```

Ctrl-C stops a terminal run; a built app quits from its menu. To install a proper
app instead of running from source, see [docs/INSTALL.md](docs/INSTALL.md).

## What it does

**They walk the edges.** Each creature crawls the outline of your desktop, turns
the corners, stops now and then, blinks. Monitors that touch are fused into one
outline, so a creature walks from one screen onto the next along a shared floor and
never along the seam between them. Rather they kept to one monitor? Pick it with
*SCREEN* in Creature Actions… (or Settings › Creatures › *Live on*): everyone on the
other screens hops off and parachutes onto it. Move the cursor near one and it jumps to another
edge, on any monitor. The overlay never takes a click that is not meant for a creature.

**Day and night.** One clock for the colony: three minutes of day, then five of
night, forever (both adjustable). At dusk everyone slumps and floats Zs; at dawn
they wake a few seconds apart.

**Your hand.** Hold Shift and nobody flees. Shift-click a creature and it says
something to whoever is nearest. Shift-drag any creature, or plain-drag a sleeper,
to carry it to another edge or monitor. Shift-right-click puts one down for a nap.
The full list is in [docs/SETTINGS.md](docs/SETTINGS.md#what-your-hand-can-do).

**They talk.** When two creatures walk into each other, a few pixel stars fly up,
both stop and face each other, one says a line and the other answers. Out of the
box the words come from a hundred built-in conversations, editable in Settings;
paste the **agent prompt** into any chat model to get more in the same format. Or
wire up a model of your choice: a small one running locally in
[LM Studio](https://lmstudio.ai), or anything on [OpenRouter](https://openrouter.ai).
Every third meeting of the same pair, one gives the other a flower to wear, and
the wearer follows the giver around for a while, walking past everyone without
bumping, then goes off to plant it in the edge wherever its character likes:
Blocky on the bottom edge, Pip on the ceiling, Ruth in a neat row beside the
others, Dot straight away, Zed once it gets dark.

**They go to bed.** Each one has a bed of its own: Blocky a crate of straw, Mittens a
cat basket, Hopper a lily pad, Unit 7 a charging dock, Puddle a teacup. At nightfall
it walks to its favourite place, puts the bed down and sleeps on it, and the more
nights it spends there the likelier it goes back. Drag a sleeper's bed somewhere else
and that is its place from now on.

**They play.** Now and then, and more often between old friends, they play Worms-style
games, with nobody hurt: two chase each other round the edges at catch me if you can,
one fires a ninja rope into the ceiling and swings across the screen, one jumps off
the ceiling and floats down under a little parachute, and one hangs a hoop on the wall
and shoots some baskets (friends take turns). A line from whoever starts it, in its
own voice, and a game two played goes into their story. Settings › Play; *Activities…*
in the menu to start one now.

**Ball games.** They pick the widest edge for a soccer pitch and play as teams, best
friends on one side: one alone juggles and shoots at the end of the edge, two go one on
one, three share one goal with a keeper who changes after every goal, six or more get a
keeper each. Baseball is played across the whole screen: home and the three bases on
window edges far apart, runners hopping edge to edge, fielders leaping for the catch,
and a ball out of the top of the screen is a home run with fireworks. Tackles take the
ball, never the player. Each celebrates and grumbles in its own voice, a pixel
scoreboard keeps count. Settings › Ball games; both are in *Activities…*.

**Scuba diving, by hand only.** Start it from Creature Actions › Activities (D), the Tools
screen or the menu: see-through pixel water rises over the bottom third of the screen, with
light rays, caustics and swaying seaweed; a few creatures put on a mask and a tank, jump in with
a splash and swim among fish, a jellyfish, a crab, a turtle and an octopus, pointing things out
in their own voices, coming up for air, and climbing out dripping at the end. Clicks go straight
through the water to your apps. **Stop activity (Control + Option + Q)** ends a dive, a surf or a
game at once, and so does the small **stop sign** in the bottom-right corner while one runs; clicks and keys
in your apps never stop it (Settings › Games › Diving).

**They do what they say, and remember.** A letter that asks "soccer?" gets a written yes
or no, and a yes walks them to the pitch: from talk and letters they can invite each other
to a game or tea, accept or decline, bring a flower, write back, visit, follow or go to
sleep. Games played go into each pair's record and the day they talk about ("lost 2–3
to Zed this morning"). Every pair keeps a small long-term memory (a few dated facts, a
line per day, their games), condensed at nightfall and sent to the model only in a
budgeted few lines, so it stays cheap. It can start from the last two weeks of their
chat log on your computer. Watch friendships form in the **Relationships** window; every
limit and budget is in Settings › Relationships, where one switch turns the doing off.

**Plot twists.** Switch a species on, raise the count or import a sprite, and the gang
notices: for a few days they gossip about the newcomer, welcome it or eye it with
suspicion, while it is shy or shows off. Take someone away and they miss it, wonder where
it went, and the closest friends remember the day it left; bring it back and it is
"Boo's back!". Every character has its own lines for it without a model too. Settings ›
Plot twists.

**Play with them.** *Creature Actions…* in the menu (or ⌃⌥L in any app on a Mac, Ctrl+Alt+L on Windows, or opening
the app again, for when the menu bar has no room for the icon) opens a sheet of the same pixel
paper as the letters, a creature peeking over the top: one picture for everything you
can ask of them (jump, talk, tea, a plane, a reminder, hide, sleep or wake, clear the
flowers), each with a letter key, and under them the menu's switches, Activities (the
games, each with Play now), Settings and Quit.

**Hear them.** Switch on *Hear Them Talk* in the menu and every bubble is read out
loud, each character in a voice of its own: the computer's own voices (free,
offline), or a speech model on OpenRouter (Kokoro by default, a fraction of a cent
per hundred lines), or a speech server on your computer. The built-in lines are voiced
once each and saved, so they play again instantly and for free. Voice, speed,
pitch and volume are in Settings › Voice.

**They get to know each other.** Creatures who share the screen for an hour (you
choose how long) get a small story from the model: a rivalry, a secret, a favour
owed. It colours their next few conversations and ends; the next grows from how
they get on and from **everything they have lived through together**: every talk,
tea party, flower, paper plane, game and cursor grab is kept, and folded with each new story
into a short chronicle of "their story so far", so a new story can bring back the
poppy Pip gave Blocky three weeks ago and never contradicts what came before. Only
the chronicle and the latest moments reach the prompt, so a long friendship costs
little more than a new one. With the built-in lines there is no model, and the stories
are made from those moments instead ("Since Pip gave Blocky the poppy yesterday…").
Settings › Bonds shows every pair, its story and its chronicle.

**They know what day it is.** Your clock, the date and the holidays you tick
(Jewish, Christian, Muslim) go into every line and paper plane: "late evening
(22:40)", "Today is day 1 of Sukkot", "Hanukkah is in 3 days". The dates come from
the Hebrew and Islamic calendars built into macOS and Windows, nothing is looked up
online. Each is a checkbox in Settings › Calendar.

**Paper planes.** Every few minutes (you choose how often) one folds a note into a
paper plane and throws it to another. Each plane flies in weather of its own,
swirling and looping across the screen with a dotted trail, mostly fast, banking
into its turns and rolling over when it comes round; the
catcher stops, reads the note out, thinks aloud about it, and throws one answer
back. Every character writes about what its soul keeps coming back to:
Blocky about the cursor, Zed about naps, Ruth about counting, Unit 7 in numbers.

**They have limits.** Chase one with the cursor or pick it up more than four times
in a row and it turns round and tells you off, in its own voice: Blocky keeps a list,
Zed just wants to sleep, Unit 7 reports its annoyance in percent. How patient they
are is in Settings › Creatures.

**The cursor can be a friend.** Out of the box the cursor is their nemesis. Set
*The cursor is* (Settings › Creatures, or the menu) to *A playmate* and every chase
becomes a game of tag they love winning, or to *Just there* and they hop aside
without a thought. Their lines, tea stories, letters, complaints and whatever a
model writes for them all follow it, in English and Russian.

**They keep count.** Every chase and pick-up is counted, per creature: today, this
week and in all, and they know it. Blocky keeps a list of grievances, Unit 7 a
status report, and a playmate brags about the score. The numbers turn up in what
they say (compared with yesterday and the week, with a record day), a round number
gets said out loud, and a much-chased creature keeps its distance. See the count,
and reset it, in Settings › Chases.

**They take revenge.** Chase one around too often (ten times in two minutes) and it
jumps on your cursor and rides along on it wherever you move, telling you every so
often exactly what it thinks of you. Wiggle the mouse back and forth to throw it
off; it tumbles down with a last word. Escape lets go, and Settings › Chases ›
Revenge turns it off. In Settings › Chases you can make it hold the pointer still
instead (ten seconds at most), give it a time limit, and make the shake gentler or
harder.

**Reminders.** Tell them what to remind you of and when (once, every day, every
weekday, every week). When the time comes, one of them folds it into a paper plane
and throws it at you: it swirls to the middle of your screen, turns to face you,
rushes at you and unfolds into a letter with your reminder, a note in the thrower's
own voice and its signature. Click it to send it flying away. A letter that
arrives while you are away waits for you. *Add a Reminder* in Creature Actions… (⌘R
there, Ctrl+Alt+R anywhere on Windows) opens a paper note of the same pixel paper to
write it on, a creature peeking over the edge; the list is in Settings › Productivity
tools › Reminders.

**A clipboard manager.** Everything you copy is kept in a history, pictures too
(screenshots, *Copy Image*, Preview), each shown as a little pixel thumbnail; password
managers' secrets never are. Texts you paste often live as snippets, in folders. Press
**⌃⌥V** in any app for the history, **⌃⌥B** for the snippets: a creature leaps over with
a sheet of pixel paper, you type to search copies and snippets at once, ⏎ pastes into the
app you were in, and the sheet collapses into your text cursor. ⌘1–9, ⇥, ⌘P to pin: no
mouse needed. Tick several rows (**Command + K**, or their boxes), each wearing its number
in turn, and **Command + Return** pastes them as one text in that order, a new line between
them (or a space, a comma, nothing, your own); on Windows, Ctrl + K and Ctrl + Enter. A **protected** snippet keeps its words sealed by the Mac's Secure Enclave and is
pasted after one **Touch ID** (or password) check that lasts 30 days unless you choose otherwise; a copy of those words in the history is shown only as
`PWD:{Name}: [N] chars` on a faint tint. Clipy's snippets import in one go. Nothing
copied ever leaves the computer on its own. What you copy again and again is offered as a **suggested
snippet** ("copied 14 times in 9 days"), found by counting and named by a model on your own computer, passwords,
keys and codes left out first. Settings › Tools › Clipboard. On Windows
the same, with Ctrl+Alt+V / Ctrl+Alt+B, protected snippets in Credential Manager and no
fingerprint step.

Pasting for you means pressing ⌘V in the other app, which macOS allows only with
**Accessibility**: press *Allow…* in Tools › Clipboard pasting and switch on
Ledgelings in System Settings › Privacy & Security › Accessibility. Since v0.54 the
grant survives reinstalls. Until it is given the picker only copies, and says so.

**Screenshots** (macOS for now). **⌃⌥S** freezes every screen under a tiny pixel
toolbar: a rectangle, a freehand lasso, the screen under the cursor or all monitors as
one image; then boxes, arrows, a highlight, and a blur (pixel blocks, so the text cannot
be read back) by rectangle or by brush, in six colours; and text, typed in place, in a
font, size and turn of your choice, changeable until the shot is taken (it always sits
over a blur). A rectangle taken has a square handle on each corner and edge: drag one
to resize it (⇧ keeps its shape, ⌥ from the middle), or drag it about with Move (M);
marks stay put, and what falls outside is left out until it grows back. ⌘Z undoes any
step, ⇧⌘Z redoes it. Every button is an icon that
names itself and its key on hover. ⏎ copies the PNG, ⌘S also saves it to
~/Desktop/Screenshots. **⌘⇧8** takes the full screen at once, **⌘⇧\\** the last
rectangle again; all shortcuts and the folder are in Settings › Tools ›
Screenshots. A creature carries the shot home. It needs **Screen Recording**: *Allow…*
on that tab.

**Dictation.** **⌃⌥D** (Ctrl+Alt+D on Windows) starts listening from any app: a creature
leaps to the middle of the screen with a pixel microphone, its meter bars following your
voice and a clock counting. ⌃⌥D again or ⏎ stops, ⎋ throws it away; *Hold to talk* listens
only while the keys are down. An OpenRouter audio model (by default Gemini 2.5 Flash Lite,
about $0.0007 a minute) writes it down, leaving out the ums and false starts, and the text
lands on the clipboard and in its history, or is pasted straight into the app you were in.
The recording stays in memory and is never saved. It can also be **written down
on the device**: Telegram's TinyASR, built into the app, hears English, Russian or Hebrew
for free and offline, in about a third of a second for a short line. Its language packs
(35 to 40 MB each) are fetched the first time one is wanted. Who writes it down, model, language, shortcut and longest
recording are in Settings › Tools › Dictation, with *Allow…* for the
microphone.

**Translate** (macOS; Windows with Ctrl+Alt+T). **⌃⌥T** from any app: a creature brings a sheet of pixel paper;
type in English, Russian or Hebrew and the translation appears beside it as you type, Google
Translate style, with the rest of your phrase guessed in grey (⇥ takes it). The language is
told by its letters, for free; ⏎ copies, ⌘⏎ pastes into the app you were in, ⌘S swaps to check
it backwards, and Hebrew runs right to left. **⌃⌥⇧T** translates the last thing you copied, and
every text row of the clipboard picker gets a translate button (⌘T). **⌘D** saves a translation, as Google
Translate's star does, and **⌘L** slides out a drawer of saved ones beside the sheet: search
them, load one back for free, copy or delete it. One cheap, fast OpenRouter
model (Gemini 2.5 Flash Lite by default) does it for about a cent a day; links, code and numbers
are kept out of its reach, and protected snippets never reach it. Settings › Tools › Translate.

**Chat with the creatures** (macOS). **⌃⌥C** from any app (or the menu, the Tools screen, or C on Creature
Actions): a pixel-paper window where you write to one creature, picked by its sprite, or to everyone. It answers
through your model in its own persona, in the window, in a bubble over it and in its own voice, turned to face
you; to everyone a few answer one after another, reacting to each other. Each keeps a short memory of your
talks, so it remembers what you told it yesterday. Settings › Talk › Chat with you.

**Fatigue meter** (macOS). A daily check of about four minutes from the menu or the Tools screen: how you
slept, how sleepy you feel, and a reaction test (PVT-B) on a dark, still screen. It compares you only with your
own usual, gives a verdict with the raw numbers beside it, and keeps every check, with a stats window (trend,
every check, the week, what goes together) and CSV/JSON export. Not a medical device; nothing leaves the Mac.
Settings › Tools › Fatigue meter.

**The Tools screen** (macOS; Windows with Ctrl+Alt+K). **⌃⌥K** from any app, or the wrench on the Creature
Actions sheet: every tool on one sheet of pixel paper, a big picture tile each (translate,
dictate, the three screenshots, clipboard history, snippets, a reminder), with its own
shortcut under it. Click one, press its number, or use the arrows and ⏎. Which tiles show,
and in what order, is in Settings › Tools › Tools screen.

**Twelve creatures, and yours.** Blocky, a frog, a cat, a ghost, a slime, a robot, a
triangle, a mushroom, a cactus, a beetle, a crystal and a sprout come built in, each with
its own cast of characters. The
**sprite kit** is a small form (what it is, a name, a colour, three characters; *Refine
with AI* fills it in with an OpenRouter key), a prompt built from it, and two pictures
to attach: Blocky's nine poses and an empty template. Paste them into an image model,
import the picture it paints at whatever size it comes, and the app turns it into a real
sprite sheet that blinks and takes your colours. See [docs/SPRITES.md](docs/SPRITES.md).

**Every word is accounted for.** Every conversation is kept (Settings › Chats), and
every call to a model is priced and labelled with the feature that made it (Settings ›
Costs: today, this month, all time).

**They have tea.** Now and then two who bump into each other put a little table out
between them and sit down to tea for a few minutes, taking turns to tell each other
stories from their lives, each in its own voice (Settings › Creatures › Tea parties,
or *Have a Tea Party* in the menu's Creature Actions…).

**In English or Russian.** Menu › Language switches the whole app at once: menus,
settings, and what the creatures say, write and ask a model for, each character in its
own voice in either language. Prompts you edited stay as you wrote them. More languages
can be added (CONTRIBUTING.md › Adding a language). The Windows app speaks the same Russian: the tray menu has the same switch.

**They can go home.** *Hide Them for a While* in Creature Actions… brings out a house in the
bottom-right corner of the main screen; everyone runs in, the house packs itself
away, and when the time is up it comes back and they walk out one by one.

## Documentation

| Read this | For |
|---|---|
| [docs/INSTALL.md](docs/INSTALL.md) | Installing on macOS and Windows, setting up LM Studio or OpenRouter, where the app keeps its files, uninstalling |
| [docs/SETTINGS.md](docs/SETTINGS.md) | Every setting, the menu, what your hand can do, the chat log and the spend ledger |
| [docs/SPRITES.md](docs/SPRITES.md) | The sprite kit for your own creatures, and `spritetool` for the built-in art |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Building, testing and changing either app; the rules that keep the two in step |
| [SPEC.md](SPEC.md) | The full specification: every number, formula and judgement call |
| [BRIEF.md](BRIEF.md) | The original project brief and how its plan turned out |
| [win/README.md](win/README.md) | How the Windows app is put together |

## Layout

```
Sources/LedgelingsCore/   macOS: pure logic, no AppKit (geometry, creature brain, clock, meetings, gifts, house, banter, logs, sprite text)
Sources/Ledgelings/       macOS: the app (colony, overlays, chat client, settings, sprite library, views)
Tests/                    macOS: unit tests for both
win/LedgelingsCore/       Windows: the same logic, class for class
win/Ledgelings/           Windows: the app
win/*.Tests/              Windows: the same tests
vendor/tinyasr/           TinyASR's source as published (GPL v3 or later), built by scripts/build-tinyasr.sh and win/build-tinyasr.ps1
sprites/                  sprite recipes and the built-in creatures as text
spritetool/               the sprite sheet tool (Python: Pillow + PyYAML)
scripts/                  macOS packaging: make-app.sh, make-installer.sh
win/publish.ps1           Windows packaging
docs/                     the guides listed above
```

Not yet: sheets with a different cell size.

## Licence

**The source code of Ledgelings is MIT**, see [LICENSE](LICENSE): take it and do what you like.

**The built app, for macOS or Windows, is under the GNU GPL, version 3 or later, as a whole.** From
0.79.0 it has [TinyASR](https://github.com/dkaraush/tinyasr) by Telegram inside, the
speech recogniser that writes dictation down on the device, and that is under the GPL. So
whoever passes the built app on, changed or not, does so under the GPL, with the source.
The source is all here: this repository at the release's tag, with TinyASR's own under
[vendor/tinyasr](vendor/tinyasr), unchanged, and its licence in
[vendor/tinyasr/LICENSE](vendor/tinyasr/LICENSE). `scripts/make-app.sh` and
`win/publish.ps1` build the apps from it.

To build an app that is MIT only, leave TinyASR out: without `libtinyasr.dylib` in its
Frameworks folder (`tinyasr.dll` beside the exe on Windows) everything works except dictation on the device, which says so. The
effects ported from pixelfx keep their MIT notice. Everything third-party is listed in
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
