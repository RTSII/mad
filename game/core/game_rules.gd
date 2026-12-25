## Tunable numbers for the core rules. Plain data, no scene nodes (D-008).
## Later this becomes a .tres in data/ so balance is a data edit, not a code edit.
class_name GameRules
extends Resource

@export var gravity: float = 9.8           ## m/s², pulls shells down (-Y)
@export var max_launch_speed: float = 50.0  ## m/s at power 100
@export var max_wind: float = 4.0           ## m/s², horizontal accel, random per turn in [-max, +max]
@export var sim_step: float = 1.0 / 120.0   ## fixed sim step in seconds
@export var max_flight_time: float = 30.0   ## shells give up after this (keeps sims bounded)
@export var tank_hit_radius: float = 1.5    ## shell within this of a tank centre = direct hit
@export var tank_max_hp: int = 100
@export var blast_radius: float = 6.0       ## crater + damage radius (m)
@export var blast_damage: int = 50          ## damage at the centre, falls off linearly to 0 at the edge
@export var min_angle: float = 0.0
@export var max_angle: float = 180.0
@export var min_power: float = 5.0
@export var max_power: float = 100.0

# ---- Initiative spike (combat.md §2, §13). All numbers are guesses to playtest. ----
enum TurnMode { ROUND_ROBIN, INITIATIVE }
enum Weight { LIGHT, STANDARD, HEAVY }

## Round-robin keeps the original turn order (existing tests rely on it).
@export var turn_mode: TurnMode = TurnMode.ROUND_ROBIN
## Readiness ticks each shell weight costs, and its damage multiplier (light / standard / heavy).
@export var weight_cost: PackedInt32Array = PackedInt32Array([60, 100, 140])
@export var weight_damage: PackedFloat32Array = PackedFloat32Array([0.6, 1.0, 1.5])
@export var rechamber_cost: int = 15      ## firing something other than your chambered round
@export var timeout_pass_cost: int = 60   ## turn timer ran out: counts as a pass
@export var berm_cost: int = 30           ## foam berm quick action
@export var berm_half_width: float = 3.0  ## m
@export var berm_height: float = 4.0      ## m at the centre
@export var berm_offset: float = 6.0      ## m in front of the tank
@export var max_turns_in_a_row: int = 2
@export var turn_time_limit: float = 20.0 ## seconds of aiming (Battle Mode guess)
## Bulwark reaction windows, total width in seconds, centred on impact.
@export var perfect_window: float = 0.15
@export var good_window: float = 0.35
@export var perfect_reduction: float = 0.75
@export var good_reduction: float = 0.40


static func weight_name(w: int) -> String:
	return ["LIGHT", "STANDARD", "HEAVY"][clampi(w, 0, 2)]
