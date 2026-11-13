class_name RaceSimulator
extends RefCounted
## Simulador de corrida puro (ADR-0004): sem nós, passo fixo, testável headless.
## Por enquanto: 1 carro do jogador numa pista reta, câmbio AUTO.

const PLAYER_INDEX := 0
const KMH_TO_MS := 1.0 / 3.6
const _STEP_EPSILON := 1e-6

var _tuning: TuningData
var _cars: Array[CarState] = []
var _tick_s: float
var _accumulator_s: float = 0.0


func _init(tuning: TuningData, player_car_index: int) -> void:
	_tuning = tuning
	_tick_s = 1.0 / float(tuning.tick_rate_hz)
	var player := CarState.new()
	player.spec = tuning.cars[player_car_index]
	_cars.append(player)


## Avança o tempo real `dt_s` em passos fixos; o resto fica para a próxima chamada.
func step(dt_s: float, player_input: CarInput) -> void:
	_accumulator_s += dt_s
	while _accumulator_s >= _tick_s - _STEP_EPSILON:
		_accumulator_s -= _tick_s
		_tick(player_input)


func get_car_state(index: int) -> CarState:
	return _cars[index]


func _tick(player_input: CarInput) -> void:
	var car := _cars[PLAYER_INDEX]
	if player_input.accelerate:
		var accel := _tuning.gear_accel(car.gear) * car.spec.accel_scale
		car.speed_kmh = minf(car.speed_kmh + accel * _tick_s, car.spec.top_speed_kmh)
	_auto_shift(car)
	car.track_z_m += car.speed_kmh * KMH_TO_MS * _tick_s


func _auto_shift(car: CarState) -> void:
	while car.gear < _tuning.gear_count() and car.speed_kmh >= _tuning.shift_up_speed(car.gear):
		car.gear += 1
