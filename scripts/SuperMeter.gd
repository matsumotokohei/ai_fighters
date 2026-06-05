extends Control
# ============================================================
# SuperMeter.gd — スーパーゲージ表示
# ============================================================

var fighter = null
var current_meter: float = 0.0
var max_meter: float = 300.0

# 各レベルごとの色
var level_colors = [
	Color(0.3, 0.3, 0.3),   # 0: なし
	Color(0.2, 0.5, 0.8),   # 1: 青
	Color(0.2, 0.8, 0.5),   # 2: 緑
	Color(0.9, 0.7, 0.1)    # 3: 金
]

onready var meter_fill: ColorRect = $MeterFill
onready var meter_bg: ColorRect = $MeterBG
onready var level_label: Label = $LevelLabel

# レベルドット表示用パラメータ
var dot_radius: float = 4.0
var dot_spacing: float = 14.0
var dot_y_offset: float = 10.0  # メーター下部からのオフセット

func _ready() -> void:
	rect_min_size = Vector2(300, 20)
	_update_meter()

func connect_fighter(fighter_node) -> void:
	fighter = fighter_node
	var _err = fighter_node.connect("meter_changed", self, "_on_meter_changed")
	_on_meter_changed(fighter_node.meter, fighter_node.max_meter)

func _on_meter_changed(new_meter: float, new_max: float) -> void:
	max_meter = new_max
	current_meter = new_meter
	_update_meter()

func _update_meter() -> void:
	if not meter_fill or max_meter <= 0:
		return
	
	var ratio = current_meter / max_meter
	# rect_scale.x で比率指定
	meter_fill.rect_scale.x = ratio
	meter_fill.rect_size.x = rect_size.x
	
	# レベル判定 (100ごとに1レベル)
	var level = int(current_meter / 100.0) + 1
	if current_meter <= 0:
		level = 0
	level = min(level, level_colors.size() - 1)
	meter_fill.color = level_colors[level]
	
	if level_label:
		level_label.text = "Lv." + str(level)
	
	# レベルドット再描画
	update()

func _draw() -> void:
	# レベルドットを描画（最大3つ）
	var level = int(current_meter / 100.0) + 1 if current_meter > 0 else 0
	level = min(level, 3)
	
	var dot_start_x = rect_size.x - 30  # 右端から30px左
	var dot_y = rect_size.y - dot_y_offset
	
	for i in range(3):
		var dot_x = dot_start_x + i * dot_spacing
		var is_active = i < level
		var dot_color = level_colors[level] if is_active else Color(0.3, 0.3, 0.3)
		var alpha = 1.0 if is_active else 0.4
		draw_circle(Vector2(dot_x, dot_y), dot_radius, Color(dot_color.r, dot_color.g, dot_color.b, alpha))
