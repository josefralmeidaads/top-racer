class_name Autopilot
extends RefCounted
## Piloto automático simples: acelera sempre e esterça para a linha `target_x`, olhando a
## curva um pouco à frente. Serve ao smoke da cena e aos clipes de revisão; a IA dos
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
	_input.accelerate = true
	_input.steer = clampf(steer, -1.0, 1.0)
	return _input
