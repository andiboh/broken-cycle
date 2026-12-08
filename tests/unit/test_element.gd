# Tests for the element triangles.
extends GutTest

const T := Element.Type


func test_first_triangle() -> void:
	assert_true(Element.is_strong_against(T.WATER, T.FIRE))
	assert_true(Element.is_strong_against(T.FIRE, T.ICE))
	assert_true(Element.is_strong_against(T.ICE, T.WATER))


func test_second_triangle() -> void:
	assert_true(Element.is_strong_against(T.LIGHTNING, T.WIND))
	assert_true(Element.is_strong_against(T.WIND, T.EARTH))
	assert_true(Element.is_strong_against(T.EARTH, T.LIGHTNING))


func test_advantage_goes_one_way_only() -> void:
	assert_false(Element.is_strong_against(T.FIRE, T.WATER))
	assert_true(Element.is_weak_against(T.FIRE, T.WATER))


func test_triangles_do_not_mix() -> void:
	assert_false(Element.is_strong_against(T.WATER, T.EARTH))
	assert_false(Element.is_strong_against(T.WIND, T.FIRE))


func test_special_elements_have_no_advantage() -> void:
	for other in [T.NONE, T.WATER, T.FIRE, T.ICE, T.LIGHTNING, T.WIND, T.EARTH]:
		assert_false(Element.is_strong_against(T.PRIMORDIAL, other))
		assert_false(Element.is_strong_against(T.ANTI, other))
		assert_false(Element.is_strong_against(T.NONE, other))
