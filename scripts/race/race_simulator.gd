class_name RaceSimulator
extends RefCounted
## Simulador de corrida puro (ADR-0004): sem nós, passo fixo, testável headless.
## O carro do jogador numa pista (TrackData) ou numa reta sem fim, com direção, freio,
## centrífuga, teto fora da pista, batida em objetos de beira e câmbio AUTO/MANUAL; com
## `field_size` > 1 (ticket 08), o rival e os pilotos IA no grid (o jogador em último, o
## rival ao lado), dirigidos pelo próprio simulador (AiDriver), e as batidas entre carros.
## Números no TuningData (ADR-0003).

## Um carro bateu num objeto de beira (`kind` = RoadsideObject.kind) ou noutro carro
## (`kind` = CAR_HIT; os dois carros avisam).
signal collision(car_index: int, kind: StringName)
## O tanque de um carro zerou (pane seca): ele morre até parar.
signal fuel_empty(car_index: int)
## Um nitro acendeu (uma vez por garrafa); a cena usa para o game feel.
signal nitro_started(car_index: int)
## Um carro entrou no pit lane (o simulador passa a dirigi-lo) / voltou à pista.
signal pit_entered(car_index: int)
signal pit_exited(car_index: int)
## Um carro completou a volta `lap` (1, 2, 3...) em `lap_time_s`.
signal lap_completed(car_index: int, lap: int, lap_time_s: float)
## Um carro completou as voltas da corrida, chegando em `place` (1 = primeiro).
signal car_finished(car_index: int, place: int, time_s: float)
## A corrida acabou: o jogador completou as voltas (ou o rival chegou e o jogador parou
## sem combustível; análise §6).
signal race_finished()

const PLAYER_INDEX := 0
## O rival (metade de baixo da tela), quando há mais de um carro.
const RIVAL_INDEX := 1
const CAR_HIT := &"car"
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
## Força inicial do empurrão de cada carro (o empurrão cai dela até zero).
var _push_peak := PackedFloat32Array()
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
## Piloto de cada carro (nulo = o jogador) e se ele está dirigindo.
var _drivers: Array[AiDriver] = []
var _ai_on: Array[bool] = []
## Carros em ordem de lugar na pista (dando a volta), de trás para a frente, e a posição
## de cada carro nessa ordem; refeitos a cada passo.
var _ring := PackedInt32Array()
var _ring_pos := PackedInt32Array()
var _time_s: float = 0.0
var _idle := CarInput.new()
## Voltas da corrida (da pista), cronômetro (só corre depois do GO), carros esperando o GO,
## quantos já chegaram e se a corrida acabou.
var _laps: int = 0
var _race_time_s: float = 0.0
var _waiting: bool = false
var _finishers: int = 0
var _over: bool = false


## `track` nulo = reta sem fim e sem objetos. `field_size` > 1 põe o rival e os pilotos IA
## no grid, atrás da linha de largada; sozinho, o jogador larga na linha.
func _init(tuning: TuningData, player_car_index: int, track: TrackData = null, field_size: int = 1) -> void:
	_tuning = tuning
	_track = track
	_tick_s = 1.0 / float(tuning.tick_rate_hz)
	_laps = track.laps if track != null else 0
	_add_car(tuning.cars[player_car_index], tuning.player_name, 1.0, null)
	if field_size <= 1:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = tuning.ai_seed
	var rival_spec := tuning.cars[(player_car_index + tuning.rival_car_offset) % tuning.cars.size()]
	_add_car(rival_spec, tuning.rival_name, tuning.rival_pace, _new_driver(rng))
	_cars[RIVAL_INDEX].gearbox = tuning.rival_gearbox[tuning.difficulty] as CarState.Gearbox
	for i in range(2, field_size):
		var pace := rng.randf_range(tuning.ai_pace_range.x, tuning.ai_pace_range.y)
		var name := tuning.ai_names[(i - 2) % tuning.ai_names.size()]
		_add_car(tuning.cars[i % tuning.cars.size()], name, pace, _new_driver(rng))
	for i in field_size:
		_place_on_grid(_cars[i], _grid_slot(i, field_size))
		if _drivers[i] != null:
			_drivers[i].start_x = _cars[i].x


func _new_driver(rng: RandomNumberGenerator) -> AiDriver:
	return AiDriver.new(_track, _tuning, rng) if _track != null else null


func _add_car(spec: CarSpec, driver_name: String, pace: float, driver: AiDriver) -> void:
	var car := CarState.new()
	car.spec = spec
	car.driver_name = driver_name
	car.pace = pace
	car.nitros_left = _tuning.nitro_count
	car.fuel = _tuning.fuel_tank_units
	car.nitro_refills_left = _tuning.nitro_refills
	_cars.append(car)
	_drivers.append(driver)
	_ai_on.append(driver != null)
	_push_left_s.append(0.0)
	_push_peak.append(0.0)
	_gear_up_was.append(false)
	_gear_down_was.append(false)
	_nitro_was.append(false)
	_nitro_left_s.append(0.0)
	_nitro_on_s.append(0.0)
	_pit_accel_was.append(false)
	_pit_exit_z_m.append(0.0)
	_pit_stopped_s.append(0.0)


## Lugar no grid (0 = pole): o jogador em último, o rival logo à frente, os outros na ordem.
static func _grid_slot(index: int, field_size: int) -> int:
	if index == PLAYER_INDEX:
		return field_size - 1
	if index == RIVAL_INDEX:
		return field_size - 2
	return index - 2


## Duas colunas escalonadas: lugares pares na da direita (mais à frente), ímpares na da
## esquerda.
func _place_on_grid(car: CarState, slot: int) -> void:
	var row := slot / 2
	var left := slot % 2 == 1
	car.track_z_m = -_tuning.grid_front_m - row * _tuning.grid_row_gap_m - (_tuning.grid_stagger_m if left else 0.0)
	car.x = _tuning.grid_columns_x.x if left else _tuning.grid_columns_x.y
	car.snap_render()


## Avança o tempo real `dt_s` em passos fixos; o resto fica para a próxima chamada.
func step(dt_s: float, player_input: CarInput) -> void:
	if _waiting:
		return
	_accumulator_s += dt_s
	while _accumulator_s >= _tick_s - _STEP_EPSILON:
		_accumulator_s -= _tick_s
		_time_s += _tick_s
		_race_time_s += _tick_s
		_rubber_band()
		_sort_ring()
		for car in _cars:
			car.prev_track_z_m = car.track_z_m
			car.prev_x = car.x
		for i in _cars.size():
			_tick(i, _input_for(i, player_input))
		if _cars.size() > 1:
			_collide_cars()
		_count_laps()


## Quanto do próximo passo já passou (0..1): a cena desenha os carros entre o passo anterior e
## o atual (CarState.z_at/x_at), liso em qualquer monitor.
func render_alpha() -> float:
	return clampf(_accumulator_s / _tick_s, 0.0, 1.0)


## Segura todos os carros no grid (contagem antes da largada): nada anda, o cronômetro
## não corre.
func hold() -> void:
	_waiting = true


## Largada: os carros saem e o cronômetro começa.
func go() -> void:
	_waiting = false
	_accumulator_s = 0.0


func is_racing() -> bool:
	return not _waiting


## A corrida acabou (race_finished já foi emitido).
func is_finished() -> bool:
	return _over


## Tempo de corrida desde o GO, em segundos.
func race_time_s() -> float:
	return _race_time_s


func laps() -> int:
	return _laps


## Voltas que faltam para o carro `index` (0 depois de chegar).
func laps_left(index: int) -> int:
	return maxi(0, _laps - _cars[index].laps_done)


## Lugar do carro agora (1 = primeiro).
func place_of(index: int) -> int:
	return get_standings().find(index) + 1


## Voltas completas: cada passagem pela linha depois da largada (o grid fica atrás dela).
## Quem completa as voltas chega, na ordem em que cruza a linha.
func _count_laps() -> void:
	if _laps <= 0:
		return
	var lap_m := _track.length_m()
	for i in _cars.size():
		var car := _cars[i]
		if car.finished:
			continue
		var crossed := maxi(0, floori(car.track_z_m / lap_m))
		while car.laps_done < crossed and not car.finished:
			car.laps_done += 1
			var lap_time := _race_time_s - car.lap_start_s
			car.lap_start_s = _race_time_s
			if car.best_lap_s <= 0.0 or lap_time < car.best_lap_s:
				car.best_lap_s = lap_time
			if car.laps_done >= _laps:
				car.finished = true
				_finishers += 1
				car.place = _finishers
				car.finish_time_s = _race_time_s
			lap_completed.emit(i, car.laps_done, lap_time)
			if car.finished:
				car_finished.emit(i, car.place, car.finish_time_s)
	if _over:
		return
	var player := _cars[PLAYER_INDEX]
	var stranded := player.fuel <= 0.0 and player.speed_kmh <= 0.0
	var rival_done := _cars.size() > RIVAL_INDEX and _cars[RIVAL_INDEX].finished
	if player.finished or (stranded and rival_done):
		_over = true
		race_finished.emit()


func get_car_state(index: int) -> CarState:
	return _cars[index]


func car_count() -> int:
	return _cars.size()


## Índices dos carros do 1º ao último: quem já chegou, na ordem de chegada; depois quem
## andou mais na pista.
func get_standings() -> PackedInt32Array:
	var order: Array[int] = []
	for i in _cars.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var ca := _cars[a]
		var cb := _cars[b]
		if ca.finished != cb.finished:
			return ca.finished
		if ca.finished:
			return ca.place < cb.place
		return ca.track_z_m > cb.track_z_m or (ca.track_z_m == cb.track_z_m and a < b))
	return PackedInt32Array(order)


## O carro é dirigido pelo simulador (rival e pilotos IA).
func is_ai(index: int) -> bool:
	return _ai_on[index]


## Põe um piloto IA no carro `index` (o piloto automático do jogador nos clipes): segue a
## linha `line_x` sem ruído, desvia do pelotão e vai ao pit como os outros.
func drive_with_ai(index: int, line_x: float = 0.0) -> void:
	if _track == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _tuning.ai_seed + index
	var driver := AiDriver.new(_track, _tuning, rng)
	driver.line_x = line_x
	driver.noise_amp = 0.0
	driver.start_x = _cars[index].x
	driver.nitro_min_kmh = _tuning.pilot_nitro_min_kmh
	_drivers[index] = driver
	_ai_on[index] = true


## Liga ou desliga o piloto IA de um carro (desligado, o carro fica sem comando: testes).
func set_ai(index: int, on: bool) -> void:
	_ai_on[index] = on and _drivers[index] != null


func set_gearbox(index: int, gearbox: CarState.Gearbox) -> void:
	_cars[index].gearbox = gearbox


## Condição do asfalto (clima): muda a aderência de todos os carros.
func set_condition(condition: TuningData.Condition) -> void:
	_condition = condition
	_grip = _tuning.grip_of(condition)


func condition() -> TuningData.Condition:
	return _condition


func _input_for(index: int, player_input: CarInput) -> CarInput:
	if _ai_on[index]:
		var ahead := _car_ahead(index)
		var gap := _gap_m(_cars[index], _cars[ahead]) if ahead >= 0 else INF
		_drivers[index].alongside = alongside_of(index)
		return _drivers[index].drive(_cars[index], _cars[ahead] if ahead >= 0 else null, gap, _time_s)
	return player_input if index == PLAYER_INDEX else _idle


## O carro mais próximo à frente de `index`, na faixa dele (até `ai_avoid_ahead_m`); -1 se
## não há. Quem está no pit não conta.
func _car_ahead(index: int) -> int:
	var car := _cars[index]
	if car.pit != CarState.Pit.NONE:
		return -1
	var n := _ring.size()
	for k in range(1, n):
		var j := _ring[(_ring_pos[index] + k) % n]
		var other := _cars[j]
		if _gap_m(car, other) > _tuning.ai_avoid_ahead_m:
			return -1
		if other.pit == CarState.Pit.NONE and absf(other.x - car.x) < _tuning.ai_avoid_width:
			return j
	return -1


## O x do carro mais perto lado a lado à esquerda e à direita de `index` (NAN = ninguém): a
## menos de `car_length_m + ai_side_window_m` para a frente ou para trás. Quem está no pit
## não conta.
func alongside_of(index: int) -> Vector2:
	var car := _cars[index]
	var sides := Vector2(NAN, NAN)
	var window := _tuning.car_length_m + _tuning.ai_side_window_m
	var lap := _track.length_m() if _track != null else INF
	for j in _cars.size():
		var other := _cars[j]
		if j == index or other.pit != CarState.Pit.NONE:
			continue
		var g := _gap_m(car, other)
		if minf(absf(g), absf(lap - g)) >= window:
			continue
		if other.x < car.x and (is_nan(sides.x) or other.x > sides.x):
			sides.x = other.x
		elif other.x >= car.x and (is_nan(sides.y) or other.x < sides.y):
			sides.y = other.x
	return sides


## Distância de `a` até `b` andando para a frente (dando a volta na pista).
func _gap_m(a: CarState, b: CarState) -> float:
	if _track == null:
		return b.track_z_m - a.track_z_m
	return fposmod(b.track_z_m - a.track_z_m, _track.length_m())


func _lap_z(car: CarState) -> float:
	return fposmod(car.track_z_m, _track.length_m()) if _track != null else car.track_z_m


func _sort_ring() -> void:
	var n := _cars.size()
	if _ring.size() != n:
		_ring.resize(n)
		_ring_pos.resize(n)
	if n == 1:
		return
	var order: Array[int] = []
	for i in n:
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var za := _lap_z(_cars[a])
		var zb := _lap_z(_cars[b])
		return za < zb or (za == zb and a < b))
	for k in n:
		_ring[k] = order[k]
		_ring_pos[order[k]] = k


## Rubber-band leve: o rival ganha ritmo atrás do jogador e alivia muito à frente.
func _rubber_band() -> void:
	if _cars.size() <= RIVAL_INDEX or not _ai_on[RIVAL_INDEX]:
		return
	var gap := _cars[PLAYER_INDEX].track_z_m - _cars[RIVAL_INDEX].track_z_m
	_cars[RIVAL_INDEX].pace = _tuning.rival_pace + clampf(gap / _tuning.rival_band_m, -1.0, 1.0) * _tuning.rival_band_max


## Batidas entre carros (pedido do usuário, 2026-11-17): só quando as caixas dos dois se
## tocam (`car_length_m` eixo a eixo, `2 × car_half_width` de lado). Pela face em que entraram
## menos: por trás (a traseira do da frente) quem vem mais rápido fica na velocidade do da
## frente mais um resto (`car_hit_keep`; análise §6: 157 → 66) e os dois se empurram na
## medida da batida; de lado (lado a lado), os dois perdem pouco e se empurram para fora.
## Nunca um atravessa o outro: encostam (por trás, o de trás fica colado; de lado, cada um
## volta metade). Enquanto o empurrão de quem vem atrás dura, encostar não conta como outra
## batida (sem perder nem tremer de novo). Vale para todos os carros; fora quem está no pit.
func _collide_cars() -> void:
	var n := _ring.size()
	_sort_ring()
	var width := 2.0 * _tuning.car_half_width
	for k in n:
		var rear_i := _ring[k]
		var rear := _cars[rear_i]
		if rear.pit != CarState.Pit.NONE:
			continue
		for m in range(1, mini(4, n)):
			var front_i := _ring[(k + m) % n]
			var front := _cars[front_i]
			var dz := _gap_m(rear, front)
			if dz < 0.0 or dz >= _tuning.car_length_m:
				break
			var dx := absf(rear.x - front.x)
			if front.pit != CarState.Pit.NONE or dx >= width:
				continue
			var away := signf(rear.x - front.x)
			if away == 0.0:
				away = -1.0 if rear.x > 0.0 else 1.0
			var counts := _push_left_s[rear_i] <= 0.0
			var from_behind := _hit_from_behind(rear, front, dz, dx, width)
			if from_behind:
				var closing := rear.speed_kmh - front.speed_kmh
				if closing <= 0.0:
					continue
				rear.track_z_m -= _tuning.car_length_m - dz
				if not counts:
					rear.speed_kmh = front.speed_kmh
					continue
				rear.speed_kmh = front.speed_kmh + closing * _tuning.car_hit_keep
				var push := _tuning.push_speed * clampf(closing / _tuning.car_hit_push_ref_kmh, _tuning.car_hit_push_min, 1.0)
				_start_push(rear_i, away * push)
				_start_push(front_i, -away * push)
			else:
				var half := (width - dx) / 2.0
				rear.x += away * half
				front.x -= away * half
				if not counts:
					continue
				rear.speed_kmh *= _tuning.car_side_speed_factor
				front.speed_kmh *= _tuning.car_side_speed_factor
				_start_push(rear_i, away * _tuning.car_side_push_speed)
				_start_push(front_i, -away * _tuning.car_side_push_speed)
			collision.emit(rear_i, CAR_HIT)
			collision.emit(front_i, CAR_HIT)
			break


## Por qual face o de trás entrou na caixa do da frente: pela posição de antes do passo (já
## estavam lado a lado de frente = entrou por trás; já estavam emparelhados = entrou de lado).
## Entrando na diagonal, decide a face em que entrou menos. Só as frações erravam numa batida
## forte de quina: com 140 km/h de diferença o carro entra ~0,65 m num passo.
func _hit_from_behind(rear: CarState, front: CarState, dz: float, dx: float, width: float) -> bool:
	var was_in_line := absf(rear.prev_x - front.prev_x) < width
	var was_alongside := front.prev_track_z_m - rear.prev_track_z_m < _tuning.car_length_m
	if was_in_line != was_alongside:
		return was_in_line
	return (_tuning.car_length_m - dz) / _tuning.car_length_m < (width - dx) / width


## Começa um empurrão para o lado (`speed` em meias-pistas/s, com sinal) que se desfaz em
## `push_time_s`; enquanto dura, o carro não bate de novo.
func _start_push(index: int, speed: float) -> void:
	_cars[index].push = speed
	_push_peak[index] = absf(speed)
	_push_left_s[index] = _tuning.push_time_s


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
	var top := car.spec.top_speed_kmh * car.pace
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
			var accel := _tuning.gear_accel(car.gear) * car.spec.accel_scale * car.pace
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
		# reduz depois de perder velocidade (batida, freada), com folga para não ficar trocando
		while car.gear > 1 and car.speed_kmh < _tuning.shift_up_speed(car.gear - 1) - _tuning.auto_downshift_margin_kmh:
			car.gear -= 1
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
		nitro_started.emit(index)
	_nitro_was[index] = input.nitro
	if car.nitro_active:
		_nitro_left_s[index] -= _tick_s
		_nitro_on_s[index] += _tick_s
		car.nitro_active = _nitro_left_s[index] > 0.0


## Gasta combustível acelerando (proporcional à velocidade, vezes o consumo da pista,
## `TrackData.fuel_burn_scale`); ao zerar, avisa uma vez e
## apaga o nitro: o motor morreu.
func _burn_fuel(index: int, car: CarState, input: CarInput) -> void:
	if not _has_fuel(car) or not input.accelerate or input.brake:
		return
	var scale := _track.fuel_burn_scale if _track != null else 1.0
	car.fuel = maxf(0.0, car.fuel - _tuning.fuel_per_s(car.spec, car.speed_kmh) * scale * _tick_s)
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
			# sai com o tanque cheio e a garrafa trocada (se havia troca), ou se o piloto
			# soltar e apertar o acelerador antes
			if (car.fuel >= _tuning.fuel_tank_units and not _nitro_swap_pending(car)) or pressed:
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


## A equipe ainda vai trocar a garrafa nesta parada (falta nitro e sobra garrafa na mesa).
func _nitro_swap_pending(car: CarState) -> bool:
	return not car.pit_nitro_swapped and car.nitro_refills_left > 0 and car.nitros_left < _tuning.nitro_count


## A equipe troca a garrafa de nitro (uma por parada) se faltar nitro e sobrar garrafa na
## mesa; vale quando a troca termina, com o carro ainda parado.
func _swap_nitro(index: int, car: CarState) -> void:
	if not _nitro_swap_pending(car):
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
		_start_push(index, away * _tuning.push_speed)
		collision.emit(index, obj.kind)
		return


## O empurrão cai em linha reta até zero em push_time_s.
func _update_push(index: int, car: CarState) -> void:
	if _push_left_s[index] <= 0.0:
		return
	_push_left_s[index] = maxf(0.0, _push_left_s[index] - _tick_s)
	car.push = signf(car.push) * _push_peak[index] * _push_left_s[index] / _tuning.push_time_s


func _squeals(car: CarState, input: CarInput, drift: float) -> bool:
	if car.offroad:
		return false
	var launch := input.accelerate and car.gear == 1 and car.speed_kmh < _tuning.squeal_launch_kmh
	var cornering := absf(drift) > _tuning.squeal_centrifugal and input.steer * drift < 0.0
	var hard_brake := input.brake and car.speed_kmh > _tuning.squeal_brake_kmh
	return launch or cornering or hard_brake


func _segment_at(track_z_m: float) -> SegmentData:
	return _track.segments[_track.segment_index_at(track_z_m)]
