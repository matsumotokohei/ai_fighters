extends Node
# ============================================================
# SceneManager.gd — シーン遷移管理（オートロード推奨）
# Godot 3.6互換
# ============================================================

var current_scene: Node = null
var transition_active: bool = false

func _ready() -> void:
	var root = get_tree().root
	current_scene = root.get_child(root.get_child_count() - 1)

func goto_scene(path: String) -> void:
	if transition_active:
		print("[SCENE] goto_scene blocked: transition_active=", transition_active)
		return
	transition_active = true
	print("[SCENE] goto_scene: ", path)
	
	# フェードアウトエフェクト
	var fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.rect_size = get_viewport().size
	fade.rect_position = -get_viewport().size / 2
	get_tree().current_scene.add_child(fade)
	
	var tween_out = Tween.new()
	add_child(tween_out)
	tween_out.interpolate_property(fade, "color", Color(0, 0, 0, 0), Color(0, 0, 0, 1), 0.3, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT)
	tween_out.start()
	yield(tween_out, "tween_completed")
	tween_out.queue_free()
	# NOTE: fade は change_scene で旧シーンが解放されるため queue_free 不要（既に子として追加済み）
	print("[SCENE] calling change_scene...")
	var err = get_tree().change_scene(path)
	print("[SCENE] change_scene result: ", err)
	if err != OK:
		print("[SCENE] Failed to load scene: ", path)
		transition_active = false
		return
	
	# フェードイン
	current_scene = get_tree().current_scene
	print("[SCENE] new current_scene: ", current_scene.name if current_scene else "null")
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.rect_size = get_viewport().size
	fade.rect_position = -get_viewport().size / 2
	current_scene.add_child(fade)
	
	var tween_in = Tween.new()
	add_child(tween_in)
	tween_in.interpolate_property(fade, "color", Color(0, 0, 0, 1), Color(0, 0, 0, 0), 0.3, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT)
	tween_in.start()
	yield(tween_in, "tween_completed")
	tween_in.queue_free()
	fade.queue_free()
	
	transition_active = false
	print("[SCENE] goto_scene complete!")
