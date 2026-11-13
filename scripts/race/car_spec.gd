class_name CarSpec
extends Resource
## Ficha de um carro na simulação (análise §5). Cada ticket acrescenta aqui só o
## campo que passa a usar, junto com o teste de tuning dele (ADR-0003).

@export var id: StringName = &""
@export var display_name: String = ""
## Velocidade máxima sem nitro, em km/h. Provisório: a análise só mediu
## ~215–220 km/h no geral, não por carro; segue a ordem da ficha.
@export var top_speed_kmh: float = 220.0
## Multiplica a aceleração de todas as marchas (1,0 = carro de referência).
## Calibrado como 2,98 s / (0–100 medido do carro).
@export var accel_scale: float = 1.0
