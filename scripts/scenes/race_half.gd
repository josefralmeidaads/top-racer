class_name RaceHalf
extends RefCounted
## Uma metade da tela da corrida (ADR-0005): a câmera atrás de um carro (o jogador em cima,
## o rival embaixo), o carro grande dele, a luz do túnel e a cena de pit quando ele para.
## A cena da corrida é dona das duas; esta só guarda o que é de cada metade.

var viewport: SubViewport
var view: RoadView
var car_view: PlayerCarView
## Índice do carro no simulador e o estado dele.
var index: int
var car: CarState
## Quanto o carro desliza na tela para o lado em que anda (px).
var slide_px: float = 0.0
## A câmera desta metade está dentro de um túnel.
var in_tunnel: bool = false
## Cena de pit vista de cima (só enquanto o carro está no pit).
var pit_view: PitScene
## Tremida da câmera desta metade (game feel: batidas e nitro) e a câmera que ela move.
var shake := CameraShake.new()
var camera: Camera2D


func _init(sub_viewport: SubViewport, road_view: RoadView, view_of_car: PlayerCarView, car_index: int) -> void:
	viewport = sub_viewport
	view = road_view
	car_view = view_of_car
	index = car_index
