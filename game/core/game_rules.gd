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
