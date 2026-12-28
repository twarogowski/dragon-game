class_name SpiderModel
extends RiderModel
## Porusza ośmioma nogami pająka. Skok do przodu zastępuje mu cios bronią.

const LEGS := 4
const ANGLES: Array[float] = [0.75, 0.25, -0.3, -0.85]  # to samo co w generate_cave_monsters.py


func _process(delta: float) -> void:
	_time += delta
	_step += delta * speed * 4.2
	var stride := clampf(speed / 2.0, 0.0, 1.0)
	for n in LEGS:
		for letter: StringName in SIDES:
			var side := SIDES[letter]
			# Sąsiednie nogi idą na zmianę, tak jak u prawdziwego pająka.
			var phase := _step + (PI if (n + int(side > 0.0)) % 2 == 0 else 0.0)
			var lift := maxf(cos(phase), 0.0) * 0.35 * stride
			lift += sin(_time * 1.7 + n) * 0.02
			if strike >= 0.0 and n == 0:  # przednie nogi unosi do ataku
				lift += lerpf(0.9, -0.1, smoothstep(0.3, 0.75, strike))
			var sweep := sin(phase) * 0.32 * stride
			var turn := Quaternion(Vector3.UP, side * sweep)
			var out := Vector3(cos(ANGLES[n]) * side, 0, -sin(ANGLES[n]))
			turn *= Quaternion(out.cross(Vector3.UP).normalized(), lift)
			_rig.turn("Leg%d%s" % [n, letter], turn)
	_rig.turn(&"Torso", Quaternion(Vector3.RIGHT, 0.06 * sin(_time * 2.2) + _rear_up() * 0.35))
	_rig.turn(&"Head", Quaternion(Vector3.UP, 0.18 * sin(_time * 0.9) * (1.0 - stride)))
	_root.rotation.x = lerpf(_root.rotation.x, _rear_up() * 0.35, 1.0 - exp(-12.0 * delta))
	_root.position.y = absf(sin(_step * 2.0)) * 0.03 * stride


func _rear_up() -> float:
	if gesture == &"cheer":
		return 1.0
	return 1.0 - smoothstep(0.3, 0.75, strike) if strike >= 0.0 else 0.0
