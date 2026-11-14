extends Node2D
## Cena da corrida, tela sempre dividida (ADR-0005): jogador em cima, rival embaixo.
## Ticket 04: o carro do jogador anda pelo RaceSimulator (direção, freio, centrífuga,
## teto fora da pista, batidas, câmbio AUTO/MANUAL); a câmera de cima segue o carro.
## A de baixo ainda anda sozinha em velocidade fixa (o rival vem no ticket 08).
## Linha de comando: `-- --weather=chuva` começa num clima, `--gearbox=manual` usa o
## câmbio MANUAL e `--autopilot` dirige sozinho (clipes de revisão); `--autopilot=-1.6`
## dirige sozinho nessa linha lateral (fora da pista, para rever areia e batidas).
## Prévia de clima: a ação `weather_next` (F2) troca o clima nas duas metades.

@export var tuning: TuningData
@export var gearbox: CarState.Gearbox = CarState.Gearbox.AUTO
## Dirige sozinho (smoke da cena e clipes).
@export var autopilot: bool = false
## Alcance dos faróis, em metros à frente da câmera.
@export var headlight_reach_m: float = 24.0
## Velocidade da câmera do rival enquanto ele não existe.
@export var camera_speed_kmh: float = 180.0
## Onde a câmera de baixo (rival) começa: metros à frente e posição lateral.
@export var rival_lead_m: float = 30.0
@export var rival_x: float = -0.4
## Climas na ordem da troca.
@export var weathers: Array[WeatherPreset] = []

var _weather_index: int = 0
var _sim: RaceSimulator
var _car: CarState
var _pilot: Autopilot
var _input := CarInput.new()

@onready var _top_viewport: SubViewport = $TopView/SubViewport
@onready var _bottom_viewport: SubViewport = $BottomView/SubViewport
@onready var _top: RoadView = $TopView/SubViewport/RoadView
@onready var _bottom: RoadView = $BottomView/SubViewport/RoadView
@onready var _player: PlayerCarView = $TopView/SubViewport/RoadView/CarLayer/PlayerCar
@onready var _weather_label: Label = %WeatherLabel
@onready var _car_label: Label = %CarLabel
@onready var _thunder: Thunder = %Thunder


func _ready() -> void:
	var track := LasVegasTrack.build()
	_top.camera.height_ref_ahead_m = _top.settings.car_distance_m
	_top.setup(track, _top_viewport.size)
	_bottom.camera.z_m = rival_lead_m
	_bottom.camera.x = rival_x
	_bottom.setup(track, _bottom_viewport.size, 2)
	_top.lightning().struck.connect(_thunder.rumble_after)
	_sim = RaceSimulator.new(tuning, tuning.reference_car_index, track)
	if _arg("gearbox") == "manual":
		gearbox = CarState.Gearbox.MANUAL
	_sim.set_gearbox(RaceSimulator.PLAYER_INDEX, gearbox)
	_sim.collision.connect(_on_collision)
	_car = _sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var line := _arg("autopilot")
	if autopilot or OS.get_cmdline_user_args().has("--autopilot") or line.is_valid_float():
		_pilot = Autopilot.new(track, tuning)
		_pilot.target_x = line.to_float() if line.is_valid_float() else 0.0
	_player.bind(_car)
	_player.set_ground(_top.road_theme.ground, _top.road_theme.ground_debris)
	_weather_index = maxi(0, _index_of(_arg("weather")))
	_apply_weather()
	_follow_car()


func _process(delta: float) -> void:
	_sim.step(delta, _pilot.drive(_car) if _pilot != null else _read_input())
	_follow_car()
	_bottom.camera.z_m += camera_speed_kmh * RaceSimulator.KMH_TO_MS * delta
	var box := "AUTO" if _car.gearbox == CarState.Gearbox.AUTO else "MANUAL"
	_car_label.text = "%3d KM/H  %s:%d  RPM %3d%%" % [roundi(_car.speed_kmh), box, _car.gear, roundi(_car.rpm * 100.0)]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("weather_next"):
		_weather_index = (_weather_index + 1) % weathers.size()
		_apply_weather()


func simulator() -> RaceSimulator:
	return _sim


func _read_input() -> CarInput:
	_input.accelerate = Input.is_action_pressed("accelerate")
	_input.brake = Input.is_action_pressed("brake")
	_input.steer = Input.get_axis("steer_left", "steer_right")
	_input.gear_up = Input.is_action_pressed("gear_up")
	_input.gear_down = Input.is_action_pressed("gear_down")
	return _input


## A câmera de cima fica `car_distance_m` atrás do carro, na linha dele; o pé do carro
## acompanha o chão (morros) e os faróis saem de cima do teto (para a luz não pintar o
## próprio carro) e viram com o volante.
func _follow_car() -> void:
	var distance := _top.settings.car_distance_m
	_top.camera.z_m = _car.track_z_m - distance
	_top.camera.x = _car.x
	_player.position = Vector2(_top_viewport.size.x / 2.0, roundf(_top.ground_y_at(distance)))
	var front := _player.position - Vector2(0.0, _player.height() + 1.0)
	_top.set_headlights(front, headlight_reach_m, _car.steer)


func _on_collision(car_index: int, _kind: StringName) -> void:
	if car_index == RaceSimulator.PLAYER_INDEX:
		_player.on_collision()


func _apply_weather() -> void:
	var w := weathers[_weather_index]
	_top.set_weather(w)
	_bottom.set_weather(w)
	_sim.set_condition(w.condition)
	_player.set_condition(w.condition)
	_weather_label.text = "CLIMA: %s  [F2]" % w.display_name.to_upper()


func _index_of(file_name: String) -> int:
	for i in weathers.size():
		if weathers[i].resource_path.get_file().get_basename() == file_name:
			return i
	return -1


## Valor de `--nome=valor` na linha de comando (depois de `--`), ou vazio.
static func _arg(name: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % name):
			return arg.trim_prefix("--%s=" % name)
	return ""
