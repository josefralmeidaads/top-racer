class_name PlayerCarView
extends Node2D
## Carro do jogador visto de trás (ticket 04). Só lê o CarState do simulador: vira o
## sprite com o volante, acende a luz de freio, gira o pneu com a velocidade e solta o
## que sai dos pneus: fumaça branca (pneu cantando), areia, grama ou neve (fora da
## pista), água (asfalto molhado), pó de gelo (asfalto congelado) e faíscas (batida).
## O pé do carro fica na origem deste nó. Partículas só com cores da paleta (a troca de
## paleta do clima continua valendo para elas).

## Fases do pneu por segundo a cada km/h, e o máximo (acima disso piscaria demais).
@export var tread_hz_per_kmh: float = 0.09
@export var max_tread_hz: float = 18.0
## Volante a partir do qual o sprite mostra o carro virando.
@export var lean_steer: float = 0.3
## Velocidades mínimas: chão levantado fora da pista, água no molhado, pó no gelo.
@export var dirt_min_kmh: float = 8.0
@export var spray_min_kmh: float = 30.0
@export var ice_powder_min_kmh: float = 40.0
## Segundos rodando no asfalto até o pneu limpar a grama.
@export var dirty_time_s: float = 4.0
## Fumaça dos pneus depois de uma batida.
@export var crash_smoke_s: float = 0.35

var _car: CarState
var _ground: RoadTheme.Ground = RoadTheme.Ground.SAND
var _ground_debris := PackedColorArray()
var _condition: TuningData.Condition = TuningData.Condition.DRY
var _tread: float = 0.0
var _dirty_left_s: float = 0.0
var _crash_smoke_left_s: float = 0.0
## As cores do Dirt e do Spray precisam ser refeitas (chão ou clima mudou).
var _ramps_stale: bool = true

@onready var _body: Sprite2D = %Body
@onready var _smoke: CPUParticles2D = %TireSmoke
@onready var _dirt: CPUParticles2D = %Dirt
@onready var _spray: CPUParticles2D = %Spray
@onready var _sparks: CPUParticles2D = %Sparks


func _ready() -> void:
	# o pé do carro fica na origem, seja qual for o tamanho do quadro da folha
	_body.offset.y = -height() / 2.0
	_smoke.color_initial_ramp = _ramp(_palette([TopRacerPalette.WHITE, TopRacerPalette.GREY_LIGHT]))
	_sparks.color_initial_ramp = _ramp(_palette([TopRacerPalette.YELLOW, TopRacerPalette.ORANGE, TopRacerPalette.WHITE]))
	_update_ramps()


## Altura do carro na tela, em pixels (um quadro da folha).
func height() -> float:
	return float(_body.texture.get_height()) / _body.vframes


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
	_tread += minf(speed * tread_hz_per_kmh, max_tread_hz) * delta
	var ground := _ground_now()
	if _car.offroad and ground == RoadTheme.Ground.GRASS and speed > dirt_min_kmh:
		_dirty_left_s = dirty_time_s
	elif not _car.offroad and moving:
		_dirty_left_s = maxf(0.0, _dirty_left_s - delta)
	var lean := 0 if absf(_car.steer) < lean_steer else int(signf(_car.steer))
	var row := (1 if _car.braking else 0) + (2 if _dirty_left_s > 0.0 else 0)
	_body.frame_coords = Vector2i((lean + 1) * 2 + int(_tread) % 2, row)
	# trepida na areia/grama: 1 px para cima a cada fase do pneu
	_body.position.y = -1.0 if _car.offroad and moving and int(_tread) % 2 == 0 else 0.0
	_crash_smoke_left_s = maxf(0.0, _crash_smoke_left_s - delta)
	_smoke.emitting = _car.tire_squeal or _crash_smoke_left_s > 0.0
	if _ramps_stale:
		_update_ramps()
	_dirt.emitting = _car.offroad and speed > dirt_min_kmh
	var wet := _condition == TuningData.Condition.WET and speed > spray_min_kmh
	var ice := _condition == TuningData.Condition.ICE and speed > ice_powder_min_kmh
	_spray.emitting = not _car.offroad and (wet or ice)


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
