class_name RoadCamera
extends RefCounted
## Câmera de uma metade da tela: onde ela está na pista.

## Distância percorrida na pista, em metros (pode passar do comprimento da volta).
var z_m: float = 0.0
## Posição lateral em meias larguras de pista: -1 borda esquerda, +1 borda direita.
var x: float = 0.0
