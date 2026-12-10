# The shared look

Every screen of Ledgelings is one of two kinds, and each kind has one set of
rules. They live in code in `Sources/Ledgelings/Design.swift`; this page says what
each part is for.
A new screen uses these parts. It does not set its own font size, gap or button
look: if something is missing, it is added here and in `Design.swift` first.

| Kind | Screens | Drawn with |
|---|---|---|
| Ordinary window | Settings, Relationships, Snippets | the system's own controls, laid out by `Look` |
| Pixel paper | Creature Actions, the reminder note, the clipboard picker, Tools, Translate, Read aloud, Chat, the fatigue check and its stats, the screenshot toolbar | Blocky's style, by `Pixel` |

## Spacing

One scale for both kinds: **4, 8, 12, 16, 24** points (`Look.Space.xs…xl`).
Every gap and margin is one of these. The paper's margins are fixed by the rim
and the folded corner: 27 left and right, 22 top, 18 bottom, and 48 kept clear
on the right of the bottom row for the corner (`Pixel.margin`, `Pixel.cornerRoom`).

## Ordinary windows

**The settings window** is 1360×880 (`Look.settingsSize`): the sidebar, 220 wide,
and two columns of about 570. With its title bar it fits under the menu bar of
a 1470×956 screen, the smallest a current Mac laptop shows by default (13-inch
MacBook Air).

- **A page never scrolls, nor does the sidebar.** `--layout-check` opens every page
  and fails if a column runs past the window; run it in English and Russian. Only
  the columns that are lists growing with use scroll (Bonds' pairs, Costs, Chats).
- **A page that outgrows the window is split**, by a new page in the sidebar, as
  Voice was into *Voice* and *Character voices*. A list inside a section (the
  model search, the script) has a fixed height and scrolls in its own frame.
- **A section** is a heading (`SettingsHeader("…")`, so the search can land on it),
  its rows, and a footer in plain words saying what the settings do.
- **A row** is a label on the left and its control on the right: a switch, a
  slider with its value (`SliderRow`, the value never wraps), a picker, a stepper.
- **Buttons under a section's rows** go in a `ButtonRow`: the actions on the left,
  a reset or clear pushed to the right. A button's words stay on one line
  (`settingsButton()`); when they do not fit, the words are shortened, in every
  language, or the row becomes two rows. Never a truncated "Сохранить…" with dots.
- **A button inside a list row** (Forget, Reset, Send Now, Delete) is
  `rowAction()`: small and bordered, the same on every page. Not a blue link.
- **An empty list** says so in its place (`EmptyNote`).
- Fonts are the system's: the section heading, the row's body text, the footer's
  small grey text. Nothing sets its own size except `.caption` for a row's second
  line.

## Pixel paper

Drawn in Blocky's rules (AGENTS.md §3): square pixels three points wide
(`Pixel.px`), flat fill, a 1-pixel dark rim, a light line top-left and a shade
line bottom-right, stepped corners, never round.

**Fonts**, all monospaced and heavy, as the creatures' lines (`Pixel.Font`):

| Part | Size | Used for |
|---|---|---|
| `title` | 11 bold | the sheet's name, top left, in capitals: CLIPBOARD |
| `label` | 11 heavy | a label beside controls, a group's heading in a list: TO:, RECENT |
| `body` | 12 semibold | what is read: a row, a line, a message |
| `strong` / `plain` | 12 heavy / regular | a row's own name, and what follows it |
| `reading` | 13 semibold | a conversation's lines (Chat) |
| `value` | 15 heavy | a value between its arrows: the note's date and time |
| `field` / `smallField` | 18 / 14 heavy | the big field of a picker or note; a drawer's search |
| `button` / `smallButton` | 13 / 11 heavy | words on buttons |
| `hint` | 10 heavy | the keys line, a row's detail, a hover tag |
| `tile` | 9 semibold | inside a tile only, whose width is fixed: its second line and its key letter |
| `typed` | 15 semibold | what is typed into a text box (Translate, Read aloud, Chat) |

Nothing on the paper is smaller than `hint` but a tile's caption, and nothing is shrunk to fit
(`minimumScaleFactor` is not used): a keys line that is too long wraps to a second
line (`PaperHints`) or loses its least useful keys.

**Boxes** (`PixelBox`): *raised* for a button or a card, *pressed* while held,
*chosen* (Blocky's orange) for the choice made and the button that does the main
thing, *well* for a field or a list, lit the other way so it reads as pressed in.

**Buttons** (`PixelButtonStyle`): words at 38 high, small words at 30, a square
picture at 34 (AGENTS.md §4: an action is a picture of what it does or its words,
never a bare letter). Words stay on one line; a label that does not fit is reworded.
A picture button names its action and key in a `PixelTag` on hover.

**A sheet** is: `PaperTitle` (its name, and on the right a count or the close
button), its content, then `PaperHints`, the keys, at the bottom. A list on paper
sits in a well; its rows keep their trailing pictures in fixed slots so they line
up, and a chosen row's orange box stays inside the well. An empty list says what
to do (`PaperEmpty`). Every `ScrollView` on paper carries `.snapsScrollToPixels()` on its
content: SwiftUI stops a scroll between two screen pixels, and its rows then come out soft,
plainly so on a 1× monitor (the clipboard picker, 0.74.2).

## Window sizes

| Window | Size (points) |
|---|---|
| Settings | 1360×880 |
| Relationships | 980×640 |
| Snippets | 860×540 |
| Creature Actions, the reminder note | 564 wide |
| Clipboard picker | 600×484 |
| Translate, Read aloud, Chat | 760×470 |
| Tools | as many 124×128 tiles as there are tools, four to a row |
| The fatigue check | the whole screen, dark, with a 760×470 sheet in its middle |
| Fatigue stats | 880×580 |

## Windows

The same parts, in two places: `win/Ledgelings/UI/Design.cs` holds the spacing scale
(`Look.Xs…Xl`) and the paper's font sizes (`Pixel.Title`, `Pixel.Hint`… the table above, by the
same names), and `win/Ledgelings/UI/Design.xaml` is the one `ResourceDictionary` of the ordinary
windows' styles: `Footer`, `RowLabel`, `RowValue` (never wraps), `RowAction` (a button inside a list
row) and the section (`GroupBox`) and `Slider` looks. The settings window merges it; a page that needs wider labels overrides `RowLabel` only.

- A paper sheet's keys line goes through `Pixel.AsHints`: the hint size, wrapping to a second line
  between keys (`KeepingKeysWhole`), clear of the folded corner.
- The clipboard picker's list sits in a well, clipped to it, with the row pictures in fixed slots.
- The tray menu has the Mac menu's groups: the clock and status, things to do, the tools, Hear Them
  Talk, the windows, Quit. Its switches and choices are in Settings.
- `DesignTests` (in `Ledgelings.Tests`, run on Windows) checks the scale, the hint floor, the keys
  line, and fails a paper file that sets a font size of its own.

## Checking

- `--layout-check` (English and Russian): no settings page or the sidebar scrolls.
- `--clip-picker` prints each list's scroll, whether it is on whole pixels of its screen and how
  much of its top is hidden (exit 1 unless whole pixels and nothing hidden; `ClipPickerOpeningTests`
  checks the same offscreen, after the unfold); `--layers out.png` draws the sheet from its live layers, fractions and all.
- `LEDGELINGS_APPEARANCE=light|dark` puts every window in that mode for a snapshot;
  `LEDGELINGS_NO_KEYCHAIN=1` keeps a new build from asking for the keychain.
- `DesignTests` measures the Creature Actions buttons in their font against the room
  they have, in English and Russian, and fails a paper file that sets a font size of its
  own or shrinks words to fit.
- `--menu` prints the menu: things to do and windows, no switch but Hear Them Talk.
