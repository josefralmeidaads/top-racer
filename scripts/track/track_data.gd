class_name TrackData
extends Resource
## Pista descrita como dados (ADR-0001): lista de segmentos de tamanho fixo.
## A volta fecha: depois do último segmento vem o segmento 0 (linha de chegada).

const SEGMENT_LENGTH_M := 5.0

@export var display_name: String = ""
@export var country: String = ""
@export var theme: StringName = &""
@export var laps: int = 3
@export var segments: Array[SegmentData] = []
## Primeiro e último segmento do pit lane (inclusive), ou -1 se não há pit.
@export var pit_entry_segment: int = -1
@export var pit_exit_segment: int = -1
## Consumo de combustível por metro nesta pista, relativo ao da ficha do carro (1 = Las
## Vegas). Calibra o tanque para o número de voltas que ele aguenta (pit obrigatório nas
## pistas longas, como no original).
@export var fuel_burn_scale: float = 1.0


func length_m() -> float:
	return segments.size() * SEGMENT_LENGTH_M


## Índice do segmento que contém a distância `track_z_m`, dando a volta na linha.
func segment_index_at(track_z_m: float) -> int:
	return posmod(floori(track_z_m / SEGMENT_LENGTH_M), segments.size())


## A distância `track_z_m` fica dentro de um túnel (dando a volta na linha).
func is_tunnel_at(track_z_m: float) -> bool:
	return segments[segment_index_at(track_z_m)].tunnel


## Marca como túnel do segmento `first` ao `last`, inclusive.
func mark_tunnel(first: int, last: int) -> void:
	for i in range(first, last + 1):
		segments[posmod(i, segments.size())].tunnel = true


## Começo de curva: o segmento `index` curva e o anterior era reta ou curvava
## para o outro lado (contracurva colada).
func is_curve_start(index: int) -> bool:
	var curve := segments[index].curve
	var before := segments[posmod(index - 1, segments.size())].curve
	return curve != 0.0 and signf(curve) != signf(before)
