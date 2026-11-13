class_name TuningData
extends Resource
## Fonte única dos números de tuning (ADR-0003). Valores iniciais: análise §5–§6.
## Mudou um alvo de design? Mude aqui e no teste de tuning correspondente.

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

@export_group("Regras de corrida (próximos tickets)")
@export var off_road_max_kmh: float = 66.0
@export var fuel_tank_units: float = 43007.0
@export var refuel_units_per_s: float = 3840.0
@export var fuel_empty_stop_s: float = 4.0
@export var nitro_per_race: int = 3
@export var collision_push_frames: int = 40
@export var laps_default: int = 3
@export var points_table: PackedInt32Array = PackedInt32Array([20, 15, 12, 10, 8, 6, 4, 3, 2, 1])
@export var qualify_max_position: int = 5


func gear_count() -> int:
	return gear_accel_kmh_s.size()
