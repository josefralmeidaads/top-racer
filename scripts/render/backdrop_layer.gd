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
## Panorama (pistas/05): em vez de deslizar com as curvas, a camada dá uma volta inteira por
## volta da pista (Panorama): a coluna da textura no meio da tela é a do giro acumulado até a
## câmera, e os marcos aparecem sempre no mesmo trecho.
@export var panorama: bool = false
## Colunas (na textura) dos marcos desenhados nesta camada, por nome (ex.: &"cristo"). Dados
## do gerador, para os testes e para a luz dos marcos à noite.
@export var landmarks: Dictionary[StringName, int] = {}
## Linha (na textura) do pé de cada marco que acende à noite (o Cristo), para o desenho aceso
## (RoadTheme.landmark_lights) ficar alinhado pixel a pixel.
@export var landmark_rows: Dictionary[StringName, int] = {}
## Cabos de bondinho (pistas/07i): cada um é a linha do cabo em pixels da textura, da estação
## de baixo para a de cima; a RoadView põe uma CablewayView com os bondinhos andando.
@export var cableways: Array[PackedVector2Array] = []
