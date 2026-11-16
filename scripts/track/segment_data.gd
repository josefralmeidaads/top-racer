class_name SegmentData
extends Resource
## Um segmento da pista (comprimento fixo: TrackData.SEGMENT_LENGTH_M).

enum Surface {
	ROAD,
	## Segmento com a faixa do pit lane à direita do asfalto.
	PIT,
}

## Deslocamento lateral acumulado por segmento no render (+ = curva à direita).
@export var curve: float = 0.0
## Altura do chão na borda de longe do segmento, em metros. A borda de perto
## tem a altura do segmento anterior (a do último segmento, para o segmento 0).
@export var elevation_m: float = 0.0
@export var surface: Surface = Surface.ROAD
## Trecho coberto (túnel): sem luz do céu, o carro liga farol e lanternas lá dentro.
@export var tunnel: bool = false
## Orla à esquerda (pistas/06): calçadão de ondas depois da zebra e areia até o mar.
@export var seafront: bool = false
@export var objects: Array[RoadsideObject] = []
