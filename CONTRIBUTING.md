# Contributing

Ledgelings is two native apps that must stay the same app. This page is how to
build and test each, and the few rules that keep them in step.

Adding a feature? [AGENTS.md](AGENTS.md) has three rules every change keeps: every
model call is priced with the feature that made it, every feature has its settings,
and the characters stay themselves.

## The one rule

**[SPEC.md](SPEC.md) is the product.** Every number, formula and judgement call
lives there, platform-neutrally. A behaviour change is a spec change first, then
the same change in both apps, then the same test in both test suites. If you only
have one platform, that is fine: make the spec change, change the app you can
build, port the test to both suites where you can (the core tests need no window on
either side), and say in the pull request what is left for the other platform.

A bug fix that makes one app agree with the spec needs no spec change; say which
section it restores.

## Building and testing

### macOS

Requires Xcode 26 (Swift 6). No Xcode project; Swift Package Manager does it all.

`scripts/make-app.sh` also needs Rust 1.85 or newer, to build TinyASR (dictation on the
device) from `vendor/tinyasr`: `brew install rustup`, then
`/opt/homebrew/opt/rustup/bin/rustup toolchain install stable --profile minimal`. `swift build`
and `swift test` need no Rust: a build without TinyASR works and says it has none. `vendor/tinyasr`
is the published source, unchanged and under the GPL: do not edit it, and do not copy code from it into
ours, which is MIT. To update it, replace the folder from a pinned commit and change the commit in
`THIRD-PARTY-NOTICES.md`, the packs' revision, hashes and sizes in `Dictation+OnDevice.swift`.

```bash
swift build
swift run Ledgelings                       # Ctrl-C to stop
swift test                                 # geometry, brain, recolouring, prompts, settings
LEDGELINGS_LIVE=1 swift test --filter ChatClientLiveTests            # a real line through LM Studio
OPENROUTER_API_KEY=sk-or-… swift test --filter ChatClientLiveTests   # and through OpenRouter
scripts/make-app.sh                        # build/Ledgelings.app
scripts/make-installer.sh                  # .pkg and .dmg
```

Inside a [dev3](https://dev3.h0x91b.com) task, `.dev3/config.json` makes
`dev3 dev-server start` run `swift run Ledgelings` from the task's worktree, so a
dev build walks beside the installed one.

### Tests never show on the screen

`swift test` runs while the owner works: no test may put a window on a monitor or take the
keyboard. The app's tests load a guard (`Tests/OffScreenGuard`) that watches every window: one
about to show on a real monitor is made see-through first (alpha 0: it still lays out and draws
into its backing store, so snapshots work) and the test that opened it fails, by name; activating
the app is left undone and fails the same way. A test that opens a window does one of two things
(`Tests/LedgelingsTests/OffScreen.swift`):

- opens it at `OffScreen.frame(width:height:)`, far outside every monitor, where it draws as usual;
- or, when the app picks the place (a sheet centred on the screen, a window put back where it was
  left), runs in `@Test(.offScreen)` / `@Suite(.offScreen)` or `OffScreen.run { }`: the window
  keeps its place, see-through, and that is expected.

A colony in a test draws to a pretend monitor (`stage:` / `stages:`), never a real one.
On Windows, `win/Ledgelings.Tests/OffScreen.cs` does the same: `OffScreen.Place(window)` before
`Show()`, or `OffScreen.Run(...)`; a window shown on a monitor is moved out and its `Show()` throws.

### Windows

Requires the .NET 10 SDK. The solution is `win/Ledgelings.slnx`.

```powershell
dotnet build win
dotnet run --project win/Ledgelings        # quit from the tray menu, or Ctrl-C
dotnet test win                            # both suites
dotnet test win/LedgelingsCore.Tests       # only the spec's acceptance tests
powershell -ExecutionPolicy Bypass -File win/publish.ps1
```

A running `Ledgelings.exe` locks its `bin` folder; quit it before a Debug rebuild,
or build with `-c Release`. The Windows app links the sprite sheets from
`Sources/Ledgelings/Resources/sprites` at build time; do not copy them into `win/`.

On a Mac or Linux machine with the .NET 10 SDK, `dotnet build win` compiles the
whole solution, WPF included (`win/Directory.Build.props` turns on Windows
targeting off Windows), and `dotnet test win/LedgelingsCore.Tests` runs the core
tests. The app and its own tests only run on Windows.

### The sprite tool

Python 3 with `pip install -r spritetool/requirements.txt`; `python -m pytest
spritetool -q`. See [docs/SPRITES.md](docs/SPRITES.md).

## Where things go

Both apps have the same two halves, file for file:

| | macOS | Windows |
|---|---|---|
| Pure logic, no window, everything worth a unit test | `Sources/LedgelingsCore` | `win/LedgelingsCore` |
| The app: overlays, tray, settings, chat client, sprite library | `Sources/Ledgelings` | `win/Ledgelings` |
| Tests | `Tests/LedgelingsCoreTests`, `Tests/LedgelingsTests` | `win/LedgelingsCore.Tests`, `win/Ledgelings.Tests` |

Keep the core pure: no AppKit, no Win32, no files it was not handed a path to. A
creature is a value updated by `update(dt, cursor, isNight, rng)`; the colony feeds
it and reads back what to draw. If a feature needs the screen, it belongs in the
app half, behind a snapshot the core does not know about.

The core is written in **y-up global points** (AppKit's space) on both platforms.
The Windows app flips once at the window boundary (`Desktop`, `ScreenOverlay`) and
nowhere else; that is what lets the core tests be the same tests. Do not "fix" a
sign in the core to suit one platform.

## Porting a change to the other app

The two code bases mirror each other by name: `Colony+Talk.swift` is
`Colony.Talk.cs`, `EdgeWorld.swift` is `EdgeWorld.cs`, and so on. When you change
one, open the twin. The mapping of platform APIs (windows, cursor, timers, secrets)
is the table in [SPEC.md §1.1](SPEC.md) and, for Windows, [win/README.md](win/README.md).

Tests are ported test for test, with the same names, numbers and tolerances, so a
failing test fails the same way on both sides. Swift's seeded RNG and C#'s
`new Random(seed)` differ, so a probabilistic test may need a different seed on one
side; keep the assertion's meaning.

## Style

- Comments explain *why* and read as prose, not as restated code. A file starts with
  a paragraph on what it is for.
- Names say what a thing is in the product's own words: `walkOn`, `Hideout`,
  `bumped`, `letGo`. The two apps use the same names, cased for their language.
- No new dependencies in the apps. The Mac app is AppKit and SwiftUI; the Windows
  app is the .NET desktop framework and Win32, plus Microsoft's `System.Speech`
  package: Windows' own speech engine, part of the old .NET Framework but a
  separate package on .NET. No Electron, no web view, no third-party UI kit.
- Keep the idle cost low: the overlays must draw only what changed and drop to
  12 fps when everyone sleeps. Measure before and after anything in the frame loop.
- Sprites are pixel art: nearest-neighbour scaling, 1-bit alpha, the four-colour
  palette so recolouring works.

## Adding a creature

Write it in the text format (see [docs/SPRITES.md](docs/SPRITES.md)) into
`sprites/text/<name>.txt` with a `kind`, a `colour` if it should always wear one,
and three `character` lines; add the name to `SpriteLibrary.builtIn` in both apps
and to the sheet list in the spec; rebuild the sheet with
`LEDGELINGS_BUILD_CREATURES=1 swift test --filter ShippedCreaturesTests` (the test
without the variable, on both platforms, then guards that the sheet matches the
text). The sheet must stand on the floor, face right, and stay inside the body box.

## Adding a language

Text is written in English at the call site and looked up per language (SPEC §1.2).

1. **The language** — a case in `Language` (`Sources/LedgelingsCore/Language.swift`) with its
   `code`, its own name (`title`, what the menu shows), `englishName`, and its plural rule
   (`pluralForms`, `pluralIndex`).
2. **Short text** — a table like `Sources/LedgelingsCore/Russian/`: one `[English: translation]`
   dictionary per area, merged, registered in `Strings.tables`. Counted nouns are keyed
   `"one|other"` and hold the language's forms joined by `|`.
3. **Long text** — every `Translated(english:, [...])` gets the language beside Russian: the
   built-in script, letters, tea stories, complaints, reminder notes, flower and holiday names,
   every prompt (files named `…+Russian.swift`, `…+RussianPrompts.swift` show what there is).
   Write per character, in its voice; keep placeholders, tags and `BOND:` / `PLOT:` exact.
4. **Personas and kinds** of the shipped species — a table part like `Russian+Personas.swift`.
   Casting words for the language go in `Casting.rules`.

5. **Export it for Windows** — `LEDGELINGS_WRITE_L10N=1 swift test --filter SharedTextTests`
   writes `Sources/LedgelingsCore/l10n/<code>.json`, which the Windows build embeds; add the
   language to `win/LedgelingsCore/Language.cs` (code, title, plurals) and give it a part in
   `win/LedgelingsCore/Russian/WindowsStrings*.cs`'s pattern for the few Windows-only words.

What catches a gap: `swift test --filter LanguageTests` on the Mac, `dotnet test win/LedgelingsCore.Tests
--filter LanguageTests` for Windows (`EveryKeyIsTranslated` lists every `L10n.Tr` key with no entry in
the shared export or the Windows part), and `SharedTextTests` when the export is stale.

| Test | Fails when |
|---|---|
| `everyKeyIsTranslated` | a `tr("…")` / `trCount` key in the sources has no entry in a language's table (lists them all) |
| `noBareLiteralsInViews` | a SwiftUI title is a bare literal, which would stay English |
| `formatsMatch`, `pluralEntriesHaveEveryForm` | a translation lost a `%@` / `%d`, or a plural lacks a form |
| `noKeyIsInterpolated`, `noKeyIsInTwoParts` | a key can never match, or is in two table parts |

The `…RussianTests` suites check the long text: every character has its lines, placeholders and
tags match the English, prompts keep their labels. A new language copies them.

In code: `tr("Add Colour")`, `tr("Spent: %@ today", label)`, `trCount(n, "minute", "minutes")`;
never `\(x)` inside the key. SwiftUI: `Text(tr("…"))`, `Toggle(tr("…"), isOn:)`.

## Pull requests

- One change per pull request, with a title that says what changed in plain words
  ("Count what the talking costs", "Six more creatures, and a sheet may own its
  colour"), and a description that says why and what was tested where.
- Run the tests of every side you changed. Say plainly if a side is untested.
- Update the docs that describe what you changed: `docs/SETTINGS.md` for anything a
  user sees, `SPEC.md` for any behaviour, the READMEs for anything about building.
- Do not commit build output (`build/`, `.build/`, `win/**/bin`, `win/**/obj`),
  secrets, or the `work/` folders the sprite tool writes.

## The promo video

`scripts/make-promo.sh` renders `build/Ledgelings-promo-<version>.mp4` (2560×1440, 30 fps,
about 50 s): the macOS app started with `--promo` builds the colony on a
virtual 1024×576 display with a plain gradient wallpaper, drives it through the
script in `Sources/Ledgelings/Promo.swift` (walk, flee the cursor, meet and
talk, flower and following, night, the house, an end card) and writes every
frame through Core Animation's offscreen renderer, so it is the app's own
drawing, not a screen recording, and needs no permission. The lines come from
`scripts/promo-brain.py`, a scripted stand-in for LM Studio on port 17777, so
no model is needed. Change the captions or the timing in `Promo.Director`.

## Releasing

Bump the version in `scripts/make-app.sh`, `scripts/make-installer.sh` and
`win/Directory.Build.props` in the same PR as the last change, merge, then on
`main` with a clean tree:

```bash
VERSION=0.15.0 scripts/make-release.sh
```

That builds the macOS `.pkg` and `.dmg`, writes their SHA-256 sums, tags
`v0.15.0` and publishes a GitHub release with the three files and generated
notes (`NOTES=file.md` to write your own). The Windows binary is built on a
Windows machine with `dotnet publish` and added to the same release with
`gh release upload v0.15.0 <file>`.

## Signing

`scripts/make-app.sh` signs the app ad hoc (`SIGN_IDENTITY` names another
identity). Do not reach for an "Apple Development" certificate: macOS 26 treats
such an app as malware at launch unless it is Developer ID signed and notarised.
Ad hoc costs the user one right-click > Open.

An ad hoc signature on its own names a build by its hash, and macOS keeps a
permission for that hash only: each rebuild lost the Accessibility grant (the
switch in System Settings still showed on, yet picking a clip only copied). So
the ad hoc signature carries a fixed designated requirement,
`identifier "com.alterman.ledgelings"`, and every build is the same app to
Accessibility. The clipboard's **Allow…** clears a grant left by an older build
(`tccutil reset Accessibility com.alterman.ledgelings`) before asking anew.
`--paste-check` says whether this build may press keys and presses a real ⌘V into
a field of its own; run it with `open build/Ledgelings.app --stderr /dev/stdout
--args --paste-check`, since a copy started from a terminal borrows the
terminal's permission.

## Looking at the settings window from a script

```bash
build/Ledgelings.app/Contents/MacOS/Ledgelings --settings talk --snapshot /tmp/talk.png
```

opens the settings window at that page (any page's name in lower case:
`creatures`, `ballgames`, `clipboard`, `chats`…; the old `productivity` opens
Reminders), writes it to the file two seconds later and quits. `--settings-search
pitch` instead opens it with "pitch" searched and the first place found open. The app draws the
window itself, so no screen-recording permission is involved. Leave out
`--snapshot` to just open the window at launch.

## Reporting a bug

Open an issue with the platform and version, what you did, what happened, what you
expected, and, for anything about talking, the menu's status line and the last
lines of the day's chat file. For a crash on macOS include the report from
Console; on Windows the message shown, or the Windows Event Viewer entry under
Application for `Ledgelings.exe`.
