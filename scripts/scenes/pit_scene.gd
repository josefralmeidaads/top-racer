class_name PitScene
extends Node2D
## Cena de pit vista de cima (ticket 07; análise §6): ocupa a metade de cima da tela enquanto o
## carro do jogador está no pit. Só lê o CarState: quem freia, reabastece e solta o carro é o
## simulador. Aqui o carro chega deslizando da esquerda até a marca STOP, para, o medidor
## enche e ele sai para a direita com a câmera acompanhando. A corrida cria a cena no
## `pit_entered` e a libera no `pit_exited`.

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

var _car: CarState
var _tuning: TuningData

@onready var _world: Node2D = $World
@onready var _car_sprite: Sprite2D = $World/Car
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


func _process(_delta: float) -> void:
	if _car != null:
		_update()


func _update() -> void:
	var x := roundf(stop_x + car_offset_m(_car, _tuning) * px_per_m)
	_car_sprite.position = Vector2(x, lane_y)
	_world.position.x = -maxf(0.0, x - follow_x)
	var fraction := _car.fuel / _tuning.fuel_tank_units
	_gauge.value = fraction * 100.0
	_gauge.texture_progress = reserve_fill if fraction < reserve_fraction else fuel_fill
