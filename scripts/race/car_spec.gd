class_name CarSpec
extends Resource
## Ficha de um carro (análise §5). Os números "de catálogo" são só para a tela
## de escolha; os que movem o carro são calibrados pela telemetria (ADR-0003).

@export var id: StringName = &""
@export var display_name: String = ""

@export_group("Catálogo (só exibição)")
@export var catalog_top_speed_kmh: float = 0.0
@export var catalog_0_100_s: float = 0.0
@export_enum("baixa", "média", "alta") var catalog_grip: int = 1
@export_enum("baixo", "médio", "alto") var catalog_consumption: int = 1

@export_group("Simulação")
## Velocidade máxima sem nitro, em km/h.
@export var top_speed_kmh: float = 220.0
## Multiplica a aceleração de todas as marchas (1,0 = carro de referência).
@export var accel_scale: float = 1.0
## Consumo medido acima de 150 km/h, em unidades de combustível por segundo.
@export var fuel_use_fast_per_s: float = 0.0
