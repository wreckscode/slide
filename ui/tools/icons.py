"""Draws SlideUI/signs.tga, the icons of the settings, from Google's Material Symbols (Apache License 2.0).
The order is the list SIGNS in Theme.lua. Needs Pillow with raqm and the font (Arch: ttf-material-symbols-variable).
The GitHub mark comes from a Nerd Font (Arch: ttf-jetbrains-mono-nerd), the sign of Slide from ../brand."""
import math, pathlib, re
import brand
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

FONT = "/usr/share/fonts/TTF/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf"
MARKS = "/usr/share/fonts/TTF/JetBrainsMonoNerdFontPropo-Regular.ttf"
GLYPHS = dict(
    github="\uf408", names="title", number="tag", percent="percent", music="music_note",
    all_general="tune", all_pvp="swords", all_group="groups", all_world="explore", all_combat="bolt", all_screen="monitor",
    all_windows="window", all_bars="apps", all_frames="recent_actors",
    look="palette", calm="dark_mode", edit="grid_on", profiles="switch_account", share="share", game="settings", errors="bug_report",
    enemies="target", party="group", raid="groups_3", score="flag", match="timer", calls="campaign", builds="leaderboard",
    arena="visibility_off", sorting="ads_click", queue="hourglass_top", join="login", recording="videocam", phone="",
    needs="restaurant", learning="school",
    middle="filter_center_focus", denied="block", combat="sword_rose", procs="flash_on", health="favorite", resource="water_drop",
    pet="pets", lists="list",
    units="id_card", plates="badge", castbar="clock_loader_60", auras="shield", minimap="near_me", experience="trending_up",
    fps="speed", meter="bar_chart",
    windows="open_with", map="map", chat="chat", bags="backpack", tooltip="info", owned="inventory_2", auction="gavel",
    actionbars="smart_button", macros="keyboard", blocks="view_module", bars="opacity",
    everyday="auto_awesome", gear="checkroom", teleports="home", others="extension",
    search="search", move="drag_pan", eye="visibility", reload="refresh", sort="sort", close="close", dots="skull", play="play_arrow", check="check",
    professions="handyman", apart="auto_fix_high", nearby="radar",
    down="keyboard_arrow_down", won="trophy", lost="heart_broken", control="cyclone", guard="security", running="timelapse", about="info_i",
    crowd="crisis_alert", shuffle="shuffle", blitz="sports_score", two="counter_2", three="counter_3", power="power_settings_new",
    healer="", tank="", aggro="", friend="", calmed="", replay="", bnet="",
    far="arrow_range", clicks="mouse", talk="forum", quest="priority_high", film="movie", blur="blur_on", undo="undo", add="add", person="person", book="menu_book", talents="account_tree", scroll="history_edu", help="help", dungeon="castle", epic="fort", brawl="sports_mma", calendar="calendar_month", more="more_horiz", flight="raven", trash="delete", off="toggle_off", vendor="storefront", warband="warehouse", way="arrow_upward",
)
# The same icons once more in colour, below the white ones: {colour of the lines, colour of what they enclose}.
RED, ORANGE, YELLOW, GREEN, MINT, CYAN = "ff7b72", "ff9f45", "ffd23f", "7ddc6b", "4fe0b0", "45d6f0"
BLUE, INDIGO, VIOLET, PINK, WHITE, STEEL = "5aa9ff", "7c86ff", "b58bff", "ff7ac0", "f4f6fb", "9fb0c8"
COLORS = dict(
    all_general=(STEEL, BLUE), all_pvp=(WHITE, RED), all_group=(YELLOW, ORANGE), all_world=(WHITE, GREEN), all_combat=(YELLOW, ORANGE), all_screen=(WHITE, CYAN),
    all_windows=(WHITE, VIOLET), all_bars=(ORANGE, PINK), all_frames=(WHITE, BLUE),
    look=(WHITE, PINK), calm=(YELLOW, INDIGO), edit=(CYAN, BLUE), profiles=(WHITE, INDIGO), share=(MINT, GREEN), game=(WHITE, STEEL), errors=(WHITE, RED),
    enemies=(RED, ORANGE), party=(WHITE, BLUE), raid=(WHITE, MINT), score=(YELLOW, RED), match=(WHITE, ORANGE), calls=(YELLOW, ORANGE), builds=(YELLOW, ORANGE),
    arena=(STEEL, INDIGO), sorting=(CYAN, BLUE), queue=(YELLOW, ORANGE), join=(GREEN, MINT), recording=(WHITE, RED),
    needs=(ORANGE, YELLOW), learning=(WHITE, INDIGO), middle=(CYAN, WHITE), denied=(RED, ORANGE), combat=(WHITE, STEEL), procs=(YELLOW, ORANGE), health=(PINK, RED), dots=(WHITE, GREEN),
    resource=(CYAN, BLUE), pet=(ORANGE, YELLOW), lists=(MINT, CYAN), units=(WHITE, BLUE), plates=(WHITE, RED), castbar=(YELLOW, ORANGE), auras=(CYAN, INDIGO),
    minimap=(WHITE, GREEN), experience=(VIOLET, PINK), fps=(WHITE, GREEN), meter=(ORANGE, RED), windows=(VIOLET, BLUE), map=(YELLOW, GREEN), chat=(WHITE, MINT),
    bags=(YELLOW, ORANGE), tooltip=(WHITE, BLUE), owned=(WHITE, ORANGE), auction=(YELLOW, ORANGE), actionbars=(YELLOW, VIOLET), macros=(WHITE, STEEL),
    blocks=(CYAN, BLUE), bars=(CYAN, INDIGO), everyday=(YELLOW, PINK), gear=(CYAN, BLUE), teleports=(WHITE, ORANGE), others=(MINT, GREEN),
    won=(YELLOW, ORANGE), lost=(WHITE, RED), control=(VIOLET, PINK), guard=(WHITE, GREEN), running=(YELLOW, ORANGE), about=(WHITE, BLUE), crowd=(WHITE, RED),
    names=(WHITE, BLUE), number=(YELLOW, ORANGE), percent=(PINK, RED), music=(PINK, VIOLET),
    shuffle=(CYAN, BLUE), blitz=(YELLOW, ORANGE), two=(WHITE, VIOLET), three=(WHITE, PINK),
    search=(WHITE, BLUE), move=(CYAN, BLUE), eye=(WHITE, BLUE), professions=(ORANGE, STEEL), apart=(YELLOW, VIOLET), nearby=(GREEN, RED), vendor=(WHITE, GREEN), warband=(WHITE, VIOLET), clicks=(WHITE, CYAN),
    dungeon=(WHITE, VIOLET), calendar=(WHITE, RED), more=(WHITE, WHITE), flight=(WHITE, CYAN), epic=(WHITE, ORANGE), brawl=(WHITE, RED),
    help=(WHITE, BLUE), trash=(WHITE, RED), talk=(WHITE, MINT), quest=(YELLOW, ORANGE), film=(WHITE, VIOLET), blur=(CYAN, INDIGO),
)
PLAIN = "far down power reload sort close play check undo add off github person book talents scroll way".split() # only ever in white
CELL, ACROSS, DOWN = 64, 16, 8
root = pathlib.Path(__file__).resolve().parent.parent / "SlideUI"
order = re.search(r'local SIGNS = "([^"]+)"', (root / "Theme.lua").read_text()).group(1).split()
assert set(order) == set(GLYPHS) and len(order) == len(set(order)) <= ACROSS * DOWN, set(order) ^ set(GLYPHS)


def font(fill, weight):
    made = ImageFont.truetype(FONT, 58, layout_engine=ImageFont.Layout.RAQM)
    values = {b"Fill": fill, b"Grade": 0, b"Optical Size": 40, b"Weight": weight}
    made.set_variation_by_axes([values[axis["name"]] for axis in made.get_variation_axes()])
    return made


def draw(key, face, shift=None):
    if key == "github":
        face = ImageFont.truetype(MARKS, 62, layout_engine=ImageFont.Layout.RAQM)
    cell = Image.new("L", (CELL, CELL), 0)
    box = face.getbbox(GLYPHS[key], features=["liga"])
    assert box[2] - box[0] <= CELL, f"{key}: no such icon"
    ImageDraw.Draw(cell).text(((CELL - box[0] - box[2]) / 2, (CELL - box[1] - box[3]) / 2), GLYPHS[key], 255, face, features=["liga"])
    ink = cell.getbbox() # the font leaves room below, so the drawing itself is put in the middle
    shift = shift or (round((CELL - ink[0] - ink[2]) / 2), round((CELL - ink[1] - ink[3]) / 2))
    return ImageChops.offset(cell, *shift), shift


def rgb(color):
    return tuple(int(color[i:i + 2], 16) for i in (0, 2, 4))


# Drawn by hand, with a dark rim, as they stand on bars and on the world: (white one, coloured one).
def drawn(key):
    big = CELL * 8
    def at(*points):
        return [(x * 8, y * 8) for x, y in points]
    mask, color = Image.new("L", (big, big), 0), Image.new("RGBA", (big, big), (10, 12, 16, 0))
    white, paint = ImageDraw.Draw(mask), ImageDraw.Draw(color)
    dark = (10, 12, 16, 255)
    if key in ("healer", "tank"): # a shield with a plus, one in quarters
        shield = at((32, 2), (58, 11), (58, 30), (54, 42), (46, 52), (32, 62), (18, 52), (10, 42), (6, 30), (6, 11))
        inner = at((32, 7.5), (53, 14.5), (53, 30), (49.5, 39.5), (43, 47.5), (32, 55.5), (21, 47.5), (14.5, 39.5), (11, 30), (11, 14.5))
        paint.polygon(shield, dark)
        paint.polygon(inner, (*rgb("12b886" if key == "healer" else "2f7cf6"), 255))
        white.polygon(shield, 255)
        if key == "tank":
            for quarter in ((0, 0, 32, 30), (32, 30, 64, 64)):
                part = Image.new("L", (big, big), 0)
                ImageDraw.Draw(part).polygon(inner, 255)
                piece = Image.new("L", (big, big), 0)
                piece.paste(part.crop([v * 8 for v in quarter]), (quarter[0] * 8, quarter[1] * 8))
                color.paste((255, 255, 255, 255), mask=piece)
                mask.paste(0, mask=piece)
        for box in () if key == "tank" else ((26.5, 14, 37.5, 47), (15.5, 25, 48.5, 36)):
            paint.rounded_rectangle([v * 8 for v in box], 16, (255, 255, 255, 255))
            white.rounded_rectangle([v * 8 for v in box], 16, 0)
    elif key == "aggro": # three cuts of a claw: thick in the middle, a point at both ends
        def cut(x, short, rim):
            sides = [[], []]
            for i in range(25):
                bend = math.sin(math.pi * i / 24)
                y = 6 + short + (52 - 2 * short) * i / 24 + (-rim if i == 0 else rim if i == 24 else 0)
                for side, sign in zip(sides, (1, -1)):
                    side.append((x + 11 - 22 * i / 24 + 5 * bend + sign * (5.2 * bend ** 0.7 + rim * (0.55 + 0.45 * bend)), y))
            return at(*sides[0], *reversed(sides[1]))
        for rim, ink in ((3.6, dark), (0, (255, 255, 255, 255))):
            for x, short in ((15, 5), (31, 0), (47, 5)):
                paint.polygon(cut(x, short, rim), ink)
                white.polygon(cut(x, short, rim), 255)
    elif key == "friend": # a star
        def star(far, near):
            return [((32 + (far if i % 2 == 0 else near) * math.sin(i * math.pi / 5)) * 8, (34 - (far if i % 2 == 0 else near) * math.cos(i * math.pi / 5)) * 8) for i in range(10)]
        paint.polygon(star(33, 17), dark)
        paint.polygon(star(25, 12), (*rgb(YELLOW), 255))
        white.polygon(star(31, 15), 255)
    elif key == "bnet": # a friend on Battle.net, the game's own figure without its black box
        for ink, rim, gray in ((dark, 4, 255), ((*rgb("5cc4ff"), 255), 0, 255)):
            for brush, tint in ((paint, ink), (white, gray)):
                brush.ellipse([v * 8 for v in (20 - rim, 7 - rim, 44 + rim, 31 + rim)], tint)
                brush.rounded_rectangle([v * 8 for v in (9 - rim, 36 - rim, 55 + rim, 58 + rim)], (18 + rim) * 8, tint, corners=(True, True, False, False))
    elif key == "phone": # a ringing one, only lines: it stands beside text on the world
        def phone(fill):
            face = ImageFont.truetype(FONT, 50 * 8, layout_engine=ImageFont.Layout.RAQM)
            face.set_variation_by_axes([{b"Fill": fill, b"Grade": 0, b"Optical Size": 40, b"Weight": 600}[axis["name"]] for axis in face.get_variation_axes()])
            cell = Image.new("L", (big, big), 0)
            ImageDraw.Draw(cell).text((big / 2, big / 2), "vibration", 255, face, features=["liga"], anchor="mm")
            left, top, right, bottom = cell.getbbox()
            return ImageChops.offset(cell, round((big - left - right) / 2), round((big - top - bottom) / 2))
        lines = phone(0)
        whole = phone(1).resize((CELL * 2, CELL * 2)).filter(ImageFilter.MaxFilter(9)).resize((big, big), Image.LANCZOS)
        color.paste(dark, mask=whole)
        color.paste((*rgb(WHITE), 255), mask=lines)
        mask.paste(lines)
    elif key == "replay": # the sign of the brand, in colour with a dark rim: it stands in the chat too, on any ground
        shape = brand.picture("sign", CELL, CELL).getchannel("A")
        small = brand.picture("sign", CELL - 6, CELL - 6)
        colored = Image.new("RGBA", (CELL, CELL), (255, 255, 255, 0))
        colored.paste(small, (3, 3))
        rim = colored.getchannel("A").filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(0.8))
        ground = Image.new("RGBA", (CELL, CELL), dark)
        ground.putalpha(rim)
        return shape, Image.alpha_composite(ground, colored)
    else: # crossed swords, struck through
        swords, _ = draw("all_pvp", solid)
        swords = swords.resize((big, big), Image.LANCZOS)
        mask.paste(swords)
        color.paste((*rgb(STEEL), 255), mask=swords)
        for wide, ink, gray in ((13, (0, 0, 0, 0), 0), (6, (*rgb(GREEN), 255), 255)):
            paint.line(at((8, 8), (56, 56)), ink, wide * 8)
            white.line(at((8, 8), (56, 56)), gray, wide * 8)
    return mask.resize((CELL, CELL), Image.LANCZOS), color.resize((CELL, CELL), Image.LANCZOS)


solid, lines = font(1, 500), font(0, 500)
sheet = Image.new("RGBA", (ACROSS * CELL, 2 * DOWN * CELL), (255, 255, 255, 0))
fall = Image.linear_gradient("L").resize((CELL, CELL))
for i, key in enumerate(order):
    x, y = i % ACROSS * CELL, i // ACROSS * CELL
    if not GLYPHS[key]:
        shape, colored = drawn(key)
        white = Image.new("L", (CELL, CELL), 255)
        sheet.paste(Image.merge("RGBA", (white, white, white, shape)), (x, y))
        sheet.paste(colored, (x, y + DOWN * CELL))
        continue
    shape, shift = draw(key, solid)
    white = Image.new("L", (CELL, CELL), 255)
    sheet.paste(Image.merge("RGBA", (white, white, white, shape)), (x, y))
    if key not in COLORS:
        assert key in PLAIN, f"{key}: no colours"
        continue
    outline, inside = map(rgb, COLORS[key])
    rim, _ = draw(key, lines, shift)
    core = ImageChops.subtract(shape, rim)
    if sum(core.histogram()[128:]) > 150: # it encloses something: lines in one colour, the inside in the other
        color = Image.new("RGB", (CELL, CELL), outline)
        color.paste(Image.new("RGB", (CELL, CELL), inside), mask=core)
        shape = ImageChops.lighter(shape, rim)
    else: # only lines: from one into the other
        color = Image.composite(Image.new("RGB", (CELL, CELL), inside), Image.new("RGB", (CELL, CELL), outline), fall)
    sheet.paste(Image.merge("RGBA", (*color.split(), shape)), (x, y + DOWN * CELL))
sheet.save(root / "signs.tga")
