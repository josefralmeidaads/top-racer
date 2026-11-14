class_name PitScene
extends Node2D
## Cena de pit vista de cima (ticket 07; análise §6): ocupa a metade de cima da tela enquanto o
## carro do jogador está no pit. Só lê o CarState: quem freia, reabastece e solta o carro é o
## simulador. Aqui o carro chega deslizando da esquerda até a marca STOP, para, o medidor
## enche e ele sai para a direita com a câmera acompanhando. A corrida cria a cena no
## `pit_entered` e a libera no `pit_exited`.
## Equipe de boxes (nossa): com o carro parado, dois mecânicos trocam os pneus de baixo, um
## abastece com a mangueira da bomba e outro troca a garrafa de nitro atrás do carro (só
## visual: o nitro não recarrega no pit). Fora disso ficam afastados, parados.

## Quadros da folha pit/crew.png.
const POSE_IDLE := 0
const POSE_GUN_A := 1
const POSE_GUN_B := 2
const POSE_HOSE := 3
const POSE_CARRY := 4
## Troca de pneu (s): parafusa, puxa o pneu, põe o novo, aperta, pausa; e até onde puxa (px).
const TIRE_CYCLE_S := 3.0
const TIRE_PULL_MAX_PX := 12.0
## Troca da garrafa de nitro (s): puxa a vazia, troca, empurra a cheia, pausa.
const BOTTLE_CYCLE_S := 3.4
const BOTTLE_PULL_MAX_PX := 14.0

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
## Sombra do carro em relação a ele (px).
@export var shadow_offset := Vector2(3, 3)
## Quanto a equipe se afasta do carro quando ele não está parado (px, para fora).
@export var crew_step_back_px: float = 6.0

## Tempo de trabalho da equipe neste pit (s): corre só com o carro parado reabastecendo.
var work_s: float = 0.0

var _car: CarState
var _tuning: TuningData
## Posição de trabalho de cada nó da equipe (a do .tscn) e para onde ele recua.
var _work_pos := {}

@onready var _world: Node2D = $World
@onready var _car_sprite: Sprite2D = $World/Car
@onready var _shadow: Sprite2D = $World/Shadow
@onready var _crew: Node2D = $World/Crew
@onready var _tire_rear: Sprite2D = $World/Crew/TireRear
@onready var _tire_front: Sprite2D = $World/Crew/TireFront
@onready var _tire_crew_rear: Sprite2D = $World/Crew/TireCrewRear
@onready var _tire_crew_front: Sprite2D = $World/Crew/TireCrewFront
@onready var _fueler: Sprite2D = $World/Crew/Fueler
@onready var _hose: Line2D = $World/Crew/Hose
@onready var _nitro_crew: Sprite2D = $World/Crew/NitroCrew
@onready var _bottle: Sprite2D = $World/Crew/NitroBottle
@onready var _gauge: TextureProgressBar = $FuelGauge


func _ready() -> void:
	for n: Node2D in [_tire_rear, _tire_front, _tire_crew_rear, _tire_crew_front, _fueler, _nitro_crew, _bottle]:
		_work_pos[n] = n.position


## Liga a cena ao carro (chamar depois de entrar na árvore).
func bind(car: CarState, tuning: TuningData, car_id: StringName) -> void:
	_car = car
	_tuning = tuning
	_car_sprite.texture = load("res://assets/sprites/pit/car_top_%s.png" % car_id)
	_update()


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


## Quanto o pneu está puxado para fora do carro (px) no instante `t` da troca.
static func tire_pull_px(t: float) -> float:
	var k := fposmod(t, TIRE_CYCLE_S)
	if k < 0.5 or k >= 2.1:
		return 0.0
	if k < 1.1:
		return TIRE_PULL_MAX_PX * (k - 0.5) / 0.6
	if k < 1.6:
		return TIRE_PULL_MAX_PX * (1.6 - k) / 0.5
	return 0.0


## Pose do mecânico do pneu no instante `t`.
static func tire_pose(t: float) -> int:
	var k := fposmod(t, TIRE_CYCLE_S)
	if k < 0.5 or (k >= 1.6 and k < 2.1):
		return POSE_GUN_A if int(k * 10.0) % 2 == 0 else POSE_GUN_B
	if k < 1.6:
		return POSE_CARRY
	return POSE_IDLE


## Quanto a garrafa de nitro está fora do carro (px), ou -1 quando ela não aparece.
static func bottle_pull_px(t: float) -> float:
	var k := fposmod(t, BOTTLE_CYCLE_S)
	if k < 0.8:
		return BOTTLE_PULL_MAX_PX * k / 0.8
	if k < 1.2:
		return BOTTLE_PULL_MAX_PX
	if k < 2.0:
		return BOTTLE_PULL_MAX_PX * (2.0 - k) / 0.8
	return -1.0


func _process(delta: float) -> void:
	if _car == null:
		return
	if _car.pit == CarState.Pit.REFUELING:
		work_s += delta
	_update()


func _update() -> void:
	var x := roundf(stop_x + car_offset_m(_car, _tuning) * px_per_m)
	_car_sprite.position = Vector2(x, lane_y)
	_shadow.position = _car_sprite.position + shadow_offset
	_world.position.x = -maxf(0.0, x - follow_x)
	_update_crew()
	var fraction := _car.fuel / _tuning.fuel_tank_units
	_gauge.value = fraction * 100.0
	_gauge.texture_progress = reserve_fill if fraction < reserve_fraction else fuel_fill


func _update_crew() -> void:
	var working := _car.pit == CarState.Pit.REFUELING
	for n: Node2D in _work_pos:
		var away: Vector2 = Vector2.ZERO if working else (_work_pos[n] - Vector2(stop_x, lane_y)).normalized() * crew_step_back_px
		n.position = (_work_pos[n] + away).round()
	var lag: Array[float] = [0.0, 0.3]
	var i := 0
	for pair: Array in [[_tire_crew_rear, _tire_rear], [_tire_crew_front, _tire_front]]:
		var t: float = work_s - lag[i]
		var pull := tire_pull_px(t) if working and t >= 0.0 else 0.0
		pair[0].frame = tire_pose(t) if working and t >= 0.0 else POSE_IDLE
		# o mecânico recua segurando o pneu na frente do corpo
		pair[0].position += Vector2(0.0, roundf(pull))
		pair[1].visible = pull > 0.0
		pair[1].position = _work_pos[pair[1]] + Vector2(0.0, roundf(pull))
		i += 1
	_fueler.frame = POSE_HOSE if working else POSE_IDLE
	_hose.visible = working
	if working:
		_hose.set_point_position(_hose.get_point_count() - 1, _fueler.position + Vector2(0, 7))
	var bottle := bottle_pull_px(work_s) if working else -1.0
	_bottle.visible = bottle >= 0.0
	_bottle.position = _work_pos[_bottle] - Vector2(roundf(maxf(bottle, 0.0)), 0.0)
	_nitro_crew.frame = POSE_CARRY if bottle >= 0.0 else POSE_IDLE
