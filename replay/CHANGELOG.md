# What is new in Slide Replay

## Not released yet

- **A session as a film.** The play button beside a session in the list shows its heaviest mistakes one after another, a minute and a half at most, with a good play at the end. What went wrong stands below the video, so nothing of the game is covered.
- **Help** is a click away under the gear icon, and beside what is missing if nothing can be recorded.

## 0.8.9

Fixed:

- **Adding a phone works again.** The website moved to slide.wreckscode.com, and up to 0.8.8 the code to scan led to the old address, where nothing is any more. A phone you added before has to be added once more: gear icon, then "Add a phone".
- **Links in the app** lead to the new place on GitHub.

## 0.8.7

- **Slide Replay for Windows, as an alpha.** Scripts have tried it, nobody has used it on a real PC with WoW yet. Tell me how it goes.
- **WoW is found in more places,** such as Proton and Battle.net prefixes on a second drive. If another WoW runs than the one that was found, Slide Replay changes over to it by itself and says so.
- **The small addon is called Slide Replay Helper in the game,** so nobody takes it for the app. The first page now shows whether it is installed.
- **Slide UI and the small addon get along.** Both share their settings, and you can delete either one: the other goes on recording as before. A newer addon from CurseForge is never replaced with an older one.
- **It says so when Recording is off in WoW,** also with the small addon installed.
- **A queue pop in the moment the app starts** is no longer missed.
- **The map runs smoothly.** Players glide from place to place instead of jerking, also when they stand close together.
- **A spell shows once on the map.** A defensive you press pops up above you, where it stays while it works, and no longer beside you as well.
- **The map is free in fullscreen.** The controls stand below the video, and cover neither the map nor your action bars.

## 0.8.1

- **New: a first page** that shows where videos are saved, whether WoW was found, and the picture quality. Everything is filled in already. Whoever has used Slide Replay before never sees it.
- **You choose the folder for videos,** there or later under the gear icon. New ones go there, the others stay where they are and still play.
- **A disk that is off costs no video.** If the folder you chose is gone or takes no files, the app says so and saves videos in `~/Videos/WoW Arena` until it is back.
- **Short words at the top.** What keeps a match from being recorded stands there in a few words. A click on them opens the settings, with the whole sentence and what to do.

## 0.8.0

- **Fairer mistakes.** More than 800 of them were checked one by one against the combat log, and many rules changed. Crowd control on diminishing returns is no mistake where it saves a mate, holds their healer while somebody dies or leads into the next control. Bestial Wrath and other short cooldowns no longer count as thrown into a defensive. Nobody is told off for a last stand alone against all of them, for a trinket used to get a kill, or for a trap held until the stun for it is back.
- **Mistakes that were missing:** a healer who keeps the trinket in crowd control while a mate dies, Ultimate Penitence cast in front of a ready kick, Power Infusion on a mate with nothing up, a trap that catches the one you are killing. New is "Big cast not kicked": the hit somebody died right after, or the heal that saved the one you were killing, with your kick ready and in range.
- **Reasons that are right:** a kick that hit nothing because they stopped the cast is called a fake more often, and a kick into Penance counts as a kick. A kick that bounced off says what it hit, such as Precognition, and a trap thrown too late says how long after the stun.
- **New: Practise** (page Progress). Ten moments from your own videos, each stopped where you were under pressure and free to act: press a defensive, or hold it? Then it shows what happened. It needs a few videos of deaths and of moments you lived through.
- **Cooldowns go by talents:** how long yours and everybody else's really are, from talents, PvP talents and set. What a fight shortens says "at most".
- **The comparison with the best players** works again. murlok.io has a new site since 27 December, and Slide Replay could not read it any more.
- **All 40 specs are recognised** by their talents.
- **It starts** on systems without IPv6, and after a log that ends in the middle of a line because WoW crashed.
- **Safer:** other websites can't show the app inside their page or make it read what they send.
- To judge your older matches with all of this, run `slide-replay import` once. It reads the old combat logs again; videos, stars and notes stay.
