# ═══════════════════════════════════════════════════════════════
# CONFIGURATION — all tunable dials in one place.
# Ported from js/config.js. Values and expressions are kept identical so the
# numbers come out the same (including float quirks like GROUND_H).
# ═══════════════════════════════════════════════════════════════
class_name Config

const CANVAS_W := 960.0
const CANVAS_H := 640.0
const SKY_RATIO := 0.8
const GROUND_Y := CANVAS_H * SKY_RATIO
const GROUND_H := CANVAS_H * (1.0 - SKY_RATIO)

# Colors
const SKY_TOP := Color("#87CEEB")
const SKY_BOTTOM := Color("#b8e4f9")
const GROUND_TOP := Color("#8B7355")
const GROUND_BOTTOM := Color("#6B4226")

# Flower lifecycle
const GROWTH_TIME := [24000.0, 36000.0]
const MATURITY_ANIM_DURATION := [1500.0, 2500.0]
const STARTING_PETALS := [3, 5]
const PETAL_DROP_INTERVAL := [5000.0, 9000.0]
const SEED_DROP_CHANCE := 0.05
const SEED_DROP_CHECK_INTERVAL := 8000.0
const CLICK_GROWTH_BOOST := 0.15
const FLOWER_STEM_HEIGHT := [60.0, 100.0]
const FLOWER_HEAD_RADIUS := [10.0, 14.0]
const FLOWER_PETAL_LENGTH := [14.0, 22.0]
const FLOWER_DEPTH_RANGE := [0.15, 0.85] # fraction of ground height

# Seed
const SEED_FALL_SPEED := 200.0
const SEED_RADIUS := 4.0
const SEED_COST := 2           # pollen cost to plant a seed
const STARTING_POLLEN := 0.0   # player earns first pollen from grass

# Prestige — triggered via shop upgrade when plot count >= gate.
# First prestige unlocks seed-drop-on-flower-death and shifts flower centers blue.
const PRESTIGE_PLOT_GATE := 5
const PRESTIGE_COST_BASE := 10000 # cost formula: PRESTIGE_COST_BASE * (n+1)^2, n = current prestige
const FLOWER_CENTER_BASE_RGB := [218, 165, 32]       # gold
const FLOWER_CENTER_BASE_DYING_RGB := [165, 90, 32]
const FLOWER_CENTER_PRESTIGE_RGB := [74, 144, 217]   # blue after first prestige
const FLOWER_CENTER_PRESTIGE_DYING_RGB := [55, 90, 140]
const STARTING_PLOTS := 1      # initial max concurrent plants+seeds
const PLOT_UPGRADE_COST := 5   # linear cost per plot upgrade

# Grass — ambient rescue trickle. One blade holds one pollen.
# Spawns one at a time with a min-radius exclusion against existing grass,
# so density is capped geometrically rather than numerically.
const GRASS_SPAWN_INTERVAL := 18000.0  # ms between spawn attempts
const GRASS_SPAWN_RETRIES := 12        # rejection-sampling attempts per tick
const GRASS_MIN_RADIUS := 110.0        # min distance between grass tufts
const GRASS_GROW_TIME := [14000.0, 20000.0]
const GRASS_HEIGHT := [16.0, 26.0]
const GRASS_HITBOX_W := 18.0
const GRASS_MIN_HITBOX_H := 10.0       # growing tufts stay clickable while tiny
const GRASS_X_MARGIN_LEFT := 110.0     # clear of the pollen box
const GRASS_X_MARGIN_RIGHT := 20.0

# Pollen
const POLLEN_RADIUS := 4.0
const POLLEN_FALL_SPEED := [20.0, 40.0]
const POLLEN_DRIFT := [-25.0, 25.0]
const POLLEN_GLOW := true
const POLLEN_GROUND_LIFETIME := 60000.0

# AFIDs (Artificial Flower Inevitable Destroyers)
const AFID_CYCLE_BASE := 60000.0
const AFID_SPEED := [31.0, 56.0]
const AFID_BITES := 10
const AFID_TARGET_COUNT := 3
const AFID_BITE_TIME := 1200.0
const AFID_HP_PER_FLOWERS := 5
const AFID_POLLEN_DETECT_RANGE := 80.0
const AFID_BODY_W := 14.0
const AFID_BODY_H := 8.0

# Snail
const SNAIL_SPEED := 30.0
const SNAIL_CAPACITY := 1
const SNAIL_DETECT_RANGE := 1000.0

# Snail homesickness charge — the farthest he's strayed from the box this trip,
# counted in bands of the field. Range upgrade (Homesick Heart) unlocks bands;
# charge value upgrade raises the payout per band. Whole pack gets the multiplier.
const SNAIL_BANDS := 5
const SNAIL_BAND_REACH_MARGIN := 40.0     # px short of the right edge where the last band line sits
const SNAIL_START_BANDS := 1              # fetch range before any Homesick Heart level, in bands from the box
const SNAIL_RANGE_LEVELS := 4             # Homesick Heart levels; +1 band of range each, the last one lifts the limit
const SNAIL_HOME_OFFSET := 18.0           # px right of the box where he waits when there's nothing to fetch
const SNAIL_STEP_VALUE := 0.2             # multiplier per band crossed
const SNAIL_STEP_VALUE_PER_LEVEL := 0.1   # added per charge value upgrade
const SNAIL_CHARGE_SENDS_HOME := false    # old rule: head home once charge crosses the threshold (kept for reference)
const SNAIL_RETURN_THRESHOLD := 1.0       # fraction of max charge; only used when the flag above is on

# Plant spacing — seeds nudge off neighbours on landing; crowded plants lose health,
# which slows their whole life cycle. Depth (random y) counts less than left-right.
const NUDGE_RADIUS := 14.0                # closest two plants can land
const NUDGE_SEARCH := 300                 # px searched for a clear spot before giving up (soft rule)
const CROWD_DEPTH_WEIGHT := 0.5
const CROWD_RADIUS := 55.0                # neighbours inside this cost health, closer ones more
const CROWD_STRENGTH := 0.25              # health lost per full neighbour
const HEALTH_FLOOR := 0.4                 # most crowded plant runs at this speed
const SPACING_UPGRADE_PER_LEVEL := 0.15   # Elbow Room: crowd strength reduction per level

# Dung Beetle
const BEETLE_SPEED := 30.0
const BEETLE_DETECT_RANGE := 1200.0
const BEETLE_BALL_RADIUS := 7.0
const BEETLE_BALL_DAMAGE := 1
const BEETLE_HIT_COOLDOWN := 1.0      # seconds between attacks

# Pollen box
const BOX_X := 30.0
const BOX_W := 55.0
const BOX_H := 45.0
const BOX_Y := GROUND_Y + 15.0

# Economy
const SHOP_THRESHOLD := 10
const UPGRADE_COST_SCALE := 1.2

# Run — the garden stops and the end card shows once this much pollen is earned (v1.2)
const RUN_GOAL := 1000

# Blue petals (v1.2) — each petal rolls once, when its flower sprouts
const BLUE_CHANCE_START := 0.02       # at the first Blue Petals level
const BLUE_CHANCE_PER_LEVEL := 0.04   # 2, 6, 10 … 26%
const BLUE_PETAL_LEVELS := 7
const BLUE_POLLEN_VALUE := 2          # before any Blue Pollen Value level
const BLUE_VALUE_FIRST_COST := 150    # next cost = last + 100 + 20% of last
const BLUE_COLOR := Color("#4FE6F2")  # cyan
const BLUE_GLOW_RGB := [90, 235, 255]

# Chain lightning (v1.2) — a pollen click arcs to nearby pollen when charged
const CHAIN_COOLDOWN := 10.0          # s, before any Quick Charge level
const CHAIN_COOLDOWN_LEVELS := 5      # −1 s each, 10 down to 5
const CHAIN_HOP_RANGE := 80.0         # px from one grain to the next
const CHAIN_BASE_TARGETS := 1         # grains it hops to before any Reach level (not in the brief; flagged)
const CHAIN_HOP_DELAY := 0.09         # s between hops, so you see it travel

# Logging (the playtest log file; see game_log.gd)
const LOG_SNAPSHOT_INTERVAL := 15000.0 # ms between snapshots

# Save
const SAVE_INTERVAL := 10000.0
const SAVE_PATH := "user://garden-idle-save.json"
const SAVE_VERSION := 7
