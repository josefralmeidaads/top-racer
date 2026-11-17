class_name AiDriver
extends RefCounted
## Piloto IA (ticket 08): parte do Autopilot e acrescenta a linha lateral própria com ruído,
## o desvio de quem está à frente, o nitro só acima da velocidade dele e a ida ao pit
## com pouco combustível. Puro (ADR-0004): o simulador diz quem está à frente; os números
## ficam no TuningData (ADR-0003).

## Linha lateral preferida e o ruído em volta dela.
var line_x: float = 0.0
var noise_amp: float = 0.0
var noise_hz: float = 0.1
var noise_phase: float = 0.0
## Só queima nitro acima disto (km/h).
var nitro_min_kmh: float = 150.0
## Carros lado a lado à esquerda e à direita (o x deles; NAN = ninguém), que o simulador
## preenche antes de cada comando: o piloto não esterça para cima deles (pedido do usuário,
## 2026-11-17: as IAs raspavam a lateral umas das outras voltando para a linha).
var alongside := Vector2(NAN, NAN)
## Coluna do grid: na largada o piloto segura a coluna e só aos poucos vai para a linha dele
## (sem cruzar o pelotão).
var start_x: float = 0.0

var _tuning: TuningData
var _track: TrackData
var _pilot: Autopilot
## Botões do câmbio no comando anterior: o piloto aperta e solta (o simulador troca na borda).
var _up_was := false
var _down_was := false


## `rng` sorteia a personalidade do piloto (linha, ruído, nitro).
func _init(track: TrackData, tuning: TuningData, rng: RandomNumberGenerator) -> void:
	_track = track
	_tuning = tuning
	_pilot = Autopilot.new(track, tuning)
	line_x = rng.randf_range(-tuning.ai_line_range, tuning.ai_line_range)
	noise_amp = rng.randf_range(0.0, tuning.ai_line_noise)
	noise_hz = rng.randf_range(tuning.ai_line_noise_hz.x, tuning.ai_line_noise_hz.y)
	noise_phase = rng.randf() * TAU
	nitro_min_kmh = rng.randf_range(tuning.ai_nitro_min_kmh.x, tuning.ai_nitro_min_kmh.y)


## Comando para `car` no instante `time_s`. `ahead` é o carro mais próximo à frente na
## mesma faixa (ou nulo) e `gap_m` a distância até ele.
func drive(car: CarState, ahead: CarState, gap_m: float, time_s: float) -> CarInput:
	if car.pit != CarState.Pit.NONE:
		# no pit o simulador dirige; o pé fica no acelerador (não sai antes de encher)
		var input := _pilot.drive(car)
		input.accelerate = true
		input.brake = false
		input.nitro = false
		return input
	var low_fuel := car.fuel < _tuning.fuel_tank_units * _tuning.ai_pit_fuel_ratio
	var pitting := wants_pit(car)
	var blend := smoothstep(0.0, _tuning.ai_start_hold_s, time_s)
	var target := lerpf(start_x, line_x + noise_amp * sin(TAU * noise_hz * time_s + noise_phase), blend)
	var lift := false
	var brake := false
	if pitting:
		target = _tuning.pit_lane_x
	elif ahead != null:
		# só desvia de quem ele vai alcançar logo (na largada o pelotão anda junto e
		# ninguém troca de coluna); quase encostando na mesma linha, tira o pé ou freia
		var closing_ms := (car.speed_kmh - ahead.speed_kmh) / 3.6
		var room_m := gap_m - _tuning.car_length_m
		var same_line := absf(car.x - ahead.x) < 2.0 * _tuning.car_half_width + 0.05
		if closing_ms > 0.0 and room_m < closing_ms * _tuning.ai_avoid_ttc_s:
			var pass_x := pass_line(car.x, ahead.x)
			if not is_nan(pass_x):
				target = pass_x
		lift = same_line and closing_ms > 0.0 and gap_m < _tuning.ai_lift_gap_m
		brake = lift and gap_m < _tuning.ai_brake_gap_m
	if not pitting:
		target = clampf(target, -_tuning.ai_max_x, _tuning.ai_max_x)
		var room := 2.0 * _tuning.car_half_width + _tuning.ai_side_margin
		if not is_nan(alongside.y) and alongside.y > car.x:
			target = minf(target, maxf(car.x, alongside.y - room))
		if not is_nan(alongside.x) and alongside.x < car.x:
			target = maxf(target, minf(car.x, alongside.x + room))
	_pilot.target_x = target
	var input := _pilot.drive(car)
	if lift or brake:
		input.accelerate = false
	if brake:
		input.brake = true
	_shift(car, input)
	# nitro só com a faixa livre à frente (não dispara dentro do pelotão) e sem precisar de
	# pit (não chega embalado demais ao pit lane)
	input.nitro = input.nitro and not low_fuel and ahead == null and car.speed_kmh >= nitro_min_kmh
	return input


## No MANUAL: sobe no limite da rotação e reduz quando ficou lento para a marcha (aperta e
## solta o botão, um passo de cada vez). No AUTO os botões não fazem nada.
func _shift(car: CarState, input: CarInput) -> void:
	var up := false
	var down := false
	if car.gearbox == CarState.Gearbox.MANUAL:
		up = input.accelerate and car.gear < _tuning.gear_count() and car.rpm >= _tuning.ai_shift_up_rpm
		down = car.gear > 1 and car.speed_kmh < _tuning.manual_gear_top(car.gear - 1, car.spec) * _tuning.ai_shift_down_ratio
	input.gear_up = up and not _up_was
	input.gear_down = down and not _down_was and not input.gear_up
	_up_was = input.gear_up
	_down_was = input.gear_down


## Com pouco combustível e o pit lane logo à frente (ou já nele): mira a faixa do pit.
func wants_pit(car: CarState) -> bool:
	if _track.pit_entry_segment < 0 or car.fuel >= _tuning.fuel_tank_units * _tuning.ai_pit_fuel_ratio:
		return false
	var here := _track.segments[_track.segment_index_at(car.track_z_m)].surface
	var soon := _track.segments[_track.segment_index_at(car.track_z_m + _tuning.ai_pit_aim_ahead_m)].surface
	return here == SegmentData.Surface.PIT or soon == SegmentData.Surface.PIT


## Linha para passar um carro em `ahead_x` estando em `x`: do lado mais perto que caiba na
## pista. NAN se ele não está na frente (lado a lado o bastante para não atrapalhar).
func pass_line(x: float, ahead_x: float) -> float:
	if absf(ahead_x - x) >= _tuning.ai_avoid_width:
		return NAN
	var left := ahead_x - _tuning.ai_pass_offset
	var right := ahead_x + _tuning.ai_pass_offset
	var left_ok := left >= -_tuning.ai_max_x
	var right_ok := right <= _tuning.ai_max_x
	if left_ok and right_ok:
		return left if x <= ahead_x else right
	return left if left_ok else right
