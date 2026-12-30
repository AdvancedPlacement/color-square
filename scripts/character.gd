class_name Character
extends Node2D
## Base class for every character on the board.

signal health_changed(health: int)
signal died(character: Character)

@export var max_health := 100 #default. this is an export so it can be modified in the inspector for testing
@export var max_steps := 6 #distance of tiles they can travel
@export var ability_cooldown := 2  #in turns

var health := 0
var cooldown_left := 0
var board: Node2D  #set by the PathController

func _ready() -> void:
	health = max_health #on creation, set health to max health 

func take_damage(amount: int) -> void:
	health = max(health - amount, 0)
	health_changed.emit(health)
	if health <= 0:
		died.emit(self) #give signal, F

func heal(amount: int) -> void:
	health = min(health + amount, max_health)
	health_changed.emit(health)

func start_turn() -> void:
	cooldown_left = max(cooldown_left - 1, 0)

# Activated by the player, before moving. Don't override this one.
func use_ability(cell: Vector2i) -> bool:
	if cooldown_left > 0 or not _perform_ability(cell):
		return false
	cooldown_left = ability_cooldown
	return true

# Override these two in your characters
func _perform_ability(_cell: Vector2i) -> bool:
	return false

func _after_move(_walked: Array[Vector2i]) -> void:
	pass
