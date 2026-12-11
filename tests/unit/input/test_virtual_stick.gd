# The touch joystick's maths: from "where the thumb is" to the strength of
# each move action. No screen, no finger: just numbers.
extends GutTest

const ORIGIN := Vector2(100, 250)
const RADIUS := 28.0
const DEAD_ZONE := 0.2


func test_thumb_on_the_origin_does_nothing() -> void:
	assert_eq(VirtualStick.direction(ORIGIN, ORIGIN, RADIUS, DEAD_ZONE), Vector2.ZERO)


func test_a_tiny_tremble_stays_in_the_dead_zone() -> void:
	var finger := ORIGIN + Vector2(RADIUS * 0.1, 0)
	assert_eq(VirtualStick.direction(ORIGIN, finger, RADIUS, DEAD_ZONE), Vector2.ZERO)


func test_half_way_is_half_speed() -> void:
	var finger := ORIGIN + Vector2(RADIUS * 0.5, 0)
	assert_almost_eq(VirtualStick.direction(ORIGIN, finger, RADIUS, DEAD_ZONE), Vector2(0.5, 0), Vector2(0.001, 0.001))


func test_beyond_the_ring_is_never_faster_than_full_speed() -> void:
	var finger := ORIGIN + Vector2(0, RADIUS * 3)
	var stick := VirtualStick.direction(ORIGIN, finger, RADIUS, DEAD_ZONE)
	assert_almost_eq(stick.length(), 1.0, 0.001)
	assert_almost_eq(stick, Vector2(0, 1), Vector2(0.001, 0.001))


func test_diagonal_keeps_its_direction() -> void:
	var finger := ORIGIN + Vector2(RADIUS * 2, -RADIUS * 2)
	var stick := VirtualStick.direction(ORIGIN, finger, RADIUS, DEAD_ZONE)
	assert_almost_eq(stick.length(), 1.0, 0.001)
	assert_almost_eq(stick.x, -stick.y, 0.001, "Up-right at 45 degrees.")


func test_strengths_split_the_direction_into_the_four_actions() -> void:
	var strengths := VirtualStick.action_strengths(Vector2(0.6, -0.8))
	assert_almost_eq(strengths[&"move_right"], 0.6, 0.001)
	assert_almost_eq(strengths[&"move_up"], 0.8, 0.001)
	assert_eq(strengths[&"move_left"], 0.0)
	assert_eq(strengths[&"move_down"], 0.0)


func test_strengths_cover_exactly_the_input_map_move_actions() -> void:
	var strengths := VirtualStick.action_strengths(Vector2.ZERO)
	assert_eq(strengths.size(), VirtualStick.ACTIONS.size())
	for action in VirtualStick.ACTIONS:
		assert_true(InputMap.has_action(action), "%s is in the Input Map." % action)
		assert_eq(strengths[action], 0.0)


func test_knob_stays_inside_the_ring() -> void:
	var knob := VirtualStick.knob_offset(ORIGIN, ORIGIN + Vector2(-200, 0), RADIUS)
	assert_almost_eq(knob, Vector2(-RADIUS, 0), Vector2(0.001, 0.001))
	assert_eq(VirtualStick.knob_offset(ORIGIN, ORIGIN + Vector2(5, 5), RADIUS), Vector2(5, 5))


func test_stick_zone_is_the_left_half() -> void:
	var screen := Vector2(640, 360)
	assert_true(VirtualStick.is_in_stick_zone(Vector2(10, 300), screen))
	assert_true(VirtualStick.is_in_stick_zone(Vector2(319, 10), screen))
	assert_false(VirtualStick.is_in_stick_zone(Vector2(320, 300), screen))
	assert_false(VirtualStick.is_in_stick_zone(Vector2(600, 300), screen))


func test_zero_radius_is_safe() -> void:
	assert_eq(VirtualStick.direction(ORIGIN, ORIGIN + Vector2(10, 0), 0.0, DEAD_ZONE), Vector2.ZERO)
