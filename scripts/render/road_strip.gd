class_name RoadStrip
extends RefCounted
## Um segmento visível já projetado na tela. Reaproveitado entre quadros.

## Índice do segmento na TrackData.
var index: int = 0
## Borda de perto e de longe: x = centro da pista, y = linha da tela,
## z = meia largura do asfalto em pixels.
var near := Vector3.ZERO
var far := Vector3.ZERO
## Pixels por metro na borda de perto (escala dos objetos do segmento).
var near_scale: float = 0.0
## Linha da tela abaixo da qual este segmento está coberto pela pista da frente.
var clip_y: float = 0.0
## Posição na pista (metros desde a linha de chegada) das bordas de perto e de longe,
## para o grão andar junto com o chão.
var near_z_m: float = 0.0
var far_z_m: float = 0.0
