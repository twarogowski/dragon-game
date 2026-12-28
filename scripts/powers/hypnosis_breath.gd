class_name HypnosisBreath
extends DragonPower
## Hipnoza: kolorowe kręgi, które płyną z paszczy i rosną.

const RINGS := 6
const SPEED := 0.75  # tyle razy na sekundę krąg przebywa całą drogę

var _time: float = 0.0
var _rings: Array[MeshInstance3D] = []


func _ready() -> void:
	var shape := TorusMesh.new()
	shape.inner_radius = 0.86
	shape.outer_radius = 1.0
	shape.rings = 28
	shape.ring_segments = 5
	for i in RINGS:
		var ring := MeshInstance3D.new()
		ring.mesh = shape
		ring.material_override = SpellWave.glow(color if i % 2 == 0 else Color("7df0ff"), 0.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visible = false
		add_child(ring)
		_rings.append(ring)


func _process(delta: float) -> void:
	if active:
		_time += delta * SPEED
	var far := reach * strength
	for i in RINGS:
		var ring := _rings[i]
		ring.visible = active
		if not active:
			continue
		var way := fposmod(_time + float(i) / RINGS, 1.0)
		var wide := 0.15 + far * way * tan(deg_to_rad(spread))
		var wobble := sin((_time * 3.0 + way * 2.0) * TAU) * 0.12
		ring.position = Vector3(0, 0, -far * way)
		ring.basis = Basis(Vector3.RIGHT, PI / 2 + wobble).scaled(Vector3.ONE * wide)
		(ring.material_override as StandardMaterial3D).albedo_color.a = 0.75 * sin(way * PI)
