#!/usr/bin/env python3
"""
Generates the bundled, offline game content for Screw Word Quest:

  * ScrewWordQuest/Resources/Levels/levels.json   – 100 data-driven levels
  * ScrewWordQuest/Resources/Dictionary/words.txt – offline English dictionary

Run from the project root:  python3 tools/generate_content.py
The output is deterministic (fixed seeds), so re-running produces identical files.
"""
import json
import math
import os
import random

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "ScrewWordQuest", "Resources")

# Curated, family-friendly common words used as puzzle targets.
TARGETS = {
    3: """ant arm art axe bag bat bed bee bin bow box bud bug bus cab cap car cat cow cup cut day den dig dog dot dry
          ear egg elf end eye fan fig fin fit fix fly fog fox fun gap gem gum hat hen hop hot hug ice ink jam jar jet
          jog joy key kid kit lab lap leg lid lip log lot low map mat mix mop mud mug net new nod nut oak oar oil old
          one owl pad pan paw pen pet pie pig pin pit pot pup ram rat ray red rib rod row rub rug run saw sea set sew
          sip sit six sky sun tag tan tap tea ten tin tip toe top toy tub two van vet wax web wet wig win yak yam zip zoo""",
    4: """bake ball band bank bark barn beam bell bird boat bolt bone book boot bowl cake calm camp card cart cave chip
          city clay coat coin cold cook corn crab crow dark deer desk dice dish dive door dove drum duck dust farm fern
          fire fish flag foam fork frog gate gear gift glow goat gold golf grip hand harp heat hill home hook horn idea
          iron jump kite king knot lamp lane leaf lion lock loom mask milk mint moon nail nest note oven palm park path
          pear pine pipe plum pond pool rain ring road rock roof rope rose ruby rust sail salt sand seed ship shoe silk
          sing snow soap sock song star stem tent tile tool tree tune vase wave wind wing wire wolf wood yarn zinc""",
    5: """apple beach bench berry blade board brick brush cabin candy chain chair chalk charm cliff cloud clock coral
          crane crown dance dream drill eagle earth feast field flame flute frost fruit ghost glass globe grape grass
          heart honey horse house jelly jewel juice knife lemon light magic maple melon metal mouse music ocean olive
          onion otter paint panda paper peach pearl piano pilot plane plant plate queen quilt radio raven river rivet
          robin salad scarf screw shell sheep shore skate smile snake spark spice spoon steel stone storm sugar swing
          table tiger toast torch tower train treat tulip whale wheat wheel world""",
    6: """anchor animal banana basket breeze bridge button candle carrot castle cheese cherry circle copper cotton
          dragon engine flower forest frozen garden gentle ginger guitar hammer harbor island jacket jungle kettle
          ladder lizard magnet marble meadow mirror monkey nickel orange oyster parrot pencil pepper pickle picnic
          planet pocket puzzle rabbit rocket saddle silver socket spring stream summer sunset tomato turtle velvet
          violin walnut window winter wizard wrench yellow""",
    7: """balloon blanket blossom cabinet captain cartoon chimney compass crystal diamond dolphin feather gallery
          giraffe harvest journey kitchen lantern library machine mailbox monster morning mustard mystery octopus
          orchard pancake panther peacock penguin pumpkin quarter rainbow sparrow station sunrise teacher thunder
          trumpet unicorn volcano weather whistle""",
}
TARGETS = {k: sorted(set(v.upper().split())) for k, v in TARGETS.items()}


def tier(level):
    if level <= 10:
        return "beginner"
    if level <= 30:
        return "easy"
    if level <= 60:
        return "medium"
    if level <= 80:
        return "hard"
    return "expert"


def params(level, rng):
    """Difficulty curve: word count, word lengths, locks, tight screws, move limits."""
    t = tier(level)
    if t == "beginner":
        lengths = [3, 3] if level <= 5 else [3, 4]
        return dict(lengths=lengths, locked=0, tight=0.0, three_turn=0.0, limit=None, base=10)
    if t == "easy":
        lengths = [3, 3, 4] if level <= 20 else [3, 4, 4]
        locked = 1 if level >= 16 else 0
        tight = 0.12 if level >= 21 else 0.0
        limit = 0.65 if level % 5 == 0 else None
        return dict(lengths=lengths, locked=locked, tight=tight, three_turn=0.0, limit=limit, base=12)
    if t == "medium":
        n = 3 if level <= 45 else 4
        lengths = [rng.choice([4, 5]) for _ in range(n)]
        return dict(lengths=lengths, locked=1 if level <= 45 else 2, tight=0.2, three_turn=0.0,
                    limit=0.5 if level % 3 == 0 else None, base=15)
    if t == "hard":
        n = 4 if level <= 70 else 5
        lengths = [rng.choice([4, 5, 5, 6]) for _ in range(n)]
        return dict(lengths=lengths, locked=2 if level <= 70 else 3, tight=0.28, three_turn=0.06,
                    limit=0.4 if level % 2 == 0 else None, base=20)
    n = 5 if level <= 90 else 6
    lengths = [rng.choice([5, 5, 6, 6, 7]) for _ in range(n)]
    while sum(lengths) > 36:
        i = lengths.index(max(lengths))
        lengths[i] -= 1
    return dict(lengths=lengths, locked=n - 2, tight=0.32, three_turn=0.1,
                limit=None if level % 4 == 0 else 0.32, base=25)


usage = {}


def pick_words(lengths, rng, used_sets):
    for _attempt in range(500):
        chosen = []
        for ln in lengths:
            pool = [w for w in TARGETS[ln] if w not in chosen]
            rng.shuffle(pool)
            pool.sort(key=lambda w: usage.get(w, 0))
            # take one of the least-used candidates
            cand = pool[: max(3, len(pool) // 6)]
            chosen.append(rng.choice(cand))
        # no word may be a prefix of another (auto-complete would trigger early)
        bad = any(a != b and b.startswith(a) for a in chosen for b in chosen)
        key = frozenset(chosen)
        if not bad and key not in used_sets:
            for w in chosen:
                usage[w] = usage.get(w, 0) + 1
            used_sets.add(key)
            return chosen
    raise RuntimeError("could not pick words")


def build_level(level, used_sets):
    rng = random.Random(9000 + level * 7919)
    p = params(level, rng)
    words = pick_words(p["lengths"], rng, used_sets)
    # Shorter words first: they are solved first and unlock the rest.
    words.sort(key=len)

    letters = []  # (letter, lock threshold)
    n = len(words)
    first_locked = n - p["locked"]
    for i, w in enumerate(words):
        lock = 0 if i < first_locked else (i - first_locked + 1)
        for ch in w:
            letters.append((ch, lock))

    total = len(letters)
    cols = 3 if total <= 6 else 4 if total <= 12 else 5 if total <= 20 else 6
    rows = math.ceil(total / cols)
    if cols * rows - total < 1 and total > 6:
        rows += 1  # leave at least one empty hole for a natural look
    cells = [(c, r) for r in range(rows) for c in range(cols)]
    rng.shuffle(cells)
    cells = cells[:total]
    rng.shuffle(letters)

    # Planks: horizontal wooden boards of 1-2 rows each.
    planks = []
    row_to_plank = {}
    r = 0
    while r < rows:
        span = 1 if rows - r == 1 else rng.choice([1, 2, 2])
        pid = len(planks)
        for rr in range(r, r + span):
            row_to_plank[rr] = pid
        planks.append(dict(id=pid, x=0.02, y=round(r / rows + 0.012, 4), w=0.96,
                           h=round(span / rows - 0.024, 4),
                           angle=round(rng.uniform(-2.5, 2.5), 2), style=rng.randrange(4)))
        r += span

    screws = []
    tight_count = 0
    for i, ((ch, lock), (c, rr)) in enumerate(zip(letters, cells)):
        turns = 1
        roll = rng.random()
        if roll < p["three_turn"]:
            turns = 3
        elif roll < p["three_turn"] + p["tight"]:
            turns = 2
        tight_count += turns - 1
        x = (c + 0.5 + rng.uniform(-0.1, 0.1)) / cols
        y = (rr + 0.5 + rng.uniform(-0.08, 0.08)) / rows
        screws.append(dict(id=i, letter=ch, x=round(x, 4), y=round(y, 4), lock=lock,
                           turns=turns, plank=row_to_plank[rr], color=rng.randrange(7)))

    minimal = total + tight_count
    limit = None
    if p["limit"] is not None:
        limit = minimal + math.ceil(minimal * p["limit"]) + 2

    return dict(id=level, difficulty=tier(level), words=words, columns=cols, rows=rows,
                screws=screws, planks=planks, moveLimit=limit,
                reward=dict(coins=p["base"]))


def validate(levels, dictionary):
    assert len(levels) == 100
    layouts = set()
    for lv in levels:
        letters = sorted(s["letter"] for s in lv["screws"])
        assert letters == sorted("".join(lv["words"])), lv["id"]
        for w in lv["words"]:
            assert w.lower() in dictionary, w
        # Solvable by construction: completing words in order always unlocks the next.
        # After i words are complete, the unlocked letters must still contain word i.
        for i, w in enumerate(lv["words"]):
            pool = sorted(s["letter"] for s in lv["screws"] if s["lock"] <= i)
            for prev in lv["words"][:i]:
                for ch in prev:
                    pool.remove(ch)
            for ch in w:
                assert ch in pool, (lv["id"], w)
                pool.remove(ch)
        assert max(s["lock"] for s in lv["screws"]) < len(lv["words"])
        key = (tuple(lv["words"]), tuple((s["x"], s["y"]) for s in lv["screws"]))
        assert key not in layouts
        layouts.add(key)
        cells = {(round(s["x"] * lv["columns"] - 0.5), round(s["y"] * lv["rows"] - 0.5)) for s in lv["screws"]}
        assert len(cells) == len(lv["screws"]), "overlapping screws in level %d" % lv["id"]


def build_dictionary():
    base = set()
    with open("/usr/share/dict/web2") as f:
        for line in f:
            w = line.strip()
            if w.isalpha() and w.islower() and 2 <= len(w) <= 8:
                base.add(w)
    for ws in TARGETS.values():
        base.update(w.lower() for w in ws)
    extra = set()
    for w in base:
        if len(w) < 3 or len(w) > 7:
            continue
        if w.endswith(("s", "x", "z", "ch", "sh")):
            extra.add(w + "es")
        elif w.endswith("y") and w[-2] not in "aeiou":
            extra.add(w[:-1] + "ies")
        else:
            extra.add(w + "s")
    words = sorted(w for w in base | extra if len(w) <= 8)
    return words


def main():
    words = build_dictionary()
    os.makedirs(os.path.join(RES, "Dictionary"), exist_ok=True)
    with open(os.path.join(RES, "Dictionary", "words.txt"), "w") as f:
        f.write("\n".join(words) + "\n")
    used = set()
    levels = [build_level(i, used) for i in range(1, 101)]
    validate(levels, set(words))
    os.makedirs(os.path.join(RES, "Levels"), exist_ok=True)
    with open(os.path.join(RES, "Levels", "levels.json"), "w") as f:
        json.dump(dict(version=1, levels=levels), f, separators=(",", ":"))
    print("dictionary words:", len(words))
    for lv in levels[::10] + [levels[-1]]:
        print(lv["id"], lv["difficulty"], lv["words"], "screws", len(lv["screws"]), "limit", lv["moveLimit"])


if __name__ == "__main__":
    main()
