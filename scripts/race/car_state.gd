class_name CarState
extends RefCounted
## Estado de um carro dentro do simulador. As cenas só leem.

var spec: CarSpec
var speed_kmh: float = 0.0
## Marcha atual, de 1 a 5.
var gear: int = 1
## Distância percorrida na pista, em metros.
var track_z_m: float = 0.0
