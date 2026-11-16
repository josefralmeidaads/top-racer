class_name TrackDef
extends Resource
## Ficha de uma pista (pistas/01): reúne o que muda de uma pista para outra — o construtor
## do traçado (script com `static func build() -> TrackData`), o tema (cores da pista e do
## chão, fundo em camadas, objetos de beira com os tamanhos prontos: os compartilhados e os
## adendos da localidade) e os climas escolhidos para ela, na ordem do F2.
## Fichas em resources/tracks/<id>.tres; o catálogo é o TrackCatalog.

@export var id: StringName = &""
@export var display_name: String = ""
@export var country: String = ""
## Script do traçado, com `static func build() -> TrackData`.
@export var builder: Script
@export var theme: RoadTheme
## Climas desta pista, na ordem da troca (F2); o primeiro é o da largada.
@export var weathers: Array[WeatherPreset] = []
## Luz dentro dos túneis desta pista.
@export var tunnel_lighting: WeatherPreset


func build() -> TrackData:
	return builder.call(&"build")
