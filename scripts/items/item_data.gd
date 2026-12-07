extends Resource
## Definição de um item (arquivo .tres em res://data/items/).
## Os valores aqui são o "molde"; cada cópia comprada vira um ItemInstance
## com seus próprios atributos sorteados.

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export_enum("weapon") var slot_type: String = "weapon"
@export var weapon_type: String = "bow"
@export var price: int = 10

@export_group("Atributos")
## Dano extra por flecha, sorteado a cada disparo entre min e max.
@export var attack_min: int = 5
@export var attack_max: int = 10
## Bônus de velocidade de ataque (%), sorteado uma vez quando o item é criado.
@export var attack_speed_min: int = 3
@export var attack_speed_max: int = 8

@export_group("Visual")
## Ícone opcional. Sem ícone, a HUD desenha um ícone pelo icon_kind.
@export var icon: Texture2D
@export var icon_kind: String = "bow"
## Modelo 3D mostrado na mão do personagem.
@export var model_scene: PackedScene
@export var model_position: Vector3 = Vector3.ZERO
@export var model_rotation_degrees: Vector3 = Vector3.ZERO
@export var model_scale: float = 1.0
