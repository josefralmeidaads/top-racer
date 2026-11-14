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
## Aderência da ficha (baixa < 1 < alta): divide a centrífuga e multiplica metade do
## esterço, junto com a condição do asfalto.
@export var grip: float = 1.0
## Força do freio (1,0 = TuningData.brake_kmh_s).
@export var brake_scale: float = 1.0
## Força do nitro (1,0 = TuningData.nitro_accel_kmh_s).
@export var nitro_scale: float = 1.0
## MANUAL: velocidade máxima da 1ª à 4ª deste carro (vazio = a do TuningData).
@export var manual_gear_top_kmh := PackedFloat32Array()
## Consumo acelerando a `TuningData.fuel_ref_kmh`, em unidades de tanque por segundo: é
## o "consumo medido acima de 150 km/h" da análise §5 (o vermelho, 210, esvazia o tanque
## em ~205 s). Em outra velocidade, o gasto escala com ela (gasto por metro constante).
@export var fuel_per_s_fast: float = 210.0
