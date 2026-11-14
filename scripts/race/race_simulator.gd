class_name RaceSimulator
extends RefCounted
## Simulador de corrida puro (ADR-0004): sem nós, passo fixo, testável headless.
## Por enquanto: o carro do jogador numa pista (TrackData) ou numa reta sem fim, com
## direção, freio, centrífuga, teto fora da pista, batida em objetos de beira e câmbio
## AUTO/MANUAL. Números no TuningData (ADR-0003).

## Um carro bateu num objeto de beira (`kind` = RoadsideObject.kind).
signal collision(car_index: int, kind: StringName)
## O tanque de um carro zerou (pane seca): ele morre até parar.
signal fuel_empty(car_index: int)
## Um carro entrou no pit lane (o simulador passa a dirigi-lo) / voltou à pista.
signal pit_entered(car_index: int)
signal pit_exited(car_index: int)

const PLAYER_INDEX := 0
const KMH_TO_MS := 1.0 / 3.6
const _STEP_EPSILON := 1e-6

var _tuning: TuningData
var _track: TrackData
var _cars: Array[CarState] = []
var _tick_s: float
var _accumulator_s: float = 0.0
var _grip: float = 1.0
var _condition: TuningData.Condition = TuningData.Condition.DRY
## Tempo que falta do empurrão de cada carro (enquanto dura, não bate de novo).
var _push_left_s: PackedFloat32Array = PackedFloat32Array()
## Botões do câmbio no passo anterior, por carro: troca só na borda (apertou).
var _gear_up_was: Array[bool] = []
var _gear_down_was: Array[bool] = []
var _nitro_was: Array[bool] = []
## Tempo de nitro que resta e quanto já queimou, por carro.
var _nitro_left_s := PackedFloat32Array()
var _nitro_on_s := PackedFloat32Array()
## Acelerador no passo anterior, por carro, dentro do pit (sair antes = soltar e apertar).
var _pit_accel_was: Array[bool] = []
## Onde o carro volta à pista (fim do pit lane, na volta em que entrou), por carro.
var _pit_exit_z_m := PackedFloat32Array()
## Tempo parado no pit nesta parada, por carro.
var _pit_stopped_s := PackedFloat32Array()


## `track` nulo = reta sem fim e sem objetos.
func _init(tuning: TuningData, player_car_index: int, track: TrackData = null) -> void:
	_tuning = tuning
	_track = track
	_tick_s = 1.0 / float(tuning.tick_rate_hz)
	var player := CarState.new()
	player.spec = tuning.cars[player_car_index]
	player.nitros_left = tuning.nitro_count
	player.fuel = tuning.fuel_tank_units
	player.nitro_refills_left = tuning.nitro_refills
	_cars.append(player)
	_push_left_s.append(0.0)
	_gear_up_was.append(false)
	_gear_down_was.append(false)
	_nitro_was.append(false)
	_nitro_left_s.append(0.0)
	_nitro_on_s.append(0.0)
	_pit_accel_was.append(false)
	_pit_exit_z_m.append(0.0)
	_pit_stopped_s.append(0.0)


## Avança o tempo real `dt_s` em passos fixos; o resto fica para a próxima chamada.
func step(dt_s: float, player_input: CarInput) -> void:
	_accumulator_s += dt_s
	while _accumulator_s >= _tick_s - _STEP_EPSILON:
		_accumulator_s -= _tick_s
		_tick(PLAYER_INDEX, player_input)


func get_car_state(index: int) -> CarState:
	return _cars[index]


func set_gearbox(index: int, gearbox: CarState.Gearbox) -> void:
	_cars[index].gearbox = gearbox


## Condição do asfalto (clima): muda a aderência de todos os carros.
func set_condition(condition: TuningData.Condition) -> void:
	_condition = condition
	_grip = _tuning.grip_of(condition)


func condition() -> TuningData.Condition:
	return _condition


func _tick(index: int, input: CarInput) -> void:
	var car := _cars[index]
	if car.pit != CarState.Pit.NONE:
		_pit_stop(index, car, input)
		return
	var curve := _segment_at(car.track_z_m).curve if _track != null else 0.0
	_shift(index, car, input)
	_nitro(index, car, input)
	_longitudinal(car, input)
	_burn_fuel(index, car, input)
	var drift := _centrifugal(car, curve)
	var steer_rate := _tuning.steer_rate * minf(1.0, car.speed_kmh / _tuning.steer_full_kmh) * _half_grip(car)
	car.lateral_speed = input.steer * steer_rate + drift + car.push
	car.x += car.lateral_speed * _tick_s
	car.x = clampf(car.x, -_tuning.max_lateral, _tuning.max_lateral)
	_update_push(index, car)
	car.track_z_m += car.speed_kmh * KMH_TO_MS * _tick_s
	car.offroad = _is_offroad(car)
	_collide(index, car)
	_enter_pit(index, car, input)
	car.rpm = clampf(car.speed_kmh / _gear_top(car), 0.0, 1.0)
	car.steer = input.steer
	car.braking = input.brake
	car.accelerating = input.accelerate and _has_fuel(car)
	car.tire_squeal = _squeals(car, input, drift) or (car.nitro_active and _nitro_on_s[index] < _tuning.nitro_squeal_s and not car.offroad)


## Acelerar, frear, soltar, teto fora da pista e limite da marcha (MANUAL).
func _longitudinal(car: CarState, input: CarInput) -> void:
	var top := car.spec.top_speed_kmh
	if car.gearbox == CarState.Gearbox.MANUAL:
		top = minf(top, _gear_top(car))
	if car.nitro_active:
		top = _tuning.nitro_top_kmh
	if car.offroad:
		top = minf(top, _tuning.offroad_top_kmh)
	if input.brake:
		car.speed_kmh -= _tuning.brake_kmh_s * car.spec.brake_scale * _grip * _tick_s
	elif input.accelerate and _has_fuel(car):
		if car.speed_kmh < top:
			var accel := _tuning.gear_accel(car.gear) * car.spec.accel_scale
			if car.nitro_active:
				accel = maxf(accel, _tuning.nitro_accel_kmh_s * car.spec.nitro_scale)
			accel *= _half_grip(car)
			car.speed_kmh = minf(car.speed_kmh + accel * _tick_s, top)
	elif _has_fuel(car):
		car.speed_kmh -= _tuning.coast_kmh_s * _tick_s
	else:
		car.speed_kmh -= _tuning.fuel_empty_decel_kmh_s * _tick_s
	if car.speed_kmh > top:
		var decel := _tuning.offroad_decel_kmh_s if car.offroad else _tuning.engine_brake_kmh_s
		car.speed_kmh = maxf(top, car.speed_kmh - decel * _tick_s)
	car.speed_kmh = maxf(car.speed_kmh, 0.0)


func _shift(index: int, car: CarState, input: CarInput) -> void:
	if car.gearbox == CarState.Gearbox.AUTO:
		while car.gear < _tuning.gear_count() and car.speed_kmh >= _tuning.shift_up_speed(car.gear):
			car.gear += 1
	else:
		if input.gear_up and not _gear_up_was[index]:
			car.gear = mini(car.gear + 1, _tuning.gear_count())
		if input.gear_down and not _gear_down_was[index]:
			car.gear = maxi(car.gear - 1, 1)
	_gear_up_was[index] = input.gear_up
	_gear_down_was[index] = input.gear_down


## Aciona um nitro na borda do botão (se sobrar e nenhum estiver queimando) e o apaga
## quando o tempo acaba.
func _nitro(index: int, car: CarState, input: CarInput) -> void:
	if input.nitro and not _nitro_was[index] and car.nitros_left > 0 and not car.nitro_active and _has_fuel(car):
		car.nitros_left -= 1
		car.nitro_active = true
		_nitro_left_s[index] = _tuning.nitro_duration_s
		_nitro_on_s[index] = 0.0
	_nitro_was[index] = input.nitro
	if car.nitro_active:
		_nitro_left_s[index] -= _tick_s
		_nitro_on_s[index] += _tick_s
		car.nitro_active = _nitro_left_s[index] > 0.0


## Gasta combustível acelerando (proporcional à velocidade); ao zerar, avisa uma vez e
## apaga o nitro: o motor morreu.
func _burn_fuel(index: int, car: CarState, input: CarInput) -> void:
	if not _has_fuel(car) or not input.accelerate or input.brake:
		return
	car.fuel = maxf(0.0, car.fuel - _tuning.fuel_per_s(car.spec, car.speed_kmh) * _tick_s)
	if not _has_fuel(car):
		car.nitro_active = false
		_nitro_left_s[index] = 0.0
		fuel_empty.emit(index)


func _has_fuel(car: CarState) -> bool:
	return car.fuel > 0.0


## Entra no pit quando o carro está na faixa do pit lane: a partir daí o simulador o
## dirige (`_pit_stop`).
func _enter_pit(index: int, car: CarState, input: CarInput) -> void:
	if _track == null or _track.pit_exit_segment < 0 or car.x <= _tuning.pit_entry_x:
		return
	if _segment_at(car.track_z_m).surface != SegmentData.Surface.PIT:
		return
	car.pit = CarState.Pit.ENTERING
	car.pit_nitro_swapped = false
	_pit_stopped_s[index] = 0.0
	car.nitro_active = false
	_nitro_left_s[index] = 0.0
	_pit_accel_was[index] = input.accelerate
	var lap_m := _track.length_m()
	var exit_z := floorf(car.track_z_m / lap_m) * lap_m + (_track.pit_exit_segment + 1) * TrackData.SEGMENT_LENGTH_M
	_pit_exit_z_m[index] = exit_z if exit_z > car.track_z_m else exit_z + lap_m
	pit_entered.emit(index)


## Dentro do pit: freia até parar, reabastece até encher (ou até o piloto soltar e apertar o
## acelerador de novo), acelera até a velocidade de saída e volta à pista no fim do pit
## lane. Volante, freio e nitro não agem (no MANUAL, os botões de marcha sim); não gasta
## combustível.
func _pit_stop(index: int, car: CarState, input: CarInput) -> void:
	var pressed := input.accelerate and not _pit_accel_was[index]
	_pit_accel_was[index] = input.accelerate
	match car.pit:
		CarState.Pit.ENTERING:
			car.speed_kmh = maxf(0.0, car.speed_kmh - _tuning.pit_stop_decel_kmh_s * _tick_s)
			if car.speed_kmh == 0.0:
				car.pit = CarState.Pit.REFUELING
		CarState.Pit.REFUELING:
			_pit_stopped_s[index] += _tick_s
			_swap_nitro(index, car)
			car.fuel = minf(_tuning.fuel_tank_units, car.fuel + _tuning.pit_refuel_per_s * _tick_s)
			if car.fuel >= _tuning.fuel_tank_units or pressed:
				car.pit = CarState.Pit.LEAVING
		CarState.Pit.LEAVING:
			car.speed_kmh = minf(_tuning.pit_exit_kmh, car.speed_kmh + _tuning.pit_exit_accel_kmh_s * _tick_s)
	car.track_z_m = minf(car.track_z_m + car.speed_kmh * KMH_TO_MS * _tick_s, _pit_exit_z_m[index])
	if car.pit == CarState.Pit.LEAVING and car.speed_kmh >= _tuning.pit_exit_kmh:
		car.track_z_m = _pit_exit_z_m[index]
		car.pit = CarState.Pit.NONE
		pit_exited.emit(index)
	car.x = _tuning.pit_lane_x if car.pit != CarState.Pit.NONE else _tuning.pit_return_x
	car.lateral_speed = 0.0
	car.push = 0.0
	car.offroad = false
	_shift(index, car, input)
	car.rpm = clampf(car.speed_kmh / _gear_top(car), 0.0, 1.0)
	car.steer = 0.0
	car.braking = false
	car.accelerating = car.pit == CarState.Pit.LEAVING
	car.tire_squeal = car.pit == CarState.Pit.ENTERING


## A equipe troca a garrafa de nitro (uma por parada) se faltar nitro e sobrar garrafa na
## mesa; vale quando a troca termina, com o carro ainda parado.
func _swap_nitro(index: int, car: CarState) -> void:
	if car.pit_nitro_swapped or car.nitro_refills_left <= 0 or car.nitros_left >= _tuning.nitro_count:
		return
	if _pit_stopped_s[index] >= _tuning.pit_nitro_swap_s:
		car.nitros_left = _tuning.nitro_count
		car.nitro_refills_left -= 1
		car.pit_nitro_swapped = true


## Velocidade em que a rotação chega ao máximo na marcha atual.
func _gear_top(car: CarState) -> float:
	if car.gearbox == CarState.Gearbox.MANUAL:
		return _tuning.manual_gear_top(car.gear, car.spec)
	if car.gear < _tuning.gear_count():
		return _tuning.shift_up_speed(car.gear)
	return car.spec.top_speed_kmh


## Deslocamento lateral por segundo que a curva impõe (para fora da curva).
func _centrifugal(car: CarState, curve: float) -> float:
	var s := car.speed_kmh / _tuning.centrifugal_ref_kmh
	return -curve * _tuning.centrifugal * s * s / (_grip * car.spec.grip)


## Metade do efeito da aderência (asfalto × ficha do carro): esterço e aceleração.
func _half_grip(car: CarState) -> float:
	return 0.5 + 0.5 * _grip * car.spec.grip


func _is_offroad(car: CarState) -> bool:
	var right := 1.0
	if _track != null and _segment_at(car.track_z_m).surface == SegmentData.Surface.PIT:
		right += _tuning.pit_lane_width
	return car.x < -1.0 or car.x > right


func _collide(index: int, car: CarState) -> void:
	if _track == null or _push_left_s[index] > 0.0:
		return
	for obj in _segment_at(car.track_z_m).objects:
		var half: float = _tuning.solid_objects.get(obj.kind, -1.0)
		if half < 0.0:
			continue
		var dx := car.x - obj.offset
		if absf(dx) >= half + _tuning.car_half_width:
			continue
		car.speed_kmh *= _tuning.object_hit_speed_factor
		# para longe do objeto; de frente (quase no mesmo x), para dentro da pista
		var away := signf(dx) if absf(dx) > _tuning.head_on_tolerance else -signf(obj.offset)
		car.push = away * _tuning.push_speed
		_push_left_s[index] = _tuning.push_time_s
		collision.emit(index, obj.kind)
		return


## O empurrão cai em linha reta até zero em push_time_s.
func _update_push(index: int, car: CarState) -> void:
	if _push_left_s[index] <= 0.0:
		return
	_push_left_s[index] = maxf(0.0, _push_left_s[index] - _tick_s)
	car.push = signf(car.push) * _tuning.push_speed * _push_left_s[index] / _tuning.push_time_s


func _squeals(car: CarState, input: CarInput, drift: float) -> bool:
	if car.offroad:
		return false
	var launch := input.accelerate and car.gear == 1 and car.speed_kmh < _tuning.squeal_launch_kmh
	var cornering := absf(drift) > _tuning.squeal_centrifugal and input.steer * drift < 0.0
	var hard_brake := input.brake and car.speed_kmh > _tuning.squeal_brake_kmh
	return launch or cornering or hard_brake


func _segment_at(track_z_m: float) -> SegmentData:
	return _track.segments[_track.segment_index_at(track_z_m)]
