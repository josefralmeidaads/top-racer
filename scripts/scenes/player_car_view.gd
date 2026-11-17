class_name PlayerCarView
extends Node2D
## Carro do jogador visto de trás (tickets 04 e 06). Só lê o CarState do simulador:
## escolhe o quadro da folha (CarSheet) pela virada do carro e pela inclinação do chão,
## acende a luz de freio, gira o pneu com a velocidade e solta o que sai dos pneus:
## fumaça branca (pneu cantando: arrancada, curva forte, nitro, batida), areia, grama
## ou neve (fora da pista), água (molhado), pó de gelo (gelo), faíscas (batida) e a
## chama do nitro nos escapes. O pé do carro (meio do eixo traseiro) fica na origem
## deste nó; partículas e chamas saem dos pontos de referência do quadro atual.
## Cores só da paleta: a CarLayer troca a paleta do carro pelo clima.

## Folha do carro e pontos de referência de cada quadro (trocar a folha troca o desenho).
@export var sheet: CarSheet:
	set(value):
		sheet = value
		if is_node_ready():
			_apply_sheet()
## Quão rápido o carro gira até a virada do volante (por segundo): no original a curva
## leve aparece em ~0,1 s e a forte em ~0,25 s.
@export var yaw_rate: float = 4.0
## Virada a partir da qual o quadro é de curva leve e de curva forte.
@export var yaw_light: float = 0.3
@export var yaw_hard: float = 0.8
## Inclinação do chão (sobe/anda) a partir da qual o quadro é de subida ou descida.
@export var pitch_slope: float = 0.05
## Quadros por segundo da chama do nitro.
@export var flame_fps: float = 20.0
## Chama e reflexo dos carros de 2 escapes de cada lado (maiores: o fogo se mistura).
const FLAME_WIDE := preload("res://assets/sprites/particles/nitro_flame_wide.png")
const GLOW_WIDE := preload("res://assets/sprites/particles/nitro_glow_wide.png")
const FLAME := preload("res://assets/sprites/particles/nitro_flame.png")
const GLOW := preload("res://assets/sprites/particles/nitro_glow.png")

## Linha do reflexo do nitro no asfalto, relativa ao pé do carro (chão, embaixo do fogo).
@export var nitro_glow_y: float = 1.0

## Trocas de fase do pneu por segundo a cada km/h (no original, ~0,28: ~42/s a 150 km/h)
## e o máximo, abaixo de uma por quadro (mais que isso parece girar para trás).
@export var tread_hz_per_kmh: float = 0.28
@export var max_tread_hz: float = 50.0
## Velocidades mínimas: chão levantado fora da pista, água no molhado, pó no gelo.
@export var dirt_min_kmh: float = 8.0
@export var spray_min_kmh: float = 30.0
@export var ice_powder_min_kmh: float = 40.0
## Segundos rodando no asfalto até o pneu limpar a grama.
@export var dirty_time_s: float = 4.0
## Fumaça dos pneus depois de uma batida.
@export var crash_smoke_s: float = 0.35

var _car: CarState
## Virada atual do carro (-1 a 1), que persegue o volante.
var _yaw: float = 0.0
var _slope: float = 0.0
var _flame_t: float = 0.0
var _yaw_index: int = -1
var _pitch_index: int = -1
var _single_pipe: bool = false
## Lanternas acesas pelo clima ou pelo túnel (escuro, noite, chuva, tempestade, túnel).
var _lights_on: bool = false
var _ground: RoadTheme.Ground = RoadTheme.Ground.SAND
var _ground_debris := PackedColorArray()
var _condition: TuningData.Condition = TuningData.Condition.DRY
var _tread: float = 0.0
var _dirty_left_s: float = 0.0
var _crash_smoke_left_s: float = 0.0
## As cores do Dirt e do Spray precisam ser refeitas (chão ou clima mudou).
var _ramps_stale: bool = true

@onready var _body: Sprite2D = %Body
@onready var _flames: Array[Sprite2D] = [%FlameLeft, %FlameRight]
@onready var _lamp_glows: Array[Sprite2D] = [%LampGlowLeft, %LampGlowRight]
## Um reflexo do fogo no asfalto por chama, embaixo do escape dela.
@onready var _nitro_glows: Array[Sprite2D] = [%NitroGlowLeft, %NitroGlowRight]
@onready var _nitro_sparks: CPUParticles2D = %NitroSparks
@onready var _smoke: CPUParticles2D = %TireSmoke
@onready var _dirt: CPUParticles2D = %Dirt
@onready var _spray: CPUParticles2D = %Spray
## Spray de água na pista molhada: o mesmo leque de névoa do pelotão, no tamanho grande.
@onready var _water: Sprite2D = %WaterSpray
@onready var _sparks: CPUParticles2D = %Sparks


func _ready() -> void:
	_apply_sheet()
	_smoke.color_initial_ramp = _ramp(_palette([TopRacerPalette.WHITE, TopRacerPalette.GREY_LIGHT]))
	_sparks.color_initial_ramp = _ramp(_palette([TopRacerPalette.YELLOW, TopRacerPalette.ORANGE, TopRacerPalette.WHITE]))
	_nitro_sparks.color_initial_ramp = _ramp(_palette([TopRacerPalette.YELLOW, TopRacerPalette.ORANGE, TopRacerPalette.WHITE]))
	_update_ramps()


func _apply_sheet() -> void:
	_body.texture = sheet.texture
	_body.hframes = sheet.yaw_count * sheet.phase_count
	_body.vframes = sheet.pitch_count * sheet.variant_count
	# o pé do carro fica na origem deste nó
	_body.offset = Vector2(sheet.frame_size) / 2.0 - sheet.origin
	# chama e reflexo: maiores no carro de 2 escapes de cada lado
	for flame in _flames:
		flame.texture = FLAME_WIDE if sheet.paired_exhausts else FLAME
		# a chama começa no escape e desce
		flame.offset.y = flame.texture.get_height() / 2.0 - 1.0
	for glow in _nitro_glows:
		glow.texture = GLOW_WIDE if sheet.paired_exhausts else GLOW
	_yaw_index = -1


## Lanternas acesas pelo clima: halo nas lanternas e o fogo do nitro iluminando o asfalto.
func set_lights(on: bool) -> void:
	_lights_on = on


## Inclinação do chão sob o carro (metros que sobe por metro andado).
func set_slope(slope: float) -> void:
	_slope = slope


## Trocas de fase da banda de rodagem por segundo nesta velocidade.
func tread_rate(speed_kmh: float) -> float:
	return minf(maxf(speed_kmh, 0.0) * tread_hz_per_kmh, max_tread_hz)


## Virada atual do carro (-1 a 1).
func yaw() -> float:
	return _yaw


## Frente do carro no quadro atual, relativa ao pé (de onde saem os faróis).
func front_offset() -> Vector2:
	return sheet.front_of(_yaw_now(), _pitch_now())


## O carro que esta vista desenha (uma vez, na largada).
func bind(car: CarState) -> void:
	_car = car


## O que há fora do asfalto neste tema e as cores do que o pneu levanta.
func set_ground(ground: RoadTheme.Ground, debris: PackedColorArray) -> void:
	_ground = ground
	_ground_debris = debris
	_ramps_stale = true


## Condição do asfalto (do clima): seco, molhado ou gelo.
func set_condition(condition: TuningData.Condition) -> void:
	_condition = condition
	_ramps_stale = true


## Condição do asfalto que o carro está mostrando (spray de água no molhado).
func condition() -> TuningData.Condition:
	return _condition


## Batida: faíscas, fumaça dos pneus e uma tremida.
func on_collision() -> void:
	_sparks.restart()
	_crash_smoke_left_s = crash_smoke_s
	var tween := create_tween()
	tween.tween_property(_body, "position:x", 2.0, 0.05)
	tween.tween_property(_body, "position:x", -2.0, 0.08)
	tween.tween_property(_body, "position:x", 1.0, 0.08)
	tween.tween_property(_body, "position:x", 0.0, 0.08)


func _process(delta: float) -> void:
	if _car == null:
		return
	var speed := _car.speed_kmh
	var moving := speed > 0.5
	# nunca mais de uma fase por quadro: o pneu sempre gira para o mesmo lado
	_tread += minf(tread_rate(speed) * delta, 0.95)
	var ground := _ground_now()
	if _car.offroad and ground == RoadTheme.Ground.GRASS and speed > dirt_min_kmh:
		_dirty_left_s = dirty_time_s
	elif not _car.offroad and moving:
		_dirty_left_s = maxf(0.0, _dirty_left_s - delta)
	_yaw = move_toward(_yaw, _car.steer, yaw_rate * delta)
	var yaw_i := _yaw_now()
	var pitch_i := _pitch_now()
	# só a freada acende a luz de freio (o nitro não acende as lanternas)
	var lit := _car.braking
	var variant := (1 if lit else 0) + (2 if _dirty_left_s > 0.0 else 0)
	_body.frame_coords = sheet.coords(yaw_i, pitch_i, variant, int(_tread) % sheet.phase_count)
	if yaw_i != _yaw_index or pitch_i != _pitch_index:
		_yaw_index = yaw_i
		_pitch_index = pitch_i
		_place_emitters()
	_update_flames(delta)
	# trepida na areia/grama: 1 px para cima a cada fase do pneu
	_body.position.y = -1.0 if _car.offroad and moving and int(_tread) % 2 == 0 else 0.0
	_crash_smoke_left_s = maxf(0.0, _crash_smoke_left_s - delta)
	_smoke.emitting = _car.tire_squeal or _crash_smoke_left_s > 0.0
	if _ramps_stale:
		_update_ramps()
	_dirt.emitting = _car.offroad and speed > dirt_min_kmh
	var ice := _condition == TuningData.Condition.ICE and speed > ice_powder_min_kmh
	_spray.emitting = not _car.offroad and ice
	_update_water(speed)


const PACK_FX := preload("res://resources/cars/far_effects.tres")
var _water_t: float = 0.0


## Leque de névoa dos pneus de trás no asfalto molhado (quadros do pelotão, tamanho 1):
## fraco acima de RoadView.SPRAY_MIN_KMH, forte acima de RoadView.SPRAY_HEAVY_KMH.
func _update_water(speed: float) -> void:
	_water_t += get_process_delta_time()
	var wet := _condition == TuningData.Condition.WET and not _car.offroad
	var f := RoadView.spray_frame(wet, speed, int(_water_t * RoadView.SPRAY_FPS))
	_water.visible = f >= 0
	if f < 0:
		return
	_water.texture = PACK_FX.spray(0, f)
	var tires := sheet.rear_tires_of(_yaw_index, _pitch_index)
	var mid_x := (tires[0].x + tires[1].x) / 2.0 if tires.size() >= 2 else 0.0
	# a linha do chão do quadro na linha do chão do carro (o pé do carro é a origem)
	_water.position = Vector2(roundf(mid_x - _water.texture.get_width() / 2.0), -1.0 - PACK_FX.spray_ground(0))


func _yaw_now() -> int:
	var side := 0
	if absf(_yaw) >= yaw_hard:
		side = 2
	elif absf(_yaw) >= yaw_light:
		side = 1
	return sheet.straight_yaw() + side * int(signf(_yaw))


func _pitch_now() -> int:
	if _slope > pitch_slope:
		return sheet.level_pitch() + 1
	if _slope < -pitch_slope:
		return sheet.level_pitch() - 1
	return sheet.level_pitch()


## Fumaça, chão e água saem dos pneus de trás do quadro atual; faíscas das quinas; a
## chama, dos escapes.
func _place_emitters() -> void:
	var tires := sheet.rear_tires_of(_yaw_index, _pitch_index)
	_smoke.emission_points = tires
	_dirt.emission_points = tires
	var spray := PackedVector2Array()
	for t in tires:
		spray.append(t + Vector2(-2.0, 0.0))
		spray.append(t + Vector2(2.0, 0.0))
	_spray.emission_points = spray
	_sparks.emission_points = PackedVector2Array([tires[0] + Vector2(-6.0, -8.0), tires[1] + Vector2(6.0, -8.0)])
	var pipes := sheet.exhausts_of(_yaw_index, _pitch_index)
	for i in _flames.size():
		_flames[i].position = pipes[i]
	_nitro_sparks.emission_points = pipes
	for i in _nitro_glows.size():
		_nitro_glows[i].position = Vector2(pipes[i].x, nitro_glow_y)
	var lamps := sheet.lamps_of(_yaw_index, _pitch_index)
	for i in _lamp_glows.size():
		_lamp_glows[i].position = lamps[i]
	# carro de um escape só: uma chama
	_single_pipe = pipes[0].is_equal_approx(pipes[1])


## Chama do nitro (quadros alternando enquanto queima), fagulhas e, com as luzes do clima
## (ou do túnel), o reflexo de cada fogo no asfalto, embaixo do seu escape; halo nas
## lanternas: aceso com as luzes do ambiente (escuro, noite, chuva, tempestade, túnel),
## maior e mais forte na freada; de dia, só na freada. O nitro não acende o halo.
func _update_flames(delta: float) -> void:
	var on := _car.nitro_active
	_flame_t = _flame_t + delta * flame_fps if on else 0.0
	_nitro_sparks.emitting = on
	for i in _nitro_glows.size():
		_nitro_glows[i].visible = on and _lights_on and not (i == 1 and _single_pipe)
		_nitro_glows[i].frame = (int(_flame_t) + i * 2) % _nitro_glows[i].hframes
	for glow in _lamp_glows:
		glow.visible = _lights_on or _car.braking
		glow.frame = 1 if _car.braking else 0
	for i in _flames.size():
		_flames[i].visible = on and not (i == 1 and _single_pipe)
		_flames[i].frame = (int(_flame_t) + i * 2) % _flames[i].hframes


## No gelo, fora da pista é neve, seja qual for o tema.
func _ground_now() -> RoadTheme.Ground:
	return RoadTheme.Ground.SNOW if _condition == TuningData.Condition.ICE else _ground


## Cores do que sai dos pneus: o chão do tema fora da pista (no gelo, neve) e água ou pó
## de gelo no asfalto.
func _update_ramps() -> void:
	_ramps_stale = false
	var snow := _palette([TopRacerPalette.WHITE, TopRacerPalette.SNOW_SHADE])
	var debris := _ground_debris if not _ground_debris.is_empty() else _palette([TopRacerPalette.SAND_LIGHT])
	_dirt.color_initial_ramp = _ramp(snow if _ground_now() == RoadTheme.Ground.SNOW else debris)
	var water := _palette([TopRacerPalette.GREY_LIGHT, TopRacerPalette.WHITE])
	_spray.color_initial_ramp = _ramp(snow if _condition == TuningData.Condition.ICE else water)


static func _palette(indices: Array[int]) -> PackedColorArray:
	var out := PackedColorArray()
	for i in indices:
		out.append(TopRacerPalette.color(i))
	return out


## Sorteio de uma cor da lista por partícula, sem misturar (gradiente constante).
static func _ramp(colors: PackedColorArray) -> Gradient:
	var g := Gradient.new()  # godot-ok: as cores vêm da paleta em código e mudam com o chão/clima
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	for i in colors.size():
		offsets.append(float(i) / colors.size())
	g.offsets = offsets
	g.colors = colors
	return g
