"""Writes showcase.json: one fixed garden scene that both the JS game and the
Godot port can draw, so their screenshots can be compared side by side.
Every value that is normally random is pinned here."""
import json, math, os, random

rng = random.Random(7)
GY, GH, W = 512.0, 128.0, 960.0

rocks = []
for _ in range(100):
    x = rng.random() * W
    y = GY + 4 + rng.random() * (GH - 8)
    r = 1.5 + rng.random() * 3
    dark = rng.random() < 0.5
    a = round(0.08 + rng.random() * 0.12, 3)
    color = [20, 15, 10, a] if dark else [60, 50, 40, a]
    n = 5 + int(rng.random() * 4)
    verts = []
    for v in range(n):
        ang = v / n * math.tau
        j = 0.5 + rng.random() * 0.7
        verts.append([round(math.cos(ang) * r * j, 3), round(math.sin(ang) * r * j, 3)])
    rocks.append({"x": round(x, 2), "y": round(y, 2), "color": color, "verts": verts})

def flower(x, y, petals, state, **kw):
    f = {"x": x, "y": y, "petals": petals, "maxPetals": kw.pop("maxPetals", petals),
         "stemHeight": 80, "stemCurve": 6, "headRadius": 12, "petalLength": 18, "petalWidth": 7.5,
         "leafPositions": [{"t": 0.4, "side": 1, "size": 8}],
         "hue": 52, "sat": 85, "lit": 92, "state": state,
         "growthProgress": 1, "growthTime": 30000, "growthElapsed": 30000,
         "maturityDuration": 2000, "maturityElapsed": 2000, "maturityPetalsRevealed": petals,
         "stemColorT": 1, "health": 1, "targetHealth": 1}
    f.update(kw)
    return f

flowers = [
    flower(250, 560, 7, "mature", stemHeight=88, stemCurve=-8, hue=50,
           leafPositions=[{"t": 0.35, "side": -1, "size": 9}, {"t": 0.6, "side": 1, "size": 7}]),
    flower(380, 585, 5, "mature", stemHeight=72, stemCurve=10, headRadius=11, petalLength=20, petalWidth=8.5, hue=57, lit=88),
    flower(470, 545, 6, "maturing", stemHeight=95, stemCurve=-4,
           maturityElapsed=1100, maturityPetalsRevealed=3, stemColorT=0.55),
    flower(560, 575, 4, "growing", stemHeight=78, stemCurve=12, growthProgress=0.82, growthElapsed=24600,
           stemColorT=0, maturityElapsed=0, maturityPetalsRevealed=0),
    flower(640, 600, 4, "growing", stemHeight=70, stemCurve=-10, growthProgress=0.45, growthElapsed=13500,
           stemColorT=0, maturityElapsed=0, maturityPetalsRevealed=0),
    # crowded: drab, with striations
    flower(700, 555, 5, "mature", stemHeight=84, stemCurve=5, health=0.62, targetHealth=0.62, hue=48),
    flower(735, 568, 3, "mature", stemHeight=76, stemCurve=-6, maxPetals=6, health=0.62, targetHealth=0.62, hue=55),
]

grass = [
    {"x": 160, "y": 590, "height": 22, "state": "mature", "growElapsed": 16000, "growTime": 16000,
     "color": "hsl(100, 58%, 34%)",
     "blades": [{"angle": -0.35, "lengthMul": 0.85, "offsetX": -3}, {"angle": 0.05, "lengthMul": 1.0, "offsetX": 0},
                {"angle": 0.3, "lengthMul": 0.75, "offsetX": 3}, {"angle": -0.1, "lengthMul": 0.9, "offsetX": 1.5}]},
    {"x": 860, "y": 545, "height": 20, "state": "growing", "growElapsed": 8000, "growTime": 16000,
     "color": "hsl(112, 50%, 38%)",
     "blades": [{"angle": -0.25, "lengthMul": 0.9, "offsetX": -2}, {"angle": 0.2, "lengthMul": 1.0, "offsetX": 2},
                {"angle": 0.4, "lengthMul": 0.8, "offsetX": 4}]},
]

pollen = [
    {"x": 300, "y": 568, "state": "grounded", "targetY": 568, "glow": 0.6},
    {"x": 322, "y": 552, "state": "grounded", "targetY": 552, "glow": 0.4},
    {"x": 420, "y": 600, "state": "grounded", "targetY": 600, "glow": 0.7},
    {"x": 258, "y": 470, "state": "falling", "targetY": 575, "glow": 0.5},
    {"x": 600, "y": 590, "state": "grounded", "targetY": 590, "glow": 0.55},
]

seeds = [{"x": 520, "y": 330, "wobble": 0.6, "state": "falling", "targetY": 580}]

snails = [{"x": 330, "y": 548, "direction": -1, "state": "carrying", "carrying": 2, "peak": 330,
           "bobPhase": 0.4, "eyePhase": 1.1}]

afids = [{"x": 790, "y": 560, "fromRight": True, "state": "seeking_flower", "bites": 2, "hp": 2, "maxHp": 2,
          "legPhase": 0.7, "bobPhase": 1.2}]

beetles = [{"x": 120, "y": 548, "direction": 1, "state": "patrolling", "legPhase": 0.3, "bobPhase": 0.0,
            "ball": {"x": 140, "y": 548}}]

clouds = [{"x": 160, "y": 70, "speed": 15, "scale": 1.1, "alpha": 0.45},
          {"x": 520, "y": 130, "speed": 12, "scale": 0.8, "alpha": 0.35},
          {"x": 820, "y": 95, "speed": 20, "scale": 0.6, "alpha": 0.3}]

bands = 2
crit_sparks = []
for i in range(3 + 2 * bands):
    a = -math.pi * (0.1 + 0.8 * (i + 0.5) / (3 + 2 * bands))
    v = 45 + 8 * bands
    crit_sparks.append({"vx": round(math.cos(a) * v, 3), "vy": round(math.sin(a) * v, 3),
                        "color": ["#B8E4CC", "#E8C49A", "#E87BA0", "#8FBDD4"][i % 4]})
effects = [{"kind": "turnInCrit", "t": 0.35, "cx": 57.5, "cy": 521.0, "bands": bands, "gain": 1.2, "mult": 1.6,
            "text": "+1.2 ×1.6", "sparkList": crit_sparks,
            "sparks": 3 + 2 * bands, "ring": 10 + 5 * bands, "font": 10 + bands, "duration": 0.9 + 0.1 * bands}]

scene = {
    "time": 12.3,
    "state": {"pollenBank": 247.6, "totalPollenEarned": 900, "shopRevealed": True, "afidKills": 0, "prestige": 0,
              "upgrades": {"garden_plots": 4, "petal_count": 1, "snail": 1, "snail_range": 2, "snail_capacity": 2},
              "afidSpawnTimer": 21000, "afidSpawnInterval": 60000, "pollenBoxWiggle": 0},
    "rocks": rocks, "clouds": clouds, "flowers": flowers, "grass": grass, "pollen": pollen, "seeds": seeds,
    "snails": snails, "afids": afids, "beetles": beetles, "effects": effects,
}
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "showcase.json"), "w", newline="\n") as f:
    json.dump(scene, f, indent=1)
    f.write("\n")
