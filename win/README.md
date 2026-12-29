# Ledgelings for Windows

The same creatures, the same art, the same rules as the macOS app in the root of
this repo, running as a Windows tray app. Everything in [SPEC.md](../SPEC.md) applies;
this folder is its Windows implementation.

**Status:** feature parity with the macOS app v0.29, except what is listed under
*Not on Windows* below: twelve creatures across every
monitor, day and night, meetings with stars and flowers (the wearer trails the
giver), talk from the built-in lines (the default: no model needed) or through
LM Studio or OpenRouter, lines they rarely repeat, room for a thinking model,
built-in lines when LM Studio is not running, model-only settings greyed out
without a model, bonds and their plots (each new story grown from the pair's whole shared history, built-in stories without a model), the calendar (time of day, date,
holidays), paper planes, reminders delivered by plane with the paper note to
write them on, the chat log and spend ledger, hiding in the house, imported
creatures from the sprite kit, planting flowers where each character likes (the
Flowers tab), complaints when pushed around, tea parties, voices (Windows' own,
OpenRouter or a local speech server), the Costs tab, every character's own bed at a place it learns (the Beds tab), and
the plays: tag, a ninja rope, a parachute jump and basketball, more often between friends (the Play tab, and the
Activities page of Creature Actions), soccer and baseball for whoever is free, with a scoreboard (the Ball games tab), surfing on a wave along the
bottom edge for whoever is free (see-through pixel water, every character on its own board, tricks and wipe-outs, a score;
the Surfing tab, key V on the Activities page), scuba diving started by hand only
(see-through water over the bottom of the screen, sea life, divers in masks; the Diving tab) with **Stop activity**
(Ctrl + Alt + Q, the tray, or the **Stop** button in the top-right corner while one runs; clicks and keys in other
apps never stop it), and keeping them all to one monitor (the `SCREEN` button on Creature
Actions, the tray's *Screen*, *Live on* on the Creatures tab), the rest parachuting over;
conversations that act: deeds from talk (a line or a letter may end in `DO:`, so "soccer?" answered "yes" starts the
match, from a closed list checked against what is possible and the owner's limits; the built-in lines invite and answer
in each character's own words; the tray's *Deeds from Talk*), games in their day (each game's score, winners and who
asked for it, for every pair of players), and long-term memory between pairs (facts, a games record, a line a day, the
block every prompt carries within its token budget, the nightly diary, and the seed that reads the chat log's past in),
all on the Relationships tab, with every pair's memory in the *Relationships…* window;
and plot twists (a newcomer to the gang, or someone gone, is news for a few days: gossip, welcomes and missing them in
every character's own words, a first meeting in each storyline, a departure in the closest friends' memory; the
Plot twists tab).

## Stack

- **C# on .NET 10**, Windows only. No Electron, no web view.
- **Overlays**: one raw Win32 *layered window* per monitor (`WS_EX_LAYERED |
  WS_EX_TRANSPARENT | WS_EX_TOPMOST | WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW`), drawn by
  GDI+ into a per-pixel-alpha DIB and pushed to the compositor with
  `UpdateLayeredWindowIndirect`, one dirty rectangle at a time. Layered windows
  hit-test their own alpha, so a click on empty glass falls through by itself; the
  colony clears `WS_EX_TRANSPARENT` only while the cursor is on a creature you can
  act on (§10.4 of the spec).
- **Settings window**: WPF, one tab per area as on the Mac, plain bindings.
- **Tray icon and menu**: `Shell_NotifyIcon` + `TrackPopupMenu`, rebuilt each time it opens.
- **Secrets**: the OpenRouter key lives in the Windows Credential Manager as
  `Ledgelings/openRouterKey`, never in the settings file.
- **Tests**: xUnit. `win/LedgelingsCore.Tests` is the acceptance suite from SPEC.md
  §14, ported test for test from the Swift; `win/Ledgelings.Tests` covers the chat
  client, the model catalogue, settings, the atlas and the sprite library.

Why not WPF for the overlays too: a WPF window with `AllowsTransparency` is rendered
in software and re-uploaded whole every frame, which on a 4K monitor is the CPU cost
the macOS app was built to avoid. The hand-rolled layered window uploads only the
few hundred pixels that changed, and idles at about 1 % CPU with three creatures.

## Run it

```powershell
dotnet run --project win/Ledgelings          # from the repo root; quit from the tray menu
dotnet test win                              # every test, core and app
powershell -ExecutionPolicy Bypass -File win/publish.ps1              # win/build/Ledgelings.exe (needs the .NET 10 runtime)
powershell -ExecutionPolicy Bypass -File win/publish.ps1 -SingleFile  # one exe that needs nothing installed
```

Requires the .NET 10 SDK to build, Windows 10 or 11 to run. For dictation on
the device `publish.ps1` also wants [Rust](https://rustup.rs) 1.85 or newer with the MSVC build tools, to build TinyASR; the
app is then under the GPL v3 or later as a whole (the main README's Licence). Without them it warns and builds an app with no TinyASR, under the MIT licence. The sprite sheets are
not copied into this folder: the project links `Sources/Ledgelings/Resources/sprites`
and copies them next to the exe at build time, so there is one set of art for both platforms.

Everything is under the tray icon, the creature itself: the day/night line,
**Creature Actions…** (a pixel-paper sheet with a picture tile and a letter key for
jump, talk, tea, plane, reminder, hide, sleep/wake and clear flowers), the next
reminder, **Hear Them Talk**, the last talk status, **Chat History…**, the spend
line, **Settings…**, **Quit**. Left- or right-click the icon. Ctrl+Alt+R adds a
reminder from anywhere. When Windows has tucked the icon into the overflow, **Ctrl+Alt+L**
in any app brings Creature Actions… up (and puts it away), and so does starting
Ledgelings again; the sheet has the menu's switches, Settings and Quit.

## Where things live

| What | Where |
|---|---|
| Settings | `%APPDATA%\Ledgelings\settings.json` |
| Chats | `%APPDATA%\Ledgelings\chats\YYYY-MM-DD.jsonl` (same format as the Mac) |
| Spend | `%APPDATA%\Ledgelings\spend.jsonl` |
| Bonds, plots and memory | `%APPDATA%\Ledgelings\bonds.json` (same format as the Mac); the seed copies it to `bonds.before-seed.json` first |
| Reminders | `%APPDATA%\Ledgelings\reminders.json` (same format as the Mac) |
| Clipboard history and snippets | `%APPDATA%\Ledgelings\clipboard.json`, `snippets.json` (same format as the Mac); copied pictures in `clipboard-images\` beside them |
| Protected snippets' words | Credential Manager › Windows Credentials › `Ledgelings Snippets/snippet.<ID>` |
| Kept OpenRouter voices | `%APPDATA%\Ledgelings\voices\` |
| Saved built-in line voices | `%APPDATA%\Ledgelings\line-voices\` |
| Read aloud: a saved reading, the copied one | the Desktop (Settings › Read aloud › Save in); `%LOCALAPPDATA%\Ledgelings\Read aloud\` (the last copy only) |
| Imported creatures | `%APPDATA%\Ledgelings\sprites\<name>\` |
| OpenRouter key | Credential Manager › Windows Credentials › `Ledgelings/openRouterKey` |
| Start at login | `HKCU\Software\Microsoft\Windows\CurrentVersion\Run\Ledgelings` (Task Manager › Startup apps) |

## How the spec maps onto Windows

| Need (SPEC.md §1.1) | Here |
|---|---|
| Transparent, always-on-top, click-through window per monitor | `OverlayWindow`: layered Win32 window, per-pixel alpha, topmost, non-activating |
| Toggle click-through per frame | `WS_EX_TRANSPARENT` set or cleared in `SetClickable` |
| Global cursor, no permission prompt | `GetCursorPos` |
| How long the user has been away (an open letter waits) | `GetLastInputInfo` |
| Add a Reminder… from anywhere | `RegisterHotKey` (Ctrl+Alt+R) on a hidden window of the UI thread |
| The shortcut from any app (§11) | `RegisterHotKey` again (`App.Shortcut`), re-registered as the setting changes; a failure is shown in Settings › Actions |
| Opening the app again shows the sheet (§11) | the second copy sets the named event `Ledgelings.ShowActions` and exits; the first waits on it |
| Shift and Control polled each frame | `GetAsyncKeyState` |
| Monitor geometry and change notice | `EnumDisplayMonitors` + `GetMonitorInfo`; `SystemEvents.DisplaySettingsChanged` |
| A 30 fps frame timer, 12 fps asleep | `FrameClock`: a high-resolution waitable timer on its own thread, ticking the UI thread |
| Tray icon with a menu | `TrayIcon` |
| Settings window | WPF `SettingsWindow` |
| Key-value settings store | `JsonSettingsStore` |
| Secret store | `CredentialStore` |
| HTTPS client | `HttpClient` |
| The computer's own voices | SAPI through `System.Speech`, rendered to a WAV |
| Playing a clip | WPF `MediaPlayer` from a temp file (`%TEMP%\ledgelings-*`, cleaned up) |
| Nearest-neighbour scaling, rotation, mirror, opacity | GDI+ `Graphics` with `InterpolationMode.NearestNeighbor`, a transform per sprite, `ColorMatrix` for opacity |

The simulation is the spec's coordinate space unchanged: global points, origin
bottom-left, **y up**. Windows counts y downwards, so `Desktop` flips once
(`yUp = -yDown`) for monitor rectangles and the cursor, and `ScreenOverlay` flips
back when it draws; rotations are mirrored there and nowhere else. That is why the
core tests are the Swift tests line for line.

## Differences from the Mac, on purpose

- **Languages** (SPEC §1.2). Tray › Language and the Creatures tab switch English and
  Русский live. The words are the Mac's: `Sources/LedgelingsCore/l10n/ru.json`, exported
  by the Mac's `SharedTextTests`, is embedded into LedgelingsCore and looked up by the
  same English (`L10n.Tr`). Only Windows-only wording lives in
  `LedgelingsCore/Russian/WindowsStrings*.cs`. Russian speech needs the Russian speech pack
  (Microsoft Irina Desktop); the voices Narrator uses are not open to System.Speech.

- **Pixels and dpi.** The app is per-monitor-DPI aware, so a "point" is a real
  pixel. To keep "3×" the size it is on a Mac, creature scale is multiplied by the
  primary monitor's scale factor snapped to a half step (1.5 at 150 %, 2 at 200 %);
  bubble text grows with each monitor's dpi. Everything else (flee radius, gaps,
  star sizes) is in pixels as the spec states them.
- **Start at login** uses the per-user Run key instead of a login item; any build
  can register, not only an installed one.
- **Open in Terminal** opens Windows Terminal if it is installed, else a command prompt.
- **Fullscreen apps.** A topmost window sits above borderless full-screen windows
  but not above an exclusive-fullscreen game; that is Windows, not a setting.
- **One instance.** A second launch shows a message and exits.
- Bubble text is Consolas Bold 12 pt; the Mac uses the system monospaced font.
- **Marks in a line.** A bubble shows the plain text of `*sighs*` and `**bold**`
  (SPEC §6.3.1): GDI+ draws one face per call.
- **Settings layout.** The Mac's sidebar of pages under five headings, with its search (Ctrl+F);
  each page is one scrolling column, where the Mac lays a page out in two columns on one screen.
  The search reads the pages' own labels and footers rather than the Mac's hand-kept index.
- **The OpenRouter key** is read at launch: the Credential Manager never prompts,
  so there is nothing to save the user from by reading it late. A read that fails (not
  "not found") is tried again when the Translate sheet opens or dictation starts.
- **Steppers are sliders** (lines not repeated, story length, holiday look-ahead, throws at the hoop);
  same ranges and steps.
- **Reveal in Finder** is **Show in Explorer**; Productivity tools › Reminders' file box has one too.
- **The clipboard picker** takes the keyboard while it is up (Windows gives keys only to the
  active window), then puts the window you were in back in front and presses Ctrl+V; no
  permission is needed. The text cursor it collapses into is the one `GetGUIThreadInfo`
  reports; Chrome and other apps that draw their own caret report none, and it collapses
  into the creature instead. **Protected snippets** are kept in Credential Manager and shown
  as dots, but paste and **Show…** without any fingerprint or Windows Hello prompt; a pasted
  secret is kept out of Win+V history and the cloud clipboard too. A copied **picture** shows as a tiny pixel
  thumbnail and *Image 1280×720*, and pastes back in the clipboard formats it came in. A copy
  of a protected snippet's words shows as `PWD:{Name}: [N] chars` on a faint tint (a salted
  fingerprint in `snippets.json` tells it apart) and pastes its real words.
- **Dictation** is **Ctrl+Alt+D**; Enter stops and Esc lets go while it listens. The microphone is
  recorded through winmm's `waveIn` at 16 kHz mono (Windows converts; no NAudio, no WASAPI COM), in
  memory only. Windows' hot keys report only presses, so **Hold to talk** watches the key itself.
  There is no microphone prompt on Windows: **Allow…** opens Settings › Privacy › Microphone. The
  Mac's `--mic-check`, `--dictate-demo` and `--dictate-film` have no Windows twin.
  On device, `vendor/tinyasr` is loaded into the process as `tinyasr.dll` (`TinyAsr.cs`); its language packs
  are in `%APPDATA%\Ledgelings\tinyasr` (`TinyAsrPacks.cs`). `publish.ps1` builds the DLL first
  (`build-tinyasr.ps1`, into `win/build-tinyasr`), and the project copies it beside the exe when it is there. With
  no Rust or MSVC tools, or if the DLL fails to build, it warns and builds the app without it: *On device (TinyASR)* is
  greyed in Settings (*not in this build*), as in a plain `dotnet build`. Hold to talk keeps listening 0.25 s after the key is up.
- **Translate** is **Ctrl+Alt+T**, the last copy **Ctrl+Alt+Shift+T**: the Mac's sheet, keys the
  Windows way round (Clear is Ctrl+Shift+Backspace; the picker's next language Ctrl+Tab). The
  sheet takes the keyboard like the picker. The Mac's `--translate*` flags have no Windows twin.
  **Ctrl+D** saves a translation (the star), **Ctrl+L** slides out the drawer of saved ones beside the
  paper (Delete deletes a row); Tools › *Saved translations* keeps how many (`translations.json`).
- **Chat with the creatures** (since 0.70.0): **Ctrl+Alt+C** from any app (or the tray, the Tools screen's chat
  tile, or C on Creature Actions) opens a paper window: write to one creature, by its sprite and name, or to
  Everyone; Enter sends, Shift+Enter a new line, Ctrl+0 / Ctrl+1–9 pick who, Esc closes. They answer through the
  brain model in their persona, in the window, in a bubble and in their voice; a few answer Everyone in turn. Each
  remembers its talks with you (`owner-chats.json`, the Mac's format). Talk › *Chat with you*; on Costs as *Chat with you*.
- **Read aloud** is **Ctrl+Alt+Shift+R** (Ctrl+Alt+R is already Add a Reminder): the Mac's sheet
  and presets, keys the Windows way round (Ctrl+. stops, Ctrl+S saves, Ctrl+Shift+C copies the
  file, Ctrl+- / Ctrl+= the pace, Ctrl+R the next reader). Windows' own voices are SAPI rendered
  to WAV, one fitting each part's language (a part no voice speaks is skipped). The pace changes
  from the next part (no time-stretch here). Saving writes WAV only (no AAC encoder without a new
  dependency), and an MP3-only model's parts play but are left out of the file. The tray gains
  **Read Aloud…** and, while it reads, **Stop Reading**. The Mac's `--read*` flags have no Windows twin.
- **Suggested snippets** (since 0.80.0): text copied again and again is offered as a snippet in the snippets picker (Ctrl+S adds, Delete
  turns down) and on the Clipboard tab. The Mac's filter, counting and file (`snippet-suggestions.json`). LM Studio on this PC names them,
  at a loopback address only and not while LM Link joins it to another machine; without it, the first words are the name. No on-device
  Windows model is used. The Mac's `--snippet-suggest` has no Windows twin.
- **The fatigue meter** (since 0.77.0): the tray's **Fatigue Check…** (and **Fatigue Stats…**), its tile on the Tools
  screen, or **Ctrl+Alt+F** once switched on. The Mac's check, verdicts, baseline and stats; `fatigue.json` in the
  Mac's format. The counter is timed with `CompositionTarget.Rendering` and the press when WPF hands it over: about
  one frame (17 ms at 60 Hz). Tools › *Fatigue meter*. No model is called. The Mac's `--fatigue-*` flags have no Windows twin.
- **The Tools screen** is **Ctrl+Alt+K** and the Actions sheet's wrench (K): six tiles, no
  screenshot ones; the order changes with Move up and Move down. A list arranged before 0.63
  gets Read aloud once, at its end.
- **Add a Reminder…** is **Ctrl+Alt+R**, system-wide (`RegisterHotKey`). The Mac's
  ⌘R would be Ctrl+R here, which every browser uses to reload. If another app holds
  Ctrl+Alt+R, the shortcut quietly does nothing and the menu stops showing it.
- **The shortcut from any app** is **Ctrl+Alt+L** and written the Windows way; the Mac's
  Command is the Windows key, Option is Alt. Windows refuses keys any other app holds, so
  the red line in Settings › Actions is reliable here (macOS cannot tell). The tray menu
  shows the shortcut beside Creature Actions… only while it is registered. On the sheet,
  Settings is Ctrl+, and Quit is Ctrl+Q. Switching the language on the sheet rebuilds it.
- **The paper note** opens centred on the whole monitor under the cursor (the Mac
  uses the screen's area below the menu bar). Its **When** is a date picker and a
  24-hour time field. The letter's writing is Consolas Bold at the Mac's sizes.
- **The calendar** uses .NET's `HebrewCalendar` (renumbered so the months count
  the Mac's way) and `UmAlQuraCalendar`, whose tables end in 2077: after that no
  Muslim holidays are mentioned. The footers say "your PC's clock".

- **Voices.** Windows' own voices are SAPI's (`System.Speech`): only the voices
  Windows offers desktop programs are listed, so the newer "natural" voices may
  be missing. Windows has no novelty voices (the Mac's Grandpa, Zarvox…), so
  *Cartoon voices* only lifts the pitch. A SAPI line is rendered to a WAV first,
  so its bubble types out evenly over the clip rather than word by word. SAPI's
  rate is `10·log₃(speed)`; with *speed follows pitch* off, pitch is asked of SAPI
  as an SSML percentage, which not every voice honours. A WAV is lifted like a
  tape by resampling (`WaveTape`); an MP3 (MiniMax only) plays at
  `SpeedRatio = pitch`, which keeps its pace but probably not the lift.
- **Every paid voice line is priced**, played or not: it goes into the spend file
  the moment its audio comes back (AGENTS.md rule 1). The Mac records a line only
  when it plays. The Chats tab notes a line's cost only once it is played, as on
  the Mac.
- **Hear Them Talk** has no shortcut (⌘V on the Mac); a tray menu has no key
  equivalents.
- **Copy Setup Command** (local speech server) copies a PowerShell line that
  clones Kokoro-FastAPI and runs `start-cpu.ps1`.

## Not on Windows

- **The films and the promo video** (`--garden-film`, `--tea-film`, `--bed-film`,
  `--play-film`, `--screens-film`, `--holiday-film`, the reminder film, `scripts/make-promo.sh`): they render offscreen
  with the Mac's video APIs.
- **The command-line checks** (`--settings … --snapshot`, `--actions --activities`, `--screens`, `--say`, `--cast`,
  `--converse` (and `--converse --invite`), `--tea`, `--plot`, `--remind`, `--note`, `--memory`, `--memory-seed`, `--diary`,
  `--relationships --snapshot`, `--invite-film`, `--twist`); the seed runs from the Relationships tab, its log on the console. A Windows colony always
  opens real overlay windows, so the Mac's colony-level tests (`ColonyTalkTests`)
  are not ported either (nor the Mac's colony-level play tests in `PlaySettingsTests` and `RelationshipsSettingsTests`, nor
  `HomeScreenSettingsTests` beyond its settings test, nor the colony on a fake clock in `HolidaysSettingsTests`); the core tests are, `PlaysTests` and `HomeScreenTests` among them.

## Layout

```
win/
  LedgelingsCore/        pure logic, no Win32, one class per Swift file:
                           EdgeLoop, EdgeWorld, Creature, DayNight, Meetings, Gifts, Sparks, Script,
                           Hideout, Banter, ChatLog, Spend, SpriteText, LineMemory, Bonds, Almanac,
                           Voices, PaperPlanes, Letters, Reminders, Clipboard, ClipHelper, ClipPicker,
                           Garden, Complaints, TeaParty, Casting, VoiceArchive, SpeechReveal, Beds, Plays (+ .Lines), Dictation, Translate (+ .Saved), ReadAloud, OwnerChat, Tools, SettingsPages,
                           Deeds (+ .Lines), Bonds (+ .Storyline .Memory .Seed)
                           (+ Geometry: Pt, Vec, Rect)
  Ledgelings/            the app:
                           Colony (+ .Frame .Render .Hand .Meetings .Talk .Converse .Script .Hideout
                                     .Bonds .Planes .Reminders .Garden .Complaints .TeaParty .Voice .Beds .Play .Clipboard .Deeds .Memory)
                           OverlayWindow, ScreenOverlay (+ .Draw .Bubble .Mail .Garden .Tea .Play), FrameClock, Desktop
                           TrayIcon, App (+ .Reminders, .Shortcut, .Clipboard, .Dictation, .Translate, .ReadAloud, .Chat, .ToolsScreen), SavedTranslations, OwnerChatBook, GlobalHotkey, ShortcutKeys, Program
                           AppSettings (+ .Talk .Bonds .Relationships .Calendar .Planes .Reminders .Flowers .Patience .TeaParties .Voice .Beds .Play .Clipboard .Dictation .Translate .ReadAloud .ToolsScreen),
                           SettingsStore, LaunchAtLogin
                           ChatClient (+ .Network), Translator, ModelCatalog, ChatHistory, SpendLedger, BondBook, ReminderBook, ClipBook, ClipWatcher (+ ClipPaster)
                           Voice (+ .Casting .System .Playback), SpeechClient, WaveTape, ReadAloudPlayer, ReadAloudTape
                           SpriteAtlas, SpriteLibrary (+ .Kit), PngIO
                           Native/Win32, Native/CredentialStore, Native/ClipboardNative
                           UI/SettingsWindow.xaml (a sidebar of pages, + .Sidebar .Translate .SavedTranslations .ReadAloud .Chat .ToolsScreen .Dictation .Sprites .Talk .Script .Cast .Chats .Bonds .Relationships .Calendar .Model .Reminders .Clipboard .Flowers .Voice .Costs),
                           ReminderNote, ActionsSheet, ColourDialog, ClipPickerWindow (+ ClipGhost, ClipToast), TranslateSheet, ReadAloudSheet, ToolsScreen, PixelGlyph, SnippetsWindow, RelationshipsWindow
  LedgelingsCore.Tests/  the §14 acceptance tests
  Ledgelings.Tests/      app-side tests
  publish.ps1            a release build under win/build
  build-tinyasr.ps1      TinyASR as win/build-tinyasr/tinyasr.dll; publish.ps1 runs it
```
