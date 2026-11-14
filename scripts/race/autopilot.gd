class_name Autopilot
extends RefCounted
## Piloto automático simples: acelera sempre, esterça para a linha `target_x` olhando a
## curva um pouco à frente, freia antes de curva fechada demais para a velocidade e queima
## nitro quando há reta longa adiante. Serve ao smoke da cena e aos clipes de revisão; a IA dos
## adversários (ticket 08) parte daqui. Ganhos no TuningData (ADR-0003).

## Linha lateral que o piloto segue.
var target_x: float = 0.0

var _track: TrackData
var _tuning: TuningData
var _input := CarInput.new()


func _init(track: TrackData, tuning: TuningData) -> void:
	_track = track
	_tuning = tuning


## Comando para o carro `car` (o mesmo CarInput a cada chamada).
func drive(car: CarState) -> CarInput:
	var look := _tuning.pilot_look_ahead_segments * TrackData.SEGMENT_LENGTH_M
	var ahead := _track.segments[_track.segment_index_at(car.track_z_m + look)]
	var s := car.speed_kmh / _tuning.centrifugal_ref_kmh
	var steer := _tuning.pilot_gain * (target_x - car.x) - _tuning.pilot_damping * car.lateral_speed
	steer += _tuning.pilot_anticipation * ahead.curve * s * s
	var far := _track.segments[_track.segment_index_at(car.track_z_m + _tuning.pilot_brake_ahead_segments * TrackData.SEGMENT_LENGTH_M)]
	_input.brake = absf(far.curve) * _tuning.pilot_anticipation * s * s > _tuning.pilot_brake_need
	_input.accelerate = not _input.brake
	_input.steer = clampf(steer, -1.0, 1.0)
	_input.nitro = car.nitros_left > 0 and not car.nitro_active and car.speed_kmh > _tuning.pilot_nitro_min_kmh and _clear_ahead(car)
	return _input


## Os próximos segmentos são quase retos (dá para queimar um nitro sem sair na curva).
func _clear_ahead(car: CarState) -> bool:
	var first := _track.segment_index_at(car.track_z_m)
	for k in _tuning.pilot_nitro_clear_segments:
		if absf(_track.segments[(first + k) % _track.segments.size()].curve) > _tuning.pilot_nitro_max_curve:
			return false
	return true
