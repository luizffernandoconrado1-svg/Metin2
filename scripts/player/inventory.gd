extends Node
## Inventário do jogador: bolsa com N espaços + espaço de arma equipada.
## Toda mudança emite `changed`; o arqueiro escuta para trocar o arco na mão
## e recalcular ATK / velocidade de ataque.

signal changed

const ItemInstance = preload("res://scripts/items/item_instance.gd")

const KIND_BAG: String = "bag"
const KIND_WEAPON: String = "weapon"

@export var bag_size: int = 20

## Cada posição: ItemInstance ou null.
var bag: Array = []
var weapon: ItemInstance = null


func _ready() -> void:
	bag.resize(bag_size)
	bag.fill(null)


func get_item(kind: String, index: int) -> ItemInstance:
	if kind == KIND_WEAPON:
		return weapon
	if index >= 0 and index < bag.size():
		return bag[index] as ItemInstance
	return null


func first_free_index() -> int:
	for i: int in bag.size():
		if bag[i] == null:
			return i
	return -1


func add_item(item: ItemInstance) -> bool:
	var index: int = first_free_index()
	if index < 0:
		return false
	bag[index] = item
	changed.emit()
	return true


## Pode largar o item vindo de (from_kind, from_index) em (to_kind, to_index)?
func can_move(from_kind: String, from_index: int, to_kind: String, to_index: int) -> bool:
	var moving: ItemInstance = get_item(from_kind, from_index)
	if moving == null:
		return false
	if from_kind == to_kind and from_index == to_index:
		return false
	if to_kind == KIND_WEAPON:
		return moving.is_weapon()
	if to_kind == KIND_BAG:
		if to_index < 0 or to_index >= bag.size():
			return false
		# Tirando a arma para a bolsa: se trocar com outro item, ele precisa ser arma.
		if from_kind == KIND_WEAPON:
			var other: ItemInstance = get_item(KIND_BAG, to_index)
			return other == null or other.is_weapon()
		return true
	return false


func move(from_kind: String, from_index: int, to_kind: String, to_index: int) -> bool:
	if not can_move(from_kind, from_index, to_kind, to_index):
		return false
	var moving: ItemInstance = get_item(from_kind, from_index)
	var other: ItemInstance = get_item(to_kind, to_index)
	_set_item(to_kind, to_index, moving)
	_set_item(from_kind, from_index, other)
	changed.emit()
	return true


## Atalho (duplo clique): equipa da bolsa ou desequipa para a bolsa.
func quick_use(kind: String, index: int) -> bool:
	if kind == KIND_BAG:
		return move(KIND_BAG, index, KIND_WEAPON, 0)
	if kind == KIND_WEAPON and weapon != null:
		var free_index: int = first_free_index()
		if free_index < 0:
			return false
		return move(KIND_WEAPON, 0, KIND_BAG, free_index)
	return false


func _set_item(kind: String, index: int, item: ItemInstance) -> void:
	if kind == KIND_WEAPON:
		weapon = item
	elif index >= 0 and index < bag.size():
		bag[index] = item
