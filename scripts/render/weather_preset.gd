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
## Cor de cada índice no carro do jogador (e no que sai dos pneus): o carro desce tons
## dentro da própria cor (o vermelho continua vermelho à noite), sem virar cinza.
@export var car_map := PackedInt32Array()
## Lanternas e faróis do carro acesos (noite, pista escura, chuva, tempestade).
@export var car_lights: bool = false
## Cor sob a luz de um poste (só usado com `lamp_pools`): mais clara que a noite, mais
## quente e mais baixa que o dia.
@export var lamp_map := PackedInt32Array()

## O que rola pela pista com o vento.
enum Roller { NONE, TUMBLEWEED, SNOW }

## Asfalto (seco, molhado ou gelo): muda a aderência no simulador.
@export var condition: TuningData.Condition = TuningData.Condition.DRY

## Comprimento das sombras dos objetos (1 = sol alto; a tarde, de sol baixo, estica).
@export var shadow_stretch: float = 1.0
## Densidade da chuva e dos respingos (1 = chuva; a tempestade é mais densa).
@export var rain_density: float = 1.0
@export_group("Efeitos")
@export var roller: Roller = Roller.NONE
@export var dust: bool = false
@export var heat_haze: bool = false
@export var rain: bool = false
@export var snow: bool = false
@export var lightning: bool = false
@export var headlights: bool = false
## Facho e círculo de luz embaixo das lâmpadas dos postes visíveis (cores de `lamp_map`).
@export var lamp_pools: bool = false
## Reflexos cintilando no asfalto molhado.
@export var wet_glints: bool = false
## Rajadas de vento mudando o ângulo da chuva.
@export var wind_gusts: bool = false
## Neve soprada rente ao chão.
@export var snow_drift: bool = false
