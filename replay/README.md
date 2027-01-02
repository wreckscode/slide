<div align="center">

<picture><source media="(prefers-color-scheme: light)" srcset="../brand/name-replay-on-light.svg"><img src="../brand/name-replay.svg" width="420" alt="Slide Replay"></picture>

**Records every World of Warcraft arena match and battleground by itself and shows what decided it. A beta for Linux, an alpha for Windows.**

</div>

[Website](https://slide.wreckscode.com/replay/) · [Install](#install) · [What it shows](#what-it-shows) · [What counts as a mistake](#what-counts-as-a-mistake)

![A match from above: positions, cooldowns and health of everyone, and beside it what to work on](docs/match.webp)

Queue, play, look at the second screen. Slide Replay starts recording when the queue pops, cuts the video to the gates and reads the rest from the combat log. 2v2, 3v3, Solo Shuffle, Skirmish and battlegrounds, retail only.

- **It finds the mistakes for you:** the trinket that came too late, the defensive you died with, the control into immunity. Each one jumps to its moment.
- **It shows what works:** good plays, kill attempts, rating and mistakes from session to session.
- **It has a page for battlegrounds:** score and bases over time, how you died and what you still had, whom you killed.
- **It rings your phone** when a queue pops, with the seconds left to accept.
- **It stays yours:** videos, matches and notes never leave your computer.

## Install

### Linux

**[Download Slide Replay](https://github.com/wreckscode/slide/releases/latest/download/Slide-Replay-x86_64.AppImage)**, one file with everything in it. It needs a 64-bit Linux with systemd and PipeWire, and World of Warcraft (retail) running on it.

1. Make the file executable, in your file manager under Properties or with `chmod +x`, and open it. It sets itself up, starts with your desktop from then on, and opens its window. The download can be deleted afterwards.
2. The first time it shows where videos are saved, whether it found WoW, and the picture quality. Change what you like and click **Done**. If it didn't find WoW, start the game once or type in the folder.
3. Restart WoW once, so it finds the addon **Slide Replay Helper**. The addon keeps the combat log on in arenas and battlegrounds, writes down everyone's rating change and the score, and signals queue pops. `/slidereplay` opens its two switches. With [Slide UI](../ui) it is not needed: the same two switches are in its settings under PvP > Slide Replay app. With both, they share them, and either one can be deleted.
4. Under the gear icon, make a test recording while WoW runs. If your desktop asks what may be recorded, choose the screen with WoW. It asks only once.
5. Only the game is recorded. If you want Discord and your voice in the video too, switch that on there. Tell the others that you do: in many countries they have to agree.

Later you find Slide Replay in the app menu and as an icon in the bar. A right click on the icon has the settings and Quit; opening the app starts it again. With Brave, Chromium, Chrome, Vivaldi or Edge it gets a window of its own, otherwise a tab at <http://127.0.0.1:47810/slide-replay>.

A sign in the top bar says when there is a newer version. To update, download the newer file and open it. Your matches stay.

Tested on Arch with Hyprland and an NVIDIA card, where only the WoW window is recorded; on other desktops it is the whole screen. If something goes wrong on yours, [tell us](https://github.com/wreckscode/slide/issues).

<details>
<summary><b>If the file doesn't open, and how to remove it</b></summary>

Some systems have no FUSE, which such files need. Then start it once like this:

```sh
./Slide-Replay-x86_64.AppImage --appimage-extract-and-run
```

To remove it, and to keep your matches and videos:

```sh
systemctl --user disable --now slide-replay
```
```sh
rm -r ~/.local/share/slide-replay-app ~/.local/bin/slide-replay ~/.config/systemd/user/slide-replay.service ~/.local/share/applications/slide-replay.desktop ~/.local/share/icons/hicolor/scalable/apps/slide-replay.svg
```

Then delete the addon, the folder `_retail_/Interface/AddOns/SlideReplay` where WoW is. Your matches are in `~/.local/share/slide-replay`.

</details>

<details>
<summary><b>With the programs of your own system instead</b></summary>

It needs `gpu-screen-recorder`, `ffmpeg` and Python 3.12 or newer. `install.sh` names everything that is missing, on Arch with the command that installs it. Clone it to where it can stay, because what gets installed are links into this folder:

```sh
git clone https://github.com/wreckscode/slide.git
cd slide/replay
./install.sh
```

It says what is missing before it changes anything, and finds WoW in the usual places: a folder `Games`, other drives, and what Lutris, Steam, Heroic, Faugus and Bottles set up. If yours is somewhere else, tell it once:

```sh
WOW="/path/to/World of Warcraft/_retail_" ./install.sh
```

To update, run `git pull` and `./install.sh` again.

</details>

### Windows

**[Download Slide Replay for Windows](https://github.com/wreckscode/slide/releases/latest/download/Slide-Replay-Setup.exe)**, an alpha. Every version is installed and tried on Windows by a script, but nobody has used it on a real PC with a graphics card and WoW so far. [How to install it](docs/windows.md), and [tell me](https://github.com/wreckscode/slide/issues) how it goes.

<details>
<summary><b>Record only the WoW window</b></summary>

Wayland hands out a single window only through the desktop portal, which asks with a picker each time. `share-picker.sh` answers it without a click and leaves every other question to the usual picker. In a terminal `install.sh` offers to set it up on Hyprland (for the AppImage: `~/.local/share/slide-replay-app/install.sh`), as `custom_picker_binary` in `~/.config/hypr/xdph.conf`. If you have a picker of your own there, it stays; put the part between the comments of `share-picker.sh` at its beginning.

Without it, the desktop asks once and remembers the answer, if it can. "Whole screen" in the app is the other way.

</details>

<details>
<summary><b>Ratings, ranks and alts of the enemies</b></summary>

Ratings and ranks come from Blizzard's public character pages. With a free API client from <https://develop.battle.net> there is more: pictures of the characters, what you wore when you last logged out, alts, and for each player race, guild, realm, last season's rating, the best end of a season, Blitz, rated battlegrounds and arenas played. Put the client id and the client secret into `~/.local/share/slide-replay/blizzard-key`, a line each. Last season comes from Blizzard's ladders, about the best 5000 per bracket.

Alts are found by battle pets, which an account shares: the service collects every character of your region from the leaderboards of this and past seasons in the background. That takes one or two days the first time, and waits while a match is on.

</details>

## Slide Companion on your phone

![Three phones: pairing, the app when it is ready, and one that rings because a queue popped, with 34 seconds left](docs/phone.webp)

**Slide Companion** is the part of Slide Replay on your phone, Android or iPhone. It rings when a queue pops, says which one, and counts the seconds left to accept. It is a web page: no store, no account, nothing to install and no server of your own.

1. In Slide Replay, under the gear icon, choose which queues should ring and click **Add a phone**.
2. Scan the picture with the phone's camera. Slide Companion opens, with the code already in it.
3. Tap Pair and allow the notifications. A message arrives right away.

On an iPhone (iOS 16.4 or newer) there is one step in between: in Safari tap Share, then Add to Home Screen, open **Slide** there and type the code. Apple only gives notifications to pages on the Home Screen. On Android you can put it there too, but you don't have to.

Leave **Add a phone** open until then. The code works once, for 10 minutes at most.

From then on alerts arrive everywhere, also away from home. Under the gear icon each phone can be tested, switched off or removed. How loud it is and whether it gets through Do Not Disturb is set in the phone's own settings, under the notifications of Slide.

<details>
<summary><b>What happens while pairing, and what to do if it doesn't work</b></summary>

A web page can't reach your computer, so the phone hands over one message at a public mailbox: [ppng.io](https://ppng.io), a [Piping Server](https://github.com/nwtgck/piping-server). The message is locked with the code on your screen, and your computer only waits for it while **Add a phone** is open. Somebody else runs that mailbox for everybody, and nobody promises that it is always there.

If it isn't, the phone shows a text instead. Copy it, send it to your computer, for example in a message to yourself, and paste it below the code. It is the same message, so nobody on the way can read it either.

</details>

<details>
<summary><b>How the alerts work</b></summary>

An addon can't reach the network, and WoW writes its logs late. A screenshot is written at once, so the addon takes one with a small marker in the corner when a queue pops. Slide Replay reads and deletes it; your own screenshots stay. The marker also carries the seconds left to accept.

</details>

## What it shows

**Last match** is made for the second screen and shows the newest game, with Older and Newer (or the arrow keys) every other one too: mistakes, good plays and kill attempts of both teams, a score for play and one for gear per player, and the enemies with their ratings, past ranks and alts. Every round of a Solo Shuffle is judged like a match of its own. Lists start with what weighs most; numbers, damage meter and builds open below.

![The last match, a Solo Shuffle: what to work on, what to keep doing, and every round](docs/last.webp)

**Matches** plays the video over a timeline with everyone's health, cooldowns and crowd control. A map shows the match from above, next to the video or instead of it, and every button pressed pops up at its player. The list beside it keeps your characters and specs apart, each with its own score, and has the MMR of every match.

<details>
<summary><b>Everything in the player, with its keys</b></summary>

- Every mistake and kill attempt jumps to its moment. Mistakes and good plays also show up in the video as they happen (the warning sign or E turns that off), and C plays in slow motion and in a row of their own on the timeline.
- T unfolds the full timeline with everyone's crowd control and cooldowns.
- Under the video, one line per player shows health, crowd control with its time left, diminishing returns, and which cooldowns are ready at that moment (U hides them). Cooldown times are learned from your matches, so talents that shorten them or add charges count.
- Click one of those icons, or type a spell into the search under the three dots (S), to see on the timeline when it was pressed, on cooldown and sitting ready.
- Under the three dots are also a volume slider each for game and voices, the speed, and the video's folder.

</details>

**Battlegrounds** have a list of their own, one click above the one with the arenas: Blitz, rated and ordinary ones, with map, result, length and your rating change. The video runs from the gates to the end. Beside it are the score of both teams with who held which base, every death with who did it, how long you were gone and which of your defensives were still ready, your kills, assists and flags, and the scoreboard. Each of them jumps to its moment.

![A Blitz in Eye of the Storm: score, bases, deaths, kills and assists](docs/battleground.webp)

No rule for mistakes looks at them, as those are made for arenas, and Progress and Character are about arenas only. The combat log has only what happens near you; score, bases and scoreboard come from the addon, and WoW hands them over when you log out or type `/reload`. The result and your rating change are there at once. Battlegrounds from old combat logs have neither score nor result.

A video of half an hour takes a lot of room. Under the gear icon you see how much, can switch battlegrounds off, let videos move to another folder after a month or longer, for example on a larger, slower disk, and move all that are older than you say to the trash. Moved ones still play in the app. Those with a star stay where they are, and all matches and stats stay too. Nothing is deleted by itself.

**Progress** has rating and MMR, which mistakes get rarer from session to session and which come more often in losses, how often kill attempts work with the trinket up or down and by the health of the target, the teams you face, wins by match length and map, who dies first and who kills you.

![Rating, mistakes by session, sessions and teams](docs/progress.webp)

**Practise** is there against one mistake, "Died with something up". Ten moments from your own videos stop where you were under pressure and free to act: press a defensive, or hold it? Half of them ended in your death with one ready, in the other half you pressed nothing and lived. Afterwards the same count from your real matches shows whether such deaths get rarer, before and since your first go, and says so when there are too few to tell. The button is there once the matches you show have five of each on video.

**A session as a film.** The play button beside a session in the list shows its heaviest mistakes one after another, cut out of the videos, in a minute and a half at most, with one line each and a good play at the end. No kind and no round comes more than twice. Space stops it, the arrow keys go on and back, Enter opens the match at that second. Nothing is written to the disk.

**Character** compares your gear, gems, enchants, talents and stats with the best-rated players of your spec. It names the items to swap, which two stats to craft on them, and how close that brings your stats to theirs. Its review sums up the last 60 matches of you or a partner. Copy as text puts all of it into the clipboard, to send to a partner.

![A character, its partners and the review of the last 60 games](docs/gear.webp)

<sub>The names in the pictures are made up.</sub>

## What counts as a mistake

Slide Replay judges only what the combat log proves. The first six weigh double in the score; the last six are slips and weigh a third: in the recorded matches they happen as often in wins as in losses. Which mistakes are worth counting was checked against the rules of [ArenaCoach](https://arenacoach.gg/mistakes) and guides by Skill Capped and Icy Veins.

| Mistake | Counted when |
|---|---|
| Died with something up | The trinket or a defensive was ready and could be pressed before a death. A defensive counts if it was used that day or in half of the last matches. Not what came back in the last 2 seconds, and not alone against all of them |
| Mate died, external up | A defensive for others was ready and there were 2 seconds to press it before a teammate died. Pain Suppression, Guardian Spirit and Roar of Sacrifice can be pressed in a stun |
| Trinket too late | A burst was already running, someone was at 60% health or less for 1.5 seconds, and the trinket came 2.5 seconds or more after the control. For healers also a trinket kept in control as a mate died |
| No defensive in time | One was ready during a burst, there were 2 seconds to press it, and health fell to 35% or less |
| Out of your healer's sight | You died or fell to 35% health or less, and were out of your healer's sight for 3 of the 6 seconds before, with the healer free |
| CC up, healer off DR | Their healer could be controlled at full length and yours was ready, but you waited, in one piece: 6 seconds or more with Freezing Trap and the stun for it both ready, 12 with anything else. Not while they are below 60% health or you are below 50%, not around a control that was still immune, and for healers only while the whole team is at 70% or more |
| Defensive too late | It came at 35% health or less, after 2 seconds below half health and free to press it |
| Trinket wasted | It saved less than a second, or nobody was in danger. Not if a kick or control of yours landed right after it, someone of your team was at 40% health or less, or it was for a kill: an enemy at 45% or less, or at 80% with their healer in control |
| Big cast not kicked | Your kick was ready, in range and free to press for half a second, and the cast decided something: it took 15% or more of somebody's health within three seconds of their death, or gave as much back to the one you were killing at 35% or less, who then lived. Only casts that can be kicked, and healers with somebody at 35% heal |
| CC not stopped | A kick or stun was ready, in range and free to press (a stun needs 0.7 seconds and no spell of yours in between, and healers with somebody at 35% heal), and the control then held for a second or more on someone not held anyway. On a damage dealer at half length only during a burst. The same for Ultimate Penitence while it is cast. Not while Precognition or something else protects the caster, and not from behind a pillar, worked out from positions and the map |
| CC chain dropped | The control on their healer ran out during a burst with the target below 80% health, and someone free, in range and with the whole team above 40% (60% for healers) had another one ready, with the healer off DR. Not a trap after a fear, which lets them walk |
| CC not dispelled | A healer left magic control on a mate, with the dispel ready and 2 seconds free in one piece. Line of sight is no excuse. Not while someone is dying or an enemy is dead, and what lasts 3 seconds counts only if the mate was bursting or in danger |
| Healer ate avoidable CC | A cast of a second or more hit a healer with Fade, Grounding Totem, Nullifying Shroud, Holy Ward or Shadowmeld ready, and a mate was below 75% health |
| Mate left in CC | A damage dealer had Remove Curse for a Hex, or Blessing of Sanctuary for a healer's stun, silence or fear, ready and 2.5 seconds free. Not if the mate sat in something else as well |
| CC hit nobody | Crowd control around the player, like Psychic Scream or Shockwave, caught no one |
| Own CC broken | Damage pressed half a second or more after a control of your own team began ended it with 1.5 seconds or more left. Procs and automatic shots don't count, nor does the last enemy alive, or a mate's control on the target of a burst already running |
| Defensives overlapped | A second big one above 70% health while the first still ran for 3 seconds or more, or trinket and defensive for one cooldown. Healing for the whole group doesn't count |
| Defensive for nothing | Everyone was above 70%, nobody fell to 60% while it ran and no burst came within 5 seconds, or one for others went on yourself while a mate was at 40% health or less |
| Burst into defensive | A cooldown of a minute or more was pressed while the target had a big defensive running for at least 3 more seconds; Barkskin, Feint and Blessing of Sacrifice are none. Not if your team was bursting already, somebody else was losing more health or the target was at half health |
| Trap missed | It caught nobody, someone walked into it more than 4 seconds later, or it caught the one you were killing and your team broke it. Not if what stopped it came less than half a second before the throw, or the healer got away out of the control it was thrown into |
| Power Infusion wasted | On a mate with nothing up whose cooldown came 12 to 45 seconds later, or with less than 3 seconds of it left |
| Big cooldown held back | 15 seconds ready while free to press it, or no first use within 30 seconds after the teams met. Power Infusion only if a mate's cooldown went without it, Bestial Wrath only while you were attacking with the pet alive |
| Nothing pressed | 8 seconds or more without a spell, with an enemy in range who is not immune. Only for you |
| Kick hit no cast | The kick interrupted nothing. A Silence that landed did its job, and so did a kick into Penance, which the log leaves out. Not if a mate was a moment faster |
| CC overlapped | The control already running half a second before the press or the start of its cast had 1.5 seconds or more left. Not for control around you that caught someone else too, nor a trap into the end of a stun, nor while one of you is at 40% health or less |
| CC into DR | The target was on diminishing returns half a second before the press, and half a control was worth nothing: nobody was about to die on either side, it caught no one else at full length, and no full control followed |
| CC into immunity | The target was immune half a second before the press, a second for buffs, or a totem took it. Never for control that waits on the ground, like Binding Shot: anyone can walk out of it later. The reason is always named: the spell that was up, whose control used up the DR, or the control they were already in. If the log has none, it says so |
| Hit into immunity | Two or more presses at someone in an immunity, three in Evasion or Die by the Sword, that had been up for 1.5 seconds, or a slow spell into Spell Reflection. What only hits whoever stands around doesn't count |
| CC held back | An instant control stayed ready for 60 seconds free to press it, counted from when the teams met, and their healer was in reach, in sight and off DR for 10 of them |

Each press gets one verdict: several mistakes in one are the weightiest of them, and a slip that worked out is a good play. Nothing counts after your own death. Whether a spell was ready goes by the cooldown players really have with their talents, learned from your matches.

The score also counts what went well. Good kicks and avoided crowd control weigh the most:

| Good play | Counted when |
|---|---|
| Good kick | It stopped crowd control, a big cooldown, or a healer's cast while someone on their team was at 45% health or less |
| CC avoided | A stun, incapacitate or disorient did nothing because of Phase Shift, Precognition, Cloak of Shadows, Grounding Totem and the like, or its cast was lost to Shadowmeld or Vanish. Casts stopped by a pillar count too, worked out from positions and the map |
| Less time in CC | Compared with players of the same spec in your matches, and more important for healers |

The gear score starts at 10 and loses points for PvP item level below the highest seen lately, for items, enchants and gems the best players of the spec would change, and for a different split of stats.

## Privacy

Videos, matches and notes stay on your computer, and the app answers on `127.0.0.1` only. These sites are asked for something:

| Site | For | What it gets |
|---|---|---|
| Wowhead | Icons, names, tooltips and the art of the talent window | Ids of spells, items, gems and enchants |
| Raidbots | Talents, enchants and sockets | Nothing about you |
| murlok.io | Builds of the best players, once a day | Spec and bracket |
| wowarenalogs.com | Who dies when a comp loses and what a spec usually does at a rating: public files, every few days. Its match search is only linked, never read | Nothing |
| Blizzard | Ratings, ranks, pictures, your gear and alts | Names and realms of the players in your matches |
| The push service of a paired phone's browser: Google, Apple or Mozilla | Queue pops | A message only the phone can read |
| ppng.io, a public mailbox run by somebody else | Adding a phone, only while that is open | A message locked with the code on your screen, and the internet addresses of your computer and the phone |
| GitHub, where the page of Slide Companion lies | Opening the app on the phone | The phone's internet address |
| GitHub's list of releases, once a day | Whether there is a newer version | Nothing about you |

## Good to know

| Command | What it does |
|---|---|
| `slide-replay import` | Rebuilds all stats from the old combat logs; videos, stars and notes stay |
| `slide-replay icons` | Fetches missing spell icons |
| `slide-replay builds` | Writes what the best players of your classes wear and choose into WoW, for Slide UI. Happens by itself while the app runs |

| Folder | Content |
|---|---|
| `~/Videos/WoW Arena` | Videos of arenas and battlegrounds, unless you chose another folder. They are never deleted automatically |
| `~/.local/share/slide-replay` | Matches, notes, settings and everything fetched. The file `wow` in it says where WoW is |

- Your own rating change comes right after the match, through a marked screenshot that is deleted at once. WoW saves those of the others on logout or `/reload`.
- The folder for videos can be changed under the gear icon at any time. New ones go there, the others stay where they are and still play. If the folder is gone, for example because its disk is off, the app says so and saves videos in `~/Videos/WoW Arena` until it is back.
- A restart of the service during a match costs a part of its video, not the match.

## Something wrong, or missing?

[Tell it here](https://github.com/wreckscode/slide/issues), in English or German. It helps most if you say what you did and add what `journalctl --user -u slide-replay -n 50` prints. Everything there is public, so cover the names of other players.

## Working on it

`tools/test.sh` runs every check in a few seconds and needs `luajit` and `node`. The rules for mistakes, good plays and the score are in `app/rules.js`; each has a made-up match in `tools/test_rules.mjs` where it has to speak up and one where it has to stay quiet. `node tools/compare.mjs` shows what a change to the rules changes in your own matches, compared with the last commit.

To try changes without touching your data, set `SLIDE_REPLAY_LOGS`, `SLIDE_REPLAY_VIDEOS`, `SLIDE_REPLAY_DATA`, `SLIDE_REPLAY_PORT`, `SLIDE_REPLAY_COMPANION` (the page of the phone app) and `SLIDE_REPLAY_MAILBOX`.

| File | Content |
|---|---|
| `tools/appimage.sh` | Packs the AppImage out of the packages of Arch Linux, in [the workflow](../.github/workflows/release.yml) that a tag `v*` starts. `tools/test_appimage.sh` tries every program in it on other systems |
| `windows` | Everything only Windows needs. `system.py` is what the app asks Windows for, `capture.cpp` the recorder that brings picture and sound to FFmpeg, `start.cpp` the program that starts the app, `setup.iss` the installer. `tools/windows.py` packs all of it, `tools/test_windows.py` tries it on a real Windows |
| `app/spells.json` | Crowd control, cooldowns and kicks. After a patch, `tools/spells.py` makes the cooldowns and kicks anew from the game's own tables on [wago.tools](https://wago.tools) and says what changed |
| `app/cooldowns.json` | What each talent, PvP talent, spec and set bonus does to cooldowns, charges and lengths, so that the rules go by what a player really had. Made by `tools/cooldowns.py`; with `--check` it compares the file with your own arenas |
| `app/specs.json` | Which spell belongs to which spec, as the combat log of a battleground doesn't name them. Made by `tools/specs.py` |
| `app/maps` | The arenas from above, drawn out of the installed game by `tools/arenas.py` |
| `phone` | Slide Companion, plain files that the website serves. The address of the mailbox stands in `phone/pairing.js` and in `slide-replay`, and both have to name the same one |
| `../brand` | Sign and names, shared with Slide UI and the website. `tools/signs.sh` draws every icon from them |

## Licence and credits

Slide Replay is free software under the [GPL 3.0](../LICENSE). Some things in it come from others:

- The AppImage contains unchanged programs and libraries of Arch Linux, among them [GPU Screen Recorder](https://git.dec05eba.com/gpu-screen-recorder/about/), [FFmpeg](https://ffmpeg.org) and [DeepFilterNet](https://github.com/Rikorose/DeepFilterNet). Its folder `licenses` names all of them with their versions, licences and sources.
- The installer for Windows contains the unchanged programs [Python](https://www.python.org), [FFmpeg](https://ffmpeg.org) as [built by gyan.dev](https://www.gyan.dev/ffmpeg/builds/) and [DeepFilterNet](https://github.com/Rikorose/DeepFilterNet), and the Python packages cryptography, cffi, pycparser, segno and certifi. Its folder `licenses` names them in the same way.
- The typeface [Manrope](https://github.com/sharanda/manrope), and [Archivo](https://github.com/Omnibus-Type/Archivo) for the letters of the names, both under the SIL Open Font License ([Manrope](licenses/Manrope.txt), [Archivo](licenses/Archivo.txt)).
- The list of crowd control from [sArena Reloaded](https://github.com/Bodify/sArena_Reloaded) ([MIT](licenses/sArena.txt)).
- Which mistakes are worth counting was checked against [ArenaCoach](https://arenacoach.gg/mistakes) and guides by Skill Capped and Icy Veins.

World of Warcraft and its pictures belong to Blizzard Entertainment. In this repository these are the arenas from above, the pictures of the ranks and the frames of the talent window. The licence above does not cover them ([more](licenses/Blizzard.txt)). Slide Replay is a fan project and not connected with Blizzard.
