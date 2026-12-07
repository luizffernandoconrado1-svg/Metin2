extends RefCounted
## Um item concreto no inventário (ex.: o arco que você comprou), com
## atributos sorteados próprios.

const ItemData = preload("res://scripts/items/item_data.gd")

var data: ItemData = null
var attack_speed_bonus: int = 0


static func create(item_data: ItemData) -> RefCounted:
	var inst: RefCounted = load("res://scripts/items/item_instance.gd").new()
	inst.set("data", item_data)
	inst.set("attack_speed_bonus", randi_range(item_data.attack_speed_min, item_data.attack_speed_max))
	return inst


func is_weapon() -> bool:
	return data != null and data.slot_type == "weapon"


func roll_attack() -> int:
	if data == null:
		return 0
	return randi_range(data.attack_min, data.attack_max)


func get_display_name() -> String:
	if data == null:
		return "?"
	return data.display_name


func describe() -> String:
	if data == null:
		return ""
	var lines: PackedStringArray = PackedStringArray()
	lines.append(data.display_name)
	if is_weapon():
		lines.append("ATK: %d - %d" % [data.attack_min, data.attack_max])
		lines.append("Vel. Atk: +%d%%" % attack_speed_bonus)
	if not data.description.is_empty():
		lines.append(data.description)
	return "\n".join(lines)
