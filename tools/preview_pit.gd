extends SceneTree
## Roteiro de prévia do pit (ticket 07; não entra no jogo): põe o carro do jogador antes da
## reta dos boxes com pouco combustível, leva-o para a faixa do pit lane e segura o
## acelerador. Com `--early`, solta e aperta o acelerador 3 s depois de parar (sai antes,
## com o tanque parcial). Uso:
## godot --path . -s res://tools/preview_pit.gd -- --car=x --weather=y [--early] [--track=rio]
## [--start-fuel=40000] [--nitros-used=3]  (o padrão: 6000 de combustível e 2 nitros gastos)

## Quantos segmentos antes da entrada do pit o carro começa, a velocidade e o combustível.
const START_BEFORE := 15
const START_KMH := 200.0
const START_FUEL := 6000.0
## Dois segmentos antes da entrada o piloto mira a faixa do pit.
const PIT_AIM_BEFORE := 2
const PIT_LANE_X := 1.3
const EARLY_AFTER_S := 3.0

var race: Node
var pilot: Autopilot
var frame := 0
var refuel_frames := 0
var early := false

func _initialize() -> void:
	race = load("res://scenes/race.tscn").instantiate()
	# sozinho na pista (ticket 08): a prévia compara carros e climas, sem o pelotão
	race.field_size = 1
	root.add_child(race)
	early = OS.get_cmdline_user_args().has("--early")

func _process(_delta: float) -> bool:
	frame += 1
	var car: CarState = race.simulator().get_car_state(0)
	var track: TrackData = race.get("_track")
	var n := track.segments.size()
	if pilot == null:
		pilot = Autopilot.new(track, race.tuning)
		car.track_z_m = (n + track.pit_entry_segment - START_BEFORE) * TrackData.SEGMENT_LENGTH_M
		car.speed_kmh = START_KMH
		car.fuel = _arg("start-fuel").to_float() if _arg("start-fuel").is_valid_float() else START_FUEL
		# nitros já gastos (2 por padrão): a equipe troca a garrafa (recarga)
		var used := _arg("nitros-used").to_int() if _arg("nitros-used").is_valid_int() else 2
		car.nitros_left = race.tuning.nitro_count - used
	var lap_m := track.length_m()
	var seg := int(fposmod(car.track_z_m, lap_m) / TrackData.SEGMENT_LENGTH_M)
	var lap := int(car.track_z_m / lap_m)
	var aim := seg >= track.pit_entry_segment - PIT_AIM_BEFORE and seg < track.pit_exit_segment
	pilot.target_x = PIT_LANE_X if lap == 1 and aim and car.pit == CarState.Pit.NONE and frame < 300 else 0.0
	var cmd := pilot.drive(car)
	if car.pit == CarState.Pit.REFUELING:
		refuel_frames += 1
	var lift := early and refuel_frames > EARLY_AFTER_S * 60 and refuel_frames <= EARLY_AFTER_S * 60 + 3
	_hold("accelerate", not lift)
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	if cmd.steer > 0.0:
		Input.action_press("steer_right", cmd.steer)
	elif cmd.steer < 0.0:
		Input.action_press("steer_left", -cmd.steer)
	if OS.get_cmdline_user_args().has("--trace") and frame % 30 == 0:
		print("f=%d seg=%d x=%.2f v=%d pit=%d comb=%d nitros=%d garrafas=%d" % [frame, seg, car.x, car.speed_kmh, car.pit, car.fuel, car.nitros_left, car.nitro_refills_left])
	return false

func _hold(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)


static func _arg(name: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % name):
			return arg.trim_prefix("--%s=" % name)
	return ""
