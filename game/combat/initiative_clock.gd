## Delay-based initiative ("Readiness timeline", combat.md §2). Node-free, deterministic.
## Lowest Readiness acts next; acting adds the action's cost. Ties go to whoever
## has waited longest, then slot order. Nobody gets more than max_streak turns in a row.
class_name InitiativeClock
extends RefCounted

var readiness: Array[int] = []
var last_seq: Array[int] = []   ## when each actor last acted (-1 = never)
var max_streak: int = 2
var _seq := 0
var _last_actor := -1
var _streak := 0


func _init(actor_count: int = 2, p_max_streak: int = 2) -> void:
	max_streak = p_max_streak
	readiness.resize(actor_count)
	readiness.fill(0)
	last_seq.resize(actor_count)
	last_seq.fill(-1)


## Who acts next among the actors flagged alive. -1 if nobody is.
func next_actor(alive: Array) -> int:
	var order := _sorted(alive)
	if order.is_empty():
		return -1
	if order[0] == _last_actor and _streak >= max_streak and order.size() > 1:
		return order[1]
	return order[0]


## Record that `actor` acted and spent `cost` ticks.
func commit(actor: int, cost: int) -> void:
	readiness[actor] += cost
	_seq += 1
	last_seq[actor] = _seq
	if actor == _last_actor:
		_streak += 1
	else:
		_last_actor = actor
		_streak = 1


## Where an actor's chip would land if it spent `cost` now (ghost chip).
func preview(actor: int, cost: int) -> int:
	return readiness[actor] + cost


func streak_of(actor: int) -> int:
	return _streak if actor == _last_actor else 0


func _sorted(alive: Array) -> Array[int]:
	var ids: Array[int] = []
	for i in readiness.size():
		if i < alive.size() and alive[i]:
			ids.append(i)
	ids.sort_custom(func(a: int, b: int) -> bool:
		if readiness[a] != readiness[b]:
			return readiness[a] < readiness[b]
		if last_seq[a] != last_seq[b]:
			return last_seq[a] < last_seq[b]   # waited longest first
		return a < b)
	return ids
