extends Node3D
var done := false
@onready var player: Node3D = get_node("../Player")
func can_interact() -> bool:
    return not done and global_position.distance_to(player.global_position) < 3.0
func interact() -> String:
    done = true
    return "You helped Hana prepare the gathering supplies. Thank you!"
