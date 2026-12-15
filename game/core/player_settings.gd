## Player-facing options (not game rules). Later saved to user:// and shown in a settings menu.
class_name PlayerSettings
extends Resource

## Shows a partial arc and the predicted landing zone while aiming.
## On by default during prototyping. A perfect landing preview can trivialize aiming,
## so later it should be limited (easy difficulty, a consumable, or partial arc only). See D-011.
@export var aim_assist: bool = true
