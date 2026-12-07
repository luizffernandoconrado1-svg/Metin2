extends CanvasLayer
## HUD: status (retrato, HP, XP, Gold), barra de habilidade, minimapa,
## joystick virtual, botão de ataque e mensagens na tela.

const ArcherScript = preload("res://scripts/player/archer.gd")

@onready var portrait: Control = $Root/StatusPanel/Portrait
@onready var name_label: Label = $Root/StatusPanel/NameLabel
@onready var hp_bar: ProgressBar = $Root/StatusPanel/HPBar
@onready var hp_text: Label = $Root/StatusPanel/HPBar/HPText
@onready var xp_bar: ProgressBar = $Root/StatusPanel/XPBar
@onready var xp_text: Label = $Root/StatusPanel/XPBar/XPText
@onready var gold_label: Label = $Root/StatusPanel/GoldLabel
@onready var message_label: Label = $Root/MessageLabel
@onready var inventory_button: Button = $Root/InventoryButton
@onready var interact_button: Button = $Root/InteractButton
@onready var inventory_panel: Panel = $Root/InventoryPanel
@onready var shop_panel: Panel = $Root/ShopPanel

var _player: ArcherScript = null
var _message_tween: Tween = null
var _interact_target: Node3D = null


func _ready() -> void:
	message_label.modulate.a = 0.0
	inventory_button.pressed.connect(toggle_inventory)
	interact_button.pressed.connect(_on_interact_pressed)
	shop_panel.connect("purchased", _on_item_purchased)
	_player = get_tree().get_first_node_in_group("player") as ArcherScript
	if _player == null:
		push_warning("HUD: jogador (grupo 'player') não encontrado.")
		return
	_player.stats_changed.connect(_refresh)
	_player.leveled_up.connect(_on_level_up)
	_player.died.connect(_on_player_died)
	_player.respawned.connect(_on_player_respawned)
	_player.notice.connect(_on_player_notice)
	_refresh()


func _refresh() -> void:
	if _player == null:
		return
	name_label.text = "%s  •  Lv. %d" % [_player.character_class, _player.level]
	portrait.set("level", _player.level)
	hp_bar.max_value = _player.max_hp
	hp_bar.value = _player.hp
	hp_text.text = "HP %d / %d" % [_player.hp, _player.max_hp]
	var needed: int = _player.xp_to_next_level()
	xp_bar.max_value = needed
	xp_bar.value = _player.xp
	xp_text.text = "XP %d / %d" % [_player.xp, needed]
	gold_label.text = "Gold: %d" % _player.gold


func show_message(text: String, color: Color = Color(1.0, 0.9, 0.5), duration: float = 2.0) -> void:
	message_label.text = text
	message_label.add_theme_color_override("font_color", color)
	if _message_tween != null and _message_tween.is_valid():
		_message_tween.kill()
	message_label.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(duration)
	_message_tween.tween_property(message_label, "modulate:a", 0.0, 0.6)


func _on_level_up(new_level: int) -> void:
	show_message("Nível %d alcançado!" % new_level, Color(1.0, 0.9, 0.35), 2.5)


func _on_player_died() -> void:
	show_message("Você foi derrotado... renascendo", Color(1.0, 0.4, 0.35), 2.5)


func _on_player_respawned() -> void:
	show_message("De volta à luta!", Color(0.7, 1.0, 0.6), 1.5)


# --- Inventário / loja / NPC ------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		toggle_inventory()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		if shop_panel.visible or inventory_panel.visible:
			shop_panel.call("close")
			inventory_panel.call("close")
			get_viewport().set_input_as_handled()


func toggle_inventory() -> void:
	inventory_panel.call("toggle")


func open_shop(merchant: Node) -> void:
	var title: String = "%s - %s" % [str(merchant.get("npc_name")), str(merchant.get("shop_title"))]
	var stock: Array = merchant.get("stock")
	inventory_panel.call("close")
	shop_panel.call("open_shop", title, stock)


func set_interact_target(npc: Node3D) -> void:
	_interact_target = npc
	interact_button.visible = true


func clear_interact_target(npc: Node3D) -> void:
	if npc == _interact_target:
		_interact_target = null
		interact_button.visible = false
		shop_panel.call("close")


func _on_interact_pressed() -> void:
	if _interact_target != null and is_instance_valid(_interact_target) and _interact_target.has_method("interact"):
		_interact_target.call("interact", _player)


func _on_item_purchased(item_data: Resource) -> void:
	# Depois da compra: fecha a loja, abre o inventário e destaca o item novo.
	shop_panel.call("close")
	inventory_panel.call("open")
	var inventory: Node = _player.get_node_or_null("Inventory")
	if inventory != null:
		var bag: Array = inventory.get("bag")
		for i: int in range(bag.size() - 1, -1, -1):
			var item: RefCounted = bag[i] as RefCounted
			if item != null and item.get("data") == item_data:
				inventory_panel.call("select_slot", "bag", i)
				break
	show_message("Arraste o %s para o espaço ARMA" % str(item_data.get("display_name")), Color(0.75, 1.0, 0.6), 3.5)


func _on_player_notice(text: String) -> void:
	show_message(text, Color(1.0, 0.75, 0.4), 2.0)
