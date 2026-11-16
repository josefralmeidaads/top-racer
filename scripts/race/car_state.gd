class_name CarState
extends RefCounted
## Estado de um carro dentro do simulador. As cenas só leem.

enum Gearbox { AUTO, MANUAL }
## Pit stop: fora dele; entrando (freia sozinho até parar); reabastecendo; saindo
## (acelera sozinho até voltar à pista).
enum Pit { NONE, ENTERING, REFUELING, LEAVING }

var spec: CarSpec
## Nome do piloto (inventado; o do jogador vem do TuningData).
var driver_name: String = ""
## Ritmo: multiplica a velocidade máxima e a aceleração da ficha (1 = o carro como é; os
## pilotos IA ficam um pouco abaixo, o rival acima deles, com rubber-band).
var pace: float = 1.0
var gearbox: Gearbox = Gearbox.AUTO
var speed_kmh: float = 0.0
## Marcha atual, de 1 a 5.
var gear: int = 1
## Rotação do motor de 0 (marcha lenta) a 1 (limite da marcha).
var rpm: float = 0.0
## Distância percorrida na pista, em metros.
var track_z_m: float = 0.0
## Posição lateral em meias larguras de pista: -1 borda esquerda, +1 borda direita.
var x: float = 0.0
## Posição no passo anterior do simulador: a cena desenha entre ela e a atual (z_at/x_at),
## senão a câmera anda aos solavancos num monitor que não é 60 Hz.
var prev_track_z_m: float = 0.0
var prev_x: float = 0.0
## Quanto o carro anda de lado (meias larguras/s): volante + centrífuga + empurrão.
var lateral_speed: float = 0.0
## Fora do asfalto (e fora da faixa do pit): velocidade limitada.
var offroad: bool = false
## O que o piloto fez neste passo (a cena desenha o carro virando e a luz de freio).
var steer: float = 0.0
var braking: bool = false
var accelerating: bool = false
## Pneu cantando: arrancada, curva com G forte ou freada forte (fumaça branca).
var tire_squeal: bool = false
## Nitros que sobram nesta corrida e se um está queimando agora.
var nitros_left: int = 0
var nitro_active: bool = false
## Garrafas de nitro cheias que sobram na mesa do box e se a desta parada já foi trocada.
var nitro_refills_left: int = 0
var pit_nitro_swapped: bool = false
## Combustível no tanque, em unidades (cheio = TuningData.fuel_tank_units; 0 = pane seca).
var fuel: float = 0.0
## Fase do pit stop (enquanto não é NONE, o simulador dirige o carro).
var pit: Pit = Pit.NONE
## Empurrão lateral de uma batida, em meias larguras por segundo (0 = nenhum).
var push: float = 0.0

## Voltas completas (a passagem pela linha na largada não conta), quando começou a volta
## atual (s de corrida) e a melhor volta (0 = nenhuma ainda).
var laps_done: int = 0
var lap_start_s: float = 0.0
var best_lap_s: float = 0.0
## Completou as voltas: em que lugar chegou (1 = primeiro) e com que tempo de corrida.
var finished: bool = false
var place: int = 0
var finish_time_s: float = 0.0


## Distância desenhada: entre o passo anterior e o atual (`alpha` = RaceSimulator.render_alpha).
func z_at(alpha: float) -> float:
	return lerpf(prev_track_z_m, track_z_m, alpha)


## Posição lateral desenhada (ver z_at).
func x_at(alpha: float) -> float:
	return lerpf(prev_x, x, alpha)


## O carro foi posto num lugar (grid, pit, teste): sem interpolar a partir de onde estava.
func snap_render() -> void:
	prev_track_z_m = track_z_m
	prev_x = x
