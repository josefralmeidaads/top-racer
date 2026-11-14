extends Node2D
## Cena da corrida, tela sempre dividida (ADR-0005): jogador em cima, rival embaixo.
## Ticket 04: o carro do jogador anda pelo RaceSimulator (direção, freio, centrífuga,
## teto fora da pista, batidas, câmbio AUTO/MANUAL); a câmera de cima segue o carro.
## A de baixo ainda anda sozinha em velocidade fixa (o rival vem no ticket 08).
## Linha de comando: `-- --weather=chuva` começa num clima, `--car=branco` escolhe o
## carro (vermelho, branco, roxo, azul), `--gearbox=manual` usa o
## câmbio MANUAL e `--autopilot` dirige sozinho (clipes de revisão); `--autopilot=-1.6`
## dirige sozinho nessa linha lateral (fora da pista, para rever areia e batidas);
## `--tunnel=40:80` cobre esses segmentos com um túnel (prévia das luzes no túnel);
## `--fuel=500` começa com esse combustível (prévia da pane seca).
## Prévia de clima: a ação `weather_next` (F2) troca o clima nas duas metades.
## Pit (ticket 07): enquanto o carro do jogador está no pit, a metade de cima mostra a cena
## de pit vista de cima no lugar da pista.

const PIT_SCENE := preload("res://scenes/pit_scene.tscn")

@export var tuning: TuningData
## Carro do jogador (id do TuningData); a folha dele é resources/cars/<id>.tres.
@export var car_id: StringName = &"vermelho"
@export var gearbox: CarState.Gearbox = CarState.Gearbox.AUTO
## Dirige sozinho (smoke da cena e clipes).
@export var autopilot: bool = false
## Alcance dos faróis, em metros à frente do carro.
@export var headlight_reach_m: float = 20.0
## O carro desliza na tela para o lado em que anda (px por meia largura/s), como no
## original (~15–20 px numa curva forte), até `slide_max_px`; e volta suavemente.
@export var slide_px_per_lateral: float = 9.0
@export var slide_max_px: float = 18.0
@export var slide_rate: float = 8.0
## Distância (m) para medir a inclinação do chão sob o carro (subida/descida).
@export var slope_span_m: float = 4.0
## Velocidade da câmera do rival enquanto ele não existe.
@export var camera_speed_kmh: float = 180.0
## Onde a câmera de baixo (rival) começa: metros à frente e posição lateral.
@export var rival_lead_m: float = 30.0
@export var rival_x: float = -0.4
## Climas na ordem da troca.
@export var weathers: Array[WeatherPreset] = []
## Luz dentro de um túnel (ticket mundo-vivo/08): farol e lanternas acesos e o nitro
## iluminando o asfalto, seja qual for o clima lá fora. Só as cores e efeitos: o asfalto
## do simulador continua o do clima.
@export var tunnel_lighting: WeatherPreset
## Combustível na largada, em unidades (negativo = tanque cheio). Para prévias e testes.
@export var start_fuel: float = -1.0
## Segmentos cobertos por um túnel (primeiro, último), para prévias e testes; (-1, -1) =
## só os túneis da própria pista.
@export var tunnel_segments := Vector2i(-1, -1)

var _weather_index: int = 0
var _sim: RaceSimulator
var _car: CarState
var _pilot: Autopilot
var _input := CarInput.new()
var _track: TrackData
var _slide_px: float = 0.0
## Câmera de cada metade dentro de um túnel (cima: o carro do jogador).
var _top_in_tunnel: bool = false
var _bottom_in_tunnel: bool = false
## Cena de pit na metade de cima (só enquanto o jogador está no pit).
var _pit_view: PitScene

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
	_track = track
	var span := _arg("tunnel").split(":")
	if span.size() == 2 and span[0].is_valid_int() and span[1].is_valid_int():
		tunnel_segments = Vector2i(span[0].to_int(), span[1].to_int())
	if tunnel_segments.x >= 0:
		track.mark_tunnel(tunnel_segments.x, tunnel_segments.y)
	_top.camera.height_ref_ahead_m = _top.settings.car_distance_m
	_top.setup(track, _top_viewport.size)
	_bottom.camera.z_m = rival_lead_m
	_bottom.camera.x = rival_x
	_bottom.setup(track, _bottom_viewport.size, 2)
	_top.lightning().struck.connect(_thunder.rumble_after)
	if not _arg("car").is_empty():
		car_id = StringName(_arg("car"))
	# carro desconhecido: o de referência, com a ficha e o desenho dele
	car_id = tuning.cars[_car_index(car_id)].id
	_sim = RaceSimulator.new(tuning, _car_index(car_id), track)
	if _arg("gearbox") == "manual":
		gearbox = CarState.Gearbox.MANUAL
	_sim.set_gearbox(RaceSimulator.PLAYER_INDEX, gearbox)
	_sim.collision.connect(_on_collision)
	_sim.pit_entered.connect(_on_pit_entered)
	_sim.pit_exited.connect(_on_pit_exited)
	_car = _sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	if _arg("fuel").is_valid_float():
		start_fuel = _arg("fuel").to_float()
	if start_fuel >= 0.0:
		_car.fuel = minf(start_fuel, tuning.fuel_tank_units)
	var line := _arg("autopilot")
	if autopilot or OS.get_cmdline_user_args().has("--autopilot") or line.is_valid_float():
		_pilot = Autopilot.new(track, tuning)
		_pilot.target_x = line.to_float() if line.is_valid_float() else 0.0
	_player.sheet = load("res://resources/cars/%s.tres" % car_id)
	_player.bind(_car)
	_player.set_ground(_top.road_theme.ground, _top.road_theme.ground_debris)
	_weather_index = maxi(0, _index_of(_arg("weather")))
	_apply_weather()
	_follow_car()


func _process(delta: float) -> void:
	_sim.step(delta, _pilot.drive(_car) if _pilot != null else _read_input())
	var target := clampf(_car.lateral_speed * slide_px_per_lateral, -slide_max_px, slide_max_px)
	_slide_px = lerpf(_slide_px, target, minf(1.0, slide_rate * delta))
	_follow_car()
	_bottom.camera.z_m += camera_speed_kmh * RaceSimulator.KMH_TO_MS * delta
	_update_tunnels()
	var box := "AUTO" if _car.gearbox == CarState.Gearbox.AUTO else "MANUAL"
	var fuel_pct := ceili(100.0 * _car.fuel / tuning.fuel_tank_units)
	_car_label.text = "%3d KM/H  %s:%d  RPM %3d%%  N×%d  COMB %3d%%" % [roundi(_car.speed_kmh), box, _car.gear, roundi(_car.rpm * 100.0), _car.nitros_left, fuel_pct]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("weather_next"):
		_weather_index = (_weather_index + 1) % weathers.size()
		_apply_weather()


func simulator() -> RaceSimulator:
	return _sim


func _on_pit_entered(index: int) -> void:
	if index != RaceSimulator.PLAYER_INDEX:
		return
	_pit_view = PIT_SCENE.instantiate()
	_top_viewport.add_child(_pit_view)
	_pit_view.bind(_car, tuning, _player.sheet, _lighting(_top_in_tunnel))
	_top.visible = false


func _on_pit_exited(index: int) -> void:
	if index != RaceSimulator.PLAYER_INDEX or _pit_view == null:
		return
	_pit_view.queue_free()
	_pit_view = null
	_top.visible = true


func _read_input() -> CarInput:
	_input.accelerate = Input.is_action_pressed("accelerate")
	_input.brake = Input.is_action_pressed("brake")
	_input.steer = Input.get_axis("steer_left", "steer_right")
	_input.gear_up = Input.is_action_pressed("gear_up")
	_input.gear_down = Input.is_action_pressed("gear_down")
	_input.nitro = Input.is_action_pressed("nitro")
	return _input


## A câmera de cima fica `car_distance_m` atrás do carro; o carro aparece deslocado
## `_slide_px` para o lado em que anda (a câmera o acompanha com atraso), com o pé no
## chão (morros). O quadro do carro segue a inclinação do chão; os faróis nascem na
## frente do carro e a ponta do facho vira com ele.
func _follow_car() -> void:
	var distance := _top.settings.car_distance_m
	_top.camera.z_m = _car.track_z_m - distance
	_top.camera.x = _car.x - _slide_px / _top.px_per_half_width(distance)
	_player.position = Vector2(roundf(_top_viewport.size.x / 2.0 + _slide_px), roundf(_top.ground_y_at(distance)))
	var h0 := RoadProjection.ground_height_at(_track, _car.track_z_m - slope_span_m / 2.0)
	var h1 := RoadProjection.ground_height_at(_track, _car.track_z_m + slope_span_m / 2.0)
	_player.set_slope((h1 - h0) / slope_span_m)
	var origin := _player.position + _player.front_offset()
	var far := Vector2(origin.x, _top.ground_y_at(distance + headlight_reach_m))
	_top.set_headlights(origin, far, _player.yaw())


func _car_index(id: StringName) -> int:
	for i in tuning.cars.size():
		if tuning.cars[i].id == id:
			return i
	return tuning.reference_car_index


func _on_collision(car_index: int, _kind: StringName) -> void:
	if car_index == RaceSimulator.PLAYER_INDEX:
		_player.on_collision()


## Clima nas duas metades e no simulador; a metade dentro de um túnel fica com a luz do
## túnel.
func _apply_weather() -> void:
	var w := weathers[_weather_index]
	_sim.set_condition(w.condition)
	_player.set_condition(w.condition)
	_light_top()
	_light_bottom()
	_weather_label.text = "CLIMA: %s  [F2]" % w.display_name.to_upper()


## Entrou ou saiu de um túnel: troca a luz só da metade que mudou. A de baixo usa o ponto
## da pista onde estaria o carro do rival (à frente da câmera).
func _update_tunnels() -> void:
	var top := _track.is_tunnel_at(_car.track_z_m)
	if top != _top_in_tunnel:
		_top_in_tunnel = top
		_light_top()
	var bottom := _track.is_tunnel_at(_bottom.camera.z_m + _bottom.settings.car_distance_m)
	if bottom != _bottom_in_tunnel:
		_bottom_in_tunnel = bottom
		_light_bottom()


func _light_top() -> void:
	var w := _lighting(_top_in_tunnel)
	_top.set_weather(w)
	_player.set_lights(w.car_lights)
	if _pit_view != null:
		_pit_view.set_weather(w)


func _light_bottom() -> void:
	_bottom.set_weather(_lighting(_bottom_in_tunnel))


func _lighting(in_tunnel: bool) -> WeatherPreset:
	return tunnel_lighting if in_tunnel and tunnel_lighting != null else weathers[_weather_index]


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
