class_name TuningData
extends Resource
## Fonte única dos números de tuning (ADR-0003). Valores iniciais: análise §5–§6.
## Cada ticket acrescenta aqui só os campos que usa, junto com o teste de tuning dele.
## Medidas laterais em meias larguras de pista (como `CarState.x`).

## Condição do asfalto (vem do clima): muda a aderência.
enum Condition { DRY, WET, ICE }
## Dificuldade do jogo (por enquanto muda só o câmbio do rival).
enum Difficulty { FACIL, NORMAL, DIFICIL }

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
## MANUAL: velocidade máxima da 1ª à 4ª (a 5ª vai até a máxima do carro). Acima das
## trocas do AUTO: quem segura a marcha ganha aceleração (não medido).
@export var manual_gear_top_kmh: PackedFloat32Array = PackedFloat32Array([62.0, 98.0, 128.0, 170.0])
## O AUTO reduz quando a velocidade cai esta folga abaixo do ponto em que subiu (não
## medido; achado no ticket 08: depois de uma batida o carro ficava na 5ª).
@export var auto_downshift_margin_kmh: float = 8.0
## Freio-motor ao reduzir acima do limite da marcha (não medido).
@export var engine_brake_kmh_s: float = 40.0

@export_group("Pedais")
## Não medidos no original (o mesmo vale para os outros números marcados "não medido"):
## escolhidos para frear de 220 a 0 em ~2 s.
@export var brake_kmh_s: float = 110.0
## Perda sem acelerar nem frear (não medido).
@export var coast_kmh_s: float = 18.0

@export_group("Direção e centrífuga")
## Deslocamento lateral com o volante todo, a partir de `steer_full_kmh`; abaixo disso
## cresce com a velocidade (parado, o carro não vai de lado).
@export var steer_rate: float = 1.9
@export var steer_full_kmh: float = 80.0
## A curva empurra para fora `centrifugal` × curva × (v / centrifugal_ref_kmh)², por
## segundo: sem esterçar, acima de ~150 km/h o carro sai pela tangente (análise §6).
@export var centrifugal: float = 0.55
@export var centrifugal_ref_kmh: float = 200.0
## O carro não passa disto para os lados.
@export var max_lateral: float = 3.5

@export_group("Fora da pista")
## Teto na areia, grama ou neve (análise §6: ~66 km/h; o carro não trava).
@export var offroad_top_kmh: float = 66.0
## Quão rápido o carro cai para o teto ao sair da pista (não medido).
@export var offroad_decel_kmh_s: float = 160.0
## Faixa do pit lane à direita do asfalto (a mesma largura que o render desenha).
@export var pit_lane_width: float = 0.6

@export_group("Colisão")
## Meia largura do carro.
@export var car_half_width: float = 0.18
## Objetos de beira que são obstáculo e a meia largura de cada um (o resto, como arbusto
## e rocha grande ao longe, o carro atravessa).
@export var solid_objects: Dictionary[StringName, float] = {
	&"cactus": 0.1, &"cactus_small": 0.08, &"cactus_barrel": 0.1, &"rock": 0.16,
	&"pole": 0.05, &"street_lamp": 0.05, &"curve_sign_left": 0.12, &"curve_sign_right": 0.12,
	&"pit_sign": 0.14, &"billboard_cola": 0.6, &"billboard_casino": 0.6, &"billboard_motel": 0.6,
	# Rio (pistas/06)
	&"palm_tall": 0.08, &"palm_short": 0.08, &"kiosk": 0.5, &"lifeguard_post": 0.34, &"newsstand": 0.4,
	&"seawall": 0.32, &"street_sign": 0.05, &"billboard_coco": 0.6, &"billboard_radio": 0.6,
}
## Velocidade que sobra ao bater num objeto de beira. Não medido: a análise §6 mediu
## 157 → 66 km/h (×0,42) na batida entre carros (ticket 08); como fora da pista o carro
## já está a ~66 km/h, o objeto tira menos.
@export var object_hit_speed_factor: float = 0.6
## Batida "de frente" (quase no mesmo x do objeto): o empurrão vai para dentro da pista.
@export var head_on_tolerance: float = 0.05
## Empurrão lateral: velocidade inicial, que cai a zero em `push_time_s` (~40 quadros).
@export var push_speed: float = 2.0
@export var push_time_s: float = 0.7

@export_group("Aderência")
## Por `Condition` (seco, molhado, gelo): divide a centrífuga, multiplica o freio e
## metade do esterço e da aceleração.
@export var grip: PackedFloat32Array = PackedFloat32Array([1.0, 0.8, 0.55])

@export_group("Pneu cantando")
## Arrancada: canta acelerando na 1ª abaixo disto.
@export var squeal_launch_kmh: float = 25.0
## Curva: canta quando a centrífuga passa disto (meias larguras/s) e o piloto esterça
## contra ela: curva 2,0 acima de ~150 km/h, curva 2,5 acima de ~130 km/h.
@export var squeal_centrifugal: float = 0.6
## Freada: canta freando acima disto.
@export var squeal_brake_kmh: float = 120.0


@export_group("Nitro")
## Por corrida (análise §6: N×3).
@export var nitro_count: int = 3
## Quanto dura, a aceleração e o teto enquanto queima: de 68 km/h chega a 215 em
## ~2,3 s no original; o rival chegou a ~265 km/h com nitro.
@export var nitro_duration_s: float = 2.4
@export var nitro_accel_kmh_s: float = 64.0
@export var nitro_top_kmh: float = 265.0
## O pneu canta no começo do nitro.
@export var nitro_squeal_s: float = 0.6
## Garrafas extras da corrida (decisão do usuário, 2026-11-14): cada uma recarrega os nitros
## numa parada no pit; ficam na mesa do box (cheias) até serem usadas.
@export var nitro_refills: int = 3

@export_group("Combustível")
## Tanque cheio, igual nos 4 carros (análise §5).
@export var fuel_tank_units: float = 43007.0
## Velocidade em que vale o consumo da ficha (`CarSpec.fuel_per_s_fast`): a de cruzeiro
## do carro de referência, que passa quase todo o tempo acima de 150 km/h nela. No original
## o gasto cresce quase em linha reta com a velocidade (telemetria: ~205 un/s a 170 km/h,
## ~260 a 210), então aqui ele é proporcional a ela (gasto por metro constante; parado não
## gasta). Alvo: o vermelho, a fundo, esvazia o tanque em ~205 s.
@export var fuel_ref_kmh: float = 220.0
## Pane seca: o carro perde isto por segundo até parar (análise §6: de ~226 a 0 em ~4 s).
@export var fuel_empty_decel_kmh_s: float = 56.0


@export_group("Pit stop")
## O carro entra no pit quando o centro dele passa disto, num segmento de pit (já dentro
## da faixa do pit lane, à direita do asfalto).
@export var pit_entry_x: float = 1.15
## Onde o carro fica dentro do pit lane (meio da faixa).
@export var pit_lane_x: float = 1.3
## Onde o carro volta à pista: na faixa da direita do asfalto (a cena de pit corta, o
## salto lateral não aparece).
@export var pit_return_x: float = 0.8
## Telemetria do original (t04, t06, t12): freia sozinho de ~185 a 0 em ~1,5 s,
## reabastece a ~3.840 un/s (cheio em ~11 s) e sai acelerando sozinho até ~151 km/h
## (~2,5 a 3 s) antes de voltar à pista. Dentro do pit não gasta combustível.
@export var pit_stop_decel_kmh_s: float = 120.0
@export var pit_refuel_per_s: float = 3840.0
@export var pit_exit_kmh: float = 151.0
@export var pit_exit_accel_kmh_s: float = 60.0
## Tempo parado até a equipe terminar de trocar a garrafa de nitro (a recarga só vale se o
## carro ficar até aqui; o mesmo tempo da coreografia, PitCrew).
@export var pit_nitro_swap_s: float = 2.1


@export_group("Piloto automático")
## Quanto o volante corrige por meia largura de distância da linha alvo.
@export var pilot_gain: float = 4.0
## Amortecimento pela velocidade lateral (meias larguras/s).
@export var pilot_damping: float = 0.25
## Antecipa a curva: volante = curva à frente × (v / centrifugal_ref_kmh)² × isto
## (≈ centrifugal / steer_rate: segura a curva sem erro no seco).
@export var pilot_anticipation: float = 0.29
@export var pilot_look_ahead_segments: int = 3
## Usa nitro acima desta velocidade quando os próximos segmentos são quase retos.
@export var pilot_nitro_min_kmh: float = 120.0
@export var pilot_nitro_clear_segments: int = 55
@export var pilot_nitro_max_curve: float = 0.3
## Freia quando a curva à frente (a `pilot_brake_ahead_segments`) pediria mais que
## `pilot_brake_need` de volante na velocidade atual.
@export var pilot_brake_ahead_segments: int = 12
@export var pilot_brake_need: float = 0.85


@export_group("Grid e batidas entre carros")
## Carros na corrida (análise §6: 20). O jogador larga em último e o rival ao lado dele.
@export var field_size: int = 20
## Grid em 2 colunas escalonadas (composição do original, só proporção): a coluna da
## direita fica `grid_stagger_m` à frente da esquerda; filas a cada `grid_row_gap_m`; a
## primeira fila `grid_front_m` atrás da linha.
@export var grid_row_gap_m: float = 6.0
@export var grid_stagger_m: float = 3.0
@export var grid_front_m: float = 2.0
@export var grid_columns_x := Vector2(-0.4, 0.4)
## Comprimento do carro para as batidas entre carros, eixo a eixo, medido na tela (pedido do
## usuário, 2026-11-17: batia "sem encostar"): a 2 m o pé do carro da frente chega ao teto do
## nosso; a 4 m (o valor antigo) ainda sobrava um vão de asfalto de ~12 px entre os dois.
@export var car_length_m: float = 2.0
## Batida por trás: quem bate fica com a velocidade do da frente mais esta fração da diferença
## (análise §6: 157 → 66 batendo num carro a ~60). Um toque leve tira só a diferença; antes
## qualquer toque tirava 58% (45 → 19 km/h encostando num carro a 43).
@export var car_hit_keep: float = 0.06
## Empurrão para os lados de uma batida por trás: cheio (`push_speed`) com esta diferença de
## velocidade; menor num toque, nunca abaixo de `car_hit_push_min` do cheio.
@export var car_hit_push_ref_kmh: float = 100.0
@export var car_hit_push_min: float = 0.15
## Batida de lado (lado a lado, as laterais se tocam): os dois perdem só um pouco e se empurram.
@export var car_side_speed_factor: float = 0.97
@export var car_side_push_speed: float = 0.8

@export_group("Pilotos IA e rival")
@export var difficulty: Difficulty = Difficulty.NORMAL
## Câmbio do rival por dificuldade (CarState.Gearbox: 0 AUTO, 1 MANUAL). No original ele
## usa o MANUAL (análise §6); no fácil, o AUTO (segura menos a marcha, acelera menos).
@export var rival_gearbox: Array[int] = [0, 1, 1]
## Piloto no MANUAL: sobe a marcha com a rotação neste ponto e reduz quando a velocidade
## cai abaixo desta fração do limite da marcha de baixo (depois de frear ou bater).
@export var ai_shift_up_rpm: float = 0.97
@export var ai_shift_down_ratio: float = 0.8
## Semente dos pilotos (linha, ruído, ritmo): a corrida se repete igual.
@export var ai_seed: int = 2026
## Ritmo (multiplica a velocidade máxima e a aceleração da ficha) de cada piloto IA,
## sorteado neste intervalo; o do rival fica acima de todos.
@export var ai_pace_range := Vector2(0.9, 0.975)
@export var rival_pace: float = 1.05
## Rubber-band leve do rival: até ±`rival_band_max` no ritmo, cheio a `rival_band_m` de
## distância do jogador (atrás acelera, à frente alivia).
@export var rival_band_max: float = 0.04
@export var rival_band_m: float = 400.0
## Rival: carro da ficha `jogador + isto` (o rival escolhe um carro diferente do seu).
@export var rival_car_offset: int = 2
## Linha lateral de cada piloto (sorteada em ±isto) e o ruído em volta dela (amplitude e
## frequências em Hz).
@export var ai_line_range: float = 0.55
@export var ai_line_noise: float = 0.15
@export var ai_line_noise_hz := Vector2(0.05, 0.2)
## Desvio: olha até `ai_avoid_ahead_m` à frente; desvia de quem estiver a menos de
## `ai_avoid_width` para o lado e que ele alcança em menos de `ai_avoid_ttc_s`, passando a
## `ai_pass_offset` dele; tira o pé se ainda estiver na mesma linha a menos de
## `ai_lift_gap_m`.
@export var ai_avoid_ahead_m: float = 30.0
@export var ai_avoid_width: float = 0.5
@export var ai_pass_offset: float = 0.55
@export var ai_avoid_ttc_s: float = 1.5
@export var ai_lift_gap_m: float = 7.0
## Freia se ainda estiver na mesma linha, mais rápido, a menos disto.
@export var ai_brake_gap_m: float = 5.5
## Na largada o piloto segura a coluna do grid e passa para a linha dele ao longo disto.
@export var ai_start_hold_s: float = 6.0
## Até onde o piloto vai para o lado (fora do pit).
@export var ai_max_x: float = 0.85
## Lado a lado: quem está a menos de `car_length_m + ai_side_window_m` para a frente ou para
## trás conta como "ao lado"; o piloto mira a pelo menos `ai_side_margin` da lateral dele.
@export var ai_side_window_m: float = 1.5
@export var ai_side_margin: float = 0.08
## Vai ao pit com o tanque abaixo desta fração; mira o pit lane quando ele começa a menos
## de `ai_pit_aim_ahead_m`.
@export var ai_pit_fuel_ratio: float = 0.2
@export var ai_pit_aim_ahead_m: float = 10.0
## Velocidade mínima para queimar nitro na reta, sorteada por piloto (uns usam cedo, outros
## só no embalo).
@export var ai_nitro_min_kmh := Vector2(120.0, 190.0)

@export_group("Pilotos")
## Nomes inventados (nenhum piloto real). O jogador, o rival e os 18 outros.
@export var player_name: String = "JOGADOR"
@export var rival_name: String = "MAX FAGULHA"
@export var ai_names: PackedStringArray = PackedStringArray([
	"BIA GRAXA", "JOCA BIELA", "NINA RAJADA", "TEO CROMADO", "LIA MIRAGEM", "RUI CASCALHO",
	"DORA NEBLINA", "VITO ASFALTO", "KIKA CENTELHA", "ZECA POEIRA", "LUNA DUNAS", "BETO TURBO",
	"IVO CHICANE", "MEL ZEBRA", "GUTO TURBINA", "SOL FAROL", "NICO VENTANIA", "ANA CURVA",
	"OTO MARCHA",
])


func gear_count() -> int:
	return gear_accel_kmh_s.size()


## Aceleração do carro de referência na marcha `gear` (1 a 5), em km/h/s.
func gear_accel(gear: int) -> float:
	return gear_accel_kmh_s[gear - 1]


## Velocidade em que o AUTO sai da marcha `gear` (1 a 4) para a seguinte.
func shift_up_speed(gear: int) -> float:
	return auto_shift_up_kmh[gear - 1]


## Velocidade máxima da marcha `gear` no MANUAL para o carro `spec` (as marchas da ficha
## dele, ou as daqui; a 5ª vai até a máxima do carro).
func manual_gear_top(gear: int, spec: CarSpec) -> float:
	var tops := spec.manual_gear_top_kmh if not spec.manual_gear_top_kmh.is_empty() else manual_gear_top_kmh
	return tops[gear - 1] if gear <= tops.size() else spec.top_speed_kmh


func grip_of(condition: Condition) -> float:
	return grip[condition]


## Gasto do carro `spec` acelerando a `speed_kmh`, em unidades de tanque por segundo.
func fuel_per_s(spec: CarSpec, speed_kmh: float) -> float:
	return spec.fuel_per_s_fast * maxf(speed_kmh, 0.0) / fuel_ref_kmh
