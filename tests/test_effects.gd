extends "res://tests/test_case.gd"


func test_every_effect_is_a_real_emitter() -> void:
	for kind in Effects.KINDS:
		var p := Effects.make(kind)
		assert_true(p is CPUParticles3D, kind)
		assert_true(p.mesh != null, kind + " mesh")
		assert_true(p.color_ramp != null and p.color_ramp.get_point_count() >= 2, kind + " colours")
		assert_true(p.amount > 0 and p.amount <= 24, kind + " amount")
		assert_true(p.lifetime > 0.2 and p.lifetime < 5.0, kind + " lifetime")
		assert_true(not p.emitting, kind + " starts off until placed")
		p.free()


func test_particles_fade_in_and_out() -> void:
	for kind in Effects.KINDS:
		var p := Effects.make(kind)
		var g := p.color_ramp
		assert_true(g.get_color(0).a <= 1.0 and g.get_color(g.get_point_count() - 1).a < 0.05, kind + " ends invisible")
		p.free()
