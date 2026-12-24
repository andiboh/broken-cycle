# The battle screen. It connects the Battle (pure logic) to what the player
# sees and clicks.
#
#   Battle  --signals-->  BattleScene  --updates-->  views, timeline, log
#   player clicks  -->  BattleScene  -->  battle.use_skill(...)
#
# All the rules stay in core/battle/. This script only shows and asks.
extends Control

const BattlerViewScene := preload("res://presentation/battle/battler_view.tscn")
# Command buttons are sized for a finger: on a phone the 640x360 screen is
# about as big as the phone's own screen points, and 32 px is close to the
# smallest size a thumb can hit without missing.
const COMMAND_BUTTON_SIZE := Vector2(76, 32)
# Where the feet of each fighter stand, by how many are on that side.
# From the back (top) to the front (bottom), so who is nearer is drawn over
# who is farther.
const PARTY_SPOTS: Array[Vector2] = [Vector2(462, 150), Vector2(504, 194), Vector2(546, 238)]
const ENEMY_SPOTS: Dictionary[int, Array] = {
	1: [Vector2(168, 196)],
	2: [Vector2(192, 160), Vector2(96, 208)],
	3: [Vector2(146, 148), Vector2(262, 196), Vector2(78, 208)],
}

# How long the battlefield takes to appear.
const OPENING_SECONDS := 0.35

# Which battle to play. Set in the Inspector (a file in data/battles/).
@export var setup: BattleSetup
# Seconds an enemy "thinks" before acting, so the player can follow.
@export var enemy_turn_delay: float = 0.7
# Items in the bag when this scene runs by itself (F6, for testing).
# Started from the game, the party's real bag is used instead.
@export var test_items: Array[ItemData] = []
# Run by itself, the party knows every skill of its tree (so Lin's
# techniques and her secret combo can be tried with F6).
@export var test_learn_whole_tree: bool = true
# Run by itself: every transformation bar and the squad bar start full,
# to try Transform and the squad attack at once.
@export var test_full_bars: bool = false

var battle: Battle
# The tutorial tips of this battle (null = this battle teaches nothing).
var tutorial: BattleTutorial

var _views: Dictionary[Combatant, BattlerView] = {}
# The lines of the party panel, one per member in battle.
var _rows: Dictionary[Combatant, PartyStatusRow] = {}
var _names: Dictionary[Combatant, String] = {}
var _chosen_skill: SkillData
# While choosing a target, what a tap on a fighter does (an empty Callable
# when nothing is being chosen). See _start_picking().
var _pick: Callable
# True when the command row has a Back button ("cancel" presses it).
var _can_go_back: bool = false

@onready var _timeline_bar: HBoxContainer = %TimelineBar
@onready var _backdrop: BattleBackdrop = %Backdrop
@onready var _enemy_side: Control = %EnemySide
@onready var _party_side: Control = %PartySide
@onready var _status_rows: VBoxContainer = %StatusRows
@onready var _log_label: Label = %LogLabel
@onready var _command_row: HFlowContainer = %CommandRow
@onready var _result_panel: Control = %ResultPanel
@onready var _result_label: Label = %ResultLabel
@onready var _restart_button: Button = %RestartButton
@onready var _continue_button: Button = %ContinueButton
@onready var _enemy_turn_timer: Timer = %EnemyTurnTimer
@onready var _squad_label: Label = %SquadLabel
@onready var _squad_bar: PixelBar = %SquadBar
@onready var _flash: ColorRect = %Flash

# The tutorial box, built in code the first time a tip is shown.
var _tip_panel: PanelContainer
var _tip_line: Label
var _tip_rule: Label
var _tip_button: Button


func _ready() -> void:
	# A battle started from the game wins over the one set in the Inspector.
	# An empty party in the file means "the current team" (see BattleParty).
	if _is_from_game():
		setup = BattleParty.prepare(Game.pending_battle, Game.state, Game.database)
	elif test_learn_whole_tree:
		setup = _with_whole_trees(setup)
	_restart_button.text = tr("UI_RESTART")
	_restart_button.pressed.connect(start_battle)
	_continue_button.text = tr("UI_CONTINUE")
	_continue_button.pressed.connect(func(): Game.finish_battle(battle))
	_restart_button.custom_minimum_size = COMMAND_BUTTON_SIZE
	_continue_button.custom_minimum_size = COMMAND_BUTTON_SIZE
	_enemy_turn_timer.timeout.connect(play_enemy_turn)
	_squad_label.text = tr("UI_SQUAD_BAR")
	_squad_bar.max_value = GameBalance.current().squad_bar_max
	_show_backdrop()
	start_battle()
	_open_from_black()


# The second half of the way in (see BattleTransition): the battlefield
# appears from black.
func _open_from_black() -> void:
	var fade := ScreenFade.new()
	add_child(fade)
	fade.fade(true, 0.0)
	fade.fade(false, OPENING_SECONDS)
	fade.fade_finished.connect(func():
		if not fade.is_covering():
			fade.queue_free())


func start_battle() -> void:
	_enemy_turn_timer.stop()
	_result_panel.hide()
	_clear_children(_enemy_side)
	_clear_children(_party_side)
	_clear_children(_status_rows)
	_rows.clear()
	_views.clear()
	_names.clear()

	battle = Battle.new(setup)
	# The tutorial listens FIRST: when a party turn starts, its tips are
	# already queued by the time this scene decides what to show.
	tutorial = null
	if not setup.tips.is_empty():
		tutorial = BattleTutorial.new(setup.tips, Game.state)
		tutorial.watch(battle)
	if _tip_panel != null:
		_tip_panel.hide()
	battle.turn_started.connect(_on_turn_started)
	battle.timeline_changed.connect(_on_timeline_changed)
	battle.skill_used.connect(_on_skill_used)
	battle.item_used.connect(_on_item_used)
	battle.healed.connect(_on_healed)
	battle.damage_dealt.connect(_on_damage_dealt)
	battle.guard_changed.connect(_on_guard_changed)
	battle.staggered.connect(_on_staggered)
	battle.recovered.connect(_on_recovered)
	battle.combatant_defeated.connect(_on_combatant_defeated)
	battle.battle_ended.connect(_on_battle_ended)
	battle.defended.connect(_on_defended)
	battle.defend_ended.connect(_on_defend_ended)
	battle.shield_raised.connect(_on_shield_raised)
	battle.shield_ended.connect(_on_shield_ended)
	battle.element_matchup.connect(_on_element_matchup)
	battle.combo_points_changed.connect(_on_combo_points_changed)
	battle.secret_combo.connect(_on_secret_combo)
	battle.transformation_charged.connect(_on_transformation_charged)
	battle.transformed.connect(_on_transformed)
	battle.transformation_ended.connect(_on_transformation_ended)
	battle.form_turns_changed.connect(func(c: Combatant, _turns: int): _refresh(c))
	battle.squad_bar_changed.connect(_on_squad_bar_changed)
	battle.team_attack_used.connect(_on_team_attack_used)
	battle.swapped.connect(_on_swapped)
	battle.team_attacks = Game.database.all_team_attacks()
	# Weaknesses found and secret combos are written in the playthrough.
	battle.bestiary = Game.state.bestiary
	battle.combo_book = Game.state.combo_book

	# Wounds from earlier fights carry over. The battle gets a COPY of the
	# bag: a lost battle must not cost potions (see Battle.inventory).
	if _is_from_game():
		BattleParty.apply_hp(battle, Game.state)
		battle.inventory = Game.state.inventory.copy()
	else:
		battle.inventory = Inventory.new()
		for item in test_items:
			battle.inventory.add(item.id)
	if test_full_bars and not _is_from_game():
		for member in battle.party_members():
			member.transformation_charge = GameBalance.current().transformation_bar_max
		battle.squad_bar = GameBalance.current().squad_bar_max
	for combatant in battle.combatants:
		_add_view(combatant)
	_place_fighters()
	_on_squad_bar_changed(battle.squad_bar)
	battle.start()


# --- Player input --------------------------------------------------------
# Buttons call these. They are public so tests can "press" them too.

func choose_skill(skill: SkillData) -> void:
	if not battle.can_use_skill(skill):
		return
	_chosen_skill = skill
	if skill.target == SkillData.Target.SINGLE_ENEMY:
		_show_target_buttons()
	else:
		battle.use_skill(skill, null)


func choose_defend() -> void:
	battle.defend()


# Transform does not end the turn: the commands come back with the
# form's skills (see _on_transformed).
func choose_transform() -> void:
	battle.transform()


func choose_team_attack() -> void:
	battle.team_attack()


func choose_swap(incoming: Combatant) -> void:
	battle.swap(incoming)


func choose_target(target: Combatant) -> void:
	battle.use_skill(_chosen_skill, target)


# The Items command: the potions in the bag, then the ally to heal.
func choose_item(item: ConsumableData) -> void:
	_show_ally_buttons(item)


func use_item_on(item: ConsumableData, ally: Combatant) -> void:
	battle.use_item(item, ally)


func play_enemy_turn() -> void:
	battle.run_enemy_turn()


# Touch (or click) straight on a fighter: while a target is being chosen,
# tapping a fighter with the gold frame is the same as pressing its name.
func tap_combatant(combatant: Combatant) -> void:
	if _pick.is_valid() and _views[combatant].is_selectable():
		_pick.call(combatant)


# "cancel" (Esc, Backspace, B on a controller) = the Back button.
func _unhandled_input(event: InputEvent) -> void:
	if _can_go_back and event.is_action_pressed(&"cancel"):
		get_viewport().set_input_as_handled()
		_show_skill_buttons(battle.current_actor())


# --- Signals from the Battle ---------------------------------------------

# Redraws a fighter, if it is on screen (a member on the bench is not).
func _refresh(combatant: Combatant) -> void:
	if _views.has(combatant):
		_views[combatant].refresh()


func _on_turn_started(actor: Combatant) -> void:
	for combatant in _views:
		_views[combatant].set_active(combatant == actor)
	for member in _rows:
		_rows[member].set_active(member == actor)
	# The view leans a little towards the team that acts.
	_backdrop.lean(1.0 if actor.team == Combatant.Team.PARTY else -1.0)
	_write_log(tr("LOG_TURN_OF") % _names[actor])
	if battle.is_party_turn():
		# Tutorial tips first: the commands appear when the player closes them.
		if tutorial != null and tutorial.has_pending():
			_show_next_tip()
		else:
			_show_skill_buttons(actor)
	else:
		_clear_commands()
		_enemy_turn_timer.start(enemy_turn_delay)


# The timeline: one face per upcoming turn, the current one first and in gold.
# It sits inside a clipping box (TimelineClip): if it is too long for the
# screen, the last faces are cut off instead of stretching the layout.
func _on_timeline_changed(upcoming: Array[Combatant]) -> void:
	_clear_children(_timeline_bar)
	for i in upcoming.size():
		var chip := TurnChip.new()
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.setup(upcoming[i], i == 0, _twin_number(upcoming[i]))
		_timeline_bar.add_child(chip)


func _on_transformation_charged(member: Combatant, charge: int) -> void:
	_refresh(member)
	if charge >= GameBalance.current().transformation_bar_max:
		_write_log(tr("LOG_FORM_READY") % _names[member])


# The big moment: white flash on the whole screen, the form's name in its
# colour, the effects on the sprite, then the commands of the form.
func _on_transformed(member: Combatant) -> void:
	var view := _views[member]
	view.set_transformed(true)
	_flash_screen(view.form_color())
	var form_name := tr(member.transformation.name_key)
	_show_banner(form_name, view.form_color())
	_write_log(tr("LOG_TRANSFORM") % [_names[member], form_name])
	if battle.current_actor() == member:
		_show_skill_buttons(member)


func _on_transformation_ended(member: Combatant) -> void:
	if _views.has(member):
		_views[member].set_transformed(false)
	if member.is_alive():
		_write_log(tr("LOG_FORM_ENDED") % _names[member])


func _on_squad_bar_changed(value: int) -> void:
	_squad_bar.value = value
	# Full: the bar shines, the squad attack is ready.
	_squad_bar.modulate = Color(1.5, 1.5, 1.5) if value >= _squad_bar.max_value else Color.WHITE


func _on_team_attack_used(_user: Combatant, attack: TeamAttackData, participants: Array[Combatant]) -> void:
	for member in participants:
		_views[member].play_attack()
	var attack_name := tr(attack.name_key)
	_flash_screen(BattlerView.COMBO_COLOR)
	_show_banner(attack_name)
	_write_log(tr("LOG_TEAM_ATTACK") % attack_name)


# The member from the bench takes the place (and the screen slot) of the
# one who goes out.
func _on_swapped(outgoing: Combatant, incoming: Combatant) -> void:
	var old_view := _views[outgoing]
	var slot := old_view.get_index()
	var old_row := _rows[outgoing]
	_rows.erase(outgoing)
	_status_rows.remove_child(old_row)
	old_row.queue_free()
	_views.erase(outgoing)
	_party_side.remove_child(old_view)
	old_view.queue_free()
	_add_view(incoming)
	_party_side.move_child(_views[incoming], slot)
	_status_rows.move_child(_rows[incoming], slot)
	_place_fighters()
	_write_log(tr("LOG_SWAP") % [_names[outgoing], _names[incoming]])


func _on_skill_used(user: Combatant, skill: SkillData, _targets: Array[Combatant]) -> void:
	_views[user].play_attack()
	_write_log(tr("LOG_SKILL_USED") % [_names[user], tr(skill.name_key)])


func _on_item_used(user: Combatant, item: ConsumableData, _target: Combatant) -> void:
	_write_log(tr("LOG_ITEM_USED") % [_names[user], tr(item.name_key)])


func _on_healed(target: Combatant, amount: int) -> void:
	_views[target].show_heal(amount)
	_write_log(tr("LOG_HEALED") % [_names[target], amount])


func _on_damage_dealt(target: Combatant, amount: int) -> void:
	_views[target].show_damage(amount)
	_write_log(tr("LOG_DAMAGE") % [_names[target], amount])


func _on_guard_changed(target: Combatant, _guard: int) -> void:
	_views[target].refresh()


func _on_staggered(target: Combatant) -> void:
	_views[target].refresh()
	_write_log(tr("LOG_STAGGERED") % _names[target])


func _on_recovered(target: Combatant) -> void:
	_views[target].refresh()
	_write_log(tr("LOG_RECOVERED") % _names[target])


func _on_defended(user: Combatant, amount: int) -> void:
	_views[user].show_heal(amount)
	_write_log(tr("LOG_DEFEND") % [_names[user], amount])


func _on_defend_ended(user: Combatant) -> void:
	_views[user].refresh()


func _on_shield_raised(user: Combatant, allies: Array[Combatant]) -> void:
	_write_log(tr("LOG_SHIELD") % _names[user])
	for ally in allies:
		_views[ally].refresh()
		_views[ally].show_popup(tr("UI_SHIELDED"), BattlerView.ELEMENT_COLORS[user.element])


func _on_shield_ended(_user: Combatant) -> void:
	for c in battle.party_members():
		if _views.has(c):
			_views[c].refresh()


func _on_element_matchup(target: Combatant, _element: Element.Type, matchup: BattleRules.Matchup) -> void:
	match matchup:
		BattleRules.Matchup.WEAK:
			_views[target].show_popup(tr("UI_WEAK_HIT"), BattlerView.WEAK_COLOR)
		BattleRules.Matchup.RESISTANT:
			_views[target].show_popup(tr("UI_RESIST_HIT"), BattlerView.RESIST_COLOR)


func _on_combo_points_changed(combatant: Combatant, _points: int) -> void:
	_refresh(combatant)


func _on_secret_combo(_user: Combatant, sequence: ComboSequence, first_time: bool) -> void:
	var combo_name := tr(sequence.name_key)
	_show_banner(combo_name)
	_write_log(tr("LOG_NEW_COMBO" if first_time else "LOG_SECRET_COMBO") % combo_name)


func _on_combatant_defeated(combatant: Combatant) -> void:
	_refresh(combatant)
	_write_log(tr("LOG_DEFEATED") % _names[combatant])


func _on_battle_ended(result: Battle.Result) -> void:
	_enemy_turn_timer.stop()
	_clear_commands()
	for view in _views.values():
		view.set_active(false)
		if result == Battle.Result.VICTORY and view.combatant.team == Combatant.Team.PARTY:
			view.play_victory()
	match result:
		Battle.Result.VICTORY:
			_result_label.text = tr("UI_VICTORY")
			# Experience only counts in the real game, not in a test battle.
			if _is_from_game():
				var rewards := Game.reward_victory(battle)
				_show_experience(rewards.experience)
				_show_loot(rewards.loot)
		Battle.Result.DEFEAT:
			_result_label.text = tr("UI_DEFEAT")
		Battle.Result.SCRIPTED_END:
			_result_label.text = tr("UI_SCRIPTED_END")
	# In the game, Continue goes on (map, story, or Game Over after a defeat).
	# Run on its own (F6, for testing), only Restart is offered.
	_continue_button.visible = _is_from_game()
	_restart_button.visible = not _is_from_game()
	_result_panel.show()
	(_continue_button if _continue_button.visible else _restart_button).grab_focus()


# One line per party member under "Victory!":
#     Lin +10 EXP · Level 3!
func _show_experience(report: Array[Dictionary]) -> void:
	var lines: Array[String] = [_result_label.text]
	for entry in report:
		var data := Game.database.get_character(entry.id)
		var member_name := tr(data.name_key_for(Game.state)) if data != null else String(entry.id)
		if entry.levels_gained > 0:
			lines.append(tr("UI_LEVEL_UP") % [member_name, entry.experience, entry.level])
		else:
			lines.append(tr("UI_EXPERIENCE_GAINED") % [member_name, entry.experience])
	_result_label.text = "\n".join(lines)


# Scales, items and fragments under the experience lines.
func _show_loot(loot: Dictionary) -> void:
	var lines: Array[String] = [_result_label.text]
	if loot.scales > 0:
		lines.append(tr("UI_SCALES_GAINED") % loot.scales)
	for item_id in loot.items:
		var item := Game.database.get_item(item_id)
		lines.append(tr("UI_ITEM_FOUND") % (tr(item.name_key) if item != null else String(item_id)))
	if loot.fragments > 0:
		lines.append(tr("UI_FRAGMENTS_GAINED") % loot.fragments)
	_result_label.text = "\n".join(lines)


func _is_from_game() -> bool:
	return Game.pending_battle != null


# --- Tutorial ------------------------------------------------------------
# The battle waits: no commands are on screen while a tip is open, and the
# enemies only act on their own turns, so nothing moves until OK.

func _show_next_tip() -> void:
	var tip := tutorial.take_next()
	if tip == null:
		_tip_panel.hide()
		_show_skill_buttons(battle.current_actor())
		return
	if _tip_panel == null:
		_build_tip_panel()
	_clear_commands()
	_tip_line.visible = tip.line_key != ""
	if tip.speaker_key != "":
		_tip_line.text = tr("UI_TIP_SPEECH") % [tr(tip.speaker_key), tr(tip.line_key)]
	else:
		_tip_line.text = tr(tip.line_key)
	_tip_rule.text = tr(tip.rule_key)
	_tip_panel.show()
	_tip_button.grab_focus()


# Public so tests can "press" OK.
func close_tip() -> void:
	if _tip_panel != null and _tip_panel.visible:
		_show_next_tip()


func is_tip_open() -> bool:
	return _tip_panel != null and _tip_panel.visible


# A box in the middle of the screen: the character's line, the rule in gold
# under it, and OK. Wide enough for two lines of Italian, never wider than
# the 640 px screen.
func _build_tip_panel() -> void:
	_tip_panel = PanelContainer.new()
	# Above the name plates of the fighters, which have their own z_index.
	_tip_panel.z_index = 5
	_tip_panel.custom_minimum_size = Vector2(400, 0)
	_tip_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_tip_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tip_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	_tip_panel.add_child(box)
	_tip_line = Label.new()
	_tip_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_line.custom_minimum_size = Vector2(400, 0)
	box.add_child(_tip_line)
	_tip_rule = Label.new()
	_tip_rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_rule.custom_minimum_size = Vector2(400, 0)
	_tip_rule.add_theme_color_override(&"font_color", Color(1, 0.85, 0.45))
	box.add_child(_tip_rule)
	_tip_button = Button.new()
	_tip_button.text = tr("UI_OK")
	_tip_button.custom_minimum_size = COMMAND_BUTTON_SIZE
	_tip_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_tip_button.pressed.connect(close_tip)
	box.add_child(_tip_button)
	add_child(_tip_panel)


# --- Helpers -------------------------------------------------------------

func _add_view(combatant: Combatant) -> void:
	var view: BattlerView = BattlerViewScene.instantiate()
	var is_party := combatant.team == Combatant.Team.PARTY
	(_party_side if is_party else _enemy_side).add_child(view)
	_names[combatant] = _display_name(combatant)
	view.setup(combatant, _names[combatant])
	view.tapped.connect(func(tapped_view: BattlerView): tap_combatant(tapped_view.combatant))
	_views[combatant] = view
	if is_party:
		var row := PartyStatusRow.new()
		_status_rows.add_child(row)
		row.setup(combatant, _names[combatant])
		row.tapped.connect(func(tapped_row: PartyStatusRow): tap_combatant(tapped_row.combatant))
		view.refreshed.connect(row.refresh)
		_rows[combatant] = row


# Everyone on their spot. With fewer than 3 members the front spots stay
# empty; more enemies than spots would share the last one.
func _place_fighters() -> void:
	for view: BattlerView in _party_side.get_children():
		view.stand_at(PARTY_SPOTS[mini(view.get_index(), PARTY_SPOTS.size() - 1)])
	var spots: Array = ENEMY_SPOTS[clampi(_enemy_side.get_child_count(), 1, ENEMY_SPOTS.size())]
	for view: BattlerView in _enemy_side.get_children():
		view.stand_at(spots[mini(view.get_index(), spots.size() - 1)])


# The scenery of the place where the party is. The logic knows nothing about
# it: the location id is enough to find "backdrop_<location>" in the catalog.
func _show_backdrop() -> void:
	var id := StringName("backdrop_%s" % Game.state.location) if _is_from_game() else &"backdrop_default"
	if not AssetRegistry.has_asset(id):
		id = &"backdrop_default"
	var data := AssetRegistry.get_asset(id) as BackdropData
	_backdrop.show_backdrop(data)
	if data != null:
		_enemy_side.modulate = data.fighters_tint
		_party_side.modulate = data.fighters_tint


# "Corrupted Beast 1", "Corrupted Beast 2" when the same enemy appears twice.
func _display_name(combatant: Combatant) -> String:
	var number := _twin_number(combatant)
	return tr(combatant.name_key) if number == "" else "%s %s" % [tr(combatant.name_key), number]


# "1", "2"... when the same enemy appears more than once, otherwise "".
func _twin_number(combatant: Combatant) -> String:
	var twins := battle.combatants.filter(func(other: Combatant): return other.data_id == combatant.data_id)
	return str(twins.find(combatant) + 1) if twins.size() > 1 else ""


# The main commands of a turn:
#   [Transform] [Squad attack] [Attack] [Techniques] [Defend] [Items] [Swap]
# Transform and the squad attack appear only when their bar is full, at
# the FRONT of the row and in gold, so they can't be missed.
# The first skill of a character is the basic attack; the others (Combo
# branch techniques, or the form's techniques) are grouped under Techniques.
func _show_skill_buttons(actor: Combatant) -> void:
	_clear_commands()
	if battle.can_transform():
		_highlight(_add_command(tr("UI_TRANSFORM"), choose_transform), _views[actor].form_color())
	if battle.can_team_attack():
		_highlight(_add_command(tr(battle.current_team_attack().name_key), choose_team_attack), BattlerView.COMBO_COLOR)
	if not actor.skills.is_empty():
		_add_command(tr(actor.skills[0].name_key), choose_skill.bind(actor.skills[0]))
	if actor.skills.size() > 1:
		_add_command(tr("UI_TECHNIQUES"), _show_technique_buttons.bind(actor))
	_add_command(tr("UI_DEFEND"), choose_defend)
	# Items: only if the bag holds something usable in battle.
	if not _battle_items().is_empty():
		_add_command(tr("UI_ITEMS"), _show_item_buttons)
	# Swap: only if someone waits on the bench. Greyed out while
	# transformed (a member in dragon form can't go out).
	if not battle.bench.is_empty():
		var swap_button := _add_command(tr("UI_SWAP"), _show_swap_buttons)
		swap_button.disabled = not _can_swap_anyone()
	_focus_first_command()


func _can_swap_anyone() -> bool:
	for benched in battle.bench:
		if battle.can_swap(benched):
			return true
	return false


# One button per member on the bench, with their HP. A knocked out
# member is greyed out.
func _show_swap_buttons() -> void:
	_clear_commands()
	_write_log(tr("UI_CHOOSE_SWAP"))
	for benched in battle.bench:
		if not _names.has(benched):
			_names[benched] = tr(benched.name_key)
		var button := _add_command(tr("UI_BENCH_ENTRY") % [_names[benched], benched.hp], choose_swap.bind(benched))
		button.disabled = not battle.can_swap(benched)
	_add_back_button()
	_focus_first_command()


# Gold (or element) text and frame for the special commands.
func _highlight(button: Button, color: Color) -> void:
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_focus_color", color)
	button.add_theme_color_override("font_hover_color", color)


# One button per technique: "Air Slash 2 CP". A technique you can't pay
# for yet is greyed out (a finger can't press it by mistake).
func _show_technique_buttons(actor: Combatant) -> void:
	_clear_commands()
	for i in range(1, actor.skills.size()):
		var skill := actor.skills[i]
		var cost := BattleRules.combo_cost(skill)
		var text := tr("UI_TECHNIQUE_COST") % [tr(skill.name_key), cost] if cost > 0 else tr(skill.name_key)
		var button := _add_command(text, choose_skill.bind(skill))
		button.disabled = not battle.can_use_skill(skill)
		button.tooltip_text = tr(skill.description_key)
	_add_back_button()
	_focus_first_command()


# The consumables in the bag that work in battle (for now: potions).
func _battle_items() -> Array[ConsumableData]:
	var usable: Array[ConsumableData] = []
	if battle.inventory == null:
		return usable
	for item_id in battle.inventory.item_ids():
		var item := Game.database.get_item(item_id) as ConsumableData
		if item != null and item.usable_in_battle():
			usable.append(item)
	return usable


func _show_item_buttons() -> void:
	_clear_commands()
	for item in _battle_items():
		_add_command(tr("UI_ITEM_COUNT") % [tr(item.name_key), battle.inventory.count(item.id)], choose_item.bind(item))
	_add_back_button()
	_focus_first_command()


func _show_ally_buttons(item: ConsumableData) -> void:
	_clear_commands()
	_write_log(tr("UI_CHOOSE_ALLY"))
	var allies := battle.alive_on_team(Combatant.Team.PARTY)
	for ally in allies:
		_add_command(_names[ally], use_item_on.bind(item, ally))
	_start_picking(allies, func(ally: Combatant): use_item_on(item, ally))
	_add_back_button()
	_focus_first_command()


func _add_back_button() -> void:
	_add_command(tr("UI_BACK"), _show_skill_buttons.bind(battle.current_actor()))
	_can_go_back = true


# One button of the command panel, big enough for a finger.
func _add_command(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = COMMAND_BUTTON_SIZE
	button.pressed.connect(on_pressed)
	_command_row.add_child(button)
	return button


# Keyboard and controller start on the first button of the row.
func _focus_first_command() -> void:
	for child in _command_row.get_children():
		if child is Button and not child.disabled:
			child.grab_focus()
			return


# Gold frames on the fighters that can be chosen; `pick` is called with
# the one the player taps. Buttons with their names stay in the command
# row too, for keyboard and controller.
func _start_picking(choices: Array[Combatant], pick: Callable) -> void:
	_pick = pick
	for combatant in choices:
		_views[combatant].set_selectable(true)
		if _rows.has(combatant):
			_rows[combatant].set_selectable(true)


# Empties the command row and ends any target choice.
func _clear_commands() -> void:
	_clear_children(_command_row)
	_can_go_back = false
	_pick = Callable()
	for view in _views.values():
		view.set_selectable(false)
		view.set_note("")
	for row in _rows.values():
		row.set_selectable(false)


func _show_target_buttons() -> void:
	_clear_commands()
	_write_log(tr("UI_CHOOSE_TARGET"))
	var targets := battle.alive_on_team(Combatant.Team.ENEMY)
	for target in targets:
		_add_command(_names[target], choose_target.bind(target))
		_views[target].set_note(_known_matchup_note(target))
	_start_picking(targets, choose_target)
	_add_back_button()
	_focus_first_command()


# What the bestiary already knows about the chosen skill's element on this
# enemy: "debole", "resiste", or nothing (never tried, or no effect).
func _known_matchup_note(target: Combatant) -> String:
	if _chosen_skill == null or battle.bestiary == null:
		return ""
	match battle.bestiary.known_matchup(target.data_id, _chosen_skill.element):
		BattleRules.Matchup.WEAK:
			return tr("UI_WEAK_NOTE")
		BattleRules.Matchup.RESISTANT:
			return tr("UI_RESIST_NOTE")
	return ""


# A full-screen flash of colour that fades in a moment.
func _flash_screen(color: Color) -> void:
	_flash.color = Color(color, 0.7)
	_flash.show()
	var fade := create_tween()
	fade.tween_property(_flash, "color:a", 0.0, 0.35)
	fade.tween_callback(_flash.hide)


# A name (secret combo, form, squad attack) big in the middle of the
# screen for a moment.
func _show_banner(text: String, color: Color = BattlerView.COMBO_COLOR) -> void:
	var banner := Label.new()
	banner.text = text
	banner.add_theme_color_override("font_color", color)
	banner.add_theme_color_override("font_outline_color", Color.BLACK)
	banner.add_theme_constant_override("outline_size", 4)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.position.y = 56
	banner.z_index = 3
	banner.add_theme_font_size_override("font_size", 32)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(banner)
	var fade := create_tween()
	fade.tween_interval(1.2)
	fade.tween_property(banner, "modulate:a", 0.0, 0.5)
	fade.tween_callback(banner.queue_free)


# Test battle only: each member at level 1 as if they had bought every
# node of their tree (its skills AND its stat bonuses).
func _with_whole_trees(base: BattleSetup) -> BattleSetup:
	var copy: BattleSetup = base.duplicate()
	copy.party = []
	copy.bench = []
	for data in base.party:
		copy.party.append(_whole_tree_sheet(data))
	for data in base.bench:
		copy.bench.append(_whole_tree_sheet(data))
	return copy


# Shrine level 99 also unlocks every dragon form (Lin's, in the demo).
func _whole_tree_sheet(data: CharacterData) -> CharacterData:
	var member := PartyMemberState.new(data.id)
	member.shrine_level = 99
	if data.skill_tree != null:
		for node in data.skill_tree.nodes:
			member.unlocked_nodes.append(node.id)
	return Progression.current_character(data, member)


func _write_log(line: String) -> void:
	_log_label.text = line


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
