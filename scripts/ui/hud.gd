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

var _player: ArcherScript = null
var _message_tween: Tween = null


func _ready() -> void:
	message_label.modulate.a = 0.0
	_player = get_tree().get_first_node_in_group("player") as ArcherScript
	if _player == null:
		push_warning("HUD: jogador (grupo 'player') não encontrado.")
		return
	_player.stats_changed.connect(_refresh)
	_player.leveled_up.connect(_on_level_up)
	_player.died.connect(_on_player_died)
	_player.respawned.connect(_on_player_respawned)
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
