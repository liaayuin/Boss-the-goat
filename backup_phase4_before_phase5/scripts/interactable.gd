extends Node3D
## Anything the player can press [E] on. Attach to a Node3D; set prompt_text/radius/enabled.

signal interacted(who)

var prompt_text: String = ""
var radius: float = 2.6
var enabled: bool = true


func _ready() -> void:
	add_to_group("interactable")


func can_interact() -> bool:
	return enabled and visible


func interact(who) -> void:
	interacted.emit(who)
