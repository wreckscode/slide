#!/usr/bin/env python3
"""Writes SlideUI/Places.lua: where the merchants, trainers and mailboxes of WoW Forever stand, which only Blizzard's servers know.
From ForeverDB (github.com/foreverfraddons/forever-db, GPL-3.0), new every day. Run it after a patch; places.py --check only says how
much would be different."""
import collections, json, math, os, re, sys, time, urllib.request, zipfile

SOURCE = "https://github.com/foreverfraddons/forever-db/releases/download/latest/tables.zip"
KEPT = os.path.expanduser("~/.cache/slide/forever-db.zip") # the last one that came, as the release is sometimes empty for a day
PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../SlideUI/Places.lua")
KINDS = "risab" # repairs, innkeeper, stable, auctions, bank
SIDES = {"A": 1, "H": 2, "AH": 0}
TOWN = 250 # yards: whose mailbox it is says the next of these who stands there

try:
    with urllib.request.urlopen(urllib.request.Request(SOURCE, headers={"User-Agent": "Mozilla/5.0"}), timeout=100) as answer:
        os.makedirs(os.path.dirname(KEPT), exist_ok=True)
        with open(KEPT + ".new", "wb") as out:
            out.write(answer.read())
    zipfile.ZipFile(KEPT + ".new").close()
    os.replace(KEPT + ".new", KEPT)
except (OSError, zipfile.BadZipFile) as error:
    if not os.path.exists(KEPT):
        sys.exit(f"ForeverDB has no data right now ({error}). Nothing is wrong with Slide, Places.lua stays as it is: try again tomorrow.")
    print(f"ForeverDB has no data right now ({error}), this is the copy of {time.strftime('%Y-%m-%d', time.localtime(os.path.getmtime(KEPT)))}")
pack = zipfile.ZipFile(KEPT)
def table(name):
    return json.loads(pack.read(next(one for one in pack.namelist() if one.endswith(f"/{name}.json") or one == f"{name}.json")))
names, serves, sides, spots, more = map(table, ("npc", "nsvc", "nfac", "spw", "spf"))
sold, items, effects, spells = map(table, ("vend", "item", "ieff", "spell"))

# What a character runs out of: food and water by what it says they do, arrows and bullets, each with the level of the best one, and
# the reagents Needs.lua asks for.
needs = open(os.path.join(os.path.dirname(PATH), "Needs.lua")).read()
reagents = set(re.findall(r"\d+", " ".join(re.findall(r"\{\{([\d, ]+)\}, \d+, \d+\}", needs[needs.index("local REAGENTS"):needs.index("local anchor")]))))
assert len(reagents) > 8, "the reagents in Needs.lua look different"
wares = collections.defaultdict(dict)
for item, sellers in sold.items():
    if item not in items:
        continue
    kind, sub, level = items[item][4], items[item][5], items[item][2]
    does = {spells.get(str(one[0]), {}).get("n") for one in effects.get(item) or []}
    what = "f" if "Food" in does else "w" if "Drink" in does else {2: "o", 3: "u"}.get(sub) if kind == 6 else None
    for npc in map(str, sellers):
        if item in reagents:
            wares[npc]["g" + item] = ""
        elif what:
            wares[npc][what] = max(wares[npc].get(what, 0), level)
TEACHES = {"Apprentice": 75, "Journeyman": 150, "Expert": 225, "Artisan": 300, "Master": 300}

lines, left = [], collections.Counter()
for npc in serves.keys() | wares.keys():
    does = serves.get(npc, "")
    kinds = [one for one in KINDS if one in does]
    title = (names.get(npc) or [0, ""])[1] or ""
    if "t" in does and npc in more["ClassTrainers"] and "Portal" not in title: # those teach mages no spells but portals
        kinds.append(f"c{more['ClassTrainers'][npc]}/{more['ClassTrainerCaps'].get(npc, 60)}")
    if "t" in does and npc in more["ProfessionTrainers"]:
        cap = TEACHES.get(title.split(" ")[0], 300)
        kinds.append(f"p{more['ProfessionTrainers'][npc]}/{cap}")
    kinds += [one + str(level) for one, level in sorted(wares.get(npc, {}).items())]
    if not kinds:
        continue
    places = [(row[0], row[i], row[i + 1]) for row in spots.get("c" + npc, []) if row[0] < 2 for i in range(1, len(row) - 1, 2)]
    if not places or npc not in names or npc not in sides:
        left["no place" if not places else "no name" if npc not in names else "no side"] += 1
        continue
    for continent, x, y in places:
        lines.append((continent, x, y, SIDES[sides[npc]], ",".join(kinds), re.sub(r"[:\n\"\\]", "", names[npc][0])))
stand = list(lines)
for box in more["Mailboxes"].values():
    if box["map"] < 2:
        x, y = round(box["x"]), round(box["y"])
        near = sorted((math.hypot(x - one[1], y - one[2]), one[3]) for one in stand if one[0] == box["map"])
        lines.append((box["map"], x, y, near[0][1] if near[0][0] < TOWN else 0, "m", "Mailbox"))
lines = sorted(set(":".join(map(str, one)) for one in lines))

counts = collections.Counter(kind[0] for one in lines for kind in one.split(":")[4].split(","))
print(len(lines), "places,", dict(counts), "left out:", dict(left))
assert all(counts[kind] > 20 for kind in KINDS + "cpmfwoug"), "that can't be all"
if "--check" in sys.argv:
    before = set(re.findall(r"^\d:.*$", open(PATH).read(), re.M))
    print(len(before ^ set(lines)), "lines differ from Places.lua")
    sys.exit()
with open(PATH, "w") as out:
    out.write("-- Made by tools/places.py, not by hand: who stands where in WoW Forever. The data is from ForeverDB\n"
              "-- (github.com/foreverfraddons/forever-db), GNU General Public License 3, which has it from QuestieDB, VMaNGOS, cMaNGOS,\n"
              "-- AllTheThings, Shortest Path Forever and players.\n"
              "-- continent:x:y:side (1 Alliance, 2 Horde, 0 both):what they do:name. r repairs, i inn, s stable, a auctions, b bank, m mailbox,\n"
              "-- c class and up to which level, p profession and up to which skill, f food, w water, o arrows, u bullets and the level of the best, g reagent.\nlocal _, ns = ...\nns.STANDS = [[\n" + "\n".join(lines) + "\n]]\n")
print(os.path.getsize(PATH) // 1024, "KB")
