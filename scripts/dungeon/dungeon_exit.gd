class_name DungeonExit
extends Usable
## Słup światła, który wyprowadza wszystkich na powierzchnię.

const TOGETHER := 8.0

var dungeon: Dungeon


func _ready() -> void:
	reach = 2.6
	var beam := MeshInstance3D.new()
	var pillar := CylinderMesh.new()
	pillar.top_radius = 1.0
	pillar.bottom_radius = 1.0
	pillar.height = 5.0
	pillar.cap_top = false
	pillar.cap_bottom = false
	beam.mesh = pillar
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE])
	var paint := SpellWave.glow(Color("cfe9ff"), 0.45)
	var strip := GradientTexture2D.new()
	strip.gradient = fade
	strip.fill_to = Vector2(0, 0.5)  # w CylinderMesh bok zajmuje górną połowę tekstury
	strip.width = 4
	strip.height = 64
	paint.albedo_texture = strip
	beam.material_override = paint
	beam.position.y = 2.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	var light := OmniLight3D.new()
	light.light_color = Color("cfe9ff")
	light.light_energy = 1.4
	light.omni_range = 7.0
	light.position.y = 1.6
	add_child(light)


func prompt_for(rider: Rider) -> String:
	if not rider.fighter.active or rider.fighter.is_down:
		return ""
	return "wyjdź na powierzchnię" if can_use(rider) else "Poczekaj tu na drugiego gracza"


func can_use(_rider: Rider) -> bool:
	return is_party_here(TOGETHER)


func use(_rider: Rider) -> void:
	dungeon.leave()
