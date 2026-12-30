extends RefCounted
class_name RigorTitrationVisualEnhancer
## Upgrades GPT's blockout ExperimentApparatus props and Player block hands into
## real-scale, tactile, PBR/shader-driven volumetric glassware, rigged nitrile
## gloves, readable 50 mL burette graduations, curved meniscus, and drop/splash FX.

const GLASS_SHADER := preload("res://shaders/lab_glass.gdshader")
const TEX_BURETTE_SCALE := preload("res://assets/textures/graphics/burette_graduations.png")
const TEX_ACID_LABEL := preload("res://assets/textures/graphics/waste_acid_label.png")
const TEX_BASE_LABEL := preload("res://assets/textures/graphics/waste_base_label.png")
const TEX_NEUTRAL_LABEL := preload("res://assets/textures/graphics/waste_neutral_label.png")
const TEX_NAOH_LABEL := preload("res://assets/textures/graphics/stock_naoh_label.png")
const TEX_TRANSFER_LABEL := preload("res://assets/textures/graphics/transfer_hcl_label.png")
const TEX_PHENOL_LABEL := preload("res://assets/textures/graphics/phenolphthalein_label.png")
const TEX_NOTEPAD := preload("res://assets/textures/graphics/notepad_sheet.png")
const SAFETY_GLASSES_SCENE := "res://assets/models/props/safety_glasses.glb"
const RUBBER_GLOVES_PAIR_SCENE := "res://assets/models/props/rubber_gloves_pair.glb"
# Note: in KOMODOZ source GLB, Glove_rubber_low.001 is anatomically the LEFT hand
# and Glove_rubber_low is anatomically the RIGHT hand.
const RUBBER_GLOVE_LEFT_SCENE := "res://assets/models/props/rubber_glove_right.glb"
const RUBBER_GLOVE_RIGHT_SCENE := "res://assets/models/props/rubber_glove_left.glb"
# Fingers forward (-Z), dorsal/back of hand up (+Y), palm down (-Y), thumb inward.
const GLOVE_LOCAL_POS := Vector3(0.0, -0.004, -0.145)
const GLOVE_LOCAL_SCALE := Vector3(0.95, 0.95, 0.95)
const GLOVE_LOCAL_ROT_DEG := Vector3(90.0, 180.0, 0.0)


static func enhance_apparatus(apparatus: Node3D, mobile_preset: bool = false) -> Dictionary:
	var fx := {}
	if apparatus == null:
		return fx

	_enhance_burette(apparatus, fx, mobile_preset)
	_enhance_flask(apparatus, fx, mobile_preset)
	_enhance_stopcock(apparatus)
	_enhance_station_props(apparatus)
	_enhance_keypad(apparatus)
	_tidy_station_labels(apparatus)
	return fx


static func enhance_player_hands(player: Node) -> void:
	if player == null:
		return
	for hand_var in ["_left_hand", "_right_hand"]:
		var hand := player.get(hand_var) as Node3D
		if hand == null:
			continue
		var side := -1.0 if hand_var == "_left_hand" else 1.0
		_sculpt_gloved_hand(hand, side)


static func _sculpt_gloved_hand(hand: Node3D, side: float) -> void:
	var glove_mat := StandardMaterial3D.new()
	glove_mat.albedo_color = Color(0.11, 0.36, 0.84)
	glove_mat.roughness = 0.38
	glove_mat.metallic = 0.04

	var cuff_mat := StandardMaterial3D.new()
	cuff_mat.albedo_color = Color(0.08, 0.28, 0.72)
	cuff_mat.roughness = 0.48

	# Sculpted palm preserving GripGlove name & material check (b > r * 2.0)
	var palm := hand.get_node_or_null("GripGlove") as MeshInstance3D
	if palm != null:
		var pm := BoxMesh.new()
		pm.size = Vector3(0.072, 0.024, 0.084)
		palm.mesh = pm
		palm.material_override = glove_mat

		if hand.get_node_or_null("GloveWristCuff") == null:
			var cuff := MeshInstance3D.new()
			cuff.name = "GloveWristCuff"
			var cm := CylinderMesh.new()
			cm.top_radius = 0.032
			cm.bottom_radius = 0.036
			cm.height = 0.075
			cuff.mesh = cm
			cuff.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			cuff.position = Vector3(0.0, -0.002, 0.072)
			cuff.material_override = cuff_mat
			hand.add_child(cuff)

	# Tapered capsule-like segments for all 4 fingers
	for i in range(4):
		var rig := hand.get_node_or_null("GloveFingerRig_%02d" % i) as Node3D
		if rig == null:
			continue
		var finger := rig.get_node_or_null("GloveFinger") as MeshInstance3D
		if finger != null:
			var fm := CapsuleMesh.new()
			fm.radius = 0.0085
			fm.height = 0.056 if (i == 1 or i == 2) else 0.048
			finger.mesh = fm
			finger.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			finger.position = Vector3(0.0, 0.0, -0.024)
			finger.material_override = glove_mat

	# Articulated thumb
	var thumb_rig := hand.get_node_or_null("GloveThumbRig") as Node3D
	if thumb_rig != null:
		for ch in thumb_rig.get_children():
			if ch is MeshInstance3D:
				var tm := CapsuleMesh.new()
				tm.radius = 0.0095
				tm.height = 0.046
				(ch as MeshInstance3D).mesh = tm
				(ch as MeshInstance3D).rotation_degrees = Vector3(90.0, 0.0, 0.0)
				(ch as MeshInstance3D).position = Vector3(side * 0.004, 0.0, -0.020)
				(ch as MeshInstance3D).material_override = glove_mat


static func _enhance_burette(apparatus: Node3D, fx: Dictionary, mobile_preset: bool) -> void:
	var rig := apparatus.get_node_or_null("BuretteAssembly") as Node3D
	if rig == null:
		return

	# Upgrade BuretteGlass with Fresnel glass shader
	var glass := rig.get_node_or_null("BuretteGlass") as MeshInstance3D
	if glass != null:
		glass.material_override = _glass_material(0.16)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Hide legacy blockout tick bars on BuretteAssembly so only the crisp 0..50 mL scale renders
	for ch in rig.get_children():
		if ch is MeshInstance3D and String(ch.name) == "":
			ch.visible = false
		elif ch is MeshInstance3D and String(ch.name).begins_with("@"):
			var mm := (ch as MeshInstance3D).mesh
			if mm is BoxMesh:
				ch.visible = false

	# Readable 0..50 mL graduation scale cylinder around the burette (facing -Z toward player)
	if rig.get_node_or_null("BuretteScaleOverlay") == null:
		var scale_mesh := MeshInstance3D.new()
		scale_mesh.name = "BuretteScaleOverlay"
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.0575
		cyl.bottom_radius = 0.0575
		cyl.height = 1.24
		cyl.cap_top = false
		cyl.cap_bottom = false
		scale_mesh.mesh = cyl
		scale_mesh.position = Vector3(0.0, 0.72, 0.0)
		scale_mesh.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = TEX_BURETTE_SCALE
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.roughness = 0.35
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		scale_mesh.material_override = smat
		rig.add_child(scale_mesh)

	# Retort stand base, vertical chrome rod & dual-jaw clamp
	if rig.get_node_or_null("RetortStand") == null:
		var stand := Node3D.new()
		stand.name = "RetortStand"
		rig.add_child(stand)

		var dark_steel := _std_mat(Color(0.14, 0.17, 0.21), 0.42, 0.65)
		var chrome := _std_mat(Color(0.78, 0.82, 0.86), 0.18, 0.90)

		var base := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.32, 0.028, 0.42)
		base.mesh = bm
		base.position = Vector3(-0.18, -0.02, -0.04)
		base.material_override = dark_steel
		stand.add_child(base)

		var rod := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.012
		rm.bottom_radius = 0.012
		rm.height = 1.62
		rod.mesh = rm
		rod.position = Vector3(-0.26, 0.79, -0.14)
		rod.material_override = chrome
		stand.add_child(rod)

		for cy in [0.52, 1.12]:
			var arm := MeshInstance3D.new()
			var am := BoxMesh.new()
			am.size = Vector3(0.28, 0.024, 0.028)
			arm.mesh = am
			arm.position = Vector3(-0.13, cy, -0.07)
			arm.rotation_degrees = Vector3(0.0, -26.0, 0.0)
			arm.material_override = dark_steel
			stand.add_child(arm)

			var collar := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.064
			cm.bottom_radius = 0.064
			cm.height = 0.028
			collar.mesh = cm
			collar.position = Vector3(0.0, cy, 0.0)
			collar.material_override = dark_steel
			stand.add_child(collar)

	# Curved meniscus cap that tracks BuretteLiquid top
	var liq := rig.get_node_or_null("BuretteLiquid") as MeshInstance3D
	if liq != null:
		var lmat := _std_mat(Color(0.68, 0.88, 0.98, 0.78), 0.12, 0.0)
		lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		liq.material_override = lmat

		if rig.get_node_or_null("BuretteMeniscusCap") == null:
			var men := MeshInstance3D.new()
			men.name = "BuretteMeniscusCap"
			var mm := TorusMesh.new()
			mm.inner_radius = 0.018
			mm.outer_radius = 0.044
			men.mesh = mm
			men.scale = Vector3(1.0, 0.45, 1.0)
			men.material_override = _std_mat(Color(0.88, 0.96, 1.0, 0.92), 0.08, 0.0)
			rig.add_child(men)
			fx["meniscus_cap"] = men
			fx["burette_liquid"] = liq

	# Live falling drops / stream particles from burette tip
	if rig.get_node_or_null("BuretteDropParticles") == null:
		var drops := CPUParticles3D.new()
		drops.name = "BuretteDropParticles"
		drops.position = Vector3(0.0, -0.17, 0.0)
		drops.emitting = false
		drops.amount = 18 if not mobile_preset else 10
		drops.lifetime = 0.36
		drops.direction = Vector3(0.0, -1.0, 0.0)
		drops.spread = 2.0
		drops.initial_velocity_min = 0.9
		drops.initial_velocity_max = 1.4
		drops.gravity = Vector3(0.0, -9.8, 0.0)
		var dm := SphereMesh.new()
		dm.radius = 0.008
		dm.height = 0.018
		drops.mesh = dm
		drops.material_override = _std_mat(Color(0.82, 0.94, 1.0, 0.9), 0.05, 0.0)
		rig.add_child(drops)
		fx["burette_drops"] = drops


static func _enhance_flask(apparatus: Node3D, fx: Dictionary, mobile_preset: bool) -> void:
	var flask := apparatus.get_node_or_null("TitrationFlask") as Node3D
	if flask == null:
		return
	var glass := flask.get_node_or_null("FlaskGlass") as MeshInstance3D
	if glass != null:
		# Classic Erlenmeyer conical silhouette (wide base, narrow neck)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.056
		cone.bottom_radius = 0.145
		cone.height = 0.25
		glass.mesh = cone
		glass.position.y = 0.125
		glass.material_override = _glass_material(0.15)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if flask.get_node_or_null("FlaskNeck") == null:
			var neck := MeshInstance3D.new()
			neck.name = "FlaskNeck"
			var nm := CylinderMesh.new()
			nm.top_radius = 0.052
			nm.bottom_radius = 0.056
			nm.height = 0.11
			neck.mesh = nm
			neck.position = Vector3(0.0, 0.305, 0.0)
			neck.material_override = _glass_material(0.18)
			flask.add_child(neck)

			var rim := MeshInstance3D.new()
			rim.name = "FlaskRim"
			var rm := TorusMesh.new()
			rm.inner_radius = 0.046
			rm.outer_radius = 0.062
			rim.mesh = rm
			rim.position = Vector3(0.0, 0.36, 0.0)
			rim.material_override = _glass_material(0.22)
			flask.add_child(rim)

	var fliq := flask.get_node_or_null("FlaskLiquid") as MeshInstance3D
	if fliq != null:
		var lcone := CylinderMesh.new()
		lcone.top_radius = 0.105
		lcone.bottom_radius = 0.138
		lcone.height = 0.085
		fliq.mesh = lcone
		fliq.position.y = 0.055

	# White ceramic titration base tile beneath the flask for crisp colour-change contrast
	if apparatus.get_node_or_null("TitrationWhiteTile") == null:
		var tile := MeshInstance3D.new()
		tile.name = "TitrationWhiteTile"
		var tm := BoxMesh.new()
		tm.size = Vector3(0.42, 0.018, 0.42)
		tile.mesh = tm
		tile.position = Vector3(0.12, 0.87, 0.12)
		tile.material_override = _std_mat(Color(0.95, 0.96, 0.98), 0.28, 0.0)
		apparatus.add_child(tile)

	if flask.get_node_or_null("FlaskSplashParticles") == null:
		var splash := CPUParticles3D.new()
		splash.name = "FlaskSplashParticles"
		splash.position = Vector3(0.0, 0.16, 0.0)
		splash.emitting = false
		splash.amount = 14 if not mobile_preset else 8
		splash.lifetime = 0.28
		splash.direction = Vector3(0.0, 1.0, 0.0)
		splash.spread = 48.0
		splash.initial_velocity_min = 0.25
		splash.initial_velocity_max = 0.55
		var sm := SphereMesh.new()
		sm.radius = 0.006
		sm.height = 0.012
		splash.mesh = sm
		splash.material_override = _std_mat(Color(0.96, 0.58, 0.84, 0.85), 0.1, 0.0)
		flask.add_child(splash)
		fx["flask_splash"] = splash
	fx["flask_liquid"] = flask.get_node_or_null("FlaskLiquid")


static func _enhance_stopcock(apparatus: Node3D) -> void:
	var handle := apparatus.get_node_or_null("StopcockHandle") as Node3D
	if handle == null:
		return
	var wp := handle.get_node_or_null("WorldProp") as MeshInstance3D
	if wp != null:
		# PTFE white valve barrel + blue wing handle
		var wing := BoxMesh.new()
		wing.size = Vector3(0.28, 0.045, 0.055)
		wp.mesh = wing
		wp.material_override = _std_mat(Color(0.14, 0.42, 0.86), 0.30, 0.08)

		if handle.get_node_or_null("PTFEBarrel") == null:
			var barrel := MeshInstance3D.new()
			barrel.name = "PTFEBarrel"
			var bm := CylinderMesh.new()
			bm.top_radius = 0.036
			bm.bottom_radius = 0.036
			bm.height = 0.14
			barrel.mesh = bm
			barrel.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			barrel.material_override = _std_mat(Color(0.94, 0.95, 0.97), 0.24, 0.0)
			handle.add_child(barrel)


static func _enhance_station_props(apparatus: Node3D) -> void:
	_replace_prop_box(apparatus, "SafetyGoggles", _goggles_mesh(), _std_mat(Color(0.18, 0.62, 0.88, 0.72), 0.12, 0.05))
	_replace_prop_box(apparatus, "LabGloves", _box_mesh(Vector3(0.26, 0.10, 0.16)), _std_mat(Color(0.16, 0.64, 0.68), 0.42, 0.0))
	_mount_glb_pickup(apparatus, "SafetyGoggles", SAFETY_GLASSES_SCENE, "SafetyGlassesGLB", Vector3(1.65, 1.65, 1.65), Vector3(0.0, -0.08, 0.0), Vector3(0.0, 180.0, 0.0))
	_mount_glb_pickup(apparatus, "LabGloves", RUBBER_GLOVES_PAIR_SCENE, "LabGlovesGLB", Vector3(1.05, 1.05, 1.05), Vector3(0.0, -0.08, 0.0), Vector3(0.0, 90.0, 0.0))
	_replace_prop_box(apparatus, "Funnel", _cone_mesh(0.095, 0.014, 0.18), _glass_material(0.22))
	_replace_prop_box(apparatus, "NaOHStockBottle", _cyl_mesh(0.085, 0.28), _std_mat(Color(0.88, 0.92, 0.96, 0.85), 0.18, 0.0))
	_add_label_quad(apparatus, "NaOHStockBottle", TEX_NAOH_LABEL, Vector2(0.14, 0.09), Vector3(0.0, 0.0, 0.088))
	_replace_prop_box(apparatus, "PhenolphthaleinDropper", _cyl_mesh(0.048, 0.18), _std_mat(Color(0.42, 0.20, 0.08, 0.92), 0.16, 0.0))
	_add_label_quad(apparatus, "PhenolphthaleinDropper", TEX_PHENOL_LABEL, Vector2(0.09, 0.06), Vector3(0.0, 0.0, 0.050))
	_replace_prop_box(apparatus, "VolumetricPipette", _cyl_mesh(0.014, 0.46), _glass_material(0.24))
	_replace_prop_box(apparatus, "PipetteFiller", _sphere_mesh(0.065), _std_mat(Color(0.84, 0.22, 0.24), 0.46, 0.0))
	_replace_prop_box(apparatus, "WaterBottle", _cyl_mesh(0.062, 0.24), _std_mat(Color(0.86, 0.92, 0.96, 0.84), 0.34, 0.0))
	_replace_prop_box(apparatus, "TransferBottle", _cyl_mesh(0.075, 0.24), _std_mat(Color(0.48, 0.26, 0.08, 0.92), 0.18, 0.0))
	_add_label_quad(apparatus, "TransferBottle", TEX_TRANSFER_LABEL, Vector2(0.13, 0.085), Vector3(0.0, 0.0, 0.078))
	_replace_prop_box(apparatus, "TeacherClipboard", _box_mesh(Vector3(0.28, 0.022, 0.34)), _std_mat(Color(0.18, 0.22, 0.28), 0.50, 0.0))
	_add_label_quad(apparatus, "TeacherClipboard", TEX_NOTEPAD, Vector2(0.24, 0.30), Vector3(0.0, 0.0115, 0.0), Vector3(-90.0, 0.0, 0.0))

	# Subtle collars/rings for helper zones so they never occlude the burette or flask
	_replace_prop_box(apparatus, "MeniscusReader", _torus_mesh(0.064, 0.072), _std_mat(Color(0.95, 0.80, 0.32, 0.55), 0.25, 0.1))
	_replace_prop_box(apparatus, "FunnelRemoval", _torus_mesh(0.060, 0.068), _std_mat(Color(0.60, 0.86, 0.92, 0.35), 0.25, 0.0))
	_replace_prop_box(apparatus, "TipFlush", _torus_mesh(0.025, 0.036), _std_mat(Color(0.45, 0.82, 0.92, 0.45), 0.25, 0.0))
	_replace_prop_box(apparatus, "FlaskSwirlGrip", _torus_mesh(0.115, 0.125), _std_mat(Color(0.84, 0.58, 0.82, 0.35), 0.30, 0.0))
	_replace_prop_box(apparatus, "BuretteRinse", _cyl_mesh(0.068, 0.16), _glass_material(0.20))
	_replace_prop_box(apparatus, "FlaskRinseTap", _cyl_mesh(0.045, 0.18), _std_mat(Color(0.76, 0.80, 0.84), 0.20, 0.80))
	_replace_prop_box(apparatus, "PrepareNextTrial", _cyl_mesh(0.068, 0.16), _glass_material(0.18))
	_replace_prop_box(apparatus, "RepairRobot", _cyl_mesh(0.16, 0.46), _std_mat(Color(0.42, 0.62, 0.72), 0.34, 0.25))

	# Labelled waste bins (grounded visually to floor Y=0 from node Y=0.55)
	_enhance_waste_bin(apparatus, "AcidWasteBin", Color(0.82, 0.46, 0.18), TEX_ACID_LABEL)
	_enhance_waste_bin(apparatus, "BaseWasteBin", Color(0.22, 0.52, 0.78), TEX_BASE_LABEL)
	_enhance_waste_bin(apparatus, "NeutralWasteBin", Color(0.22, 0.64, 0.44), TEX_NEUTRAL_LABEL)
	_replace_prop_box(apparatus, "GlasswareCleaningSink", _box_mesh(Vector3(0.48, 0.28, 0.40)), _std_mat(Color(0.70, 0.74, 0.78), 0.30, 0.45))

	# Add a grounded stainless prep cart under SafetyGoggles / LabGloves / BuretteRinse so nothing floats
	if apparatus.get_node_or_null("PPEPrepCart") == null:
		var cart := Node3D.new()
		cart.name = "PPEPrepCart"
		cart.position = Vector3(-1.82, 0.0, 0.12)
		apparatus.add_child(cart)
		var top := MeshInstance3D.new()
		top.mesh = _box_mesh(Vector3(1.22, 0.04, 0.56))
		top.position = Vector3(0.0, 0.90, 0.0)
		top.material_override = _std_mat(Color(0.56, 0.60, 0.64), 0.44, 0.12)
		cart.add_child(top)
		var leg_mat := _std_mat(Color(0.20, 0.24, 0.28), 0.45, 0.55)
		for sx in [-0.56, 0.56]:
			for sz in [-0.24, 0.24]:
				var leg := MeshInstance3D.new()
				leg.mesh = _box_mesh(Vector3(0.04, 0.88, 0.04))
				leg.position = Vector3(sx, 0.44, sz)
				leg.material_override = leg_mat
				cart.add_child(leg)

	# Grounded sink stand under GlasswareCleaningSink
	var sink_n := apparatus.get_node_or_null("GlasswareCleaningSink") as Node3D
	if sink_n != null and sink_n.get_node_or_null("SinkPedestal") == null:
		var ped := MeshInstance3D.new()
		ped.name = "SinkPedestal"
		ped.mesh = _box_mesh(Vector3(0.46, 0.46, 0.38))
		ped.position = Vector3(0.0, -0.37, 0.0)
		ped.material_override = _std_mat(Color(0.52, 0.56, 0.60), 0.48, 0.10)
		sink_n.add_child(ped)


static func _enhance_waste_bin(apparatus: Node3D, node_name: String, tint: Color, tex: Texture2D) -> void:
	var n := apparatus.get_node_or_null(node_name) as Node3D
	if n == null:
		return
	var wp := n.get_node_or_null("WorldProp") as MeshInstance3D
	if wp != null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.20
		cm.bottom_radius = 0.17
		cm.height = 0.52
		wp.mesh = cm
		wp.position.y = -0.29
		wp.material_override = _std_mat(tint, 0.42, 0.05)
	_add_label_quad(apparatus, node_name, tex, Vector2(0.24, 0.15), Vector3(0.0, -0.24, 0.202))


static func _enhance_keypad(apparatus: Node3D) -> void:
	var kp := apparatus.get_node_or_null("BenchKeypad") as Node3D
	if kp == null:
		return
	var disp := kp.get_node_or_null("KeypadDisplay") as Label3D
	if disp != null:
		# Face -Z (toward entry camera) so text never reads backwards/mirrored
		disp.rotation_degrees.y = 180.0
	for ch in kp.get_children():
		if ch is StaticBody3D:
			var wp := ch.get_node_or_null("WorldProp") as MeshInstance3D
			if wp != null:
				var bm := BoxMesh.new()
				bm.size = Vector3(0.22 if String(ch.name) == "Key_Clear" else 0.135, 0.038, 0.062)
				wp.mesh = bm


static func _tidy_station_labels(apparatus: Node3D) -> void:
	# Recursively hide noisy floating blockout labels (HUD prompt shows hovered object cleanly)
	var stack: Array[Node] = [apparatus]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is Label3D and String(n.name) != "KeypadDisplay":
			(n as Label3D).visible = false


static func load_glb_scene(scene_path: String) -> Node3D:
	if ResourceLoader.exists(scene_path):
		var packed := load(scene_path) as PackedScene
		if packed != null:
			return packed.instantiate() as Node3D
	var abs_path := ProjectSettings.globalize_path(scene_path)
	if FileAccess.file_exists(abs_path):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(abs_path, state) == OK:
			return doc.generate_scene(state) as Node3D
	return null


static func _mount_glb_pickup(apparatus: Node3D, node_name: String, scene_path: String, child_name: String, scale_vec: Vector3, local_pos: Vector3, rot_deg: Vector3) -> void:
	var n := apparatus.get_node_or_null(node_name) as Node3D
	if n == null or n.get_node_or_null(child_name) != null:
		return
	var inst := load_glb_scene(scene_path)
	if inst == null:
		return
	inst.name = child_name
	inst.position = local_pos
	inst.rotation_degrees = rot_deg
	inst.scale = scale_vec
	n.add_child(inst)
	var wp := n.get_node_or_null("WorldProp") as MeshInstance3D
	if wp != null:
		wp.visible = false


static func apply_rubber_glove_to_hand(hand: Node3D, is_right: bool) -> bool:
	if hand == null:
		return false
	if hand.get_node_or_null("EquippedRubberGlove") != null:
		return true
	var scene_path := RUBBER_GLOVE_RIGHT_SCENE if is_right else RUBBER_GLOVE_LEFT_SCENE
	var glove := load_glb_scene(scene_path)
	if glove == null:
		return false
	glove.name = "EquippedRubberGlove"
	# Exact positive-scale orientation (no negative scale / inverted normals):
	# cuff seated into WorkwearSleeve (+Z), fingers forward (-Z), palm down (-Y),
	# dorsal/back of hand up (+Y), thumbs pointing inward toward screen center.
	var basis := get_glove_local_basis(is_right)
	glove.transform = Transform3D(basis.scaled(GLOVE_LOCAL_SCALE), GLOVE_LOCAL_POS)
	hand.add_child(glove)

	# Hide procedural hand glove parts while keeping WorkwearSleeve and GripGlove node intact.
	for ch in hand.get_children():
		if ch.name == "WorkwearSleeve" or ch.name == "EquippedRubberGlove":
			continue
		if ch is Node3D:
			(ch as Node3D).visible = false
	return true


static func get_glove_local_basis(is_right: bool = true) -> Basis:
	# Start from vertical back-facing pose (-90, 180, 0) in raw glove space, then pitch forward
	# by -90 deg around camera/hand X so fingers point along -Z and back of hand faces +Y.
	# The KOMODOZ source left glove lies palm-opposite to the right glove, so roll it 180 deg
	# around the forearm axis (positive scale only — zero inverted normals).
	var upright_back := Basis.from_euler(Vector3(deg_to_rad(-90.0), deg_to_rad(180.0), 0.0))
	var pitch_forward := Basis.from_euler(Vector3(deg_to_rad(-90.0), 0.0, 0.0))
	var base := (pitch_forward * upright_back).orthonormalized()
	if not is_right:
		base = (Basis(Vector3.FORWARD, PI) * base).orthonormalized()
	return base


static func _replace_prop_box(apparatus: Node3D, node_name: String, mesh: Mesh, mat: Material) -> void:
	var n := apparatus.get_node_or_null(node_name) as Node3D
	if n == null:
		return
	var wp := n.get_node_or_null("WorldProp") as MeshInstance3D
	if wp != null:
		wp.mesh = mesh
		wp.material_override = mat


static func _add_label_quad(apparatus: Node3D, node_name: String, tex: Texture2D, size: Vector2, offset: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var n := apparatus.get_node_or_null(node_name) as Node3D
	if n == null or n.get_node_or_null("FrontDecal") != null:
		return
	var q := MeshInstance3D.new()
	q.name = "FrontDecal"
	var qm := QuadMesh.new()
	qm.size = size
	q.mesh = qm
	q.position = offset
	q.rotation_degrees = rot_deg
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.45
	q.material_override = mat
	n.add_child(q)


static func _glass_material(alpha: float = 0.16) -> ShaderMaterial:
	var g := ShaderMaterial.new()
	g.shader = GLASS_SHADER
	g.set_shader_parameter("tint_color", Color(0.85, 0.94, 1.0, alpha))
	g.set_shader_parameter("fresnel_color", Color(0.96, 0.99, 1.0, 0.88))
	g.set_shader_parameter("fresnel_power", 2.4)
	g.set_shader_parameter("rim_boost", 0.95)
	return g


static func _std_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if col.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _box_mesh(sz: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = sz
	return m


static func _cyl_mesh(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	return m


static func _cone_mesh(r_top: float, r_bot: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	return m


static func _sphere_mesh(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


static func _goggles_mesh() -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(0.24, 0.085, 0.11)
	return m


static func _torus_mesh(r_in: float, r_out: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = r_in
	m.outer_radius = r_out
	return m
