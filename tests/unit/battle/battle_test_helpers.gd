# Small factory functions shared by the battle tests.
# The tests build their own fighters with simple numbers, so they keep
# working when the real game data gets rebalanced.
extends RefCounted


static func stats(hp: int, attack: int, defense: int, speed: int) -> Stats:
	var s := Stats.new()
	s.max_hp = hp
	s.attack = attack
	s.defense = defense
	s.magic = attack
	s.resistance = defense
	s.speed = speed
	return s


static func skill(power: int = 10, guard_damage: int = 1, element := Element.Type.NONE) -> SkillData:
	var s := SkillData.new()
	s.id = &"test_strike"
	s.power = power
	s.guard_damage = guard_damage
	s.element = element
	return s


static func hero(id: StringName, hp: int, attack: int, speed: int, element := Element.Type.NONE) -> CharacterData:
	var c := CharacterData.new()
	c.id = id
	c.element = element
	c.base_stats = stats(hp, attack, 0, speed)
	c.skills = [skill()]
	return c


static func foe(id: StringName, hp: int, attack: int, speed: int, max_guard: int = 3) -> EnemyData:
	var e := EnemyData.new()
	e.id = id
	e.stats = stats(hp, attack, 0, speed)
	e.max_guard = max_guard
	e.skills = [skill()]
	return e


static func setup(party: Array[CharacterData], enemies: Array[EnemyData]) -> BattleSetup:
	var s := BattleSetup.new()
	s.party = party
	s.enemies = enemies
	return s
