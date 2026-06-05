extends Control
# ============================================================
# HealthBar.gd — 体力ゲージ表示
# ============================================================

var fighter = null
var player_index: int = 0
var max_health: float = 1000.0
var current_health: float = 1000.0
var display_health: float = 1000.0  # アニメーション表示用

# 色設定
var bar_color: Color = Color(0.2, 0.8, 0.2)
var damage_color: Color = Color(0.8, 0.2, 0.2)
var bg_color: Color = Color(0.1, 0.1, 0.1)

onready var bar_fill: ColorRect = $BarFill
onready var bar_damage: ColorRect = $BarDamage
onready var bar_bg: ColorRect = $BarBG
onready var label: Label = $Label

func _ready() -> void:
	# サイズ設定
	rect_min_size = Vector2(400, 30)
	
	# 初期化
	_update_bar()

func connect_fighter(fighter_node) -> void:
	fighter = fighter_node
	var _err = fighter_node.connect("health_changed", self, "_on_health_changed")
	_on_health_changed(fighter_node.health, fighter_node.max_health)

func _on_health_changed(new_health: float, new_max: float) -> void:
	max_health = new_max
	current_health = new_health
	_update_bar()

func _process(delta: float) -> void:
	# ダメージのアニメーション追従
	if display_health > current_health:
		display_health = max(current_health, display_health - delta * 150)
		_update_damage_bar()

func _update_bar() -> void:
	if not bar_fill or max_health <= 0:
		return
	
	var ratio = current_health / max_health
	# rect_scale.x で比率指定（0.0〜1.0）
	bar_fill.rect_scale.x = ratio
	bar_fill.rect_size.x = rect_size.x  # ベース幅は親のフルサイズ
	
	# 体力に応じて色変更
	if ratio > 0.5:
		bar_fill.color = Color(0.2, 0.8, 0.2)  # 緑
	elif ratio > 0.25:
		bar_fill.color = Color(0.9, 0.7, 0.1)  # 黄
	else:
		bar_fill.color = Color(0.9, 0.2, 0.1)  # 赤

func _update_damage_bar() -> void:
	if not bar_damage or max_health <= 0:
		return
	var ratio = display_health / max_health
	bar_damage.rect_scale.x = ratio
	bar_damage.rect_size.x = rect_size.x
	
func set_label(text: String) -> void:
	if label:
		label.text = text
