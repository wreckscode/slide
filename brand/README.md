# Slide: names, sign, colours

The one place that decides how Slide looks and what it is called. The folders beside it take their files from here.

## Names

| What | Name | Technical |
|---|---|---|
| The interface for World of Warcraft | **Slide UI**, in WoW Forever too | addon folder `SlideUI`, in `ui/` |
| The app on the PC that records arenas and battlegrounds and shows what to improve | **Slide Replay** | command, service, desktop file and data folder `slide-replay`, in `replay/` |
| The small addon the app needs from people without Slide UI | **Slide Replay Helper** | addon folder `SlideReplay`, in `replay/addon/` |
| The page on the phone that rings when a queue is ready, part of Slide Replay | **Slide Companion** | in `replay/phone/`; under the icon only "Slide" |
| All of it | **Slide** | |

"Slide" alone only where it is clear what is meant. Never "SlideUI" or "Slide-UI" in a text.

### What the projects share

Both sides rely on these, so nobody changes one alone. Until 0.6 Slide UI was Gatefall UI, and Slide Replay was Kill Window.

| Old | New |
|---|---|
| Addon `GatefallUI` | `SlideUI` |
| Its globals and frames `Gatefall…`, `GatefallUI…` | `SlideUI…` (`GatefallWindow` becomes `SlideUIWindow`): the whole prefix, since "Slide" alone is too common for a global name |
| Saved: `GatefallSettings`, `GatefallProfiles`, `GatefallStock`, `GatefallUIOptions`, `GatefallUIDB` | `SlideUISettings`, `SlideUIProfiles`, `SlideUIStock`, `SlideUIOptions`, `SlideUIDB` |
| Addon and global `GatefallBuilds`, written by the app once a day, read by Slide UI | `SlideBuilds`, both |
| Addon `KillWindowCompanion` | `SlideReplay` |
| Global `KillWindowCompanion` | `SlideReplay` |
| Saved: `KillWindowCompanionDB`, `KillWindowCompanionOptions` | `SlideReplayDB`, `SlideReplayOptions` |
| `Companion.lua`, the same file in both addons | `Replay.lua`, still the same file in both, a check compares them |
| `/gf`, `/gatefall` | `/slide`. The old ones keep working and are not mentioned |
| `/kwc`, `/killwindow` | `/slidereplay`. The old ones keep working and are not mentioned |
| `kill-window`, `KILL_WINDOW_…`, `~/.local/share/kill-window` | `slide-replay`, `SLIDE_REPLAY_…`, `~/.local/share/slide-replay` |
| Page `/kill-window` | `/slide-replay`, the old address leads there. Port 47810 stays |
| `wreckscode.github.io/gatefall-ui/` | `wreckscode.github.io/slide/`, nothing leads there from the old address |
| `wreckscode/gatefall-ui-issues` | The issues of `wreckscode/slide` |

Old names only stay where old settings and data are taken over.

## Sign

A white triangle, and in front of it a blue slide painted with one pull of the brush: steep at the top, running out at the foot, where the bristles fray. **It is one drawing for every size and every product.** No second version, no other number of triangles, no other angle.

| File | For |
|---|---|
| `sign.svg` | On dark, the usual one |
| `sign-on-light.svg` | On light |
| `sign-under.svg` | What the slide covers of the triangle. Only for a moving sign: the triangle is whole until the slide is painted over it |
| `sign-white.svg`, `sign-black.svg` | Where only one colour is possible |
| `icon.svg` | Icon in the tray, dock, start menu, on the desktop and in a browser tab: the sign alone, nothing behind it. A thin dark rim keeps it visible on light |
| `app.svg`, `app-full.svg` | Icon on phones, which want a back: with corners and without (for systems that cut it themselves) |
| `name….svg` | Sign with the name, painted with the same brush: "Slide" calm and white, the second word blue and running out. Each also `-on-light` |
| `name-ui-button.svg` | On a button that isn't ours, such as the red ones in the game's menu: larger words, and the dark rim |
| `stroke.svg` | The stroke alone |
| `sign-watercolour.svg` | A picture for a poster or a page header, never the logo |

`make.py` draws all of them, the letters too: `letters.py` holds the pulls of the brush for each. It needs shapely, fonttools and brotli. Leave a quarter of its width free around the sign. No glow, no shadow, no gradient, no frame.

## Colours

| Name | Colour | For |
|---|---|---|
| Blue | `#2f6bff` | The slide, buttons, what is on or chosen. White text on it has a contrast of 4 |
| Light blue | `#7fa6ff` | Blue text, thin lines and links on dark, hover: the blue itself is too dark there |
| Pale blue | `#a9c4ff` | The brightest step, focus rings |
| Deep blue | `#14296b` | Quiet areas behind something blue |
| White | `#f1f3f7` | The triangle, text |
| Soft | `#a9afba` | Second text |
| Paper, raised, edge | `#0e0f13`, `#1b1d22`, `#30343c` | Backs and rims |

Orange stays the enemy, gold stays "low" and "help". Neither is ever decoration. Nothing is told by colour alone.

## Type

- **The name** is painted, no font has these letters. Never typed out next to the sign.
- **Slide Brush** (`slide-brush.ttf`, `.woff2`, made by `make.py`): the same brush for the few words that lead somewhere: the tabs of Slide Replay, and in Slide UI the title of a page (`ns.headline`), never the headings below it. Never dates or anything that is read rather than seen, and never below 13 px. In Slide Replay only the tabs, everything below stays Manrope. Made from Archivo, so it is under the SIL Open Font License too.
- **Archivo, expanded, 800** (`archivo-expanded.woff2`, free licence): the headings of the website and the numbers of its steps. Nothing else.
- **Manrope**: everything else.

## How it feels

Flat, dark, calm, much space; and then one thing painted by hand. That contrast is the look. So the stroke or the big sign shows **once per view**: under the main heading, behind the tab you are on in Slide Replay, in the window of the first start. Never as a pattern, never on every button, and never on what is on the screen in a fight: there it stays as flat and quiet as it is.

### The website

Two pages for two products: the first one is Slide UI, `replay/` is Slide Replay. Slide Companion is a part of Slide Replay and a section on its page; `phone/` is the guide for adding a phone (`companion/` is what runs on it). They open with the thing itself, running; on the first one its parts can be pointed at. They stay short: what it is, how to get it, done. No lists of everything it can do.

`ui/help/` for Slide UI and `replay/help/` for Slide Replay answer the questions people get stuck on, one open at a time: two or three steps and the real window beside them. Every question has an address of its own, such as `ui/help/#macro`. `help/` and `ui/` only lead on to where the pages are. `report/` is where a mistake or a wish goes: the game packs version, class and its last errors behind the `#` of the address (`ns.report` in `ui/SlideUI/Errors.lua`, unpacked in `site/report.js`), so nothing of it is sent anywhere before somebody posts it. The help pages only grow when somebody really asked. Their pictures are `site/img/help-*.webp`.

The page is dark or light as the system has it, and the button in the bar turns it over. Neither is pure black or white, so the dark game never stands out of the page like a hole: dark is `#1c1d21` with text `#e4e6eb`, light is `#dadde2` with text `#1c1d21`. All colours stand once at the top of `site/style.css`.

- Our own names look the same everywhere on the page, in the bar, as a heading, in a text and on a button: `<span class="name">Slide <i>Replay</i></span>`.
- Clips stay below 2 MB and start once they are complete: GitHub delivers slowly at times.
- The bar at the top: the sign, then every product as a button of its own with its whole name, "Slide UI" and "Slide Replay", never one "Slide" for both. The one you are on lies on a quiet field, the other one steps back. A link to GitHub always has GitHub's own sign and the plain font, never the painted one.
- What it is and where to get it stands on the left, the running game beside it as a window with nothing on it. No empty strip beside a picture, no text on the game.
- Pictures of windows have a fine rim, small corners and one soft shadow.
- It shows the real thing: the running game, the running app with matches of nobody (`replay/tools/made_up.py`), cut-outs of them, the window as it comes up. No made-up controls to play with, no drawings of features.
- Where to get it stands once, as buttons with the sign of the place. Slide UI has CurseForge first, for Retail, and GitHub as the quiet one beside it, for WoW Forever, as long as CurseForge has it for Retail only. Slide Replay has GitHub twice, first for Linux, beside it for Windows as the quiet one.
- What is a beta or an alpha says so in a small white badge on the corner of its button.
- What to do comes as numbered steps, two to four.
- No cards, no rows of three, no icon before every line, no small pictures as decoration. A list is a list.
- Sentences say what it does. No slogans, no underlined word in a heading, one blue button on the whole page, the other one is quiet.
- The big pull of the brush behind the window of the first login is the one painted thing.

The sign takes up the idea of a painted blue slide in front of triangles. It is drawn from scratch: no covers, no lettering and no names of others anywhere near it.
