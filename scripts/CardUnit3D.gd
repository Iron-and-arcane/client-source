extends Node3D
class_name CardUnit3D

var unit_data: Dictionary = {}
var card_meta: Dictionary = {}
var lane_index: int = 0
var slot_index: int = 0
var is_enemy: bool = false
var is_selected: bool = false

var _model_root: Node3D
var _overlay_root: Node3D
var _base_pos: Vector3
var _tween: Tween
var _name_label: Label3D
var _stats_label: Label3D
var _kw_label: Label3D
var _preview_label: Label3D
var _highlight_ring: MeshInstance3D
var _shield_halo: MeshInstance3D
var _equip_frames: Array[MeshInstance3D] = []
var _equip_faces: Array[MeshInstance3D] = []
var _equip_icons: Array[Label3D] = []
var _equip_counts: Array[Label3D] = []
var _slot_empty_texs: Array = []
var _board_scale: float = 1.0
var _disp_atk: int = 0
var _disp_arm: int = 0
var _disp_hp: int = 1
var _disp_max_hp: int = 1
var _is_dying: bool = false

const COLOR_TINTS := {
	"Red": Color(0.88, 0.22, 0.18),
	"Green": Color(0.20, 0.72, 0.30),
	"Blue": Color(0.18, 0.52, 0.92),
	"Black": Color(0.46, 0.25, 0.62),
	"Yellow": Color(0.88, 0.72, 0.22),
	"None": Color(0.55, 0.56, 0.58)
}

func setup(unit: Dictionary, meta: Dictionary, lane: int, slot: int, enemy: bool, art_tex: Texture2D = null) -> void:
	unit_data = unit
	card_meta = meta
	lane_index = lane
	slot_index = slot
	is_enemy = enemy
	_base_pos = position

	var card_scene: PackedScene = load("res://assets/card/card.glb")
	if card_scene:
		_model_root = card_scene.instantiate()
		_model_root.rotation_degrees = Vector3(-80.0, 0.0, 0.0)
		_model_root.scale = Vector3.ONE * 0.96
		add_child(_model_root)
		_configure_card_meshes(art_tex)

	_build_color_frame()
	_build_equipment_slots()
	_build_labels()
	_build_collider()
	_build_highlight_ring()
	refresh_stats(int(unit.get("atk", 0)), int(unit.get("armor", 0)), int(unit.get("hp", 1)))

func _configure_card_meshes(art_tex: Texture2D) -> void:
	var keep_mesh := _find_mesh_recursive(_model_root, "card_unit_9c7b8e1a")
	_hide_other_meshes(_model_root, keep_mesh)
	if keep_mesh == null:
		return

	var color_name: String = str(unit_data.get("color", card_meta.get("color", "Blue")))
	var tint: Color = COLOR_TINTS.get(color_name, COLOR_TINTS["Blue"])

	# Tint title header (1), body rarity band (3), and card type strip (5) so card color stands out clearly
	for surf_idx in [1, 3, 5, 9]:
		if keep_mesh.mesh and keep_mesh.mesh.get_surface_count() > surf_idx:
			var base_mat := keep_mesh.mesh.surface_get_material(surf_idx)
			if base_mat is StandardMaterial3D:
				var dup := base_mat.duplicate() as StandardMaterial3D
				dup.albedo_color = tint if surf_idx != 3 else tint.darkened(0.28)
				keep_mesh.set_surface_override_material(surf_idx, dup)

	if art_tex != null and keep_mesh.mesh and keep_mesh.mesh.get_surface_count() > 2:
		var art_mat := StandardMaterial3D.new()
		art_mat.albedo_texture = art_tex
		art_mat.roughness = 0.55
		keep_mesh.set_surface_override_material(2, art_mat)

func _build_color_frame() -> void:
	if _model_root == null:
		return
	var color_name: String = str(unit_data.get("color", card_meta.get("color", "Blue")))
	var tint: Color = COLOR_TINTS.get(color_name, COLOR_TINTS["Blue"])
	var frame := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.214, 0.328, 0.005)
	frame.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 0.45
	mat.roughness = 0.35
	frame.material_override = mat
	# Place strictly behind card_unit front face in _model_root's local -Z
	frame.position = Vector3(0.0, 0.0, -0.003)
	_model_root.add_child(frame)

	# Golden Divine Shield outer halo (toggled in refresh_stats)
	_shield_halo = MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(0.232, 0.346, 0.004)
	_shield_halo.mesh = sbox
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.88, 0.28, 0.92)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.84, 0.22)
	smat.emission_energy_multiplier = 1.35
	smat.roughness = 0.20
	_shield_halo.material_override = smat
	_shield_halo.position = Vector3(0.0, 0.0, -0.0055)
	_shield_halo.visible = bool(unit_data.get("divineShield", false))
	_model_root.add_child(_shield_halo)

func _build_equipment_slots() -> void:
	if _model_root == null or not bool(unit_data.get("isHero", false)):
		return
	if _slot_empty_texs.is_empty():
		_slot_empty_texs = [
			load("res://assets/ui/icons/slot_weapon.png"),
			load("res://assets/ui/icons/slot_armor.png"),
			load("res://assets/ui/icons/slot_health.png")
		]
	var color_name: String = str(unit_data.get("color", card_meta.get("color", "Blue")))
	var tint: Color = COLOR_TINTS.get(color_name, COLOR_TINTS["Blue"])
	var slot_xs := [-0.056, 0.0, 0.056]
	var empty_glyphs := ["⚔", "🛡", "♥"]
	for i in range(3):
		var sx: float = slot_xs[i]
		var sy: float = 0.123
		var rim := MeshInstance3D.new()
		var rbox := BoxMesh.new()
		rbox.size = Vector3(0.052, 0.052, 0.003)
		rim.mesh = rbox
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = tint.darkened(0.55)
		rmat.roughness = 0.42
		rim.material_override = rmat
		rim.position = Vector3(sx, sy, 0.0052)
		_model_root.add_child(rim)
		_equip_frames.append(rim)

		var face := MeshInstance3D.new()
		var qmesh := QuadMesh.new()
		qmesh.size = Vector2(0.044, 0.044)
		face.mesh = qmesh
		var fmat := StandardMaterial3D.new()
		var empty_tex: Texture2D = _slot_empty_texs[i] if i < _slot_empty_texs.size() else null
		if empty_tex != null:
			fmat.albedo_texture = empty_tex
			fmat.albedo_color = Color(0.68, 0.80, 0.94, 0.85)
			fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		else:
			fmat.albedo_color = tint.darkened(0.72)
		fmat.roughness = 0.55
		face.material_override = fmat
		face.position = Vector3(sx, sy, 0.0072)
		_model_root.add_child(face)
		_equip_faces.append(face)

		var icon_lbl := Label3D.new()
		icon_lbl.text = empty_glyphs[i]
		icon_lbl.font_size = 24
		icon_lbl.pixel_size = 0.00095
		icon_lbl.outline_size = 6
		icon_lbl.modulate = Color(0.72, 0.84, 0.96, 0.78)
		icon_lbl.position = Vector3(sx, sy, 0.0085)
		icon_lbl.visible = (empty_tex == null)
		_model_root.add_child(icon_lbl)
		_equip_icons.append(icon_lbl)

		var cnt_lbl := Label3D.new()
		cnt_lbl.text = ""
		cnt_lbl.font_size = 18
		cnt_lbl.pixel_size = 0.00072
		cnt_lbl.outline_size = 8
		cnt_lbl.modulate = Color(1.0, 0.88, 0.32)
		cnt_lbl.position = Vector3(sx + 0.014, sy - 0.014, 0.0095)
		cnt_lbl.visible = false
		_model_root.add_child(cnt_lbl)
		_equip_counts.append(cnt_lbl)

func refresh_equipment(slot_textures: Array, slot_counts: Array = [0, 0, 0]) -> void:
	if _equip_faces.size() < 3 or _is_dying:
		return
	var color_name: String = str(unit_data.get("color", card_meta.get("color", "Blue")))
	var tint: Color = COLOR_TINTS.get(color_name, COLOR_TINTS["Blue"])
	for i in range(3):
		var tex: Texture2D = slot_textures[i] if i < slot_textures.size() else null
		var cnt: int = int(slot_counts[i]) if i < slot_counts.size() else 0
		var rim_mat := _equip_frames[i].material_override as StandardMaterial3D
		var face_mat := _equip_faces[i].material_override as StandardMaterial3D
		var empty_tex: Texture2D = _slot_empty_texs[i] if i < _slot_empty_texs.size() else null
		if cnt > 0 and tex != null:
			if rim_mat != null:
				rim_mat.albedo_color = Color(0.84, 0.74, 0.42)
			if face_mat != null:
				face_mat.albedo_texture = tex
				face_mat.albedo_color = Color.WHITE
				face_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				face_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_equip_icons[i].visible = false
		elif cnt > 0:
			if rim_mat != null:
				rim_mat.albedo_color = Color(0.84, 0.74, 0.42)
			if face_mat != null:
				face_mat.albedo_texture = empty_tex
				face_mat.albedo_color = Color(1.0, 0.90, 0.45, 0.95) if empty_tex != null else Color(0.28, 0.34, 0.44)
				face_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if empty_tex != null else BaseMaterial3D.TRANSPARENCY_DISABLED
				face_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			_equip_icons[i].visible = (empty_tex == null)
			_equip_icons[i].modulate = Color(1.0, 0.90, 0.45, 1.0)
		else:
			if rim_mat != null:
				rim_mat.albedo_color = tint.darkened(0.55)
			if face_mat != null:
				face_mat.albedo_texture = empty_tex
				face_mat.albedo_color = Color(0.68, 0.80, 0.94, 0.85) if empty_tex != null else tint.darkened(0.72)
				face_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if empty_tex != null else BaseMaterial3D.TRANSPARENCY_DISABLED
				face_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			_equip_icons[i].visible = (empty_tex == null)
			_equip_icons[i].modulate = Color(0.72, 0.84, 0.96, 0.78)
		if cnt > 1:
			_equip_counts[i].text = "×%d" % cnt
			_equip_counts[i].visible = true
		else:
			_equip_counts[i].visible = false

func _find_mesh_recursive(node: Node, target_name: String) -> MeshInstance3D:
	if node is MeshInstance3D and node.name == target_name:
		return node
	for child in node.get_children():
		var found := _find_mesh_recursive(child, target_name)
		if found != null:
			return found
	return null

func _hide_other_meshes(node: Node, keep: MeshInstance3D) -> void:
	if node is MeshInstance3D and node != keep:
		node.visible = false
	for child in node.get_children():
		_hide_other_meshes(child, keep)

func _build_labels() -> void:
	_overlay_root = Node3D.new()
	_overlay_root.rotation_degrees = Vector3(-80.0, 0.0, 0.0)
	add_child(_overlay_root)

	var card_name: String = str(unit_data.get("name", "Unit"))
	var is_hero: bool = bool(unit_data.get("isHero", false))
	var prefix := "★ " if is_hero else ""
	var font_bold: Font = load("res://assets/fonts/radiance-bold.otf")
	var font_semi: Font = load("res://assets/fonts/radiance-semibold.otf")

	_name_label = Label3D.new()
	_name_label.text = prefix + card_name
	if font_bold != null:
		_name_label.font = font_bold
	_name_label.position = Vector3(0.0, 0.075, 0.025) if is_hero else Vector3(0.0, 0.130, 0.042)
	_name_label.font_size = 16 if is_hero else 18
	_name_label.pixel_size = 0.00062 if is_hero else 0.00068
	_name_label.outline_size = 10 if is_hero else 8
	_name_label.modulate = Color(1.0, 0.90, 0.90) if is_enemy else Color(0.97, 0.98, 1.0)
	_name_label.width = 210.0
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_root.add_child(_name_label)

	_stats_label = Label3D.new()
	if font_bold != null:
		_stats_label.font = font_bold
	_stats_label.position = Vector3(0.0, -0.123, 0.036)
	_stats_label.font_size = 26
	_stats_label.pixel_size = 0.00085
	_stats_label.outline_size = 10
	_stats_label.modulate = Color(0.99, 0.90, 0.64)
	_overlay_root.add_child(_stats_label)

	_kw_label = Label3D.new()
	if font_semi != null:
		_kw_label.font = font_semi
	_kw_label.position = Vector3(0.0, -0.088, 0.038)
	_kw_label.font_size = 15
	_kw_label.pixel_size = 0.00065
	_kw_label.outline_size = 8
	_kw_label.modulate = Color(0.82, 0.95, 1.0)
	_overlay_root.add_child(_kw_label)

	_preview_label = Label3D.new()
	_preview_label.position = Vector3(0.0, 0.185, 0.06)
	_preview_label.font_size = 32
	_preview_label.pixel_size = 0.0011
	_preview_label.outline_size = 12
	_preview_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_preview_label.visible = false
	add_child(_preview_label)

func refresh_stats(atk: int, arm: int, hp: int, kws_fi: Array[String] = []) -> void:
	if _stats_label == null or _is_dying:
		return
	var max_hp: int = int(unit_data.get("maxHp", hp))
	_disp_atk = atk
	_disp_arm = arm
	_disp_hp = hp
	_disp_max_hp = max_hp
	if hp < max_hp:
		_stats_label.text = "%d   %d   %d/%d" % [atk, arm, maxi(0, hp), max_hp]
		_stats_label.modulate = Color(1.0, 0.56, 0.48)
	elif hp > max_hp:
		_stats_label.text = "%d     %d     %d" % [atk, arm, maxi(0, hp)]
		_stats_label.modulate = Color(0.62, 0.96, 0.64)
	else:
		_stats_label.text = "%d     %d     %d" % [atk, arm, maxi(0, hp)]
		_stats_label.modulate = Color(0.99, 0.90, 0.64)

	if _kw_label:
		_kw_label.text = " · ".join(kws_fi) if not kws_fi.is_empty() else ""
	if _shield_halo:
		_shield_halo.visible = bool(unit_data.get("divineShield", false))

func apply_combat_damage_visual(dmg: int, new_hp: int) -> void:
	if _is_dying:
		return
	_disp_hp = maxi(0, new_hp)
	if _stats_label != null:
		if _disp_hp < _disp_max_hp:
			_stats_label.text = "%d   %d   %d/%d" % [_disp_atk, _disp_arm, _disp_hp, _disp_max_hp]
			_stats_label.modulate = Color(1.0, 0.52, 0.44)
		else:
			_stats_label.text = "%d     %d     %d" % [_disp_atk, _disp_arm, _disp_hp]
	if dmg > 0:
		show_floating_number("-%d" % dmg, Color(1.0, 0.34, 0.30))
		var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "position:y", _base_pos.y + 0.045, 0.07)
		tw.tween_property(self, "position:y", _base_pos.y, 0.11)
	else:
		show_floating_number("0 (Suojattu)", Color(0.75, 0.88, 1.0))

func animate_death_flip() -> void:
	if _is_dying:
		return
	_is_dying = true
	if _preview_label != null:
		_preview_label.visible = false
	if _highlight_ring != null:
		_highlight_ring.visible = false
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "position:y", _base_pos.y + 0.16, 0.16)
	tw.parallel().tween_property(self, "rotation_degrees", Vector3(175.0, 18.0, 12.0), 0.28)
	tw.tween_property(self, "position:y", _base_pos.y - 0.06, 0.18)
	tw.parallel().tween_property(self, "scale", Vector3(0.05, 0.05, 0.05), 0.18)
	tw.tween_callback(queue_free)

func set_combat_preview(incoming_dmg: int, dies: bool) -> void:
	if _preview_label == null:
		return
	if dies:
		_preview_label.text = "☠ KUOLEE"
		_preview_label.modulate = Color(1.0, 0.28, 0.26)
		_preview_label.visible = true
	elif incoming_dmg > 0:
		_preview_label.text = "⚔ -%d" % incoming_dmg
		_preview_label.modulate = Color(1.0, 0.72, 0.28)
		_preview_label.visible = true
	else:
		_preview_label.visible = false

func _build_collider() -> void:
	var body := StaticBody3D.new()
	body.set_meta("card_node", self)
	var shape_node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.20, 0.07, 0.31)
	shape_node.shape = box
	shape_node.position = Vector3(0.0, 0.025, 0.0)
	body.add_child(shape_node)
	add_child(body)

func _build_highlight_ring() -> void:
	_highlight_ring = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.23, 0.34)
	_highlight_ring.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.84, 0.35, 0.44)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_highlight_ring.material_override = mat
	_highlight_ring.position = Vector3(0.0, 0.002, 0.0)
	_highlight_ring.visible = false
	add_child(_highlight_ring)

func set_target_highlight(active: bool) -> void:
	if _highlight_ring:
		_highlight_ring.visible = active

func set_selected(selected: bool) -> void:
	is_selected = selected
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var target_y := _base_pos.y + (0.075 if selected else 0.0)
	_tween.tween_property(self, "position:y", target_y, 0.18)
	var target_scale := Vector3.ONE * (_board_scale * (1.07 if selected else 1.0))
	_tween.parallel().tween_property(self, "scale", target_scale, 0.18)

func set_board_scale(sc: float) -> void:
	_board_scale = clampf(sc, 0.30, 1.0)
	if _is_dying:
		return
	if _tween == null or not _tween.is_valid():
		scale = Vector3.ONE * (_board_scale * (1.07 if is_selected else 1.0))

func animate_spawn() -> void:
	position.y = _base_pos.y + 0.28
	scale = Vector3.ONE * (_board_scale * 0.86)
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", _base_pos.y, 0.22)
	tw.parallel().tween_property(self, "scale", Vector3.ONE * (_board_scale * (1.07 if is_selected else 1.0)), 0.22)

func animate_lunge(toward_z: float) -> void:
	var orig := _base_pos
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", Vector3(orig.x, orig.y + 0.06, toward_z), 0.12)
	tw.tween_property(self, "position", orig, 0.14)

func show_floating_number(txt: String, col: Color) -> void:
	var pop := Label3D.new()
	pop.text = txt
	pop.font_size = 44
	pop.pixel_size = 0.0014
	pop.outline_size = 12
	pop.modulate = col
	pop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pop.position = Vector3(0.0, 0.16, 0.0)
	add_child(pop)
	var tw := create_tween()
	tw.tween_property(pop, "position:y", 0.40, 0.60)
	tw.parallel().tween_property(pop, "modulate:a", 0.0, 0.60)
	tw.tween_callback(pop.queue_free)
