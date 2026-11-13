class_name TuningData
extends Resource
## Fonte única dos números de tuning (ADR-0003). Valores iniciais: análise §5–§6.
## Cada ticket acrescenta aqui só os campos que usa, junto com o teste de tuning dele.

@export var tick_rate_hz: int = 60

@export_group("Carros")
@export var cars: Array[CarSpec] = []
## Carro usado como referência nos alvos de tuning (o vermelho, 0–100 em 2,98 s).
@export var reference_car_index: int = 0

@export_group("Câmbio")
## Aceleração do carro de referência em cada uma das 5 marchas, em km/h por segundo.
@export var gear_accel_kmh_s: PackedFloat32Array = PackedFloat32Array([50.0, 33.0, 26.0, 18.0, 10.0])
## Velocidades em que o câmbio AUTO sobe de marcha (1→2, 2→3, 3→4, 4→5).
@export var auto_shift_up_kmh: PackedFloat32Array = PackedFloat32Array([40.0, 77.0, 96.0, 130.0])


func gear_count() -> int:
	return gear_accel_kmh_s.size()


## Aceleração do carro de referência na marcha `gear` (1 a 5), em km/h/s.
func gear_accel(gear: int) -> float:
	return gear_accel_kmh_s[gear - 1]


## Velocidade em que o AUTO sai da marcha `gear` (1 a 4) para a seguinte.
func shift_up_speed(gear: int) -> float:
	return auto_shift_up_kmh[gear - 1]
