extends SceneTree
## Grava resources/cars_hd/<id>.tres (CarSheet da identidade HD) a partir das folhas em
## assets/sprites/hd/ e dos pontos de referência do mesmo modelo HD. Rodar depois de
## gen_hd.gd e do --import.

const HD := preload("res://tools/art/car_hd.gd")
const Car := preload("res://tools/art/car_art.gd")
const OUT_DIR := "res://resources/cars_hd/"
const ART := "res://assets/sprites/hd/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var failed := false
	for id: StringName in HD.HD_IDS:
		var err := ResourceSaver.save(_sheet(id), OUT_DIR + "%s.tres" % id)
		print("folha HD %s: %s" % [id, error_string(err)])
		failed = failed or err != OK
	quit(1 if failed else 0)


func _sheet(id: StringName) -> CarSheet:
	var ps := HD.HD_PX
	var sheet := CarSheet.new()
	sheet.texture = load(ART + "cars/%s_rear.png" % id)
	sheet.frame_size = HD.HD_FRAME
	sheet.origin = HD.HD_ANCHOR
	sheet.yaw_count = HD.YAWS_DEG.size()
	sheet.pitch_count = HD.PITCHES_DEG.size()
	sheet.variant_count = HD.VARIANTS
	sheet.phase_count = HD.PHASES
	sheet.paired_exhausts = HD.shape_of(id).exhausts.size() == 4
	for a: Dictionary in HD.rear_anchors(id, ps, HD.HD_FRAME, HD.HD_ANCHOR):
		for p: Vector2 in a.exhausts:
			sheet.exhausts.append(p - HD.HD_ANCHOR)
		for p: Vector2 in a.rear_tires:
			sheet.rear_tires.append(p - HD.HD_ANCHOR)
		for p: Vector2 in a.lamps:
			sheet.lamps.append(p - HD.HD_ANCHOR)
		sheet.fronts.append(a.front - HD.HD_ANCHOR)
	sheet.lamp_glow_texture = load(ART + "particles/lamp_glow.png")
	sheet.flame_texture = load(ART + "particles/nitro_flame.png")
	sheet.nitro_glow_texture = load(ART + "particles/nitro_glow.png")
	sheet.far_texture = load(ART + "cars/%s_far.png" % id)
	sheet.far_scales = PackedFloat32Array(Car.FAR_SCALES)
	sheet.far_variants = Car.FAR_VARIANTS
	var rects: Array[Rect2i] = []
	rects.assign(HD.far_sheet(id, ps, HD.HD_FRAME, HD.HD_ANCHOR, Car.FAR_SCALES).rects)
	sheet.far_rects = rects
	sheet.top_texture = load(ART + "pit/car_top_%s.png" % id)
	sheet.top_shadow = load(ART + "pit/car_shadow_%s.png" % id)
	sheet.top_frame_size = HD.TOP_FRAME
	var top: Dictionary = HD.top_anchors(id)
	sheet.top_wheels = top.wheels
	sheet.top_front = top.front
	return sheet
