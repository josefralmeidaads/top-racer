extends SceneTree
## Demo A × B dos carros dos painéis (branch experiment/high-fidelity-pixel-art; não entra no
## jogo). Janela 1024×896, metades 1024×448: a pista é a do jogo (256×112) ampliada 4× e o
## carro é desenhado POR CIMA em 1:1, sem filtro, a partir do simulador real.
##   em cima  A = folha de sprites (assets/sprites/ref_hd/cars: 5 ângulos × normal/freando/
##             faróis/nitro);
##   embaixo  B = traseira grande do painel carros_quatro_modelos (assets/sprites/ref_hd/
##             cars_b: normal/freando/faróis, só reto, + camada de luz aditiva); nitro e
##             curvas caem na folha A.
## Estado (Q3): freando > nitro > faróis (clima com farol aceso) > normal. Sem inclinação,
## pneu parado (quadros inexistentes nos painéis).
## Linha do tempo (60 fps, 780 quadros): 0–200 acelera · 200–235 freada · 250 nitro ·
##   420–600 zigue-zague (os 5 ângulos) · 600–640 freada · resto acelera.
## Uso: godot --path . --rendering-driver opengl3 --write-movie /tmp/x/f.png --fixed-fps 60
##        --quit-after 780 -s res://tools/demo_ref_hd.gd -- --car=vermelho --weather=arido

const SIZE := Vector2i(1024, 896)
const HALF := Vector2i(1024, 448)
const SCALE := 4.0
const BRAKES := [[200, 235], [600, 640]]
const NITROS := [250]
## Zigue-zague (420–600): o piloto persegue uma linha que oscila ±ZIG_X na pista.
const ZIG := [420, 600]
const ZIG_X := 0.75
const ZIG_PERIOD := 70.0
const A_DIR := "res://assets/sprites/ref_hd/cars/"
const B_DIR := "res://assets/sprites/ref_hd/cars_b/"

var race: Node
var pilot: Autopilot
var frame := 0
var car_id := "vermelho"
var a_cells := {}
var b_cells := {}
var road_top: TextureRect
var road_bottom: TextureRect
var spr_a: Sprite2D
var spr_b: Sprite2D
var spr_b_light: Sprite2D
var caption: Label
var tag_a: Label
var tag_b: Label
var log_lines := PackedStringArray()


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--car="):
			car_id = a.trim_prefix("--car=")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = SIZE
	_load_manifests()
	var holder := SubViewport.new()
	holder.size = Vector2i(256, 224)
	root.add_child(holder)
	race = load("res://scenes/race.tscn").instantiate()
	race.field_size = 1
	race.car_id = StringName(car_id)
	holder.add_child(race)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = Vector2(SIZE)
	root.add_child(bg)
	road_top = _road_rect(Vector2(0, 0))
	road_bottom = _road_rect(Vector2(0, HALF.y))
	spr_a = _sprite()
	spr_b = _sprite()
	spr_b_light = _sprite()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	spr_b_light.material = add
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.5)
	line.position = Vector2(0, HALF.y - 1)
	line.size = Vector2(SIZE.x, 2)
	root.add_child(line)
	tag_a = _label(Vector2(8, 6), 18)
	tag_b = _label(Vector2(8, HALF.y + 6), 18)
	caption = _label(Vector2(8, 30), 14)


func _load_manifests() -> void:
	var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(A_DIR + "cars_manifest.json"))
	for c in a["celulas"]:
		if c["carro"] == car_id:
			a_cells["%s_%d" % [c["estado"], int(c["angulo"])]] = c
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(B_DIR + "cars_b_manifest.json"))
	for c in b["celulas"]:
		if c["carro"] == car_id:
			b_cells[c["estado"]] = c


func _road_rect(pos: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.position = pos
	r.size = Vector2(HALF)
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(r)
	return r


func _sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(s)
	return s


func _label(pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	root.add_child(l)
	return l


func _process(_delta: float) -> bool:
	frame += 1
	if race == null or not race.is_node_ready():
		return false
	var sim = race.simulator()
	if sim == null:
		return false
	if pilot == null:
		pilot = Autopilot.new(LasVegasTrack.build(), race.tuning)
		var vp: SubViewport = race.get_node("TopView/SubViewport")
		road_top.texture = vp.get_texture()
		road_bottom.texture = vp.get_texture()
	var car: CarState = sim.get_car_state(0)
	_drive(car)
	_draw_cars(car)
	return false


func _drive(car: CarState) -> void:
	var zig := frame >= ZIG[0] and frame < ZIG[1]
	pilot.target_x = ZIG_X * sin(TAU * (frame - ZIG[0]) / ZIG_PERIOD) if zig else 0.0
	var cmd := pilot.drive(car)
	var braking := false
	for b in BRAKES:
		braking = braking or (frame >= b[0] and frame < b[1])
	_hold("brake", braking)
	_hold("accelerate", not braking)
	_hold("nitro", frame in NITROS or (frame - 1) in NITROS)
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	if cmd.steer > 0.0:
		Input.action_press("steer_right", cmd.steer)
	elif cmd.steer < 0.0:
		Input.action_press("steer_left", -cmd.steer)


func _draw_cars(car: CarState) -> void:
	var view: PlayerCarView = race.get_node("TopView/SubViewport/RoadView/CarLayer/PlayerCar")
	# o carro da arte atual (e o que sai dele) some; a race.gd liga `visible` a cada quadro
	view.modulate = Color(1, 1, 1, 0)
	var yaw_i: int = view._yaw_now()
	var w: WeatherPreset = race._lighting(race._top_half.in_tunnel)
	var state := "normal"
	if car.braking:
		state = "freando"
	elif car.nitro_active:
		state = "nitro"
	elif w.headlights:
		state = "farois"
	var foot := view.position * SCALE
	# A: sempre a folha
	var ca: Dictionary = a_cells["%s_%d" % [state, yaw_i]]
	spr_a.texture = load(A_DIR + ca["arquivo"])
	spr_a.position = (foot - Vector2(ca["pe"][0], ca["pe"][1])).round()
	# B: traseira grande só reto e sem nitro; senão a folha A
	var b_used := state != "nitro" and yaw_i == 2
	if b_used:
		var cb: Dictionary = b_cells[state]
		spr_b.texture = load(B_DIR + cb["arquivo"])
		spr_b.position = (foot + Vector2(0, HALF.y) - Vector2(cb["pe"][0], cb["pe"][1])).round()
		spr_b_light.visible = cb["luz"] != null
		if spr_b_light.visible:
			spr_b_light.texture = load(B_DIR + cb["luz"])
			spr_b_light.position = spr_b.position
	else:
		spr_b.texture = spr_a.texture
		spr_b.position = spr_a.position + Vector2(0, HALF.y)
		spr_b_light.visible = false
	var ang: String = ["forte esq.", "leve esq.", "reto", "leve dir.", "forte dir."][yaw_i]
	tag_a.text = "A  folha de sprites  ·  %s · %s" % [state.replace("farois", "faróis"), ang]
	tag_b.text = "B  traseira grande do painel" + ("" if b_used else "  →  caiu na folha A (%s)" % ("nitro" if state == "nitro" else "curva"))
	caption.text = "%s · %s · %3.0f km/h" % [car_id, w.display_name, car.speed_kmh]
	if frame % 10 == 0 and frame >= 410 and frame <= 650:
		print("F%d state=%s yaw=%d v=%.0f B=%s x=%.2f off=%s" % [frame, state, yaw_i, car.speed_kmh, b_used, car.x, car.offroad])


func _hold(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)
