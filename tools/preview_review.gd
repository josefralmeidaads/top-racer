extends SceneTree
## Roteiro de revisão (não entra no jogo): passa por todos os efeitos do carro num clipe só,
## dirigindo pelas ações do Input Map. Linha do tempo (quadros a 60 fps):
##   0–300 arrancada (pneu canta; água/pó de gelo no molhado/gelo) · 300–350 freada ·
##   360 nitro · 520–860 fora da pista (areia/neve/grama, batidas nos cactos e postes) ·
##   860–1000 volta ao asfalto (pneu sujo de grama) · 1010 nitro · 1180–1240 freada.
## Uso: godot --path . --fixed-fps 60 --quit-after 1260 -s res://tools/preview_review.gd --
##        --car=x --weather=y [--ground=grass] [--tunnel=a:b]
## `--ground=grass` faz o chão fora da pista ser grama (o tema do deserto é areia), só para
## rever a grama levantada e o pneu sujo.

const BRAKES := [[300, 350], [1180, 1240]]
const NITROS := [360, 1010]
const OFFROAD := [520, 860]
const OFFROAD_X := -1.6

var race: Node
var pilot: Autopilot
var frame := 0


func _initialize() -> void:
	race = load("res://scenes/race.tscn").instantiate()
	# sozinho na pista (ticket 08): a prévia compara carros e climas, sem o pelotão
	race.field_size = 1
	root.add_child(race)


func _process(_delta: float) -> bool:
	frame += 1
	if pilot == null:
		pilot = Autopilot.new(LasVegasTrack.build(), race.tuning)
		if OS.get_cmdline_user_args().has("--ground=grass"):
			var car_view: PlayerCarView = race.get_node("TopView/SubViewport/RoadView/CarLayer/PlayerCar")
			var P := TopRacerPalette
			car_view.set_ground(RoadTheme.Ground.GRASS, PackedColorArray([P.color(P.GREEN), P.color(P.GREEN_DARK), P.color(P.GREEN_LIGHT)]))
	pilot.target_x = OFFROAD_X if frame >= OFFROAD[0] and frame < OFFROAD[1] else 0.0
	var car: CarState = race.simulator().get_car_state(0)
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
	if OS.get_cmdline_user_args().has("--trace") and frame % 60 == 0:
		print("F%d z=%.0f x=%.2f v=%.0f off=%s" % [frame, car.track_z_m, car.x, car.speed_kmh, car.offroad])
	return false


func _hold(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)
