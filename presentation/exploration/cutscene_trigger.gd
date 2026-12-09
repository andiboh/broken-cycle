# An invisible zone on the map: when the player walks in, a cutscene plays
# (if its story conditions allow it). The map listens to `player_entered`.
class_name CutsceneTrigger
extends Area2D

signal player_entered(cutscene: CutsceneData)

@export var cutscene: CutsceneData


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is FieldPlayer:
		player_entered.emit(cutscene)
