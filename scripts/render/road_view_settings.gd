class_name RoadViewSettings
extends Resource
## Parâmetros da câmera e do desenho da pista pseudo-3D (ADR-0001). Só visual:
## números que mudam o jogo (centrífuga, teto fora da pista...) ficam no TuningData.

## Campo de visão horizontal da câmera.
@export_range(30.0, 150.0) var fov_deg: float = 100.0
## Altura da câmera acima do chão.
@export var camera_height_m: float = 3.5
## Meia largura do asfalto. `RoadCamera.x` e o offset dos objetos são medidos nela.
@export var road_half_width_m: float = 5.0
## Quantos segmentos à frente são projetados (5 m cada).
@export var draw_segments: int = 120
## Altura do horizonte, como fração da altura da área de jogo.
@export_range(0.1, 0.9) var horizon_ratio: float = 0.4
## Metros de deslocamento lateral por unidade de `SegmentData.curve` e por segmento.
@export var curve_m_per_unit: float = 0.5
## Plano de corte: o que está mais perto que isto não é projetado.
@export var near_m: float = 0.5
## Segmentos por tom de asfalto e de zebra (alternância que dá a sensação de velocidade).
@export var rumble_segments: int = 1
## Faixas de rolamento (as linhas tracejadas ficam entre elas).
@export var lane_count: int = 3
## Largura da zebra e da linha central, em meias larguras de pista.
@export var rumble_width: float = 0.12
@export var lane_line_width: float = 0.025
## Faixa do pit lane à direita (largura, em meias larguras de pista).
@export var pit_lane_width: float = 0.6
## O fundo desliza `sky_scroll_px_per_m` × curva × metros andados (camada do horizonte);
## o céu, mais distante, desliza só `sky_layer_factor` disso.
@export var sky_scroll_px_per_m: float = 0.6
@export_range(0.0, 1.0) var sky_layer_factor: float = 0.3
## Escala dos sprites arredondada para múltiplos disto (pixel art nítido).
@export var sprite_scale_step: float = 0.125


## Distância focal normalizada: 1 / tan(fov/2).
func camera_depth() -> float:
	return 1.0 / tan(deg_to_rad(fov_deg) / 2.0)
