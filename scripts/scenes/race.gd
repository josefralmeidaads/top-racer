class_name RaceScene
extends Node2D
## Cena da corrida, tela sempre dividida (ADR-0005): jogador em cima, rival embaixo.
## O RaceSimulator move os 20 carros (ticket 08: o jogador em 20º, o rival ao lado, 18
## pilotos IA); cada metade (RaceHalf) segue o seu carro com a câmera e desenha os outros
## na pista (RoadView.set_cars).
## Linha de comando: `-- --weather=chuva` começa num clima, `--car=branco` escolhe o
## carro (vermelho, branco, roxo, azul; a F40 do teste do Pixel Engine saiu do jogo), `--gearbox=manual` usa o
## câmbio MANUAL e `--autopilot` dirige sozinho com o piloto da IA (clipes de revisão); `--autopilot=-1.6`
## dirige sozinho nessa linha lateral (fora da pista, para rever areia e batidas);
## `--tunnel=40:80` cobre esses segmentos com um túnel (prévia das luzes no túnel);
## `--fuel=500` começa com esse combustível (prévia da pane seca); `--field=1` corre
## sozinho (sem rival nem IA); `--difficulty=facil|normal|dificil` (câmbio do rival).
## Prévia de clima: a ação `weather_next` (F2) troca o clima nas duas metades, entre os
## climas da pista. A ação `car_next` (F5) recomeça a corrida com o próximo carro.
## Pistas (pistas/01): a ficha da pista (TrackDef, TrackCatalog) dá o traçado, o tema e os
## climas; `--track=rio` escolhe a pista e a ação `track_next` (F3, prévia) passa para a
## próxima do catálogo (recarrega a corrida).
## Pit (ticket 07): enquanto o jogador (ou o rival) está no pit, a metade dele mostra a cena
## de pit vista de cima no lugar da pista.
## Roteiro (ticket 09, RaceFlow): com `intro`, tela de local → sobrevoo → 3-2-1 → GO!; avisos
## de voltas restantes e chegada em cada metade; alguns segundos depois da chegada do
## jogador, `race_over`. `--intro` liga o roteiro pela linha de comando.
## HUD (ticket 10): um Hud em cada metade, ligado ao carro dela (os avisos também vão nele);
## `--units=mph` mostra a velocidade em mph.
## Game feel (skill game-feel): a câmera da metade treme por trauma nas batidas (objeto
## mais forte que carro) e dá um tranco leve no começo do nitro; o HUD não treme.

## A corrida acabou de vez (depois da chegada): hora do resultado (ticket 11).
signal race_over()

const PIT_SCENE := preload("res://scenes/pit_scene.tscn")
const LOCATION_SCENE := preload("res://scenes/location_screen.tscn")
## Quanto tempo fica um aviso de volta na tela.
const LAP_BANNER_S := 2.0
## Quanto tempo o nome do clima fica na tela depois de trocar (F2).
const WEATHER_LABEL_S := 2.0
## Trauma por evento (tiers da skill game-feel: pequeno 0,1–0,2; médio 0,3–0,5; grande 0,7+).
const TRAUMA_OBJECT := 0.6
const TRAUMA_CAR := 0.35
const TRAUMA_NITRO := 0.18

@export var tuning: TuningData
## Carro do jogador (id do TuningData); a folha dele é resources/cars/<id>.tres.
@export var car_id: StringName = &"vermelho"
@export var gearbox: CarState.Gearbox = CarState.Gearbox.AUTO
## Dirige sozinho (smoke da cena e clipes).
@export var autopilot: bool = false
## Carros na corrida (0 = o do TuningData; 1 = o jogador sozinho, sem rival).
@export var field_size: int = 0
## Começa pela tela de local, sobrevoo e contagem (o jogo); sem isso, já correndo
## (testes e prévias). `intro_speed` acelera o roteiro.
@export var intro: bool = false
@export var intro_speed: float = 1.0
## O sobrevoo começa esta distância atrás de cada carro e vem até ele.
@export var flyover_back_m: float = 260.0
## Alcance dos faróis, em metros à frente do carro.
@export var headlight_reach_m: float = 20.0
## O carro desliza na tela para o lado em que anda (px por meia largura/s), como no
## original (~15–20 px numa curva forte), até `slide_max_px`; e volta suavemente.
@export var slide_px_per_lateral: float = 9.0
@export var slide_max_px: float = 18.0
@export var slide_rate: float = 8.0
## Distância (m) para medir a inclinação do chão sob o carro (subida/descida).
@export var slope_span_m: float = 4.0
## Velocidade da câmera de baixo quando não há rival (`field_size` 1).
@export var camera_speed_kmh: float = 180.0
## Pista (id do TrackCatalog); `--track=` na linha de comando tem precedência.
@export var track_id: StringName = &"las_vegas"
## Climas na ordem da troca (vêm da ficha da pista).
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

## Pista pedida pelo F3 para a próxima carga da cena (sobrevive ao recarregar).
static var _pending_track: StringName = &""
## Troca de carro (F5, pedido do usuário, 2026-11-17): a próxima corrida usa este carro, este
## clima e este mês do refletor, e mostra o nome do carro. Vazio/-1 = o normal.
static var _pending_car: StringName = &""
static var _pending_weather: int = -1
static var _pending_month: int = -1
static var _pending_show_car := false

var _weather_index: int = 0
var _def: TrackDef
var _sim: RaceSimulator
var _car: CarState
var _pilot: Autopilot
var _input := CarInput.new()
var _track: TrackData
## Metade de cima (jogador) e de baixo (rival).
var _top_half: RaceHalf
var _bottom_half: RaceHalf
var _halves: Array[RaceHalf] = []
var _flow: RaceFlow
var _location: LocationScreen
## Aviso de volta de cada metade (cima, baixo) e quanto tempo falta para ele sumir.
var _lap_text: Array[String] = ["", ""]
var _lap_left_s := PackedFloat32Array([0.0, 0.0])
var _weather_label_s := 0.0
## Mês do refletor do Cristo (pistas/07g): 0 = o do computador; `--month=N` ou F4 (prévia).
var _month: int = 0

@onready var _top_viewport: SubViewport = $TopView/SubViewport
@onready var _bottom_viewport: SubViewport = $BottomView/SubViewport
@onready var _top: RoadView = $TopView/SubViewport/RoadView
@onready var _bottom: RoadView = $BottomView/SubViewport/RoadView
@onready var _player: PlayerCarView = $TopView/SubViewport/RoadView/CarLayer/PlayerCar
@onready var _rival: PlayerCarView = $BottomView/SubViewport/RoadView/CarLayer/RivalCar
@onready var _weather_label: Label = %WeatherLabel
@onready var _huds: Array[Hud] = [$TopView/SubViewport/Hud, $BottomView/SubViewport/Hud]
@onready var _thunder: Thunder = %Thunder


func _ready() -> void:
	if not _pending_track.is_empty():
		track_id = _pending_track
		_pending_track = &""
	elif not _arg("track").is_empty():
		track_id = StringName(_arg("track"))
	_def = TrackCatalog.def(track_id)
	track_id = _def.id
	if not _def.weathers.is_empty():
		weathers = _def.weathers.duplicate()
	if _def.tunnel_lighting != null:
		tunnel_lighting = _def.tunnel_lighting
	_top.road_theme = _def.theme
	_bottom.road_theme = _def.theme
	var track := _def.build()
	_track = track
	var span := _arg("tunnel").split(":")
	if span.size() == 2 and span[0].is_valid_int() and span[1].is_valid_int():
		tunnel_segments = Vector2i(span[0].to_int(), span[1].to_int())
	if tunnel_segments.x >= 0:
		track.mark_tunnel(tunnel_segments.x, tunnel_segments.y)
	_top.lightning().struck.connect(_thunder.rumble_after)
	if not _pending_car.is_empty():
		car_id = _pending_car
	elif not _arg("car").is_empty():
		car_id = StringName(_arg("car"))
	# carro desconhecido: o de referência, com a ficha e o desenho dele
	car_id = tuning.cars[_car_index(car_id)].id
	if _arg("field").is_valid_int():
		field_size = _arg("field").to_int()
	var difficulty := ["facil", "normal", "dificil"].find(_arg("difficulty"))
	if difficulty >= 0:
		tuning = tuning.duplicate()
		tuning.difficulty = difficulty as TuningData.Difficulty
	_sim = RaceSimulator.new(tuning, _car_index(car_id), track, field_size if field_size > 0 else tuning.field_size)
	if _arg("gearbox") == "manual":
		gearbox = CarState.Gearbox.MANUAL
	_sim.set_gearbox(RaceSimulator.PLAYER_INDEX, gearbox)
	_sim.collision.connect(_on_collision)
	_sim.lap_completed.connect(_on_lap_completed)
	_sim.race_finished.connect(_on_race_finished)
	_sim.pit_entered.connect(_on_pit_entered)
	_sim.pit_exited.connect(_on_pit_exited)
	_sim.nitro_started.connect(_on_nitro_started)
	_car = _sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	if _arg("fuel").is_valid_float():
		start_fuel = _arg("fuel").to_float()
	if start_fuel >= 0.0:
		_car.fuel = minf(start_fuel, tuning.fuel_tank_units)
	var line := _arg("autopilot")
	if line.is_valid_float():
		# numa linha fixa (até fora da pista): o piloto automático simples, sem desvio
		_pilot = Autopilot.new(track, tuning)
		_pilot.target_x = line.to_float()
	elif autopilot or OS.get_cmdline_user_args().has("--autopilot"):
		# no meio do pelotão: o mesmo piloto da IA, que desvia de quem está à frente
		_sim.drive_with_ai(RaceSimulator.PLAYER_INDEX)
	ensure_month_action()
	ensure_car_action()
	if _pending_month >= 0:
		_month = _pending_month
	elif _arg("month").is_valid_int():
		_month = _arg("month").to_int()
	_top.set_month(_month)
	_bottom.set_month(_month)
	_top_half = RaceHalf.new(_top_viewport, _top, _player, RaceSimulator.PLAYER_INDEX)
	_halves = [_top_half]
	if _sim.car_count() > RaceSimulator.RIVAL_INDEX:
		_bottom_half = RaceHalf.new(_bottom_viewport, _bottom, _rival, RaceSimulator.RIVAL_INDEX)
		_halves.append(_bottom_half)
	else:
		_rival.visible = false
		_bottom.camera.z_m = 30.0
	var cars: Array[CarState] = []
	var sheets: Array[CarSheet] = []
	for i in _sim.car_count():
		cars.append(_sim.get_car_state(i))
		sheets.append(load("res://resources/cars/%s.tres" % cars[i].spec.id))
	_top.setup(track, _top_viewport.size)
	_bottom.setup(track, _bottom_viewport.size, 2)
	for h in _halves:
		h.camera = h.viewport.get_node("Shake")
		h.car = cars[h.index]
		h.view.camera.height_ref_ahead_m = h.view.settings.car_distance_m
		h.car_view.sheet = sheets[h.index]
		h.car_view.bind(h.car)
		h.car_view.set_ground(h.view.road_theme.ground, h.view.road_theme.ground_debris)
		h.view.set_cars(cars, sheets, h.index)
	if _bottom_half == null:
		_bottom.set_cars(cars, sheets, -1)
	var mph := _arg("units") == "mph"
	for k in _halves.size():
		_huds[k].mph = mph
		_huds[k].bind(_sim, _halves[k].index, track, tuning)
	_huds[1].visible = _bottom_half != null
	_weather_index = maxi(0, _index_of(_arg("weather")))
	if _pending_weather >= 0:
		_weather_index = _pending_weather % weathers.size()
	_apply_weather()
	if _pending_show_car:
		_weather_label.text = "CARRO: %s  [F5]" % tuning.cars[_car_index(car_id)].display_name.to_upper()
		_weather_label.visible = true
		_weather_label_s = WEATHER_LABEL_S
	clear_pending()
	if OS.get_cmdline_user_args().has("--intro"):
		intro = true
	_flow = RaceFlow.new(intro, intro_speed)
	_flow.started.connect(_sim.go)
	_flow.over.connect(_on_flow_over)
	if intro:
		_sim.hold()
		_location = LOCATION_SCENE.instantiate()
		add_child(_location)
		_location.show_track(track)
	for h in _halves:
		_follow(h)
	_stage_cameras()


func _process(delta: float) -> void:
	if _flow.phase == RaceFlow.Phase.LOCATION and Input.is_action_just_pressed("accelerate"):
		_flow.skip()
	_flow.advance(delta)
	if _location != null and _flow.phase != RaceFlow.Phase.LOCATION:
		_location.queue_free()
		_location = null
	_sim.step(delta, _pilot.drive(_car) if _pilot != null else _read_input())
	for h in _halves:
		var target := clampf(h.car.lateral_speed * slide_px_per_lateral, -slide_max_px, slide_max_px)
		h.slide_px = lerpf(h.slide_px, target, minf(1.0, slide_rate * delta))
		_follow(h)
	_stage_cameras()
	if _bottom_half == null:
		_bottom.camera.z_m += camera_speed_kmh * RaceSimulator.KMH_TO_MS * delta
	_update_tunnels()
	_update_banners(delta)
	for k in _halves.size():
		_huds[k].refresh(delta)
		_halves[k].camera.offset = _halves[k].shake.step(delta)
	if _weather_label_s > 0.0:
		_weather_label_s -= delta
		_weather_label.visible = _weather_label_s > 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("weather_next"):
		_weather_index = (_weather_index + 1) % weathers.size()
		_apply_weather()
		_weather_label.visible = true
		_weather_label_s = WEATHER_LABEL_S
	elif event.is_action_pressed(MONTH_NEXT_ACTION):
		_month = MonthLights.next_month(_month)
		for h in _halves:
			h.view.set_month(_month)
		_weather_label.text = "MES: %s  [F4]" % MonthLights.label(_month)
		_weather_label.visible = true
		_weather_label_s = WEATHER_LABEL_S
	elif event.is_action_pressed("track_next") and switches_track_in(get_tree().current_scene.scene_file_path):
		_pending_track = TrackCatalog.next_id(track_id)
		get_tree().reload_current_scene()
	elif event.is_action_pressed(CAR_NEXT_ACTION) and switches_track_in(get_tree().current_scene.scene_file_path):
		queue_restart(track_id, next_car_id(tuning, car_id), _weather_index, _month, true)
		get_tree().reload_current_scene()


## A troca de pista (F3) recarrega a cena principal: só nas cenas do jogo (main.tscn, que tem
## a corrida dentro, e race.tscn sozinha), nunca nos testes. Bug do usuário (2026-11-16): o
## F3 não fazia nada no jogo de verdade, que abre por main.tscn.
const TRACK_SWITCH_SCENES: Array[String] = ["res://scenes/main.tscn", "res://scenes/race.tscn"]


## Prévia do mês do refletor (F4). Criada pelo jogo ao iniciar (sem mexer no project.godot); a
## escolha automático/manual de verdade vai para o menu da pista (fase 2).
const MONTH_NEXT_ACTION := &"month_next"


## Troca de carro (F5): criada pelo jogo ao iniciar, como a do F4 (sem mexer no project.godot).
const CAR_NEXT_ACTION := &"car_next"


static func ensure_car_action() -> void:
	_ensure_key_action(CAR_NEXT_ACTION, KEY_F5)


## Cria a ação de prévia `action` na tecla `key`, se ainda não existe (F4, F5).
static func _ensure_key_action(action: StringName, key_code: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var key := InputEventKey.new()
	key.physical_keycode = key_code
	InputMap.action_add_event(action, key)


## O carro depois de `id` na ficha (dá a volta); desconhecido = o depois do de referência.
static func next_car_id(t: TuningData, id: StringName) -> StringName:
	var at := t.reference_car_index
	for i in t.cars.size():
		if t.cars[i].id == id:
			at = i
	return t.cars[(at + 1) % t.cars.size()].id


## A próxima corrida (depois de recarregar a cena) começa nesta pista, com este carro, este
## clima (índice na lista da pista) e este mês; `show_car` mostra o nome do carro.
static func queue_restart(track: StringName, car: StringName, weather_index: int, month: int, show_car := false) -> void:
	_pending_track = track
	_pending_car = car
	_pending_weather = weather_index
	_pending_month = month
	_pending_show_car = show_car


static func clear_pending() -> void:
	_pending_track = &""
	_pending_car = &""
	_pending_weather = -1
	_pending_month = -1
	_pending_show_car = false


static func ensure_month_action() -> void:
	_ensure_key_action(MONTH_NEXT_ACTION, KEY_F4)


static func switches_track_in(scene_path: String) -> bool:
	return TRACK_SWITCH_SCENES.has(scene_path)


func track_def() -> TrackDef:
	return _def


func simulator() -> RaceSimulator:
	return _sim


func flow() -> RaceFlow:
	return _flow


## Tremida da metade de cima (0) ou de baixo (1).
func shake_of(half: int) -> CameraShake:
	return _halves[half].shake


## HUD da metade de cima (0, o jogador) ou de baixo (1, o rival).
func hud(half: int) -> Hud:
	return _huds[half]


## Antes da largada: no sobrevoo a câmera de cada metade vem de `flyover_back_m` atrás até
## o carro, que aparece com o pelotão; no grid ele vira o carro grande (mesmo tamanho).
func _stage_cameras() -> void:
	var before_grid := _flow.phase == RaceFlow.Phase.LOCATION or _flow.phase == RaceFlow.Phase.FLYOVER
	for k in _halves.size():
		_huds[k].visible = not before_grid
	for h in _halves:
		h.car_view.visible = not before_grid
		h.view.set_own_car(-1 if before_grid else h.index)
		if before_grid:
			h.view.camera.z_m -= (1.0 - _flow.flyover_progress()) * flyover_back_m


## Volta completa: aviso na metade do carro (voltas restantes, última volta, chegada).
func _on_lap_completed(index: int, _lap: int, _lap_time_s: float) -> void:
	var h := _half_of(index)
	if h == null:
		return
	var left := _sim.laps_left(index)
	var text := "CHEGADA %dº" % h.car.place if left == 0 else ("ÚLTIMA VOLTA" if left == 1 else "%d VOLTAS RESTANTES" % left)
	var k := _halves.find(h)
	_lap_text[k] = text
	_lap_left_s[k] = LAP_BANNER_S if left > 0 else INF


## O jogador chegou (ou a corrida acabou sem ele): o carro dele segue sozinho e, depois de
## alguns segundos, fim.
func _on_race_finished() -> void:
	if _car.finished:
		_pilot = null
		_sim.drive_with_ai(RaceSimulator.PLAYER_INDEX, _car.x)
	_flow.finish()


func _on_flow_over() -> void:
	_lap_text[0] = "FIM DE CORRIDA"
	_lap_left_s[0] = INF
	race_over.emit()


## Aviso de cada metade: o de volta, enquanto dura; senão o do roteiro (3, 2, 1, GO!).
func _update_banners(delta: float) -> void:
	var flow_text := _flow.banner()
	for k in _huds.size():
		_lap_left_s[k] -= delta
		_huds[k].set_banner(_lap_text[k] if _lap_left_s[k] > 0.0 else flow_text)


func _half_of(index: int) -> RaceHalf:
	for h in _halves:
		if h.index == index:
			return h
	return null


func _on_pit_entered(index: int) -> void:
	var h := _half_of(index)
	if h == null:
		return
	h.pit_view = PIT_SCENE.instantiate()
	h.viewport.add_child(h.pit_view)
	h.pit_view.bind(h.car, tuning, h.car_view.sheet, _lighting(h.in_tunnel))
	h.view.visible = false


func _on_pit_exited(index: int) -> void:
	var h := _half_of(index)
	if h == null or h.pit_view == null:
		return
	h.pit_view.queue_free()
	h.pit_view = null
	h.view.visible = true


func _read_input() -> CarInput:
	_input.accelerate = Input.is_action_pressed("accelerate")
	_input.brake = Input.is_action_pressed("brake")
	_input.steer = Input.get_axis("steer_left", "steer_right")
	_input.gear_up = Input.is_action_pressed("gear_up")
	_input.gear_down = Input.is_action_pressed("gear_down")
	_input.nitro = Input.is_action_pressed("nitro")
	return _input


## A câmera da metade fica `car_distance_m` atrás do carro dela; o carro aparece deslocado
## `slide_px` para o lado em que anda (a câmera o acompanha com atraso), com o pé no
## chão (morros). O quadro do carro segue a inclinação do chão; os faróis nascem na
## frente do carro e a ponta do facho vira com ele.
func _follow(h: RaceHalf) -> void:
	var view := h.view
	var distance := view.settings.car_distance_m
	# entre o passo anterior e o atual do simulador: a câmera anda lisa em qualquer monitor
	# (sem isso a pista tremia nas curvas jogando; nos vídeos de 60 quadros exatos não)
	var alpha := _sim.render_alpha()
	view.render_alpha = alpha
	var car_z := h.car.z_at(alpha)
	view.camera.z_m = car_z - distance
	view.camera.x = h.car.x_at(alpha) - h.slide_px / view.px_per_half_width(distance)
	h.car_view.position = Vector2(roundf(h.viewport.size.x / 2.0 + h.slide_px), roundf(view.ground_y_at(distance)))
	var h0 := RoadProjection.ground_height_at(_track, car_z - slope_span_m / 2.0)
	var h1 := RoadProjection.ground_height_at(_track, car_z + slope_span_m / 2.0)
	h.car_view.set_slope((h1 - h0) / slope_span_m)
	var origin := h.car_view.position + h.car_view.front_offset()
	var far := Vector2(origin.x, view.ground_y_at(distance + headlight_reach_m))
	view.set_headlights(origin, far, h.car_view.yaw())


func _car_index(id: StringName) -> int:
	for i in tuning.cars.size():
		if tuning.cars[i].id == id:
			return i
	return tuning.reference_car_index


func _on_collision(car_index: int, kind: StringName) -> void:
	var h := _half_of(car_index)
	if h != null:
		h.car_view.on_collision()
		h.shake.add_trauma(TRAUMA_CAR if kind == RaceSimulator.CAR_HIT else TRAUMA_OBJECT)


func _on_nitro_started(car_index: int) -> void:
	var h := _half_of(car_index)
	if h != null:
		h.shake.add_trauma(TRAUMA_NITRO)


## Clima nas duas metades e no simulador; a metade dentro de um túnel fica com a luz do
## túnel.
func _apply_weather() -> void:
	var w := weathers[_weather_index]
	_sim.set_condition(w.condition)
	for h in _halves:
		_light(h)
	if _bottom_half == null:
		_bottom.set_weather(w)
	_weather_label.text = "CLIMA: %s  [F2]" % w.display_name.to_upper()


## Entrou ou saiu de um túnel: troca a luz só da metade que mudou.
func _update_tunnels() -> void:
	for h in _halves:
		var inside := _track.is_tunnel_at(h.car.track_z_m)
		if inside != h.in_tunnel:
			h.in_tunnel = inside
			_light(h)


func _light(h: RaceHalf) -> void:
	var w := _lighting(h.in_tunnel)
	h.view.set_weather(w, weathers[_weather_index])
	# dentro do túnel o chão está seco: sem spray de água (pedido de 2026-11-17); na saída volta
	h.car_view.set_condition(TuningData.Condition.DRY if h.in_tunnel else weathers[_weather_index].condition)
	h.car_view.set_lights(w.car_lights)
	if h.pit_view != null:
		h.pit_view.set_weather(w)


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
