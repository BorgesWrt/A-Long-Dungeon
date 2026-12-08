extends Control

var arena: Node3D
var flash := 0.0
var font := ThemeDB.fallback_font

func _process(delta: float) -> void:
	flash = maxf(0, flash - delta)
	queue_redraw()

func text_at(point: Vector2, text: String, size_px: int, color := Color.WHITE) -> void:
	draw_string(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)

func _draw() -> void:
	var player: CharacterBody3D = arena.get_node("Mage")
	var center := size / 2
	var accent := Color(0.72, 0.64, 1)
	var has_target: bool = is_instance_valid(player.target) and player.target.health > 0
	var reticle_color := Color(1, 0.5, 0.2) if has_target else Color(0.9, 0.9, 1, 0.85)
	draw_arc(center, 7, 0, TAU, 32, reticle_color, 1.5, true)
	draw_circle(center, 2, reticle_color)
	for offset in [Vector2(-15, 0), Vector2(15, 0), Vector2(0, -15), Vector2(0, 15)]:
		draw_line(center + offset, center + offset * 0.7, reticle_color, 2, true)
	if has_target and not player.camera.is_position_behind(player.target.global_position):
		var pos: Vector2 = player.camera.unproject_position(player.target.global_position + Vector3.UP * 0.9)
		draw_arc(pos, 35, 0, TAU, 48, Color(1, 0.5, 0.2, 0.8), 2, true)
	draw_style_box(panel(), Rect2(24, 24, 360, 78))
	text_at(Vector2(42, 54), "A LONG DUNGEON", 22, accent)
	text_at(Vector2(42, 81), "SALVIN / ТРЕНИРОВОЧНАЯ АРЕНА", 14, Color(0.7, 0.75, 0.85))
	text_at(Vector2(size.x - 195, 52), "ПОБЕЖДЕНО  %02d" % arena.kills, 18)
	draw_style_box(panel(), Rect2(24, size.y - 120, 310, 94))
	text_at(Vector2(42, size.y - 89), "ЗДОРОВЬЕ  %d / 100" % player.health, 18)
	draw_rect(Rect2(42, size.y - 70, 272, 13), Color(0.16, 0.17, 0.23))
	draw_rect(Rect2(42, size.y - 70, 272 * player.health / 100, 13), Color(0.5, 0.43, 0.92))
	text_at(Vector2(42, size.y - 36), "R — начать заново", 14, Color(0.7, 0.75, 0.85))
	draw_style_box(panel(), Rect2(center.x - 200, size.y - 106, 460, 80))
	text_at(Vector2(center.x - 180, size.y - 76), "ЛКМ - МАГИЧЕСКИЙ РАЗРЯД", 17, accent)
	text_at(Vector2(center.x - 180, size.y - 46), "Q - ФАЕРБОЛ   " + ("ГОТОВ" if player.fireball_cd <= 0 else "%.1f с" % player.fireball_cd), 19, Color(1, 0.6, 0.26))
	text_at(Vector2(26, size.y - 139), "WASD — движение, Shift — бег, Пробел — прыжок", 15, Color(0.82, 0.84, 0.9))
	if flash > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.06, 0.02, flash * 0.5))
	if player.dead:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.02, 0.05, 0.8))
		text_at(center + Vector2(-170, -10), "МАГ ПОВЕРЖЕН", 36, accent)
		text_at(center + Vector2(-125, 35), "Нажми R для новой попытки", 20)
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		text_at(center + Vector2(-180, 80), "Нажми ЛКМ, чтобы вернуться в игру", 20)

func panel() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.04, 0.07, 0.9)
	style.border_color = Color(0.35, 0.3, 0.5, 0.8)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	return style
