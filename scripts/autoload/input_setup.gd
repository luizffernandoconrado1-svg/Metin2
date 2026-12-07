extends Node
## Registra as ações de entrada (teclado) em tempo de execução.
## Assim o project.godot fica enxuto e as ações sempre existem,
## mesmo que o Input Map do editor seja limpo.

const KEY_BINDINGS: Dictionary = {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"attack": [KEY_SPACE, KEY_J],
	"walk": [KEY_SHIFT],
	"inventory": [KEY_I, KEY_B],
	"interact": [KEY_E],
}


func _ready() -> void:
	for action_name: String in KEY_BINDINGS.keys():
		var action: StringName = StringName(action_name)
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		var keys: Array = KEY_BINDINGS[action_name]
		for key_code: int in keys:
			var ev: InputEventKey = InputEventKey.new()
			ev.physical_keycode = key_code as Key
			if not InputMap.action_has_event(action, ev):
				InputMap.action_add_event(action, ev)
