extends Node2D
## Cena da corrida, tela sempre dividida (ADR-0005): jogador em cima, rival embaixo.
## Ticket 03: ainda sem carro; as duas câmeras percorrem Las Vegas em velocidade fixa.
## Prévia de clima: a ação `weather_next` (F2) troca o clima nas duas metades; também dá
## para começar num clima com `-- --weather=chuva` na linha de comando.

## Velocidade das câmeras enquanto não há carro.
@export var camera_speed_kmh: float = 180.0
## Onde a câmera de baixo (rival) começa: metros à frente e posição lateral.
@export var rival_lead_m: float = 30.0
@export var rival_x: float = -0.4
## Climas na ordem da troca.
@export var weathers: Array[WeatherPreset] = []

var _weather_index: int = 0

@onready var _top_viewport: SubViewport = $TopView/SubViewport
@onready var _bottom_viewport: SubViewport = $BottomView/SubViewport
@onready var _top: RoadView = $TopView/SubViewport/RoadView
@onready var _bottom: RoadView = $BottomView/SubViewport/RoadView
@onready var _weather_label: Label = %WeatherLabel
@onready var _thunder: Thunder = %Thunder


func _ready() -> void:
	var track := LasVegasTrack.build()
	_top.setup(track, _top_viewport.size)
	_bottom.camera.z_m = rival_lead_m
	_bottom.camera.x = rival_x
	_bottom.setup(track, _bottom_viewport.size, 2)
	_top.lightning().struck.connect(_thunder.rumble_after)
	_weather_index = maxi(0, _index_of(_weather_arg()))
	_apply_weather()


func _process(delta: float) -> void:
	var step := camera_speed_kmh / 3.6 * delta
	_top.camera.z_m += step
	_bottom.camera.z_m += step


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("weather_next"):
		_weather_index = (_weather_index + 1) % weathers.size()
		_apply_weather()


func _apply_weather() -> void:
	var w := weathers[_weather_index]
	_top.set_weather(w)
	_bottom.set_weather(w)
	_weather_label.text = "CLIMA: %s  [F2]" % w.display_name.to_upper()


func _index_of(file_name: String) -> int:
	for i in weathers.size():
		if weathers[i].resource_path.get_file().get_basename() == file_name:
			return i
	return -1


static func _weather_arg() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--weather="):
			return arg.trim_prefix("--weather=")
	return ""
