class_name SpeechBubbles
extends Control
## Dymki nad głowami mówiących mieszkańców i zwierząt, na ekranie jednego gracza.
## Mówi każdy z grupy „speaker”: ma tekst speech i metodę speech_point().

const MAX_BUBBLES := 6
const HEARING := 38.0  # z tylu metrów widać dymek
const MARGIN := Vector2(14, 9)
const WIDTH := 210.0
const TAIL := 13.0
const PAPER := Color("fffdf5")
const INK := Color("2b2118")

var camera: Camera3D

var _bubbles: Array[Dictionary] = []


func _process(_delta: float) -> void:
	_bubbles.clear()
	if camera:
		_collect()
	queue_redraw()


## Ile dymków widać teraz na ekranie.
func count() -> int:
	return _bubbles.size()


func _collect() -> void:
	var speakers: Array[Node] = []
	for speaker in get_tree().get_nodes_in_group("speaker"):
		if speaker.speech == "":
			continue
		var point: Vector3 = speaker.speech_point()
		if (
			camera.global_position.distance_to(point) < HEARING
			and camera.is_position_in_frustum(point)
		):
			speakers.append(speaker)
	var eye := camera.global_position
	speakers.sort_custom(
		func(a: Node, b: Node) -> bool:
			return eye.distance_to(a.speech_point()) < eye.distance_to(b.speech_point())
	)
	var view := camera.get_viewport().get_visible_rect().size
	for speaker in speakers.slice(0, MAX_BUBBLES):
		var point: Vector3 = speaker.speech_point()
		var tip := camera.unproject_position(point) / view * size
		var far := eye.distance_to(point)
		_add(speaker.speech, tip, clampi(int(remap(far, 6.0, HEARING, 19.0, 13.0)), 13, 19))


func _add(text: String, tip: Vector2, font_size: int) -> void:
	var font := get_theme_default_font()
	var area := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size)
	var box := Rect2(
		tip - Vector2(area.x / 2 + MARGIN.x, area.y + MARGIN.y * 2 + TAIL), area + MARGIN * 2
	)
	box.position.x = clampf(box.position.x, 6.0, maxf(size.x - box.size.x - 6.0, 6.0))
	for other in _bubbles:  # bliższe dymki mają pierwszeństwo, dalsze odsuwają się w górę
		if box.grow(4).intersects(other.box):
			box.position.y = other.box.position.y - box.size.y - 6.0
	box.position.y = maxf(box.position.y, 6.0)
	_bubbles.append({text = text, tip = tip, box = box, font_size = font_size})


func _draw() -> void:
	var font := get_theme_default_font()
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.border_color = INK
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(12)
	paper.anti_aliasing = true
	for i in range(_bubbles.size() - 1, -1, -1):
		var bubble := _bubbles[i]
		var box: Rect2 = bubble.box
		var tip: Vector2 = bubble.tip
		draw_style_box(paper, box)
		var root := Vector2(clampf(tip.x, box.position.x + 20, box.end.x - 20), box.end.y - 2)
		var tail := PackedVector2Array([root + Vector2(-8, 0), root + Vector2(8, 0), tip])
		if tip.y > box.end.y:
			draw_colored_polygon(tail, PAPER)
			draw_line(tail[0] + Vector2(0, 1), tip, INK, 2.0, true)
			draw_line(tail[1] + Vector2(0, 1), tip, INK, 2.0, true)
		var place := box.position + MARGIN + Vector2(0, font.get_ascent(bubble.font_size))
		draw_multiline_string(
			font,
			place,
			bubble.text,
			HORIZONTAL_ALIGNMENT_CENTER,
			box.size.x - MARGIN.x * 2,
			bubble.font_size,
			-1,
			INK
		)
