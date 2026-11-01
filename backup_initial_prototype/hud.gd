extends CanvasLayer
@onready var prompt: Label = $Prompt
@onready var message: Label = $Message
@onready var objective: Label = $Objective
@onready var guide: Node3D = get_tree().get_first_node_in_group("guide")
var timer := 0.0
func _ready() -> void:
    _bind("move_forward", [KEY_W, KEY_UP])
    _bind("move_back", [KEY_S, KEY_DOWN])
    _bind("move_left", [KEY_A, KEY_LEFT])
    _bind("move_right", [KEY_D, KEY_RIGHT])
    _bind("jump", [KEY_SPACE])
    _bind("interact", [KEY_E])
    message.text = "Welcome to Abay. Find Hana near the courtyard and press E to talk."
    timer = 8.0
func _process(delta: float) -> void:
    if timer > 0.0:
        timer -= delta
        if timer <= 0.0: message.text = ""
    var near := guide != null and guide.can_interact()
    prompt.text = "E  Talk to Hana" if near else "WASD / Arrow keys: move     Space: jump"
    if near and Input.is_action_just_pressed("interact"):
        message.text = guide.interact()
        timer = 6.0
        objective.text = "Objective complete: Help Hana prepare the gathering."
func _bind(action: String, keys: Array) -> void:
    if not InputMap.has_action(action): InputMap.add_action(action)
    for code in keys:
        var event := InputEventKey.new()
        event.physical_keycode = code
        if not InputMap.action_has_event(action, event): InputMap.action_add_event(action, event)
