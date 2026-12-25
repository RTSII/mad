## Playtest numbers for the initiative spike (combat.md §13). Node-free: the scene
## feeds it events with timestamps (seconds of unpaused play) and reads a summary.
class_name SpikeMetrics
extends RefCounted

var mode: String = ""
var human_index: int = 0
var round_start: float = 0.0
var round_end: float = -1.0
var human_turn_starts: Array[float] = []
var human_turns: int = 0
var human_non_standard: int = 0   ## light, heavy or berm (pass by timeout doesn't count)
var reactions: int = 0
var reactions_good_plus: int = 0


func start_round(p_mode: String, t: float, p_human_index: int = 0) -> void:
	mode = p_mode
	human_index = p_human_index
	round_start = t
	round_end = -1.0
	human_turn_starts.clear()
	human_turns = 0
	human_non_standard = 0
	reactions = 0
	reactions_good_plus = 0


func turn_started(actor: int, t: float) -> void:
	if actor == human_index:
		human_turn_starts.append(t)


## Called when the human's turn ends with what they did.
func human_turn_done(weight: int, used_quick: bool) -> void:
	human_turns += 1
	if used_quick or weight != GameRules.Weight.STANDARD:
		human_non_standard += 1


func reaction(grade: int) -> void:
	reactions += 1
	if grade == Reaction.Grade.GOOD or grade == Reaction.Grade.PERFECT:
		reactions_good_plus += 1


func end_round(t: float) -> void:
	round_end = t


## Average seconds between the starts of the human's own turns.
func avg_wait() -> float:
	if human_turn_starts.size() < 2:
		return 0.0
	return (human_turn_starts[-1] - human_turn_starts[0]) / float(human_turn_starts.size() - 1)


func round_minutes() -> float:
	return maxf(round_end - round_start, 0.0) / 60.0


func non_standard_share() -> float:
	return 0.0 if human_turns == 0 else human_non_standard / float(human_turns)


func good_plus_rate() -> float:
	return 0.0 if reactions == 0 else reactions_good_plus / float(reactions)


static func csv_header() -> String:
	return "mode,round_minutes,avg_seconds_between_my_turns,my_turns,non_standard_share,reactions,good_plus_rate"


func csv_row() -> String:
	return "%s,%.2f,%.1f,%d,%.2f,%d,%.2f" % [mode, round_minutes(), avg_wait(), human_turns,
		non_standard_share(), reactions, good_plus_rate()]


func summary() -> String:
	return "%s  |  round %.1f min  |  %.1f s between your turns  |  non-standard %d%%  |  Bulwark Good+ %d/%d" % [
		mode, round_minutes(), avg_wait(), int(round(non_standard_share() * 100.0)),
		reactions_good_plus, reactions]
