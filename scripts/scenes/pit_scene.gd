class_name PitScene
extends Node2D
## Cena de pit vista de cima (ticket 07; análise §6): ocupa a metade de cima da tela enquanto o
## carro do jogador está no pit. Só lê o CarState: quem freia, reabastece e solta o carro é o
## simulador. Aqui o carro chega deslizando da esquerda até a marca STOP, para, o medidor
## enche e ele sai para a direita com a câmera acompanhando. A corrida cria a cena no
## `pit_entered` e a libera no `pit_exited`.
## Equipe de boxes (nossa): a coreografia é `PitCrew` (troca dos pneus de baixo, combustível
## pela mangueira do galão, garrafa de nitro só visual). A equipe espera na calçada enquanto o
## carro chega, trabalha com ele parado e volta para a calçada quando ele sai.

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

## Tempo desde que o carro parou (s), só enquanto reabastece; e desde que começou a sair.
var work_s: float = 0.0
var leave_s: float = 0.0

var _car: CarState
var _tuning: TuningData

@onready var _world: Node2D = $World
@onready var _car_sprite: Sprite2D = $World/Car
@onready var _shadow: Sprite2D = $World/Shadow
@onready var _hose: Line2D = $World/Crew/Hose
@onready var _pulse: Sprite2D = $World/Crew/FuelPulse
@onready var _actors := {
	&"rear": $World/Crew/RearCrew, &"front": $World/Crew/FrontCrew,
	&"fueler": $World/Crew/Fueler, &"nitro": $World/Crew/NitroCrew,
}
@onready var _items := {
	&"tire_new_rear": $World/Crew/TireNewRear, &"tire_old_rear": $World/Crew/TireOldRear,
	&"tire_new_front": $World/Crew/TireNewFront, &"tire_old_front": $World/Crew/TireOldFront,
	&"nozzle": $World/Crew/Nozzle,
	&"bottle_new": $World/UnderCar/BottleNew, &"bottle_old": $World/UnderCar/BottleOld,
}
@onready var _gauge: TextureProgressBar = $FuelGauge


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


func _process(delta: float) -> void:
	if _car == null:
		return
	if _car.pit == CarState.Pit.REFUELING:
		work_s += delta
	elif _car.pit == CarState.Pit.LEAVING:
		leave_s += delta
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
	var stopped := _car.pit != CarState.Pit.ENTERING
	var e := PitCrew.state(work_s if stopped else -1.0, leave_s if _car.pit == CarState.Pit.LEAVING else -1.0)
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
	_car_sprite.frame = (0 if e.car_tires.rear else 1) + (0 if e.car_tires.front else 2)
	_hose.points = PackedVector2Array([origin + PitCrew.CAN_OUTLET, origin + e.items.nozzle.pos])
	_pulse.visible = e.flow >= 0.0 and _car.pit == CarState.Pit.REFUELING
	_pulse.position = (origin + PitCrew.CAN_OUTLET).lerp(origin + e.items.nozzle.pos, maxf(e.flow, 0.0)).round()
