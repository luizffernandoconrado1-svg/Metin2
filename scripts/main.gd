extends Node3D
## Cena principal: organiza mundo, jogador, monstros, câmera e HUD.
## A lógica de cada parte fica no script do próprio nó.

@onready var player: Node3D = $Player
@onready var projectiles: Node3D = $Projectiles


func _ready() -> void:
	randomize()
