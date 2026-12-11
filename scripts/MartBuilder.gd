extends Node3D

## Bright Sunlit PEAK & BOMBANANA!-Inspired 3D Neighborhood Mart ("지구인 동네마트"):
## - Panoramic front storefront windows overlooking stylized outdoor lawn, clouds, chunky trees & striped awnings
## - Nano Banana 3 sunlit mart wallpaper, honey-oak wood shelves, colorful ceiling pennant bunting flags
## - 3-Variable Mystery Item Generator (1 unique Overlord Target + Tactile Trap + Appearance Trap + Zone Trap!)
## - Exclusive Visual Layer 2 Floor Vibration Sonar emitters & dynamic expanding ripples (LEGS ONLY!)
## - Checkout Conveyor Belt drop pad + sliding automatic glass exit doors + cheerful Mart Staff & Clerk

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
	{
		"name": "특대 지구 우유",
		"zone": "fridge",
		"color": "blue",
		"shape": "carton",
		"size": "large",
		"temp": "cold",
		"texture": "stiff",
		"weight": "heavy",
	},
	{
		"name": "딸기 미니 우유",
		"zone": "fridge",
		"color": "red",
		"shape": "carton",
		"size": "small",
		"temp": "cold",
		"texture": "smooth",
		"weight": "light",
	},
	{
		"name": "치즈 냉동 피자",
		"zone": "center",
		"color": "red",
		"shape": "flatbox",
		"size": "large",
		"temp": "warm",
		"texture": "stiff",
		"weight": "heavy",
	},
	{
		"name": "허브 크래커 상자",
		"zone": "center",
		"color": "green",
		"shape": "flatbox",
		"size": "medium",
		"temp": "warm",
		"texture": "smooth",
		"weight": "light",
	},
	{
		"name": "얼음 에너지 캔",
		"zone": "drinks",
		"color": "green",
		"shape": "can",
		"size": "medium",
		"temp": "cold",
		"texture": "smooth",
		"weight": "heavy",
	},
	{
		"name": "블루 소다 미니캔",
		"zone": "drinks",
		"color": "blue",
		"shape": "can",
		"size": "small",
		"temp": "cold",
		"texture": "stiff",
		"weight": "light",
	},
]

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
var _sonar_emitters: Array = []
var _dynamic_ripples: Array = []
var _clouds: Array = []


func build_mart(preset_seed: int = -1) -> Dictionary:
	_clear_children()
	shop_items.clear()
	staff_npcs.clear()
	_sonar_emitters.clear()
	_dynamic_ripples.clear()
	_clouds.clear()
	clerk_npc = null
	_doors_open = false

	_build_floor_walls_and_ceiling()
	_build_outdoor_peak_vista()
	_build_bunting_flags()
	_build_wall_posters()
	_build_shelves()
	_build_checkout_zone()
	_build_exit_doors()
	_build_sonar_emitters()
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


func _add_sign(pos: Vector3, text: String, color: Color, rot_y: float = 0.0, fsize: int = 48) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = fsize
	lbl.pixel_size = 0.0085
	lbl.modulate = color
	lbl.outline_size = 12
	lbl.outline_modulate = Color(0.16, 0.13, 0.11)
	lbl.position = pos
	lbl.rotation_degrees.y = rot_y
	lbl.layers = 1
	add_child(lbl)


func _build_floor_walls_and_ceiling() -> void:
	var floor_mat: StandardMaterial3D = VisualAssets.make_toon_mat(
		Color.WHITE,
		0.40,
		0.0,
		0.0,
		"res://assets/textures/mart_floor.png",
		Vector3(11.0, 12.0, 1.0)
	)
	_add_static_box(Vector3(0.0, -0.25, 0.0), Vector3(22.0, 0.5, 24.0), floor_mat)

	var wall_mat: StandardMaterial3D = VisualAssets.make_toon_mat(
		Color.WHITE,
		0.62,
		0.0,
		0.0,
		"res://assets/textures/mart_wallpaper.png",
		Vector3(5.0, 1.3, 1.0)
	)
	var side_wall_mat: StandardMaterial3D = VisualAssets.make_toon_mat(
		Color.WHITE,
		0.62,
		0.0,
		0.0,
		"res://assets/textures/mart_wallpaper.png",
		Vector3(6.0, 1.3, 1.0)
	)
	var wood_trim_mat: StandardMaterial3D = VisualAssets.make_toon_mat(
		Color.WHITE,
		0.52,
		0.010,
		0.0,
		"res://assets/textures/wood_shelf.png",
		Vector3(4.0, 1.0, 1.0)
	)
	var mint_trim_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.22, 0.74, 0.58), 0.44, 0.010)
	var beam_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.84, 0.64, 0.38), 0.54, 0.010)

	# Perimeter back & side walls with warm sunlit wallpaper
	_add_static_box(Vector3(0.0, 2.35, -11.75), Vector3(22.0, 4.7, 0.5), wall_mat)
	_add_static_box(Vector3(-10.75, 2.35, 0.0), Vector3(0.5, 4.7, 24.0), side_wall_mat)
	_add_static_box(Vector3(10.75, 2.35, 0.0), Vector3(0.5, 4.7, 24.0), side_wall_mat)

	# Front storefront: low warm knee walls + huge panoramic sunny glass windows + door frame!
	_add_static_box(Vector3(-6.4, 0.45, 11.75), Vector3(8.8, 0.90, 0.5), mint_trim_mat)
	_add_static_box(Vector3(6.4, 0.45, 11.75), Vector3(8.8, 0.90, 0.5), mint_trim_mat)
	_add_decor_box(Vector3(0.0, 3.95, 11.75), Vector3(22.0, 1.30, 0.52), mint_trim_mat)

	# Invisible upper window collision so players can't climb through front windows
	for wx in [-6.4, 6.4]:
		var wbody := StaticBody3D.new()
		wbody.position = Vector3(wx, 2.15, 11.75)
		var wcs := CollisionShape3D.new()
		var wbs := BoxShape3D.new()
		wbs.size = Vector3(8.8, 2.5, 0.5)
		wcs.shape = wbs
		wbody.add_child(wcs)
		add_child(wbody)

	# Translucent sunny storefront glass panes + chunky mullions
	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_color = Color(0.74, 0.94, 1.0, 0.24)
	win_mat.roughness = 0.08
	win_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_decor_box(Vector3(-6.4, 2.15, 11.75), Vector3(8.4, 2.5, 0.08), win_mat)
	_add_decor_box(Vector3(6.4, 2.15, 11.75), Vector3(8.4, 2.5, 0.08), win_mat)
	for mx in [-10.4, -6.4, -2.2, 2.2, 6.4, 10.4]:
		_add_decor_box(Vector3(mx, 2.15, 11.75), Vector3(0.24, 2.8, 0.36), wood_trim_mat)

	# Warm honey-oak ceiling rafters + cheerful pendant lamps
	var lamp_shade_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.98, 0.74, 0.22), 0.34, 0.010)
	var bulb_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(1.0, 0.97, 0.84), 0.1, 0.0, 1.6)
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
				omni.light_color = Color(1.0, 0.96, 0.86)
				omni.light_energy = 0.95
				omni.omni_range = 11.5
				add_child(omni)

	_add_sign(Vector3(0.0, 3.78, -11.35), "[ 지구인 동네마트 ]  오늘도 평범한 지구 하루!", Color(1.0, 0.94, 0.46), 0.0, 52)
	_add_sign(Vector3(0.0, 3.62, 11.35), "[ 자동문 출구 ]  결제 완료 후 개방", Color(0.64, 1.0, 0.82), 180.0, 46)


func _build_outdoor_peak_vista() -> void:
	# Bright sunny sidewalk + vibrant stylized PEAK-inspired green park lawn outside storefront windows!
	var sidewalk_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.92, 0.88, 0.78), 0.72, 0.0)
	var grass_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.38, 0.82, 0.42), 0.68, 0.0)
	var hill_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.30, 0.74, 0.40), 0.68, 0.014)
	var trunk_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.60, 0.38, 0.22), 0.65, 0.014)
	var leaf_mat_a: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.24, 0.76, 0.36), 0.45, 0.015)
	var leaf_mat_b: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.46, 0.86, 0.38), 0.45, 0.015)
	var cloud_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.99, 0.99, 1.0), 0.35, 0.016, 0.12)

	_add_decor_box(Vector3(0.0, -0.26, 14.5), Vector3(32.0, 0.5, 5.2), sidewalk_mat)
	_add_decor_box(Vector3(0.0, -0.32, 26.0), Vector3(64.0, 0.5, 22.0), grass_mat)

	# Distant playful PEAK hills
	for hdata in [
		{"pos": Vector3(-16.0, 1.2, 31.0), "r": 10.5, "h": 7.0},
		{"pos": Vector3(14.0, 1.5, 33.0), "r": 12.0, "h": 8.2},
		{"pos": Vector3(0.0, 0.8, 36.0), "r": 11.0, "h": 6.4},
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

	# Stylized chunky toon trees outside windows
	var tree_positions := [
		Vector3(-9.5, 0.0, 18.2),
		Vector3(-4.8, 0.0, 21.5),
		Vector3(5.4, 0.0, 19.6),
		Vector3(10.2, 0.0, 18.0),
		Vector3(1.2, 0.0, 24.5),
	]
	for idx in range(tree_positions.size()):
		var tp: Vector3 = tree_positions[idx]
		var trunk := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.24
		tm.bottom_radius = 0.34
		tm.height = 2.4
		trunk.mesh = tm
		trunk.position = tp + Vector3(0.0, 1.2, 0.0)
		trunk.layers = 1
		trunk.material_override = trunk_mat
		add_child(trunk)

		var crown := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 1.45 if idx % 2 == 0 else 1.25
		cm.height = 2.5
		crown.mesh = cm
		crown.position = tp + Vector3(0.0, 3.1, 0.0)
		crown.layers = 1
		crown.material_override = leaf_mat_a if idx % 2 == 0 else leaf_mat_b
		add_child(crown)

	# Red & cream striped storefront awning visible above windows
	var red_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.92, 0.30, 0.26), 0.44, 0.010)
	var cream_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.99, 0.96, 0.88), 0.44, 0.010)
	for si in range(-9, 10):
		var ax: float = float(si) * 1.05
		_add_decor_box(
			Vector3(ax, 3.45, 12.65),
			Vector3(1.04, 0.18, 1.55),
			red_mat if absi(si) % 2 == 0 else cream_mat,
			Vector3(20.0, 0.0, 0.0)
		)

	# Fluffy drifting low-poly clouds in the sunny blue sky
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


func _build_bunting_flags() -> void:
	# Playful BOMBANANA-style colorful triangular pennant flags strung under rafters!
	var flag_cols := [
		Color(0.95, 0.36, 0.32),
		Color(0.98, 0.78, 0.22),
		Color(0.24, 0.80, 0.58),
		Color(0.30, 0.68, 0.98),
	]
	var flag_mats: Array = []
	for fc in flag_cols:
		flag_mats.append(VisualAssets.make_toon_mat(fc, 0.45, 0.008))

	for bz in [-4.4, 2.0]:
		var rope_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.26, 0.22, 0.18), 0.6, 0.0)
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
	var frame_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.26, 0.20, 0.16), 0.48, 0.008)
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
		Color(0.95, 0.52, 0.34),
		Color(0.26, 0.72, 0.88),
		Color(0.58, 0.42, 0.90),
	]
	var aisle_labels := [
		"[ 스낵 & 과일 코너 ]",
		"[ 중앙 진열대 · 중간 선반 ]",
		"[ 음료 코너 · 낮은 선반 (쪼그리기) ]",
	]

	var rack_spine_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.96, 0.93, 0.85), 0.52, 0.012)
	var wood_plank_mat: StandardMaterial3D = VisualAssets.make_toon_mat(
		Color.WHITE,
		0.48,
		0.010,
		0.0,
		"res://assets/textures/wood_shelf.png",
		Vector3(2.4, 1.0, 1.0)
	)

	for i in range(shelf_positions.size()):
		var p: Vector3 = shelf_positions[i]
		var accent_mat: StandardMaterial3D = VisualAssets.make_toon_mat(shelf_colors[i], 0.42, 0.012)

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

		_add_decor_box(p + Vector3(0.0, 1.86, 0.0), Vector3(1.62, 0.16, 5.48), accent_mat)
		_add_sign(p + Vector3(0.0, 2.34, 0.0), aisle_labels[i], shelf_colors[i].lightened(0.25), 0.0, 44)

		# Playful background grocery boxes on the opposite side of racks
		var base_col: Color = shelf_colors[i]
		for row_z in [-2.1, -1.0, 0.0, 1.0, 2.1]:
			var c: Color = base_col.lerp(Color(1.0, 0.90, 0.48), absf(sin(row_z * 2.1)) * 0.65)
			var prop_mat: StandardMaterial3D = VisualAssets.make_toon_mat(c, 0.42, 0.009)
			_add_decor_box(p + Vector3(0.46 if i != 2 else 0.46, 1.24, row_z), Vector3(0.26, 0.26, 0.34), prop_mat)

	# Illuminated Back Dairy Refrigerator (HIGH shelf y=1.85m — needs LEGS tiptoe!)
	var fridge_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.88, 0.95, 1.0), 0.30, 0.014)
	var fridge_glow: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.72, 0.94, 1.0), 0.15, 0.0, 0.50)
	var sky_stripe: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.24, 0.68, 0.96), 0.40, 0.009)
	var cream_stripe: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.99, 0.96, 0.88), 0.40, 0.009)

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
	_add_sign(Vector3(-4.5, 3.12, -9.6), "[ 냉장 유제품 코너 · 높은 선반 (까치발) ]", Color(0.68, 0.94, 1.0), 0.0, 46)


func _build_checkout_zone() -> void:
	var counter_mat: StandardMaterial3D = VisualAssets.make_toon_mat(
		Color.WHITE,
		0.48,
		0.014,
		0.0,
		"res://assets/textures/wood_shelf.png",
		Vector3(2.0, 1.0, 1.0)
	)
	var belt_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.20, 0.22, 0.26), 0.68, 0.008)
	var reg_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.96, 0.94, 0.88), 0.32, 0.010)
	var screen_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.24, 0.96, 0.66), 0.15, 0.0, 1.1)
	var laser_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(1.0, 0.28, 0.26), 0.1, 0.0, 1.3)
	var coral_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.94, 0.34, 0.28), 0.42, 0.010)
	var cream_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.99, 0.96, 0.88), 0.42, 0.010)

	_add_static_box(Vector3(7.4, 0.56, 5.2), Vector3(1.5, 1.12, 4.6), counter_mat)
	_add_decor_box(Vector3(7.15, 1.15, 4.35), Vector3(0.94, 0.06, 2.5), belt_mat)
	_add_decor_box(Vector3(7.15, 1.185, 5.45), Vector3(0.64, 0.02, 0.36), laser_mat)
	_add_decor_box(Vector3(7.4, 1.36, 6.4), Vector3(0.62, 0.44, 0.56), reg_mat)
	_add_decor_box(Vector3(7.07, 1.48, 6.4), Vector3(0.08, 0.24, 0.38), screen_mat)

	# Striped Checkout Mini-Canopy
	for ci in range(-2, 3):
		_add_decor_box(
			Vector3(7.4, 2.75, 5.2 + float(ci) * 0.86),
			Vector3(1.75, 0.12, 0.84),
			coral_mat if absi(ci) % 2 == 0 else cream_mat
		)

	_add_sign(Vector3(7.1, 3.15, 5.2), "[ 계산대 ]  물건 벨트에 올리기 -> 결제!", Color(1.0, 0.90, 0.38), -90.0, 44)

	# Glowing Conveyor Belt Drop Zone Indicator
	var drop_pad := MeshInstance3D.new()
	var dp_m := BoxMesh.new()
	dp_m.size = Vector3(0.76, 0.025, 0.90)
	drop_pad.mesh = dp_m
	drop_pad.position = belt_drop_pos + Vector3(0.0, -0.01, 0.0)
	drop_pad.layers = 1
	drop_pad.material_override = VisualAssets.make_sonar_mat(Color(1.0, 0.84, 0.24), 0.58, 1.2)
	add_child(drop_pad)

	checkout_beacon = MeshInstance3D.new()
	var mat_box := BoxMesh.new()
	mat_box.size = Vector3(2.4, 0.04, 2.8)
	checkout_beacon.mesh = mat_box
	checkout_beacon.position = checkout_pos + Vector3(0.0, 0.03, 0.0)
	checkout_beacon.layers = 1
	checkout_beacon.material_override = VisualAssets.make_sonar_mat(Color(1.0, 0.84, 0.26), 0.45, 0.75)
	add_child(checkout_beacon)


func _build_exit_doors() -> void:
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.58, 0.92, 1.0, 0.48)
	glass_mat.roughness = 0.08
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
	exit_beacon.position = exit_pos + Vector3(0.0, 0.03, 0.0)
	exit_beacon.layers = 1
	exit_beacon.material_override = VisualAssets.make_sonar_mat(Color(0.28, 0.96, 0.64), 0.25, 0.5)
	add_child(exit_beacon)


func _build_sonar_emitters() -> void:
	# Exclusive Visual Layer 2 (LEGS ONLY!) floor vibration beacons for all 5 mart landmarks!
	var landmarks := [
		{"key": "fridge", "pos": Vector3(-4.5, 0.05, -8.8), "col": Color(0.24, 0.74, 1.0), "r": 2.4, "speed": 1.15},
		{"key": "center", "pos": Vector3(-1.3, 0.05, -4.1), "col": Color(0.20, 0.94, 0.76), "r": 2.2, "speed": 0.95},
		{"key": "drinks", "pos": Vector3(4.5, 0.05, -4.1), "col": Color(0.76, 0.44, 1.0), "r": 2.2, "speed": 1.05},
		{"key": "checkout", "pos": Vector3(5.8, 0.05, 5.0), "col": Color(1.0, 0.84, 0.24), "r": 2.6, "speed": 1.25},
		{"key": "exit", "pos": Vector3(0.0, 0.05, 10.6), "col": Color(0.26, 1.0, 0.58), "r": 2.6, "speed": 0.85},
	]

	for lm in landmarks:
		var base_col: Color = lm["col"]
		var base_pos: Vector3 = lm["pos"]

		# Solid glowing anchor dot on floor (Layer 2 only)
		var dot := MeshInstance3D.new()
		var dm := CylinderMesh.new()
		dm.top_radius = 0.26
		dm.bottom_radius = 0.26
		dm.height = 0.04
		dot.mesh = dm
		dot.position = base_pos
		dot.layers = 2
		dot.material_override = VisualAssets.make_sonar_mat(base_col, 0.92, 2.2)
		add_child(dot)

		# 2 staggered expanding vibration rings on floor (Layer 2 only)
		var rings: Array = []
		for ri in range(2):
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.84
			tm.outer_radius = 1.0
			ring.mesh = tm
			ring.position = base_pos + Vector3(0.0, 0.02, 0.0)
			ring.layers = 2
			ring.material_override = VisualAssets.make_sonar_mat(base_col, 0.75, 2.0)
			add_child(ring)
			rings.append(ring)

		_sonar_emitters.append({
			"key": str(lm["key"]),
			"rings": rings,
			"max_r": float(lm["r"]),
			"speed": float(lm["speed"]),
			"color": base_col,
		})


func spawn_vibration_ripple(world_pos: Vector3, color: Color, max_radius: float = 2.4, duration: float = 1.15) -> void:
	# Dynamic expanding floor ripple on Visual Layer 2 ONLY (for staff footsteps & wall bumps!)
	if _dynamic_ripples.size() > 28:
		var oldest: Dictionary = _dynamic_ripples.pop_front()
		var old_node: Node = oldest["node"]
		if is_instance_valid(old_node):
			old_node.queue_free()

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	ring.mesh = tm
	ring.position = Vector3(world_pos.x, 0.08, world_pos.z)
	ring.scale = Vector3(0.25, 0.25, 0.25)
	ring.layers = 2
	ring.material_override = VisualAssets.make_sonar_mat(color, 0.92, 2.4)
	add_child(ring)

	_dynamic_ripples.append({
		"node": ring,
		"elapsed": 0.0,
		"duration": duration,
		"max_r": max_radius,
	})


func set_exit_doors_open(open_now: bool) -> void:
	_doors_open = open_now
	if exit_beacon != null and exit_beacon.material_override is StandardMaterial3D:
		var m := exit_beacon.material_override as StandardMaterial3D
		m.albedo_color.a = 0.78 if open_now else 0.24
		m.emission_energy_multiplier = 1.6 if open_now else 0.45


func _process(delta: float) -> void:
	_time += delta

	# Slide automatic glass exit doors
	if exit_door_left != null and exit_door_right != null:
		var target_x: float = 2.65 if _doors_open else 1.0
		exit_door_left.position.x = lerpf(exit_door_left.position.x, -target_x, minf(1.0, delta * 5.0))
		exit_door_right.position.x = lerpf(exit_door_right.position.x, target_x, minf(1.0, delta * 5.0))

	# Gently drift outdoor PEAK clouds
	for ci in range(_clouds.size()):
		var cnode: Node3D = _clouds[ci]
		if is_instance_valid(cnode):
			cnode.position.x += delta * (0.42 + float(ci % 2) * 0.20)
			if cnode.position.x > 24.0:
				cnode.position.x = -24.0

	# Animate continuous Layer-2 zone vibration sonar rings
	for em in _sonar_emitters:
		var rings: Array = em["rings"]
		var max_r: float = float(em["max_r"])
		var spd: float = float(em["speed"])
		var key: String = str(em["key"])
		if key == "exit" and _doors_open:
			max_r = 4.2
			spd = 1.8
		for ri in range(rings.size()):
			var rnode: MeshInstance3D = rings[ri]
			if not is_instance_valid(rnode):
				continue
			var phase: float = fmod(_time * spd * 0.55 + float(ri) * 0.5, 1.0)
			var rad: float = lerpf(0.35, max_r, phase)
			rnode.scale = Vector3(rad, 1.0, rad)
			if rnode.material_override is StandardMaterial3D:
				var m := rnode.material_override as StandardMaterial3D
				m.albedo_color.a = (1.0 - phase) * (0.95 if (key == "exit" and _doors_open) else 0.72)

	# Animate dynamic staff-footstep & wall-bump ripples
	var idx: int = _dynamic_ripples.size() - 1
	while idx >= 0:
		var rp: Dictionary = _dynamic_ripples[idx]
		rp["elapsed"] = float(rp["elapsed"]) + delta
		var dur: float = float(rp["duration"])
		var t: float = float(rp["elapsed"]) / dur
		var node: MeshInstance3D = rp["node"]
		if t >= 1.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			_dynamic_ripples.remove_at(idx)
		else:
			var rad: float = lerpf(0.25, float(rp["max_r"]), t)
			node.scale = Vector3(rad, 1.0, rad)
			if node.material_override is StandardMaterial3D:
				var m := node.material_override as StandardMaterial3D
				m.albedo_color.a = (1.0 - t) * 0.92
		idx -= 1


func _make_item_dict(
	p_id: String,
	p_name: String,
	p_zone: String,
	p_color: String,
	p_shape: String,
	p_size: String,
	p_temp: String,
	p_tex: String,
	p_weight: String,
	p_is_target: bool,
	p_trap_kind: String
) -> Dictionary:
	var zinfo: Dictionary = ZONE_SLOTS[p_zone]
	var cinfo: Dictionary = COLOR_INFO[p_color]
	return {
		"id": p_id,
		"name": p_name,
		"is_target": p_is_target,
		"trap_kind": p_trap_kind,
		"color_key": p_color,
		"color_label": str(cinfo["label"]),
		"color_tint": cinfo["tint"],
		"shape_key": p_shape,
		"shape_label": str(SHAPE_INFO[p_shape]),
		"size_key": p_size,
		"size_label": str(SIZE_INFO[p_size]),
		"temp_key": p_temp,
		"texture_key": p_tex,
		"weight_key": p_weight,
		"height_tier": str(zinfo["tier"]),
		"zone_key": p_zone,
		"zone_label": str(zinfo["zone_label"]),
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

	# Trap 1 (Same Zone + Same Appearance, OPPOSITE Tactile -> ONLY TORSO catches it!)
	var alt_temp: String = "warm" if t_temp == "cold" else "cold"
	var alt_tex: String = "smooth" if t_tex == "stiff" else "stiff"
	var trap_tactile: Dictionary = _make_item_dict(
		"trap_tactile", t_name + " (촉감 함정)", t_zone, t_color, t_shape, t_size, alt_temp, alt_tex, t_weight, false, "trap_tactile"
	)

	# Trap 2 (Same Zone + Same Tactile, DIFFERENT Appearance -> ONLY HEAD catches it!)
	var alt_color: String = _alt_choice(t_color, ["blue", "red", "green"])
	var alt_size: String = _alt_choice(t_size, ["large", "medium", "small"])
	var trap_appearance: Dictionary = _make_item_dict(
		"trap_appearance", "유사 상품 (외형 함정)", t_zone, alt_color, t_shape, alt_size, t_temp, t_tex, t_weight, false, "trap_appearance"
	)

	# Trap 3 (OTHER Zone + Same Appearance + Same Tactile -> ONLY LEGS catches it!)
	var other_zones: Array = []
	for z in ["fridge", "center", "drinks"]:
		if z != t_zone:
			other_zones.append(z)
	var trap_zone_key: String = str(other_zones[rng.randi_range(0, other_zones.size() - 1)])
	var trap_zone: Dictionary = _make_item_dict(
		"trap_zone", t_name + " (구역 함정)", trap_zone_key, t_color, t_shape, t_size, t_temp, t_tex, t_weight, false, "trap_zone"
	)

	# Shuffle the 3 slots inside the Target Zone
	var tz_items: Array = [target_dict, trap_tactile, trap_appearance]
	for k in range(tz_items.size() - 1, 0, -1):
		var swap_i: int = rng.randi_range(0, k)
		var tmp: Dictionary = tz_items[k]
		tz_items[k] = tz_items[swap_i]
		tz_items[swap_i] = tmp

	var tz_slots: Array = ZONE_SLOTS[t_zone]["slots"]
	for i in range(3):
		_spawn_one_item(tz_items[i], tz_slots[i])

	# Populate the other 2 zones (1 gets Trap 3 + 2 extras; the other gets 3 extras)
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
			# Guarantee extra never accidentally duplicates all 3 target appearance fields
			if ex_c == t_color and ex_sh == t_shape and ex_sz == t_size:
				ex_c = alt_color
			zlist.append(_make_item_dict(
				"extra_%s_%d" % [oz, zlist.size()],
				str(ex["name"]),
				oz,
				ex_c,
				ex_sh,
				ex_sz,
				str(ex["tp"]),
				str(ex["tx"]),
				str(ex["w"]),
				false,
				"extra"
			))
		# Shuffle within zone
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
		"마트 직원 A",
		false,
		[
			Vector3(-2.9, 0.0, -7.8),
			Vector3(-2.9, 0.0, 1.8),
			Vector3(2.9, 0.0, 1.8),
			Vector3(2.9, 0.0, -7.8),
		],
		Color(0.24, 0.78, 0.62)
	)
	staff_a.footstep_vibration.connect(_on_npc_footstep)
	staff_npcs.append(staff_a)

	var staff_b := GuardNPCScript.new()
	add_child(staff_b)
	staff_b.setup(
		"마트 직원 B",
		false,
		[
			Vector3(-6.8, 0.0, 5.0),
			Vector3(2.6, 0.0, 5.0),
			Vector3(2.6, 0.0, 9.0),
			Vector3(-6.8, 0.0, 9.0),
		],
		Color(0.32, 0.68, 0.96)
	)
	staff_b.footstep_vibration.connect(_on_npc_footstep)
	staff_npcs.append(staff_b)


func _on_npc_footstep(world_pos: Vector3, is_clerk_npc: bool) -> void:
	if is_clerk_npc:
		spawn_vibration_ripple(world_pos, Color(1.0, 0.76, 0.30), 1.8, 1.1)
	else:
		spawn_vibration_ripple(world_pos, Color(1.0, 0.28, 0.24), 3.1, 1.25)
