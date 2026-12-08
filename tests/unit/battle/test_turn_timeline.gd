# Tests for the FFX-style turn timeline.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")


func _fighter(id: StringName, speed: int) -> Combatant:
	return Combatant.from_character(H.hero(id, 100, 10, speed))


func test_faster_fighter_acts_first() -> void:
	var timeline := TurnTimeline.new()
	var slow := _fighter(&"slow", 10)
	var fast := _fighter(&"fast", 20)
	timeline.add(slow)
	timeline.add(fast)
	assert_eq(timeline.peek(), fast)


func test_twice_as_fast_acts_twice_as_often() -> void:
	var timeline := TurnTimeline.new()
	var slow := _fighter(&"slow", 10)
	var fast := _fighter(&"fast", 20)
	timeline.add(slow)
	timeline.add(fast)
	var turns := timeline.preview(6)
	assert_eq(turns.count(fast), 4)
	assert_eq(turns.count(slow), 2)


func test_ties_go_to_whoever_joined_first() -> void:
	var timeline := TurnTimeline.new()
	var first := _fighter(&"first", 10)
	var second := _fighter(&"second", 10)
	timeline.add(first)
	timeline.add(second)
	assert_eq(timeline.preview(4), [first, second, first, second] as Array[Combatant])


func test_preview_does_not_change_the_timeline() -> void:
	var timeline := TurnTimeline.new()
	var a := _fighter(&"a", 12)
	var b := _fighter(&"b", 9)
	timeline.add(a)
	timeline.add(b)
	var before := timeline.preview(5)
	timeline.preview(20)
	assert_eq(timeline.preview(5), before)


func test_advance_moves_the_turn_to_the_next_fighter() -> void:
	var timeline := TurnTimeline.new()
	var a := _fighter(&"a", 10)
	var b := _fighter(&"b", 10)
	timeline.add(a)
	timeline.add(b)
	timeline.advance(a)
	assert_eq(timeline.peek(), b)


func test_removed_fighter_never_acts() -> void:
	var timeline := TurnTimeline.new()
	var a := _fighter(&"a", 10)
	var b := _fighter(&"b", 30)
	timeline.add(a)
	timeline.add(b)
	timeline.remove(b)
	assert_false(timeline.preview(5).has(b))
