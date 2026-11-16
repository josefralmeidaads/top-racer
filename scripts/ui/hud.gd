class_name Hud
extends CanvasLayer
## HUD de uma metade da tela dividida (ticket 10; painel em alta fidelidade em 2026-11-16;
## ADR-0005, análise §7), desenhado para 256×112 (arte em tools/art/hud_art.gd, fontes em
## tools/art/make_hud_font.gd): mini-mapa e voltas; conta-giros em arco (degradê verde →
## vermelho, ponta acesa, corte piscando) sobre o mostrador digital de velocidade (7
## segmentos, km/h ou mph); caixa da marcha com a seta de troca; tempo total e da volta;
## tubo de combustível segmentado (pisca na reserva); garrafas de nitro; posição; aviso.
## Só lê o simulador: a corrida chama refresh() a cada quadro e set_banner() quando o
## aviso muda. Textos e regras vêm de HudFormat; fontes e tamanhos, de hud_theme.tres.

const RPM_SEGMENTS := HudSheet.RPM_SEGMENTS
const FUEL_SEGMENTS := HudSheet.FUEL_SEGMENTS
const RPM_SHEET := preload("res://assets/sprites/hud/rpm_arc.png")
const LCD_RED := preload("res://assets/sprites/hud/lcd_red.png")
const LCD_AMBER := preload("res://assets/sprites/hud/lcd_amber.png")
const NITRO_FULL := preload("res://assets/sprites/hud/nitro_full.png")
const NITRO_EMPTY := preload("res://assets/sprites/hud/nitro_empty.png")
## A piscada apaga só os segmentos acesos (o tubo fica).
const HIDDEN := Color(1, 1, 1, 0)
## O aviso entra deslizando esta distância (px) da direita.
const BANNER_SLIDE_PX := 24.0
const BANNER_SLIDE_S := 0.12
## Troca de marcha / ganho de posição: o número "pula" (escala) e volta.
const POP_SCALE := 1.35
const POP_S := 0.18
## Ao fechar uma volta, o tempo dela fica no mostrador da volta, piscando, por este tempo.
const LAP_HOLD_S := 2.5
const LAP_HOLD_HZ := 4.0

## Velocidade em mph em vez de km/h.
@export var mph: bool = false

var _sim: RaceSimulator
var _index: int = 0
var _tuning: TuningData
var _cars: Array[CarState] = []
var _t: float = 0.0
var _fuel_fraction: float = 1.0
var _rpm_shown: float = 0.0
var _rpm_lit: int = 0
var _speed_text: String = "0"
var _gear_text: String = ""
var _last_gear: int = -1
var _last_place: int = -1
var _laps_seen: int = 0
var _lap_hold_s: float = 0.0
var _lap_hold_time: float = 0.0
var _lap_start_seen: float = 0.0
var _banner_tween: Tween
var _arc_tex := AtlasTexture.new()
var _digit_tex: Array[AtlasTexture] = []
var _gear_tex := AtlasTexture.new()

@onready var _minimap: Minimap = %Minimap
@onready var _rpm_arc: TextureRect = %RpmArc
@onready var _digits: Array[TextureRect] = [$Root/SpeedPanel/Speed/Digit0, $Root/SpeedPanel/Speed/Digit1, $Root/SpeedPanel/Speed/Digit2]
@onready var _unit: Label = %Unit
@onready var _clock: Label = %Clock
@onready var _lap_time: Label = %LapTime
@onready var _lap: Label = %Lap
@onready var _gear: TextureRect = %Gear
@onready var _gear_mode: Label = %GearMode
@onready var _shift_up: TextureRect = %ShiftUp
@onready var _bottles: Array[TextureRect] = [$Root/Nitro/Bottle1, $Root/Nitro/Bottle2, $Root/Nitro/Bottle3]
@onready var _position: Label = %Position
@onready var _fuel_bar: TextureProgressBar = %FuelBar
@onready var _banner: Label = %Banner
@onready var _banner_x: float = _banner.position.x


func _ready() -> void:
	_arc_tex.atlas = RPM_SHEET
	_arc_tex.region = HudSheet.rpm_region(0)
	_rpm_arc.texture = _arc_tex
	for d in _digits:
		var tex := AtlasTexture.new()
		tex.atlas = LCD_RED
		d.texture = tex
		_digit_tex.append(tex)
	_gear_tex.atlas = LCD_AMBER
	_gear.texture = _gear_tex
	_fuel_bar.max_value = FUEL_SEGMENTS
	_shift_up.visible = false
	_banner.visible = false
	_set_digits("0")
	_set_gear_digit(1)


## Liga o HUD ao carro `index` do simulador.
func bind(sim: RaceSimulator, index: int, track: TrackData, tuning: TuningData) -> void:
	_sim = sim
	_index = index
	_tuning = tuning
	_cars.clear()
	for i in sim.car_count():
		_cars.append(sim.get_car_state(i))
	_minimap.set_track(track)
	var rival := RaceSimulator.RIVAL_INDEX if index != RaceSimulator.RIVAL_INDEX else RaceSimulator.PLAYER_INDEX
	_minimap.set_cars(sim.car_count(), index, rival if rival < sim.car_count() else -1)
	_laps_seen = sim.get_car_state(index).laps_done
	_lap_start_seen = sim.get_car_state(index).lap_start_s


## Copia o estado do carro para o HUD; `delta` conta o tempo das piscadas e do conta-giros.
func refresh(delta: float) -> void:
	_t += delta
	var car := _cars[_index]
	_speed_text = HudFormat.speed_text(car.speed_kmh, mph)
	_set_digits(_speed_text)
	_unit.text = HudFormat.unit_text(mph)
	var race_t := car.finish_time_s if car.finished else _sim.race_time_s()
	_clock.text = RaceFlow.clock(race_t)
	_refresh_lap(car, delta)
	_gear_text = HudFormat.gear_text(car.gearbox, car.gear)
	_gear_mode.text = HudFormat.gearbox_text(car.gearbox)
	if car.gear != _last_gear:
		_set_gear_digit(car.gear)
		if _last_gear >= 0:
			_pop(_gear)
		_last_gear = car.gear
	_shift_up.visible = HudFormat.shift_hint(car.gearbox, car.rpm, car.gear, _tuning.gear_count(), _t)
	for i in _bottles.size():
		_bottles[i].texture = NITRO_FULL if i < car.nitros_left else NITRO_EMPTY
	var place := car.place if car.finished else _sim.place_of(_index)
	_position.text = HudFormat.place_text(place)
	if _last_place >= 0 and place < _last_place:
		_pop(_position)
	_last_place = place
	_rpm_shown = HudFormat.ease_rpm(_rpm_shown, car.rpm, delta)
	_rpm_lit = HudFormat.rpm_lit(_rpm_shown, RPM_SEGMENTS)
	var frame := HudSheet.RPM_FLASH_FRAME if HudFormat.rpm_flash(_rpm_shown, _t) else _rpm_lit
	_arc_tex.region = HudSheet.rpm_region(frame)
	_fuel_fraction = clampf(car.fuel / _tuning.fuel_tank_units, 0.0, 1.0)
	_fuel_bar.value = ceilf(_fuel_bar.max_value * _fuel_fraction - 1e-6)
	_fuel_bar.tint_progress = Color.WHITE if HudFormat.fuel_visible(_fuel_fraction, _t) else HIDDEN
	_minimap.update_cars(_cars)


## Tempo da volta em curso; ao fechar uma volta, o tempo dela fica piscando um pouco.
func _refresh_lap(car: CarState, delta: float) -> void:
	_lap.text = HudFormat.lap_text(car.laps_done, _sim.laps())
	if car.laps_done > _laps_seen:
		_laps_seen = car.laps_done
		_lap_hold_s = LAP_HOLD_S
		_lap_hold_time = car.lap_start_s - _lap_start_seen
	_lap_start_seen = car.lap_start_s
	if _lap_hold_s > 0.0:
		_lap_hold_s -= delta
		_lap_time.text = RaceFlow.clock(_lap_hold_time)
		_lap_time.visible = fposmod(_t * LAP_HOLD_HZ, 1.0) < 0.6
		return
	_lap_time.visible = true
	if not car.finished:
		_lap_time.text = RaceFlow.clock(maxf(0.0, _sim.race_time_s() - car.lap_start_s))


func _set_digits(text: String) -> void:
	var digits := HudFormat.speed_digits(text, _digits.size())
	for i in _digit_tex.size():
		_digit_tex[i].region = HudSheet.digit_region(digits[i])


func _set_gear_digit(gear: int) -> void:
	_gear_tex.region = HudSheet.digit_region(clampi(gear, 0, 9))


## O número cresce e volta (troca de marcha, ganho de posição).
func _pop(node: Control) -> void:
	node.scale = Vector2.ONE * POP_SCALE
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector2.ONE, POP_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Aviso no meio da metade ("GO!", "2 VOLTAS RESTANTES", "CHEGADA 1º"); vazio esconde.
func set_banner(text: String) -> void:
	var shown := not text.is_empty()
	if text == _banner.text and _banner.visible == shown:
		return
	_banner.text = text
	_banner.visible = shown
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.position.x = _banner_x
	if _banner.visible:
		_banner.position.x = _banner_x + BANNER_SLIDE_PX
		_banner_tween = create_tween()
		_banner_tween.tween_property(_banner, "position:x", _banner_x, BANNER_SLIDE_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func banner_text() -> String:
	return _banner.text if _banner.visible else ""


func minimap_dots() -> Array[TextureRect]:
	return _minimap.dots()


## O que o HUD mostra agora (testes de snapshot).
func snapshot() -> Dictionary:
	return {
		"speed": _speed_text,
		"speed_digits": HudFormat.speed_digits(_speed_text, _digits.size()),
		"unit": _unit.text,
		"clock": _clock.text,
		"lap": _lap.text,
		"lap_time": _lap_time.text,
		"gear": _gear_text,
		"gear_mode": _gear_mode.text,
		"shift_hint": _shift_up.visible,
		"position": _position.text,
		"nitro_full": _bottles.filter(func(b: TextureRect) -> bool: return b.texture == NITRO_FULL).size(),
		"rpm_lit": _rpm_lit,
		"rpm_frame": int(_arc_tex.region.position.x / HudSheet.RPM_FRAME.x) + int(_arc_tex.region.position.y / HudSheet.RPM_FRAME.y) * HudSheet.RPM_SHEET_COLUMNS,
		"fuel_fraction": _fuel_fraction,
		"fuel_color": HudFormat.fuel_color(_fuel_fraction),
		"fuel_level": int(_fuel_bar.value),
		"fuel_visible": _fuel_bar.tint_progress.a > 0.0,
		"banner": banner_text(),
	}
