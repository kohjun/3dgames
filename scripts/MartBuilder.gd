extends Node3D

## Gorgeous Sunlit PEAK & BOMBANANA!-Styled 3D Neighborhood Mart!
## - ZERO ugly floating mid-air Label3D Korean text clutter!
## - Sculpted GLB props: PEAK trees outside storefront windows, fruit crates, shopping baskets, retro cash register!
## - Volumetric diagonal sunbeams pouring through sunny front windows + golden floating dust motes (GPUParticles3D)!
## - Animated scrolling checkout conveyor belt shader (`shaders/conveyor_belt.gdshader`)!
## - Full-floor GPU Acoustic Vibration Sonar Shader (`shaders/sonar_floor.gdshader`, Layer 2 ONLY -> LEGS exclusive)!

const ShopItemScript = preload("res://scripts/ShopItem.gd")
const GuardNPCScript = preload("res://scripts/GuardNPC.gd")

const COLOR_INFO := {
	"blue": {"label": "파란색", "tint": Color(0.24, 0.62, 0.96)},
	"red": {"label": "빨간색", "tint": Color(0.92, 0.30, 0.26)},
	"green": {"label": "초록색", "tint": Color(0.22, 0.82, 0.52)},
}

const SHAPE_INFO := {
	"carton": "직육면체 팩",
	"flatbox": "납작한 상자",
	"can": "둥근 원통 캔",
}

const SIZE_INFO := {
	"large": "큰 크기",
	"medium": "중간 크기",
	"small": "작은 크기",
}

const ZONE_SLOTS := {
	"fridge": {
		"tier": "high",
		"zone_label": "파란 냉장고 진동 구역",
		"sonar_pos": Vector3(-4.5, 0.06, -8.8),
		"sonar_color": Color(0.24, 0.72, 1.0),
		"slots": [
			Vector3(-6.2, 1.85, -9.22),
			Vector3(-4.5, 1.85, -9.22),
			Vector3(-2.8, 1.85, -9.22),
		],
	},
	"center": {
		"tier": "mid",
		"zone_label": "청록 중앙 진열대 진동 구역",
		"sonar_pos": Vector3(-1.3, 0.06, -4.1),
		"sonar_color": Color(0.20, 0.92, 0.74),
		"slots": [
			Vector3(-0.62, 1.13, -5.6),
			Vector3(-0.62, 1.13, -4.1),
			Vector3(-0.62, 1.13, -2.6),
		],
	},
	"drinks": {
		"tier": "low",
		"zone_label": "보라 음료 선반 진동 구역",
		"sonar_pos": Vector3(4.5, 0.06, -4.1),
		"sonar_color": Color(0.74, 0.44, 1.0),
		"slots": [
			Vector3(5.15, 0.41, -5.6),
			Vector3(5.15, 0.41, -4.1),
			Vector3(5.15, 0.41, -2.6),
		],
	},
}

const TARGET_PRESETS := [
	{"name": "특대 지구 우유", "zone": "fridge", "color": "blue", "shape": "carton", "size": "large", "temp": "cold", "texture": "stiff", "weight": "heavy"},
	{"name": "딸기 미니 우유", "zone": "fridge", "color": "red", "shape": "carton", "size": "small", "temp": "cold", "texture": "smooth", "weight": "light"},
	{"name": "치즈 냉동 피자", "zone": "center", "color": "red", "shape": "flatbox", "size": "large", "temp": "warm", "texture": "stiff", "weight": "heavy"},
	{"name": "허브 크래커 상자", "zone": "center", "color": "green", "shape": "flatbox", "size": "medium", "temp": "warm", "texture": "smooth", "weight": "light"},
	{"name": "얼음 에너지 캔", "zone": "drinks", "color": "green", "shape": "can", "size": "medium", "temp": "cold", "texture": "smooth", "weight": "heavy"},
	{"name": "블루 소다 미니캔", "zone": "drinks", "color": "blue", "shape": "can", "size": "small", "temp": "cold", "texture": "stiff", "weight": "light"},
]

const MAX_SONAR_PULSES: int = 12

var shop_items: Array = []
var staff_npcs: Array = []
var target_spec: Dictionary = {}

var checkout_pos: Vector3 = Vector3(5.8, 0.0, 5.0)
var belt_drop_pos: Vector3 = Vector3(7.15, 1.20, 4.35)
var exit_pos: Vector3 = Vector3(0.0, 0.0, 10.6)

var exit_door_left: MeshInstance3D
var exit_door_right: MeshInstance3D
var checkout_beacon: MeshInstance3D
var exit_beacon: MeshInstance3D
var clerk_npc: Node3D = null

var _doors_open: bool = false
var _time: float = 0.0
var _clouds: Array = []
var _sonar_mat: ShaderMaterial
var _pulses: Array = [] # Array of Dictionaries {pos, age, dur, col, max_r}
var _pulse_cursor: int = 0


func build_mart(preset_seed: int = -1) -> Dictionary:
	_clear_children()
	shop_items.clear()
	staff_npcs.clear()
	_clouds.clear()
	_pulses.clear()
	for _i in range(MAX_SONAR_PULSES):
		_pulses.append({"pos": Vector3.ZERO, "age": -1.0, "dur": 1.0, "col": Color.WHITE, "max_r": 2.0})
	_pulse_cursor = 0
	clerk_npc = null
	_doors_open = false

	_build_floor_walls_and_ceiling()
	_build_outdoor_peak_vista()
	_build_sunbeams_and_dust()
	_build_bunting_flags()
	_build_wall_posters()
	_build_shelves()
	_build_set_dressing_props()
	_build_checkout_zone()
	_build_exit_doors()
	_build_gpu_sonar_floor()
	target_spec = _spawn_mystery_items(preset_seed)
	_spawn_npcs()
	return target_spec


func _clear_children() -> void:
	for c in get_children():
		c.queue_free()


func _add_static_box(pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.layers = 1
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	add_child(body)
	return body


func _add_decor_box(pos: Vector3, size: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.position = pos
	mesh_inst.rotation_degrees = rot_deg
	mesh_inst.layers = 1
	mesh_inst.material_override = mat
	add_child(mesh_inst)
	return mesh_inst


func _place_glb(res_path: String, pos: Vector3, rot_y_deg: float = 0.0, sc: float = 1.0) -> Node3D:
	var inst: Node3D = VisualAssets.instantiate_glb(res_path)
	if inst == null:
		return null
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = Vector3(sc, sc, sc)
	add_child(inst)
	VisualAssets.stylize_glb_tree(inst, 1)
	return inst


func _build_floor_walls_and_ceiling() -> void:
	var floor_mat: Material = VisualAssets.make_toon_mat(
		Color.WHITE, 0.42, 0.0, 0.0, "res://assets/textures/mart_floor.png", Vector3(11.0, 12.0, 1.0)
	)
	_add_static_box(Vector3(0.0, -0.25, 0.0), Vector3(22.0, 0.5, 24.0), floor_mat)

	var wall_mat: Material = VisualAssets.make_toon_mat(
		Color.WHITE, 0.62, 0.0, 0.0, "res://assets/textures/mart_wallpaper.png", Vector3(5.0, 1.3, 1.0)
	)
	var side_wall_mat: Material = VisualAssets.make_toon_mat(
		Color.WHITE, 0.62, 0.0, 0.0, "res://assets/textures/mart_wallpaper.png", Vector3(6.0, 1.3, 1.0)
	)
	var wood_trim_mat: Material = VisualAssets.make_toon_mat(
		Color.WHITE, 0.50, 0.0, 0.0, "res://assets/textures/wood_shelf.png", Vector3(4.0, 1.0, 1.0)
	)
	var mint_trim_mat: Material = VisualAssets.make_toon_mat(Color(0.22, 0.76, 0.58), 0.44)
	var beam_mat: Material = VisualAssets.make_toon_mat(Color(0.84, 0.64, 0.38), 0.54)

	_add_static_box(Vector3(0.0, 2.35, -11.75), Vector3(22.0, 4.7, 0.5), wall_mat)
	_add_static_box(Vector3(-10.75, 2.35, 0.0), Vector3(0.5, 4.7, 24.0), side_wall_mat)
	_add_static_box(Vector3(10.75, 2.35, 0.0), Vector3(0.5, 4.7, 24.0), side_wall_mat)

	# Low sunlit storefront knee walls + huge panoramic windows
	_add_static_box(Vector3(-6.4, 0.45, 11.75), Vector3(8.8, 0.90, 0.5), mint_trim_mat)
	_add_static_box(Vector3(6.4, 0.45, 11.75), Vector3(8.8, 0.90, 0.5), mint_trim_mat)
	_add_decor_box(Vector3(0.0, 3.95, 11.75), Vector3(22.0, 1.30, 0.52), mint_trim_mat)

	for wx in [-6.4, 6.4]:
		var wbody := StaticBody3D.new()
		wbody.position = Vector3(wx, 2.15, 11.75)
		var wcs := CollisionShape3D.new()
		var wbs := BoxShape3D.new()
		wbs.size = Vector3(8.8, 2.5, 0.5)
		wcs.shape = wbs
		wbody.add_child(wcs)
		add_child(wbody)

	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_color = Color(0.76, 0.95, 1.0, 0.20)
	win_mat.roughness = 0.06
	win_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_decor_box(Vector3(-6.4, 2.15, 11.75), Vector3(8.4, 2.5, 0.08), win_mat)
	_add_decor_box(Vector3(6.4, 2.15, 11.75), Vector3(8.4, 2.5, 0.08), win_mat)
	for mx in [-10.4, -6.4, -2.2, 2.2, 6.4, 10.4]:
		_add_decor_box(Vector3(mx, 2.15, 11.75), Vector3(0.24, 2.8, 0.36), wood_trim_mat)

	# Warm honey-oak ceiling beams & golden pendant lamps
	var lamp_shade_mat: Material = VisualAssets.make_toon_mat(Color(0.98, 0.74, 0.22), 0.34)
	var bulb_mat: Material = VisualAssets.make_toon_mat(Color(1.0, 0.97, 0.84), 0.1, 0.0, 1.65)
	for rz in [-7.6, -1.2, 5.2]:
		_add_decor_box(Vector3(0.0, 4.48, rz), Vector3(21.4, 0.24, 0.30), beam_mat)
		for lx in [-5.8, 0.0, 5.8]:
			_add_decor_box(Vector3(lx, 4.08, rz), Vector3(0.05, 0.65, 0.05), beam_mat)
			var shade := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.14
			sm.bottom_radius = 0.44
			sm.height = 0.24
			shade.mesh = sm
			shade.position = Vector3(lx, 3.70, rz)
			shade.layers = 1
			shade.material_override = lamp_shade_mat
			add_child(shade)

			var bulb := MeshInstance3D.new()
			var bm := SphereMesh.new()
			bm.radius = 0.14
			bm.height = 0.22
			bulb.mesh = bm
			bulb.position = Vector3(lx, 3.58, rz)
			bulb.layers = 1
			bulb.material_override = bulb_mat
			add_child(bulb)

			if lx == 0.0 or (rz == 5.2 and lx > 0.0):
				var omni := OmniLight3D.new()
				omni.position = Vector3(lx, 3.28, rz)
				omni.light_color = Color(1.0, 0.95, 0.84)
				omni.light_energy = 1.05
				omni.omni_range = 12.0
				add_child(omni)


func _build_outdoor_peak_vista() -> void:
	var sidewalk_mat: Material = VisualAssets.make_toon_mat(Color(0.94, 0.90, 0.80), 0.72)
	var grass_mat: Material = VisualAssets.make_toon_mat(Color(0.38, 0.84, 0.42), 0.66)
	var hill_mat: Material = VisualAssets.make_toon_mat(Color(0.30, 0.76, 0.40), 0.66)
	var cloud_mat: Material = VisualAssets.make_toon_mat(Color(0.99, 0.99, 1.0), 0.30, 0.0, 0.16)

	_add_decor_box(Vector3(0.0, -0.26, 14.5), Vector3(34.0, 0.5, 5.2), sidewalk_mat)
	_add_decor_box(Vector3(0.0, -0.32, 26.5), Vector3(68.0, 0.5, 24.0), grass_mat)

	for hdata in [
		{"pos": Vector3(-16.0, 1.2, 31.0), "r": 10.5, "h": 7.2},
		{"pos": Vector3(14.5, 1.5, 33.0), "r": 12.0, "h": 8.4},
		{"pos": Vector3(0.0, 0.9, 36.0), "r": 11.2, "h": 6.6},
	]:
		var hill := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = float(hdata["r"])
		sm.height = float(hdata["h"])
		hill.mesh = sm
		hill.position = hdata["pos"]
		hill.layers = 1
		hill.material_override = hill_mat
		add_child(hill)

	# Sculpted PEAK stylized GLB trees outside the panoramic windows!
	var tree_placements := [
		{"pos": Vector3(-9.6, 0.0, 17.8), "rot": 20.0, "sc": 1.05},
		{"pos": Vector3(-5.0, 0.0, 21.2), "rot": 110.0, "sc": 1.18},
		{"pos": Vector3(0.8, 0.0, 24.2), "rot": 65.0, "sc": 1.24},
		{"pos": Vector3(5.4, 0.0, 19.4), "rot": 170.0, "sc": 1.08},
		{"pos": Vector3(10.4, 0.0, 17.6), "rot": 240.0, "sc": 1.15},
		{"pos": Vector3(-12.5, 0.0, 22.8), "rot": 300.0, "sc": 1.22},
	]
	for tp in tree_placements:
		_place_glb("res://assets/models/prop_tree.glb", tp["pos"], float(tp["rot"]), float(tp["sc"]))

	# Striped red & cream storefront awning visible above windows
	var red_mat: Material = VisualAssets.make_toon_mat(Color(0.92, 0.30, 0.26), 0.42)
	var cream_mat: Material = VisualAssets.make_toon_mat(Color(0.99, 0.96, 0.88), 0.42)
	for si in range(-9, 10):
		var ax: float = float(si) * 1.05
		_add_decor_box(
			Vector3(ax, 3.45, 12.65),
			Vector3(1.04, 0.18, 1.55),
			red_mat if absi(si) % 2 == 0 else cream_mat,
			Vector3(20.0, 0.0, 0.0)
		)

	for ci in range(4):
		var croot := Node3D.new()
		croot.position = Vector3(-14.0 + float(ci) * 9.5, 8.2 + float(ci % 2) * 1.4, 26.0 + float(ci % 2) * 4.0)
		add_child(croot)
		for puff_x in [-1.1, 0.0, 1.1]:
			var puff := MeshInstance3D.new()
			var pm := SphereMesh.new()
			pm.radius = 1.35 if puff_x == 0.0 else 0.98
			pm.height = 1.6 if puff_x == 0.0 else 1.25
			puff.mesh = pm
			puff.position = Vector3(puff_x, 0.25 if puff_x == 0.0 else 0.0, 0.0)
			puff.layers = 1
			puff.material_override = cloud_mat
			croot.add_child(puff)
		_clouds.append(croot)


func _build_sunbeams_and_dust() -> void:
	# Volumetric golden diagonal sunlight shafts streaming through the front storefront windows!
	var beam_sh: Shader = VisualAssets.get_shader("res://shaders/sunbeam.gdshader")
	if beam_sh != null:
		var bmat := ShaderMaterial.new()
		bmat.shader = beam_sh
		bmat.set_shader_parameter("beam_color", Color(1.0, 0.94, 0.70))
		bmat.set_shader_parameter("intensity", 0.13)
		for bx in [-6.8, -4.2, 4.4, 7.0]:
			var shaft := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 1.15
			cm.bottom_radius = 1.85
			cm.height = 6.2
			cm.radial_segments = 16
			shaft.mesh = cm
			shaft.position = Vector3(bx, 1.95, 8.6)
			shaft.rotation_degrees = Vector3(-34.0, 0.0, 8.0)
			shaft.layers = 1
			shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shaft.material_override = bmat
			add_child(shaft)

	# Floating golden sunlit dust motes (GPUParticles3D)
	VfxManager.spawn_ambient_sun_dust(self)


func _build_bunting_flags() -> void:
	var flag_cols := [
		Color(0.95, 0.36, 0.32),
		Color(0.98, 0.78, 0.22),
		Color(0.24, 0.80, 0.58),
		Color(0.30, 0.68, 0.98),
	]
	var flag_mats: Array = []
	for fc in flag_cols:
		flag_mats.append(VisualAssets.make_toon_mat(fc, 0.44))

	for bz in [-4.4, 2.0]:
		var rope_mat: Material = VisualAssets.make_toon_mat(Color(0.26, 0.22, 0.18), 0.6)
		_add_decor_box(Vector3(0.0, 3.85, bz), Vector3(19.6, 0.04, 0.04), rope_mat)
		for fi in range(-9, 10):
			var fx: float = float(fi) * 0.98
			var sag: float = (1.0 - pow(fx / 10.0, 2.0)) * 0.32
			var flag := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.46, 0.50, 0.04)
			flag.mesh = pm
			flag.position = Vector3(fx, 3.58 - sag, bz)
			flag.rotation_degrees.z = 180.0
			flag.layers = 1
			flag.material_override = flag_mats[absi(fi) % flag_mats.size()]
			add_child(flag)


func _build_wall_posters() -> void:
	var frame_mat: Material = VisualAssets.make_toon_mat(Color(0.28, 0.21, 0.16), 0.48)
	var sale_mat: StandardMaterial3D = VisualAssets.make_poster_mat("res://assets/textures/poster_sale.png")
	var alien_mat: StandardMaterial3D = VisualAssets.make_poster_mat("res://assets/textures/poster_no_aliens.png")

	var placements := [
		{"pos": Vector3(3.4, 2.30, -11.44), "rot": 0.0, "mat": alien_mat, "size": Vector2(1.65, 1.65)},
		{"pos": Vector3(7.2, 2.30, -11.44), "rot": 0.0, "mat": sale_mat, "size": Vector2(1.65, 1.65)},
		{"pos": Vector3(-10.44, 2.30, -3.5), "rot": 90.0, "mat": sale_mat, "size": Vector2(1.65, 1.65)},
		{"pos": Vector3(-10.44, 2.30, 4.5), "rot": 90.0, "mat": alien_mat, "size": Vector2(1.65, 1.65)},
		{"pos": Vector3(10.44, 2.30, -3.5), "rot": -90.0, "mat": sale_mat, "size": Vector2(1.65, 1.65)},
		{"pos": Vector3(10.44, 2.30, 5.2), "rot": -90.0, "mat": alien_mat, "size": Vector2(1.45, 1.45)},
	]

	for pl in placements:
		var sz: Vector2 = pl["size"]
		var holder := Node3D.new()
		holder.position = pl["pos"]
		holder.rotation_degrees.y = float(pl["rot"])
		add_child(holder)

		var frame := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = Vector3(sz.x + 0.14, sz.y + 0.14, 0.05)
		frame.mesh = fb
		frame.layers = 1
		frame.material_override = frame_mat
		holder.add_child(frame)

		var poster := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = sz
		poster.mesh = qm
		poster.position.z = 0.032
		poster.layers = 1
		poster.material_override = pl["mat"]
		holder.add_child(poster)


func _build_shelves() -> void:
	var shelf_positions := [
		Vector3(-5.8, 0.0, -4.1),
		Vector3(0.0, 0.0, -4.1),
		Vector3(5.8, 0.0, -4.1),
	]
	var shelf_colors := [
		Color(0.95, 0.50, 0.32),
		Color(0.20, 0.78, 0.68),
		Color(0.62, 0.42, 0.92),
	]

	var rack_spine_mat: Material = VisualAssets.make_toon_mat(Color(0.97, 0.94, 0.86), 0.50)
	var wood_plank_mat: Material = VisualAssets.make_toon_mat(
		Color.WHITE, 0.48, 0.0, 0.0, "res://assets/textures/wood_shelf.png", Vector3(2.4, 1.0, 1.0)
	)
	var price_rail_mat: Material = VisualAssets.make_toon_mat(Color(0.99, 0.88, 0.36), 0.35)

	for i in range(shelf_positions.size()):
		var p: Vector3 = shelf_positions[i]
		var accent_mat: Material = VisualAssets.make_toon_mat(shelf_colors[i], 0.42)

		_add_static_box(p + Vector3(0.0, 0.92, 0.0), Vector3(0.46, 1.84, 5.4), rack_spine_mat)
		var col_body := StaticBody3D.new()
		col_body.position = p + Vector3(0.0, 0.90, 0.0)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.52, 1.80, 5.4)
		cs.shape = bs
		col_body.add_child(cs)
		add_child(col_body)

		for tier_y in [0.36, 1.08, 1.66]:
			_add_decor_box(p + Vector3(0.0, tier_y, 0.0), Vector3(1.56, 0.085, 5.36), wood_plank_mat)
			_add_decor_box(p + Vector3(-0.79, tier_y, 0.0), Vector3(0.03, 0.06, 5.36), price_rail_mat)

		# Color-coded rounded top crown strip (replaces noisy floating text!)
		_add_decor_box(p + Vector3(0.0, 1.88, 0.0), Vector3(1.66, 0.18, 5.52), accent_mat)

		# Cozy decorative grocery goods on the back side of racks
		var base_col: Color = shelf_colors[i]
		for row_z in [-2.1, -1.0, 0.0, 1.0, 2.1]:
			var c: Color = base_col.lerp(Color(1.0, 0.90, 0.48), absf(sin(row_z * 2.1)) * 0.65)
			var prop_mat: Material = VisualAssets.make_toon_mat(c, 0.40)
			_add_decor_box(p + Vector3(0.46, 1.24, row_z), Vector3(0.26, 0.26, 0.34), prop_mat)

	# Illuminated Back Dairy Refrigerator (HIGH shelf y=1.85m — blue awning marks Blue Fridge Zone!)
	var fridge_mat: Material = VisualAssets.make_toon_mat(Color(0.90, 0.96, 1.0), 0.30)
	var fridge_glow: Material = VisualAssets.make_toon_mat(Color(0.70, 0.94, 1.0), 0.15, 0.0, 0.55)
	var sky_stripe: Material = VisualAssets.make_toon_mat(Color(0.22, 0.68, 0.96), 0.40)
	var cream_stripe: Material = VisualAssets.make_toon_mat(Color(0.99, 0.96, 0.88), 0.40)

	_add_static_box(Vector3(-4.5, 1.30, -10.55), Vector3(6.8, 2.6, 1.3), fridge_mat)
	_add_decor_box(Vector3(-4.5, 1.32, -9.87), Vector3(6.1, 1.85, 0.06), fridge_glow)
	_add_decor_box(Vector3(-4.5, 1.80, -9.42), Vector3(6.1, 0.085, 0.88), wood_plank_mat)
	for ai in range(-3, 4):
		_add_decor_box(
			Vector3(-4.5 + float(ai) * 0.92, 2.68, -9.65),
			Vector3(0.90, 0.14, 0.92),
			sky_stripe if absi(ai) % 2 == 0 else cream_stripe,
			Vector3(18.0, 0.0, 0.0)
		)


func _build_set_dressing_props() -> void:
	# Rich cozy supermarket prop storytelling: sculpted fruit crates & colorful shopping baskets!
	var crate_spots := [
		{"pos": Vector3(-9.2, 0.0, -7.8), "rot": 15.0, "sc": 1.35},
		{"pos": Vector3(-9.2, 0.0, -6.2), "rot": -10.0, "sc": 1.35},
		{"pos": Vector3(-9.2, 0.0, 1.2), "rot": 8.0, "sc": 1.30},
		{"pos": Vector3(-5.8, 0.0, -0.8), "rot": 0.0, "sc": 1.25},
		{"pos": Vector3(0.0, 0.0, -0.8), "rot": 180.0, "sc": 1.25},
		{"pos": Vector3(5.8, 0.0, -0.8), "rot": 12.0, "sc": 1.25},
	]
	for cs in crate_spots:
		_place_glb("res://assets/models/prop_crate.glb", cs["pos"], float(cs["rot"]), float(cs["sc"]))

	var basket_spots := [
		{"pos": Vector3(-3.2, 0.0, 10.2), "rot": 22.0, "sc": 1.15},
		{"pos": Vector3(-3.2, 0.25, 10.2), "rot": 14.0, "sc": 1.15},
		{"pos": Vector3(3.4, 0.0, 10.1), "rot": -18.0, "sc": 1.15},
		{"pos": Vector3(4.9, 0.0, 7.6), "rot": 40.0, "sc": 1.15},
	]
	for bs in basket_spots:
		_place_glb("res://assets/models/prop_basket.glb", bs["pos"], float(bs["rot"]), float(bs["sc"]))


func _build_checkout_zone() -> void:
	var counter_mat: Material = VisualAssets.make_toon_mat(
		Color.WHITE, 0.48, 0.0, 0.0, "res://assets/textures/wood_shelf.png", Vector3(2.0, 1.0, 1.0)
	)
	var laser_mat: Material = VisualAssets.make_toon_mat(Color(1.0, 0.26, 0.24), 0.1, 0.0, 1.8)
	var coral_mat: Material = VisualAssets.make_toon_mat(Color(0.94, 0.34, 0.28), 0.42)
	var cream_mat: Material = VisualAssets.make_toon_mat(Color(0.99, 0.96, 0.88), 0.42)

	_add_static_box(Vector3(7.4, 0.56, 5.2), Vector3(1.5, 1.12, 4.6), counter_mat)

	# Animated Scrolling Rubber Conveyor Belt Shader!
	var belt_mat: Material = VisualAssets.make_toon_mat(Color(0.18, 0.20, 0.24), 0.65)
	var belt_sh: Shader = VisualAssets.get_shader("res://shaders/conveyor_belt.gdshader")
	if belt_sh != null:
		var sm := ShaderMaterial.new()
		sm.shader = belt_sh
		belt_mat = sm
	_add_decor_box(Vector3(7.15, 1.15, 4.35), Vector3(0.94, 0.06, 2.5), belt_mat)
	_add_decor_box(Vector3(7.15, 1.185, 5.45), Vector3(0.64, 0.02, 0.34), laser_mat)

	# Sculpted retro-cute GLB Cash Register!
	_place_glb("res://assets/models/prop_register.glb", Vector3(7.35, 1.12, 6.45), -90.0, 1.28)

	# Striped Checkout Canopy
	for ci in range(-2, 3):
		_add_decor_box(
			Vector3(7.4, 2.75, 5.2 + float(ci) * 0.86),
			Vector3(1.75, 0.12, 0.84),
			coral_mat if absi(ci) % 2 == 0 else cream_mat
		)

	# Glowing Conveyor Belt Drop Pad
	var drop_pad := MeshInstance3D.new()
	var dp_m := BoxMesh.new()
	dp_m.size = Vector3(0.76, 0.025, 0.90)
	drop_pad.mesh = dp_m
	drop_pad.position = belt_drop_pos + Vector3(0.0, -0.01, 0.0)
	drop_pad.layers = 1
	drop_pad.material_override = VisualAssets.make_sonar_mat(Color(1.0, 0.84, 0.24), 0.56, 1.25)
	add_child(drop_pad)

	checkout_beacon = MeshInstance3D.new()
	var mat_box := BoxMesh.new()
	mat_box.size = Vector3(2.4, 0.04, 2.8)
	checkout_beacon.mesh = mat_box
	checkout_beacon.position = checkout_pos + Vector3(0.0, 0.025, 0.0)
	checkout_beacon.layers = 1
	checkout_beacon.material_override = VisualAssets.make_sonar_mat(Color(1.0, 0.84, 0.26), 0.38, 0.72)
	add_child(checkout_beacon)


func _build_exit_doors() -> void:
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.58, 0.92, 1.0, 0.42)
	glass_mat.roughness = 0.06
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var dm := BoxMesh.new()
	dm.size = Vector3(1.95, 2.95, 0.14)

	exit_door_left = MeshInstance3D.new()
	exit_door_left.mesh = dm
	exit_door_left.position = Vector3(-1.0, 1.48, 11.6)
	exit_door_left.layers = 1
	exit_door_left.material_override = glass_mat
	add_child(exit_door_left)

	exit_door_right = MeshInstance3D.new()
	exit_door_right.mesh = dm
	exit_door_right.position = Vector3(1.0, 1.48, 11.6)
	exit_door_right.layers = 1
	exit_door_right.material_override = glass_mat
	add_child(exit_door_right)

	exit_beacon = MeshInstance3D.new()
	var eb := BoxMesh.new()
	eb.size = Vector3(3.2, 0.04, 1.8)
	exit_beacon.mesh = eb
	exit_beacon.position = exit_pos + Vector3(0.0, 0.025, 0.0)
	exit_beacon.layers = 1
	exit_beacon.material_override = VisualAssets.make_sonar_mat(Color(0.26, 0.96, 0.62), 0.22, 0.5)
	add_child(exit_beacon)


func _build_gpu_sonar_floor() -> void:
	# Exclusive Visual Layer 2 Full-Floor GPU Acoustic Vibration Sonar Shader (LEGS ONLY)!
	var sh: Shader = VisualAssets.get_shader("res://shaders/sonar_floor.gdshader")
	if sh == null:
		return
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(22.0, 24.0)
	floor_mesh.mesh = pm
	floor_mesh.position = Vector3(0.0, 0.04, 0.0)
	floor_mesh.layers = 2
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_sonar_mat = ShaderMaterial.new()
	_sonar_mat.shader = sh
	_sonar_mat.set_shader_parameter("doors_open", 0.0)
	floor_mesh.material_override = _sonar_mat
	add_child(floor_mesh)
	_upload_sonar_uniforms(Vector3.ZERO)


func spawn_vibration_ripple(world_pos: Vector3, color: Color, max_radius: float = 2.6, duration: float = 1.15) -> void:
	if _pulses.size() < MAX_SONAR_PULSES:
		return
	_pulses[_pulse_cursor] = {
		"pos": world_pos,
		"age": 0.0,
		"dur": maxf(0.25, duration),
		"col": color,
		"max_r": max_radius,
	}
	_pulse_cursor = (_pulse_cursor + 1) % MAX_SONAR_PULSES


func update_sonar_player_pos(player_pos: Vector3) -> void:
	_upload_sonar_uniforms(player_pos)


func _upload_sonar_uniforms(player_pos: Vector3) -> void:
	if _sonar_mat == null:
		return
	_sonar_mat.set_shader_parameter("player_pos", player_pos)
	_sonar_mat.set_shader_parameter("doors_open", 1.0 if _doors_open else 0.0)
	var pa: Array[Vector4] = []
	var cr: Array[Vector4] = []
	for i in range(MAX_SONAR_PULSES):
		var p: Dictionary = _pulses[i]
		var wp: Vector3 = p["pos"]
		var age: float = float(p["age"])
		var dur: float = float(p["dur"])
		var norm_age: float = -1.0 if age < 0.0 else (age / dur)
		var c: Color = p["col"]
		pa.append(Vector4(wp.x, wp.y, wp.z, norm_age))
		cr.append(Vector4(c.r, c.g, c.b, float(p["max_r"])))
	_sonar_mat.set_shader_parameter("pulse_pos_age", pa)
	_sonar_mat.set_shader_parameter("pulse_col_rad", cr)


func set_exit_doors_open(open_now: bool) -> void:
	_doors_open = open_now
	if exit_beacon != null and exit_beacon.material_override is StandardMaterial3D:
		var m := exit_beacon.material_override as StandardMaterial3D
		m.albedo_color.a = 0.78 if open_now else 0.22
		m.emission_energy_multiplier = 1.65 if open_now else 0.45


func _process(delta: float) -> void:
	_time += delta

	if exit_door_left != null and exit_door_right != null:
		var target_x: float = 2.65 if _doors_open else 1.0
		exit_door_left.position.x = lerpf(exit_door_left.position.x, -target_x, minf(1.0, delta * 5.0))
		exit_door_right.position.x = lerpf(exit_door_right.position.x, target_x, minf(1.0, delta * 5.0))

	for ci in range(_clouds.size()):
		var cnode: Node3D = _clouds[ci]
		if is_instance_valid(cnode):
			cnode.position.x += delta * (0.42 + float(ci % 2) * 0.20)
			if cnode.position.x > 24.0:
				cnode.position.x = -24.0

	# Advance GPU sonar ripple ages
	for i in range(_pulses.size()):
		var age: float = float(_pulses[i]["age"])
		if age >= 0.0:
			age += delta
			if age >= float(_pulses[i]["dur"]):
				_pulses[i]["age"] = -1.0
			else:
				_pulses[i]["age"] = age


func _make_item_dict(
	p_id: String, p_name: String, p_zone: String, p_color: String, p_shape: String,
	p_size: String, p_temp: String, p_tex: String, p_weight: String, p_is_target: bool, p_trap_kind: String
) -> Dictionary:
	var zinfo: Dictionary = ZONE_SLOTS[p_zone]
	var cinfo: Dictionary = COLOR_INFO[p_color]
	return {
		"id": p_id, "name": p_name, "is_target": p_is_target, "trap_kind": p_trap_kind,
		"color_key": p_color, "color_label": str(cinfo["label"]), "color_tint": cinfo["tint"],
		"shape_key": p_shape, "shape_label": str(SHAPE_INFO[p_shape]),
		"size_key": p_size, "size_label": str(SIZE_INFO[p_size]),
		"temp_key": p_temp, "texture_key": p_tex, "weight_key": p_weight,
		"height_tier": str(zinfo["tier"]), "zone_key": p_zone, "zone_label": str(zinfo["zone_label"]),
	}


func _alt_choice(current: String, pool: Array) -> String:
	for candidate in pool:
		if str(candidate) != current:
			return str(candidate)
	return current


func _spawn_mystery_items(preset_seed: int = -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	if preset_seed >= 0:
		rng.seed = preset_seed
	else:
		rng.randomize()

	var preset: Dictionary = TARGET_PRESETS[rng.randi_range(0, TARGET_PRESETS.size() - 1)]
	var t_zone: String = str(preset["zone"])
	var t_color: String = str(preset["color"])
	var t_shape: String = str(preset["shape"])
	var t_size: String = str(preset["size"])
	var t_temp: String = str(preset["temp"])
	var t_tex: String = str(preset["texture"])
	var t_weight: String = str(preset["weight"])
	var t_name: String = str(preset["name"])

	var target_dict: Dictionary = _make_item_dict(
		"target_true", t_name, t_zone, t_color, t_shape, t_size, t_temp, t_tex, t_weight, true, "target"
	)

	var alt_temp: String = "warm" if t_temp == "cold" else "cold"
	var alt_tex: String = "smooth" if t_tex == "stiff" else "stiff"
	var trap_tactile: Dictionary = _make_item_dict(
		"trap_tactile", t_name + " (촉감 함정)", t_zone, t_color, t_shape, t_size, alt_temp, alt_tex, t_weight, false, "trap_tactile"
	)

	var alt_color: String = _alt_choice(t_color, ["blue", "red", "green"])
	var alt_size: String = _alt_choice(t_size, ["large", "medium", "small"])
	var trap_appearance: Dictionary = _make_item_dict(
		"trap_appearance", "유사 상품 (외형 함정)", t_zone, alt_color, t_shape, alt_size, t_temp, t_tex, t_weight, false, "trap_appearance"
	)

	var other_zones: Array = []
	for z in ["fridge", "center", "drinks"]:
		if z != t_zone:
			other_zones.append(z)
	var trap_zone_key: String = str(other_zones[rng.randi_range(0, other_zones.size() - 1)])
	var trap_zone: Dictionary = _make_item_dict(
		"trap_zone", t_name + " (구역 함정)", trap_zone_key, t_color, t_shape, t_size, t_temp, t_tex, t_weight, false, "trap_zone"
	)

	var tz_items: Array = [target_dict, trap_tactile, trap_appearance]
	for k in range(tz_items.size() - 1, 0, -1):
		var swap_i: int = rng.randi_range(0, k)
		var tmp: Dictionary = tz_items[k]
		tz_items[k] = tz_items[swap_i]
		tz_items[swap_i] = tmp

	var tz_slots: Array = ZONE_SLOTS[t_zone]["slots"]
	for i in range(3):
		_spawn_one_item(tz_items[i], tz_slots[i])

	var extra_pool := [
		{"name": "상큼 오렌지팩", "c": "red", "sh": "carton", "sz": "medium", "tp": "cold", "tx": "stiff", "w": "light"},
		{"name": "민트 초코박스", "c": "green", "sh": "flatbox", "sz": "small", "tp": "warm", "tx": "stiff", "w": "light"},
		{"name": "파랑 스파클링캔", "c": "blue", "sh": "can", "sz": "large", "tp": "cold", "tx": "smooth", "w": "heavy"},
		{"name": "매콤 피자박스", "c": "red", "sh": "flatbox", "sz": "medium", "tp": "warm", "tx": "smooth", "w": "heavy"},
		{"name": "초록 사과팩", "c": "green", "sh": "carton", "sz": "large", "tp": "warm", "tx": "stiff", "w": "heavy"},
		{"name": "베리 미니캔", "c": "red", "sh": "can", "sz": "small", "tp": "warm", "tx": "smooth", "w": "light"},
	]
	var ep_cursor: int = 0

	for oz_var in other_zones:
		var oz: String = str(oz_var)
		var slots: Array = ZONE_SLOTS[oz]["slots"]
		var zlist: Array = []
		if oz == trap_zone_key:
			zlist.append(trap_zone)
		while zlist.size() < 3:
			var ex: Dictionary = extra_pool[ep_cursor % extra_pool.size()]
			ep_cursor += 1
			var ex_c: String = str(ex["c"])
			var ex_sh: String = str(ex["sh"])
			var ex_sz: String = str(ex["sz"])
			if ex_c == t_color and ex_sh == t_shape and ex_sz == t_size:
				ex_c = alt_color
			zlist.append(_make_item_dict(
				"extra_%s_%d" % [oz, zlist.size()], str(ex["name"]), oz, ex_c, ex_sh, ex_sz,
				str(ex["tp"]), str(ex["tx"]), str(ex["w"]), false, "extra"
			))
		for k in range(zlist.size() - 1, 0, -1):
			var swap_i: int = rng.randi_range(0, k)
			var tmp: Dictionary = zlist[k]
			zlist[k] = zlist[swap_i]
			zlist[swap_i] = tmp
		for i in range(3):
			_spawn_one_item(zlist[i], slots[i])

	return target_dict


func _spawn_one_item(spec: Dictionary, pos: Vector3) -> void:
	var item := ShopItemScript.new()
	item.position = pos
	add_child(item)
	item.setup_from_dict(spec)
	shop_items.append(item)


func _spawn_npcs() -> void:
	var clerk := GuardNPCScript.new()
	add_child(clerk)
	clerk.setup("계산대 직원", true, [Vector3(8.7, 0.0, 5.4)], Color(0.99, 0.94, 0.80))
	clerk.rotation_degrees.y = 90.0
	clerk.footstep_vibration.connect(_on_npc_footstep)
	clerk_npc = clerk
	staff_npcs.append(clerk)

	var staff_a := GuardNPCScript.new()
	add_child(staff_a)
	staff_a.setup(
		"마트 직원 A", false,
		[Vector3(-2.9, 0.0, -7.8), Vector3(-2.9, 0.0, 1.8), Vector3(2.9, 0.0, 1.8), Vector3(2.9, 0.0, -7.8)],
		Color(0.24, 0.78, 0.62)
	)
	staff_a.footstep_vibration.connect(_on_npc_footstep)
	staff_npcs.append(staff_a)

	var staff_b := GuardNPCScript.new()
	add_child(staff_b)
	staff_b.setup(
		"마트 직원 B", false,
		[Vector3(-6.8, 0.0, 5.0), Vector3(2.6, 0.0, 5.0), Vector3(2.6, 0.0, 9.0), Vector3(-6.8, 0.0, 9.0)],
		Color(0.32, 0.68, 0.96)
	)
	staff_b.footstep_vibration.connect(_on_npc_footstep)
	staff_npcs.append(staff_b)


func _on_npc_footstep(world_pos: Vector3, is_clerk_npc: bool) -> void:
	if is_clerk_npc:
		spawn_vibration_ripple(world_pos, Color(1.0, 0.76, 0.28), 2.1, 1.2)
	else:
		spawn_vibration_ripple(world_pos, Color(1.0, 0.28, 0.24), 3.6, 1.35)
