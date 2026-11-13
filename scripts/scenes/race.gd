extends Node2D
## Cena da corrida, tela sempre dividida (ADR-0005): jogador em cima, rival embaixo.
## Ticket 03: ainda sem carro; as duas câmeras percorrem Las Vegas em velocidade fixa.

## Velocidade das câmeras enquanto não há carro.
@export var camera_speed_kmh: float = 180.0
## Onde a câmera de baixo (rival) começa: metros à frente e posição lateral.
@export var rival_lead_m: float = 30.0
@export var rival_x: float = -0.4

@onready var _top_viewport: SubViewport = $TopView/SubViewport
@onready var _bottom_viewport: SubViewport = $BottomView/SubViewport
@onready var _top: RoadView = $TopView/SubViewport/RoadView
@onready var _bottom: RoadView = $BottomView/SubViewport/RoadView


func _ready() -> void:
	var track := LasVegasTrack.build()
	_top.setup(track, _top_viewport.size)
	_bottom.camera.z_m = rival_lead_m
	_bottom.camera.x = rival_x
	_bottom.setup(track, _bottom_viewport.size, 2)


func _process(delta: float) -> void:
	var step := camera_speed_kmh / 3.6 * delta
	_top.camera.z_m += step
	_bottom.camera.z_m += step
