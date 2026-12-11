extends Node

## Stylized Comic & Atmospheric 3D VFX Manager for Totally Earthling!
## Uses Godot 4 GPUParticles3D + Tweens with zero external sprite dependencies:
## - Golden sunlit dust motes floating through storefront sunbeams (Layer 1)
## - Tactile Cold Frost Mist & Warm Rising Steam particles (Layer 4 ONLY -> TORSO exclusive!)
## - Comic sparkle/star pop bursts on grab, place, and face-glitch fix
## - Festive checkout barcode flash + confetti/coin fountain on payment!
## - Coral comic shock sparks when Mart Staff spots a weird face or wrong decoy

var _fade_grad_tex: GradientTexture1D
var _confetti_grad_tex: GradientTexture1D


func _ready() -> void:
	_build_gradients()


func _build_gradients() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.78, 1.0])
	g.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.95),
		Color(1.0, 1.0, 1.0, 0.80),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	_fade_grad_tex = GradientTexture1D.new()
	_fade_grad_tex.gradient = g

	var cg := Gradient.new()
	cg.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 0.85, 1.0])
	cg.colors = PackedColorArray([
		Color(1.0, 0.86, 0.22, 1.0),
		Color(0.24, 0.92, 0.62, 1.0),
		Color(0.32, 0.76, 1.0, 1.0),
		Color(0.98, 0.40, 0.36, 0.9),
		Color(1.0, 0.86, 0.22, 0.0),
	])
	_confetti_grad_tex = GradientTexture1D.new()
	_confetti_grad_tex.gradient = cg


func _make_particle_mesh(shape: String, size_val: float, emission_energy: float = 1.1) -> Mesh:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color.WHITE
	m.emission_energy_multiplier = emission_energy

	if shape == "box":
		var bm := BoxMesh.new()
		bm.size = Vector3(size_val, size_val * 0.65, size_val * 0.25)
		bm.material = m
		return bm
	var sm := SphereMesh.new()
	sm.radius = size_val * 0.5
	sm.height = size_val
	sm.radial_segments = 8
	sm.rings = 4
	sm.material = m
	return sm


func spawn_ambient_sun_dust(parent: Node3D) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = Vector3(0.0, 2.2, 4.5)
	p.amount = 90
	p.lifetime = 6.5
	p.preprocess = 3.0
	p.layers = 1
	p.visibility_aabb = AABB(Vector3(-12, -3, -14), Vector3(24, 6, 26))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9.5, 1.8, 10.5)
	pm.direction = Vector3(0.2, 0.4, -0.3)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.08
	pm.initial_velocity_max = 0.26
	pm.gravity = Vector3(0.0, 0.02, 0.0)
	pm.scale_min = 0.55
	pm.scale_max = 1.35
	pm.color = Color(1.0, 0.95, 0.72, 0.65)
	pm.color_ramp = _fade_grad_tex
	p.process_material = pm
	p.draw_pass_1 = _make_particle_mesh("sphere", 0.055, 1.35)
	parent.add_child(p)
	return p


func attach_item_tactile_vfx(parent: Node3D, temp_key: String) -> GPUParticles3D:
	# Visual Layer 4 ONLY -> visible exclusively to TORSO (cam_arms.cull_mask = 1 | 4)!
	var p := GPUParticles3D.new()
	p.position = Vector3(0.0, 0.26, 0.0)
	p.amount = 18
	p.lifetime = 1.45
	p.layers = 4

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.24
	pm.color_ramp = _fade_grad_tex
	if temp_key == "cold":
		# Crisp icy blue frost crystals gently sinking & twinkling
		pm.direction = Vector3(0.0, -1.0, 0.0)
		pm.spread = 65.0
		pm.initial_velocity_min = 0.10
		pm.initial_velocity_max = 0.30
		pm.gravity = Vector3(0.0, -0.35, 0.0)
		pm.scale_min = 0.5
		pm.scale_max = 1.15
		pm.color = Color(0.42, 0.90, 1.0, 0.92)
		p.draw_pass_1 = _make_particle_mesh("box", 0.075, 1.75)
	else:
		# Soft warm coral-amber rising heat puffs
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 35.0
		pm.initial_velocity_min = 0.24
		pm.initial_velocity_max = 0.52
		pm.gravity = Vector3(0.0, 0.22, 0.0)
		pm.scale_min = 0.65
		pm.scale_max = 1.45
		pm.color = Color(1.0, 0.56, 0.26, 0.85)
		p.draw_pass_1 = _make_particle_mesh("sphere", 0.085, 1.55)

	p.process_material = pm
	parent.add_child(p)
	return p


func spawn_comic_burst(parent: Node3D, world_pos: Vector3, col: Color, count: int = 22) -> void:
	var p := GPUParticles3D.new()
	p.global_position = world_pos
	p.amount = count
	p.lifetime = 0.68
	p.one_shot = true
	p.explosiveness = 0.94
	p.layers = 1

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.14
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 155.0
	pm.initial_velocity_min = 1.6
	pm.initial_velocity_max = 3.6
	pm.gravity = Vector3(0.0, -5.8, 0.0)
	pm.damping_min = 1.8
	pm.damping_max = 2.8
	pm.scale_min = 0.65
	pm.scale_max = 1.45
	pm.color = col
	pm.color_ramp = _fade_grad_tex
	p.process_material = pm
	p.draw_pass_1 = _make_particle_mesh("box", 0.11, 1.55)

	parent.add_child(p)
	p.emitting = true
	var t := parent.get_tree().create_timer(1.1)
	t.timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)


func spawn_checkout_celebration(parent: Node3D, world_pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.global_position = world_pos + Vector3(0.0, 0.35, 0.0)
	p.amount = 64
	p.lifetime = 1.65
	p.one_shot = true
	p.explosiveness = 0.88
	p.layers = 1

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.28
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 58.0
	pm.initial_velocity_min = 3.2
	pm.initial_velocity_max = 6.2
	pm.gravity = Vector3(0.0, -7.2, 0.0)
	pm.damping_min = 0.9
	pm.damping_max = 1.6
	pm.angular_velocity_min = -360.0
	pm.angular_velocity_max = 360.0
	pm.scale_min = 0.8
	pm.scale_max = 1.6
	pm.color_ramp = _confetti_grad_tex
	p.process_material = pm
	p.draw_pass_1 = _make_particle_mesh("box", 0.14, 1.45)

	parent.add_child(p)
	p.emitting = true
	var t := parent.get_tree().create_timer(2.2)
	t.timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)


func spawn_alert_sparks(parent: Node3D, world_pos: Vector3) -> void:
	spawn_comic_burst(parent, world_pos, Color(1.0, 0.28, 0.24), 26)
