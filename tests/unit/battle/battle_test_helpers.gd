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


# A skill with its own id (combo tests need different skills).
static func named_skill(id: StringName, power: int = 10, element := Element.Type.NONE) -> SkillData:
	var s := skill(power, 1, element)
	s.id = id
	return s


# A balance with known combo numbers: basic attack +1 CP, "slash" costs 2.
static func combo_balance() -> GameBalance:
	var balance := GameBalance.new()
	balance.combo_points_gained = {&"basic_attack": 1}
	balance.combo_costs = {&"slash": 2, &"spin": 1}
	return balance


# A basic attack (the Attack command): it charges the transformation bar.
static func basic_attack(power: int = 10) -> SkillData:
	var s := named_skill(&"basic_attack", power)
	s.category = SkillData.Category.BASIC_ATTACK
	return s


# A dragon form with one level: +10 attack, +5 speed, and its own skills.
static func form(extra_turns: int = 0) -> TransformationData:
	var bonus := Stats.new()
	bonus.max_hp = 20
	bonus.attack = 10
	bonus.defense = 0
	bonus.magic = 0
	bonus.resistance = 0
	bonus.speed = 5
	var level := TransformationLevel.new()
	level.bonus = bonus
	level.skills = [basic_attack(), named_skill(&"form_claw", 30)]
	level.extra_turns = extra_turns
	var data := TransformationData.new()
	data.id = &"test_form"
	data.name_key = "FORM_TEST"
	data.levels = [level]
	return data


# A hero whose form is already unlocked by the story (shrine level 1).
static func transforming_hero(id: StringName, hp: int, attack: int, speed: int, charge: int = 0) -> CharacterData:
	var c := hero(id, hp, attack, speed)
	c.skills = [basic_attack()]
	c.transformation = form()
	c.shrine_level = 1
	c.transformation_charge = charge
	return c


# A squad attack for any trio.
static func team_attack(power: int = 20, guard_damage: int = 3) -> TeamAttackData:
	var attack := TeamAttackData.new()
	attack.id = &"test_team"
	attack.skill = skill(power, guard_damage)
	attack.skill.target = SkillData.Target.ALL_ENEMIES
	return attack
