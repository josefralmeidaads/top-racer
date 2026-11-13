class_name BackdropLayer
extends Resource
## Uma camada do fundo (céu, nuvens, serras...). A RoadView empilha as camadas do tema
## na ordem da lista, cada uma com o pé encostado no horizonte e repetindo na horizontal.

@export var texture: Texture2D
## Quanto a camada desliza nas curvas, em fração do deslocamento do horizonte
## (0 = parada, 1 = acompanha as serras mais próximas).
@export_range(0.0, 1.0) var scroll_factor: float = 1.0
## Deslizamento próprio, em px por segundo (nuvens com vento). Positivo = para a esquerda.
@export var drift_px_s: float = 0.0
## Pixels acima do horizonte onde fica o pé da camada (nuvens flutuam acima das serras).
@export var lift_px: int = 0
