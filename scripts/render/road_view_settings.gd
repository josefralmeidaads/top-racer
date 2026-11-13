class_name RoadViewSettings
extends Resource
## Parâmetros da câmera e do desenho da pista pseudo-3D (ADR-0001). Só visual:
## números que mudam o jogo (centrífuga, teto fora da pista...) ficam no TuningData.

## Campo de visão horizontal da câmera.
@export_range(30.0, 150.0) var fov_deg: float = 100.0
## Altura da câmera acima do chão. Com a meia largura de 5 m, dá a mesma abertura da
## pista que a referência de Las Vegas: ~3,6 px de largura a mais por linha abaixo do
## horizonte (108 px na linha 60, 180 px na 80, tela cheia no pé).
@export var camera_height_m: float = 2.8
## Meia largura do asfalto. `RoadCamera.x` e o offset dos objetos são medidos nela.
@export var road_half_width_m: float = 5.0
## Quantos segmentos à frente são projetados (5 m cada).
@export var draw_segments: int = 120
## Altura do horizonte, como fração da altura da área de jogo. Na referência o
## horizonte fica na linha ~30 de 112: muito chão, faixa fina de céu e serras.
@export_range(0.1, 0.9) var horizon_ratio: float = 0.27
## Metros de deslocamento lateral por unidade de `SegmentData.curve` e por segmento.
@export var curve_m_per_unit: float = 0.5
## Plano de corte: o que está mais perto que isto não é projetado.
@export var near_m: float = 0.5
## Comprimento de cada listra de tom (chão, asfalto e zebra), em metros no mundo: a
## alternância que dá a sensação de velocidade. Na referência gravada, ~2,5 m por tom.
@export var stripe_length_m: float = 2.5
## Faixas de rolamento (as linhas tracejadas ficam entre elas).
@export var lane_count: int = 3
## Largura da zebra e da linha central, em meias larguras de pista.
@export var rumble_width: float = 0.08
@export var lane_line_width: float = 0.03
## Faixa do pit lane à direita (largura, em meias larguras de pista).
@export var pit_lane_width: float = 0.6
## O fundo desliza `sky_scroll_px_per_m` × curva × metros andados; cada camada do tema
## multiplica isso pelo seu `scroll_factor`.
@export var sky_scroll_px_per_m: float = 0.6
## Tamanhos fixos dos sprites, como os tamanhos pré-desenhados dos cartuchos de 16 bits:
## a escala calculada desce para o degrau anterior (os saltos de tamanho ficam visíveis).
@export var sprite_scales: PackedFloat32Array = PackedFloat32Array([
	0.125, 0.1875, 0.25, 0.3125, 0.375, 0.4375, 0.5, 0.625, 0.75, 0.875,
	1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0, 4.0])


## Distância focal normalizada: 1 / tan(fov/2).
func camera_depth() -> float:
	return 1.0 / tan(deg_to_rad(fov_deg) / 2.0)


## Escala do sprite: o maior degrau de `sprite_scales` que não passa de `scale`
## (o menor degrau, se `scale` for menor que todos).
func snap_sprite_scale(scale: float) -> float:
	var best := sprite_scales[0]
	for s in sprite_scales:
		if s <= scale + 0.0001:
			best = s
	return best
