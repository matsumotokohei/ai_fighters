extends Control
# ============================================================
# DriveMeter.gd — ドライブゲージ表示 (6ストック)
# ============================================================

var fighter = null
var current_drive: float = 6.0
var max_drive: float = 6.0

var stock_colors = {
	"normal": Color(0.0, 0.5, 1.0),
	"empty": Color(0.2, 0.2, 0.2),
	"burnout": Color(0.8, 0.1, 0.1)
}
var stock_count: int = 6

onready var stocks: Node = $Stocks
var stock_rects: Array = []

func _ready() -> void:
	rect_min_size = Vector2(200, 20)
	_init_stocks()

func _init_stocks() -> void:
	for i in range(stock_count):
		var rect = ColorRect.new()
		rect.rect_size = Vector2(28, 18)
		rect.rect_position = Vector2(i * 32, 0)
		rect.color = stock_colors["normal"]
		stocks.add_child(rect)
		stock_rects.append(rect)

func connect_fighter(fighter_node) -> void:
	fighter = fighter_node
	var _err = fighter_node.connect("drive_changed", self, "_on_drive_changed")
	_on_drive_changed(fighter_node.drive, fighter_node.max_drive)

func _on_drive_changed(new_drive: float, new_max: float) -> void:
	current_drive = new_drive
	max_drive = new_max
	_update_stocks()

func _update_stocks() -> void:
	if stock_rects.empty():
		return
	for i in range(min(stock_count, stock_rects.size())):
		var threshold = i + 1
		if current_drive >= threshold:
			stock_rects[i].color = stock_colors["normal"]
		elif current_drive >= threshold - 0.5:
			stock_rects[i].color = stock_colors["normal"].linear_interpolate(stock_colors["empty"], 0.5)
		else:
			stock_rects[i].color = stock_colors["empty"]
