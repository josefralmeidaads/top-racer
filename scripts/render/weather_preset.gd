class_name WeatherPreset
extends Resource
## Um clima da pista. A cena é desenhada sempre com as mesmas cores da paleta; no fim,
## a tela de cada metade troca cada cor pela do clima (troca de paleta, como nos
## cartuchos de 16 bits). Os mapas guardam, para cada índice da TopRacerPalette, o
## índice da cor que aparece. Gerado por tools/art/make_weathers.gd.

@export var display_name: String = ""
## Cor de cada índice neste clima.
@export var palette_map := PackedInt32Array()
## Cor dentro do facho dos faróis (só usado com `headlights`).
@export var lit_map := PackedInt32Array()
## Cor durante o clarão de um raio (só usado com `lightning`).
@export var flash_map := PackedInt32Array()

@export_group("Efeitos")
@export var tumbleweeds: bool = false
@export var dust: bool = false
@export var heat_haze: bool = false
@export var rain: bool = false
@export var snow: bool = false
@export var lightning: bool = false
@export var headlights: bool = false
