## One tank's rules-side state. The 3D tank node only displays this.
class_name TankState
extends RefCounted

var name: String = "Tank"
var x: float = 0.0           ## position across the map
var y: float = 0.0           ## sits on the ground; updated by settle()
var hp: int = 100
var angle: float = 45.0      ## degrees, 0 = right, 180 = left
var power: float = 60.0      ## 0..100
var is_cpu: bool = false
var chambered: int = GameRules.Weight.STANDARD  ## round loaded for next turn (enemies see its class)
var reaction_charges: int = 1                    ## Bulwark charges, refilled at the start of own turn


func is_alive() -> bool:
	return hp > 0


## Centre used for hit tests (a little above the ground contact point).
func center() -> Vector2:
	return Vector2(x, y + 1.0)


## Barrel tip, where shells spawn.
func muzzle() -> Vector2:
	var a := deg_to_rad(angle)
	return center() + Vector2(cos(a), sin(a)) * 2.0


## Drop onto the terrain (after a crater opens underneath).
func settle(terrain: TerrainHeightmap) -> void:
	y = terrain.height_at(x)
