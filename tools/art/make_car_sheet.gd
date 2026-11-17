extends SceneTree
## Gera resources/cars/<id>.tres (CarSheet) de cada carro: a folha e os pontos de
## referência de cada quadro, calculados pelo mesmo modelo que desenhou a folha.
## Rodar depois de gen_sprites.gd e do --import (tools/art/generate.* já faz isso).

const Car := preload("res://tools/art/car_art.gd")
const Model := preload("res://tools/art/car_model.gd")
const F40 := preload("res://tools/art/f40_art.gd")
const OUT_DIR := "res://resources/cars/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var failed := false
	for id: StringName in Car.CAR_IDS:
		var err := ResourceSaver.save(_sheet(id), OUT_DIR + "%s.tres" % id)
		print("folha do carro %s: %s" % [id, error_string(err)])
		failed = failed or err != OK
	var f40_err := ResourceSaver.save(_f40_sheet(), OUT_DIR + "f40.tres")
	print("folha do carro f40 (Pixel Engine): %s" % error_string(f40_err))
	failed = failed or f40_err != OK
	var fx := FarCarEffects.new()
	fx.texture = load("res://assets/sprites/cars/far_effects.png")
	fx.scales = PackedFloat32Array(Car.FAR_SCALES)
	var rects: Array[Rect2i] = []
	rects.assign(Car.far_effects().rects)
	fx.rects = rects
	var e := ResourceSaver.save(fx, OUT_DIR + "far_effects.tres")
	print("efeitos de longe: %s" % error_string(e))
	failed = failed or e != OK
	quit(1 if failed else 0)


func _sheet(id: StringName) -> CarSheet:
	var sheet := CarSheet.new()
	sheet.texture = load("res://assets/sprites/cars/%s_rear.png" % id)
	sheet.frame_size = Model.FRAME
	sheet.origin = Model.ANCHOR
	sheet.yaw_count = Car.YAWS_DEG.size()
	sheet.pitch_count = Car.PITCHES_DEG.size()
	sheet.variant_count = Car.VARIANTS
	sheet.phase_count = Car.PHASES
	sheet.paired_exhausts = Model.shape_of(id).exhausts.size() == 4
	for a: Dictionary in Car.model_anchors(id):
		for p: Vector2 in a.exhausts:
			sheet.exhausts.append(p - Model.ANCHOR)
		for p: Vector2 in a.rear_tires:
			sheet.rear_tires.append(p - Model.ANCHOR)
		for p: Vector2 in a.lamps:
			sheet.lamps.append(p - Model.ANCHOR)
		sheet.fronts.append(a.front - Model.ANCHOR)
	sheet.far_texture = load("res://assets/sprites/cars/%s_far.png" % id)
	sheet.far_scales = PackedFloat32Array(Car.FAR_SCALES)
	sheet.far_variants = Car.FAR_VARIANTS
	var rects: Array[Rect2i] = []
	rects.assign(Car.far_sheet(id).rects)
	sheet.far_rects = rects
	sheet.top_texture = load("res://assets/sprites/pit/car_top_%s.png" % id)
	sheet.top_shadow = load("res://assets/sprites/pit/car_shadow_%s.png" % id)
	sheet.top_frame_size = Model.TOP_FRAME
	var top: Dictionary = Car.top_anchors(id)
	sheet.top_wheels = top.wheels
	sheet.top_front = top.front
	return sheet


## F40 do teste do Pixel Engine (ticket carro-f40/01): mesmo formato, pontos achados no desenho.
func _f40_sheet() -> CarSheet:
	var sheet := CarSheet.new()
	sheet.texture = load("res://assets/sprites/cars/f40_rear.png")
	sheet.frame_size = Model.FRAME
	sheet.origin = Model.ANCHOR
	sheet.yaw_count = Car.YAWS_DEG.size()
	sheet.pitch_count = Car.PITCHES_DEG.size()
	sheet.variant_count = Car.VARIANTS
	sheet.phase_count = Car.PHASES
	sheet.paired_exhausts = true
	var frames := F40.rear_frames()
	for f in frames:
		for p: Vector2 in f.exhausts:
			sheet.exhausts.append(p - Model.ANCHOR)
		for p: Vector2 in f.rear_tires:
			sheet.rear_tires.append(p - Model.ANCHOR)
		for p: Vector2 in f.lamps:
			sheet.lamps.append(p - Model.ANCHOR)
		sheet.fronts.append(f.front - Model.ANCHOR)
	sheet.far_texture = load("res://assets/sprites/cars/f40_far.png")
	sheet.far_scales = PackedFloat32Array(Car.FAR_SCALES)
	sheet.far_variants = Car.FAR_VARIANTS
	var rects: Array[Rect2i] = []
	rects.assign(F40.far_sheet(frames).rects)
	sheet.far_rects = rects
	sheet.top_texture = load("res://assets/sprites/pit/car_top_f40.png")
	sheet.top_shadow = load("res://assets/sprites/pit/car_shadow_f40.png")
	sheet.top_frame_size = Model.TOP_FRAME
	var top: Dictionary = F40.top_anchors()
	sheet.top_wheels = top.wheels
	sheet.top_front = top.front
	return sheet
