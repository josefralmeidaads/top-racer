class_name PitScene
extends Node2D
## Cena de pit vista de cima (ticket 07; análise §6): ocupa a metade de cima da tela enquanto o
## carro do jogador está no pit. Só lê o CarState: quem freia, reabastece, recarrega o nitro
## e solta o carro é o simulador. O carro (o mesmo modelo do jogador visto de cima, da
## CarSheet) chega deslizando da esquerda até a marca STOP, para, o medidor enche e ele sai
## para a direita com a câmera acompanhando. A corrida cria a cena no `pit_entered` e a libera
## no `pit_exited`.
## Equipe de boxes (nossa): a coreografia é `PitCrew` (os 4 pneus, combustível pela mangueira
## do galão, garrafa de nitro trocada pela traseira quando o carro recarrega). A mesa mostra
## as garrafas: cheias (as recargas que sobram) e vazias (as já usadas).
## Clima: o chão passa pela troca de paleta do clima da pista (com os postes do box acesos e
## o farol do carro nos climas escuros); carro, equipe e objetos usam as cores do carro no
## clima; chuva e tempestade têm gotas e respingos, a neve tem flocos, marcas de pneu e
## pneus com cravos.

## x (px) do meio do carro parado na marca (o mesmo STOP_X de tools/art/pit_art.gd).
@export var stop_x: float = 150.0
## Linha do meio do pit lane, em px.
@export var lane_y: float = 48.0
## Escala do movimento: px por metro de pit lane.
@export var px_per_m: float = 8.0
## Na saída, a câmera não deixa o carro passar disto na tela.
@export var follow_x: float = 170.0
## Abaixo disto (fração do tanque) o medidor fica vermelho.
@export var reserve_fraction: float = 0.25
@export var fuel_fill: Texture2D
@export var reserve_fill: Texture2D
@export var bottle_full: Texture2D
@export var bottle_empty: Texture2D
@export var tire_plain: Texture2D
@export var tire_studs: Texture2D
## Sombra do carro em relação a ele (px).
@export var shadow_offset := Vector2(3, 3)
## Centro da mesa das garrafas no chão e o passo entre os lugares (colunas, fileiras).
@export var table_center := Vector2(63, 100)
@export var slot_step := Vector2(26, 10)
## Círculos de luz dos postes do box no chão (centro x, y e raios), em px do chão.
@export var lamp_pools: Array[Vector4] = [Vector4(110, 52, 36, 28), Vector4(196, 52, 36, 28)]
## Facho do farol: comprimento e meia altura (perto, longe).
@export var beam_length: float = 70.0
@export var beam_half := Vector2(5, 16)
## Clarão do raio na tempestade: a cada tantos segundos, por tanto tempo.
@export var lightning_every_s: float = 5.3
@export var lightning_flash_s: float = 0.1

## Tempo desde que o carro parou (s), só enquanto reabastece; e desde que começou a sair.
var work_s: float = 0.0
var leave_s: float = 0.0

var _car: CarState
var _tuning: TuningData
var _sheet: CarSheet
var _crew: PitCrew
var _weather: WeatherPreset
var _weather_s: float = 0.0
var _slots: Array[Sprite2D] = []
## Garrafas cheias na mesa quando o carro chegou e o lugar da que a equipe leva (-1 = nenhum).
var _full_at_entry: int = 0
var _taken_slot: int = -1

@onready var _world: Node2D = $World
@onready var _tracks: PitTracks = $World/Tracks
@onready var _shadow: Sprite2D = $World/Shadow
@onready var _weather_rect: ColorRect = $WeatherRect
@onready var _layer: Node2D = $CarLayer
@onready var _table_bottles: Node2D = $CarLayer/TableBottles
@onready var _car_sprite: Sprite2D = $CarLayer/Car
@onready var _hose: Line2D = $CarLayer/Hose
@onready var _hose_core: Line2D = $CarLayer/HoseCore
@onready var _pulse: Sprite2D = $CarLayer/FuelPulse
@onready var _rain: PitPrecipitation = $Precipitation
@onready var _gauge: TextureProgressBar = $FuelGauge
@onready var _actors := {
	&"rl": $CarLayer/Crew/RearLeft, &"rr": $CarLayer/Crew/RearRight,
	&"fl": $CarLayer/Crew/FrontLeft, &"fr": $CarLayer/Crew/FrontRight,
	&"fueler": $CarLayer/Crew/Fueler, &"nitro": $CarLayer/Crew/NitroCrew,
}
@onready var _items := {
	&"tire_new_rl": $CarLayer/Items/TireNewRL, &"tire_old_rl": $CarLayer/Items/TireOldRL,
	&"tire_new_rr": $CarLayer/Items/TireNewRR, &"tire_old_rr": $CarLayer/Items/TireOldRR,
	&"tire_new_fl": $CarLayer/Items/TireNewFL, &"tire_old_fl": $CarLayer/Items/TireOldFL,
	&"tire_new_fr": $CarLayer/Items/TireNewFR, &"tire_old_fr": $CarLayer/Items/TireOldFR,
	&"nozzle": $CarLayer/Items/Nozzle,
	&"bottle_new": $CarLayer/UnderCar/BottleNew, &"bottle_old": $CarLayer/UnderCar/BottleOld,
}


## Liga a cena ao carro (chamar depois de entrar na árvore): `sheet` é a folha do carro do
## jogador (com a vista de cima) e `weather` o clima da metade de cima.
func bind(car: CarState, tuning: TuningData, sheet: CarSheet, weather: WeatherPreset = null) -> void:
	_car = car
	_tuning = tuning
	_sheet = sheet
	_car_sprite.texture = sheet.top_texture
	_car_sprite.hframes = 16
	_shadow.texture = sheet.top_shadow
	var swap := car.nitro_refills_left > 0 and car.nitros_left < tuning.nitro_count
	_full_at_entry = car.nitro_refills_left
	_taken_slot = _full_at_entry - 1 if swap else -1
	_build_table(tuning.nitro_refills)
	var slot := slot_position(maxi(_taken_slot, 0)) - Vector2(stop_x, lane_y)
	_crew = PitCrew.new(Vector2(sheet.top_frame_size) / 2.0, sheet.top_wheels, swap, slot)
	set_weather(weather)
	_update()


## Clima da metade de cima (também quando o jogador troca de clima ou entra num túnel).
func set_weather(weather: WeatherPreset) -> void:
	_weather = weather
	var mat := _weather_rect.material as ShaderMaterial
	var layer_mat := _layer.material as ShaderMaterial
	var active := weather != null
	_weather_rect.visible = active
	layer_mat.set_shader_parameter("active", active)
	_rain.kind = PitPrecipitation.Kind.NONE
	_tracks.visible = active and weather.snow
	var tire := tire_studs if active and weather.snow else tire_plain
	for name: StringName in _items:
		if String(name).begins_with("tire_"):
			(_items[name] as Sprite2D).texture = tire
	if not active:
		return
	mat.set_shader_parameter("lookup", RoadView.palette_lookup())
	mat.set_shader_parameter("maps", RoadView.weather_maps(weather))
	mat.set_shader_parameter("lamp_pools", weather.lamp_pools)
	mat.set_shader_parameter("pool_count", lamp_pools.size())
	mat.set_shader_parameter("headlights", weather.headlights)
	mat.set_shader_parameter("beam_length", beam_length)
	mat.set_shader_parameter("beam_half", beam_half)
	mat.set_shader_parameter("wet_glints", weather.wet_glints)
	mat.set_shader_parameter("asphalt_indices", Vector3i(TopRacerPalette.ASPHALT_DARK, TopRacerPalette.ASPHALT, TopRacerPalette.ASPHALT_LIGHT))
	var glint := TopRacerPalette.color(TopRacerPalette.WET_GLINT)
	mat.set_shader_parameter("glint_color", Vector3(glint.r, glint.g, glint.b))
	mat.set_shader_parameter("flash", false)
	layer_mat.set_shader_parameter("lookup", RoadView.palette_lookup())
	layer_mat.set_shader_parameter("maps", RoadView.car_weather_maps(weather))
	layer_mat.set_shader_parameter("row", 0)
	if weather.snow:
		_rain.kind = PitPrecipitation.Kind.SNOW
	elif weather.rain:
		_rain.kind = PitPrecipitation.Kind.STORM if weather.lightning else PitPrecipitation.Kind.RAIN
	if _crew != null:
		_update()


## Onde fica o lugar `i` da mesa das garrafas, em px do chão.
func slot_position(i: int) -> Vector2:
	var col := i % 2
	var row := i / 2
	return table_center + Vector2((col - 0.5) * slot_step.x, (row - 0.5) * slot_step.y)


## O que o lugar `i` da mesa mostra: 1 = garrafa cheia, 0 = vazia, -1 = nada (a garrafa
## está com a equipe; quem a desenha é a coreografia).
func slot_state(i: int) -> int:
	if i == _taken_slot:
		return -1
	return 1 if i < _full_at_entry else 0


## Onde o carro está em relação à marca, em metros (negativo = antes dela): a distância que
## falta para parar freando, ou a que já andou acelerando na saída.
static func car_offset_m(car: CarState, tuning: TuningData) -> float:
	var v := car.speed_kmh * RaceSimulator.KMH_TO_MS
	match car.pit:
		CarState.Pit.ENTERING:
			return -v * v / (2.0 * tuning.pit_stop_decel_kmh_s * RaceSimulator.KMH_TO_MS)
		CarState.Pit.LEAVING:
			return v * v / (2.0 * tuning.pit_exit_accel_kmh_s * RaceSimulator.KMH_TO_MS)
	return 0.0


func _process(delta: float) -> void:
	if _car == null:
		return
	if _car.pit == CarState.Pit.REFUELING:
		work_s += delta
	elif _car.pit == CarState.Pit.LEAVING:
		leave_s += delta
	_weather_s += delta
	_update()


func _build_table(count: int) -> void:
	for s in _slots:
		s.queue_free()
	_slots.clear()
	for i in mini(count, 4):
		var sprite := Sprite2D.new()
		sprite.use_parent_material = true
		sprite.position = slot_position(i)
		_table_bottles.add_child(sprite)
		_slots.append(sprite)
	for i in _slots.size():
		var state := slot_state(i)
		_slots[i].visible = state >= 0
		_slots[i].texture = bottle_full if state == 1 else bottle_empty


func _update() -> void:
	var x := roundf(stop_x + car_offset_m(_car, _tuning) * px_per_m)
	_car_sprite.position = Vector2(x, lane_y)
	_shadow.position = _car_sprite.position + shadow_offset
	var scroll := -maxf(0.0, x - follow_x)
	_world.position.x = scroll
	_layer.position.x = scroll
	_update_crew()
	_update_light(scroll)
	if _weather != null and _weather.snow:
		_tracks.rows = PackedFloat32Array([lane_y + _sheet.top_wheels[0].y, lane_y + _sheet.top_wheels[1].y])
		_tracks.end_x = x + _sheet.top_wheels[0].x
	var fraction := _car.fuel / _tuning.fuel_tank_units
	_gauge.value = fraction * 100.0
	_gauge.texture_progress = reserve_fill if fraction < reserve_fraction else fuel_fill


func _update_crew() -> void:
	var stopped := _car.pit != CarState.Pit.ENTERING
	var leaving := _car.pit == CarState.Pit.LEAVING
	var e := _crew.state(work_s if stopped else -1.0, leave_s if leaving else -1.0, _car.pit_nitro_swapped)
	var origin := Vector2(stop_x, lane_y)
	for name: StringName in _actors:
		var a: Dictionary = e.actors[name]
		var sprite: Sprite2D = _actors[name]
		sprite.position = origin + a.pos
		sprite.frame = a.pose
		sprite.rotation = Vector2.UP.angle_to(a.facing)
	for name: StringName in _items:
		var item: Dictionary = e.items[name]
		var sprite: Sprite2D = _items[name]
		sprite.position = origin + item.pos
		sprite.visible = item.visible
	# a garrafa que volta para a mesa é a vazia (troca feita) ou a cheia (saiu antes)
	(_items[&"bottle_new"] as Sprite2D).texture = bottle_full
	(_items[&"bottle_old"] as Sprite2D).texture = bottle_empty
	var mask := 0
	for wheel: StringName in PitCrew.WHEELS:
		if not e.car_tires[wheel]:
			mask |= PitCrew.WHEEL_BITS[wheel]
	_car_sprite.frame = mask
	var hose := PitCrew.hose_points(origin + PitCrew.CAN_OUTLET, origin + e.items.nozzle.pos)
	_hose.points = hose
	_hose_core.points = hose
	_pulse.visible = e.flow >= 0.0 and _car.pit == CarState.Pit.REFUELING
	if _pulse.visible:
		_pulse.position = hose[clampi(int(e.flow * (hose.size() - 1)), 0, hose.size() - 1)]


## Luz do clima na tela: círculos dos postes, facho do farol e clarão do raio.
func _update_light(scroll: float) -> void:
	if _weather == null:
		return
	var mat := _weather_rect.material as ShaderMaterial
	var pools: Array[Vector4] = []
	for p in lamp_pools:
		pools.append(Vector4(p.x + scroll, p.y, p.z, p.w))
	mat.set_shader_parameter("pools", pools)
	mat.set_shader_parameter("beam_origin", Vector2(_car_sprite.position.x + _sheet.top_front.x + scroll, lane_y))
	var flash := _weather.lightning and fposmod(_weather_s, lightning_every_s) < lightning_flash_s
	mat.set_shader_parameter("flash", flash)
	(_layer.material as ShaderMaterial).set_shader_parameter("row", 2 if flash else 0)
