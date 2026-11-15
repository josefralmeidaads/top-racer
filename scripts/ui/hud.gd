class_name Hud
extends CanvasLayer
## HUD de uma metade da tela dividida (ticket 10, ADR-0005, análise §7), desenhado para
## 256×112 (arte em tools/art/hud_art.gd, fonte em tools/art/make_hud_font.gd): mini-mapa, barra de rotação, velocidade (km/h ou mph), cronômetro, combustível
## (pisca na reserva), nitros, marcha (AUTO/MANUAL), posição e o aviso do meio.
## Só lê o simulador: a corrida chama refresh() a cada quadro e set_banner() quando o
## aviso muda. Textos e cores vêm de HudFormat; fontes e tamanhos, de hud_theme.tres.

const RPM_SEGMENTS := 12
## Líquido do combustível por cor (HudFormat.fuel_color); a arte é de tools/art/hud_art.gd.
const FUEL_TEXTURES: Dictionary[int, Texture2D] = {
	TopRacerPalette.GREEN: preload("res://assets/sprites/hud/fuel_green.png"),
	TopRacerPalette.YELLOW: preload("res://assets/sprites/hud/fuel_yellow.png"),
	TopRacerPalette.RED: preload("res://assets/sprites/hud/fuel_red.png"),
}
const NITRO_FULL := preload("res://assets/sprites/hud/nitro_full.png")
const NITRO_EMPTY := preload("res://assets/sprites/hud/nitro_empty.png")
## A piscada apaga só o líquido (o tubo fica).
const HIDDEN := Color(1, 1, 1, 0)
## O aviso entra deslizando esta distância (px) da direita.
const BANNER_SLIDE_PX := 24.0
const BANNER_SLIDE_S := 0.12

## Velocidade em mph em vez de km/h.
@export var mph: bool = false

var _sim: RaceSimulator
var _index: int = 0
var _tuning: TuningData
var _cars: Array[CarState] = []
var _t: float = 0.0
var _fuel_fraction: float = 1.0
var _banner_tween: Tween

@onready var _minimap: Minimap = %Minimap
@onready var _rpm_bar: TextureProgressBar = %RpmBar
@onready var _speed: Label = %Speed
@onready var _unit: Label = %Unit
@onready var _clock: Label = %Clock
@onready var _gear: Label = %Gear
@onready var _bottles: Array[TextureRect] = [$Root/Nitro/Bottle1, $Root/Nitro/Bottle2, $Root/Nitro/Bottle3]
@onready var _position: Label = %Position
@onready var _fuel_bar: TextureProgressBar = %FuelBar
@onready var _banner: Label = %Banner
@onready var _banner_x: float = _banner.position.x


func _ready() -> void:
	_rpm_bar.max_value = RPM_SEGMENTS
	_banner.visible = false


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


## Copia o estado do carro para o HUD; `delta` conta o tempo da piscada.
func refresh(delta: float) -> void:
	_t += delta
	var car := _cars[_index]
	_speed.text = HudFormat.speed_text(car.speed_kmh, mph)
	_unit.text = HudFormat.unit_text(mph)
	_clock.text = RaceFlow.clock(car.finish_time_s if car.finished else _sim.race_time_s())
	_gear.text = HudFormat.gear_text(car.gearbox, car.gear)
	for i in _bottles.size():
		_bottles[i].texture = NITRO_FULL if i < car.nitros_left else NITRO_EMPTY
	_position.text = HudFormat.place_text(car.place if car.finished else _sim.place_of(_index))
	_rpm_bar.value = HudFormat.rpm_lit(car.rpm, RPM_SEGMENTS)
	_fuel_fraction = clampf(car.fuel / _tuning.fuel_tank_units, 0.0, 1.0)
	_fuel_bar.value = roundf(_fuel_bar.max_value * _fuel_fraction)
	_fuel_bar.texture_progress = FUEL_TEXTURES[HudFormat.fuel_color(_fuel_fraction)]
	_fuel_bar.tint_progress = Color.WHITE if HudFormat.fuel_visible(_fuel_fraction, _t) else HIDDEN
	_minimap.update_cars(_cars)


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
		"speed": _speed.text,
		"unit": _unit.text,
		"clock": _clock.text,
		"gear": _gear.text,
		"position": _position.text,
		"nitro_full": _bottles.filter(func(b: TextureRect) -> bool: return b.texture == NITRO_FULL).size(),
		"rpm_lit": int(_rpm_bar.value),
		"fuel_fraction": _fuel_fraction,
		"fuel_color": HudFormat.fuel_color(_fuel_fraction),
		"fuel_level": int(_fuel_bar.value),
		"fuel_visible": _fuel_bar.tint_progress.a > 0.0,
		"banner": banner_text(),
	}
