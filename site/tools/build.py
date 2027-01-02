"""Writes the pages: index.html out of page.html, replay/index.html out of replay.html, phone/index.html out of phone.html,
ui/help/index.html out of help.html, report/index.html out of report.html, replay/help/index.html out of replay-help.html. Run after changing one of them or SCENES.
The version and size of the download are written in by pages.sh.
A new scene of the game is a 2560x1440 picture tools/<key>.png and an entry in SCENES, its parts are cut out here; the buttons to switch
come with the second one. The pictures of Slide Replay are made by app.py."""
import re
from html import escape
from pathlib import Path
from PIL import Image, ImageFilter

ROOT = Path(__file__).parent.parent
WIDTH, HEIGHT = 2560, 1440
# key: (part of the picture), growth, (middle once grown), side of the text, name, text
ARENA = {
    "plate": ((820, 195, 1335, 355), 2.4, (960, 430), "right", "Nameplates",
             "One look at an enemy is enough: crowd control and big cooldowns on top, its cast and your own debuffs below."),
    "team": ((366, 466, 780, 746), 2, (620, 640), "right", "Party frames",
             "You at the top, or your healer, or any order you like. Trinkets count down on the left, running cooldowns on the right."),
    "enemies": ((1595, 470, 2195, 785), 2, (1720, 640), "left", "Arena frames",
             "You choose whether their healer is 1, 2 or 3, and it stays that way in every arena. Your macros follow. The icons on the left count down diminishing returns."),
    "mates": ((1335, 345, 1465, 530), 3, (1500, 760), "right", "Your team in the world",
             "No health bars over your own team. Class, mark and a cross for the healer are enough to find them, the rest is on the party frames."),
    "running": ((1206, 1038, 1354, 1120), 4, (1280, 960), "right", "Your cooldowns",
                "How long your burst still lasts, right where you look. When it is over, the icon is gone."),
    "proc": ((1216, 806, 1346, 916), 4, (1280, 720), "right", "Procs",
             "A spell that is worth pressing right now lights up big below your character, so you don't have to watch your bars for it. You choose which ones do."),
    "bars": ((980, 1138, 1580, 1370), 2, (1280, 1130), "right", "Action bars",
             "A small sign shows who a macro hits: mouseover, focus, a team mate, or enemy 1, 2 and 3. Charges are small lines."),
    "match": ((1018, 18, 1544, 72), 3, (1280, 250), "below", "Arena info",
             "Rounds won and lost, dampening, and the time until Shadow Sight. No window to open for it."),
    "buffs": ((1945, 18, 2545, 318), 1.7, (1950, 350), "below", "Buffs and debuffs",
             "Debuffs have a red rim and a row of their own. During a round they step back, until you point at their corner."),
    "clock": ((22, 20, 330, 68), 3, (500, 110), "below", "FPS and time",
              "Point at it for the queue buttons. One click, and your waiting time stands right below."),
}
WORLD = {
    "plate": ((1186, 326, 1634, 436), 2.6, (1230, 520), "below", "Nameplates",
              "Your debuffs with the time they have left, and arrows on the one you are fighting. Quest targets have a mark of their own."),
    "queue": ((22, 22, 486, 134), 2.2, (560, 220), "right", "Queue",
              "How long you wait and how long it usually takes. You keep playing, and the window stays closed."),
    "target": ((1553, 804, 2044, 916), 2, (1500, 760), "below", "Target",
               "Health, cast and your debuffs. Beside it stands whom it attacks, here your own pet."),
    "you": ((657, 842, 1003, 936), 2.4, (760, 720), "right", "You",
            "Crossed swords in place of your name: you are in combat. The thin bar below is your pet."),
    "ring": ((1738, 586, 1842, 684), 4, (1500, 640), "right", "Cursor ring",
             "Never lose the mouse in a fight. Shake it, and a big ring shows where it is."),
    "buffs": ((1790, 16, 2544, 282), 1.8, (1800, 290), "below", "Buffs and minimap",
              "Side by side in one corner. The buttons around the map show when you point at it."),
}
# key: (name on the button, what the picture shows, its parts)
SCENES = {
    "arena": ("Arena", "A Solo Shuffle round with Slide UI: team on the left, enemies on the right, action bars in the middle", ARENA),
    "world": ("Open world", "Fighting a hawkstrider in the open world with Slide UI, while a Solo Shuffle queue runs in the corner", WORLD),
}


def percent(value, whole):
    return f"{value / whole * 100:.3f}%"


def place(box):
    left, top, right, bottom = box
    return f"left:{percent(left, WIDTH)};top:{percent(top, HEIGHT)};width:{percent(right - left, WIDTH)};height:{percent(bottom - top, HEIGHT)}"


def cut(picture, scene, key, box):
    part = picture.crop(box)
    part = part.resize((part.width * 2, part.height * 2), Image.LANCZOS)
    part.filter(ImageFilter.UnsharpMask(1.4, 60, 2)).save(ROOT / f"img/{scene}-{key}.webp", quality=90, method=6)


def part(up, scene, key, box, growth, middle, side, name, text):
    left, top, right, bottom = box
    x, y = middle
    width, height = right - left, bottom - top
    grown = (x - width * growth / 2, y - height * growth / 2, x + width * growth / 2, y + height * growth / 2)
    assert grown[0] >= 0 and grown[1] >= 0 and grown[2] <= WIDTH and grown[3] <= HEIGHT, key
    beside = {
        "right": f"left:{percent(grown[2] + 34, WIDTH)};top:{percent(grown[1], HEIGHT)}",
        "left": f"right:{percent(WIDTH - grown[0] + 34, WIDTH)};top:{percent(grown[1], HEIGHT)}",
        "below": f"left:{percent(grown[0], WIDTH)};top:{percent(grown[3] + 30, HEIGHT)}",
    }[side]
    spot = place(box)
    move = f"--grow:{growth};--x:{percent(x - (left + right) / 2, width)};--y:{percent(y - (top + bottom) / 2, height)}"
    return f"""          <li class="part">
            <button class="part__spot" style="{spot}" aria-describedby="{scene}-{key}"><span class="hidden">{escape(name)}</span></button>
            <img class="part__lens" style="{spot};{move}" src="{up}img/{scene}-{key}.webp" width="{width * 2}" height="{height * 2}" alt="">
            <div class="part__text" style="{beside}" id="{scene}-{key}"><h2>{escape(name)}</h2><p>{escape(text)}</p></div>
          </li>"""


def card(picture, sign, size, lines, file):
    """What a link to a page shows in Discord and the like: its first view, and the name in the corner that fades into the page."""
    from subprocess import run
    from tempfile import TemporaryDirectory
    with TemporaryDirectory() as folder:
        folder = Path(folder)
        picture.resize((1200, 675), Image.LANCZOS).crop((0, 0, 1200, 630)).save(folder / "view.png")
        name = (ROOT / f"../brand/{sign}.svg").read_text()
        name = name[name.index("<svg"):].replace("<svg", '<svg x="40" y="398"', 1)
        name = re.sub(r' width="[^"]*"| height="[^"]*"', "", name[:name.index(">")]).replace("<svg", '<svg width="%d" height="%d"' % size, 1) + name[name.index(">"):]
        text = "".join(f'<text x="46" y="{530 + 40 * at}">{line}</text>' for at, line in enumerate(lines))
        (folder / "card.svg").write_text(f"""<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1200" height="630">
<defs><linearGradient id="up" x1="0" y1="1" x2="0" y2="0"><stop offset="0.6" stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>
<linearGradient id="on"><stop offset="0.72" stop-color="#1c1d21"/><stop offset="1" stop-color="#1c1d21" stop-opacity="0"/></linearGradient>
<mask id="fade"><rect y="300" width="560" height="330" fill="url(#up)"/></mask></defs>
<image width="1200" height="630" xlink:href="view.png"/><rect y="300" width="560" height="330" fill="url(#on)" mask="url(#fade)"/>{name}
<g font-family="Manrope" fill="#e4e6eb" font-size="30" font-weight="600">{text}</g></svg>""")
        run(["rsvg-convert", folder / "card.svg", "-o", folder / "card.png"], check=True)
        Image.open(folder / "card.png").convert("RGB").save(ROOT / f"img/{file}.jpg", quality=88)


def phones():
    """The two for the guide, out of the picture for GitHub that ../replay/tools/phones.py draws."""
    for key, left in {"pair": 6, "ready": 559}.items():
        Image.open(ROOT / "../replay/docs/phone.webp").crop((left, 7, left + 496, 987)).save(ROOT / f"img/phone-{key}.webp", quality=90, method=6)


def sign():
    """The sign for the bar at the top. The slide is a part of its own, so it can be pulled again over the triangle."""
    drawn = (ROOT / "../brand/sign.svg").read_text()
    under = re.search(r'<path d="([^"]+)"', (ROOT / "../brand/sign-under.svg").read_text())[1]
    parts = [f'<path{" class=\'lane\'" if fill == "#2f6bff" else ""} d="{line}"/>' for line, fill in re.findall(r'<path d="([^"]+)" fill="(#[^"]+)"', drawn)]
    parts.insert(1, f'<path class="under" d="{under}"/>')
    return '<svg viewBox="0 0 64 64" aria-hidden="true">' + "".join(parts) + "</svg>"


def write(page, to, scenes, up=""):
    """scenes: key: (name on the button, what the picture shows, its parts)"""
    lists, buttons = [], []
    for number, (scene, (label, alt, parts)) in enumerate(scenes.items()):
        items = [part(up, scene, key, *values) for key, values in parts.items()]
        if number:
            items.insert(0, f"""          <li class="scene__picture"><img src="{up}img/{scene}.webp" width="{WIDTH}" height="{HEIGHT}" loading="lazy" alt="{escape(alt)}"></li>""")
        lists.append(f"""        <ul class="scene" id="scene-{scene}"{" hidden" if number else ""}>\n""" + "\n".join(items) + "\n        </ul>")
        buttons.append(f'<button type="button" aria-pressed="{"false" if number else "true"}" data-scene="scene-{scene}">{escape(label)}</button>')
    text = (ROOT / "tools" / page).read_text()
    for mark, value in {"scenes": "\n".join(lists), "switch": f'<div class="scenes" role="group" aria-label="Scene">{"".join(buttons)}</div>',
                        "alt": escape(next(iter(scenes.values()))[1]) if scenes else "", "sign": sign()}.items():
        text = text.replace(f"<!-- {mark} -->", value)
    (ROOT / to).parent.mkdir(parents=True, exist_ok=True)
    (ROOT / to).write_text(text)


for scene, (label, alt, parts) in SCENES.items():
    picture = Image.open(ROOT / f"tools/{scene}.png").convert("RGB")
    for key, values in parts.items():
        cut(picture, scene, key, values[0])
    picture.save(ROOT / f"img/{scene}.webp", quality=82 if scene == "arena" else 88, method=6)
    if scene == "arena":
        picture.resize((1600, 900), Image.LANCZOS).save(ROOT / "img/arena-small.webp", quality=82, method=6)
        card(picture, "name-ui", (279, 78), ("Your whole WoW interface", "in one addon"), "card")
card(Image.open(ROOT / "../replay/docs/match.webp").convert("RGB"), "name-replay", (392, 78), ("Records your arenas and", "shows your mistakes"), "card-replay")

phones()
write("page.html", "index.html", SCENES)
write("replay.html", "replay/index.html", {}, "../")
write("phone.html", "phone/index.html", {}, "../")
write("help.html", "ui/help/index.html", {}, "../../")
write("replay-help.html", "replay/help/index.html", {}, "../../")
write("report.html", "report/index.html", {}, "../")
