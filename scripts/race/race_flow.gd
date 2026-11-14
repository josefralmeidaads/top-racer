class_name RaceFlow
extends RefCounted
@warning_ignore_start("integer_division")
## Roteiro da corrida (ticket 09), puro: tela de local → sobrevoo da câmera até o grid →
## grid parado → 3, 2, 1 → GO! → corrida → chegada (a câmera segue alguns segundos) → fim.
## Ordem e ritmo como no original (emulador, 2026-11-14; só o comportamento: local ~10 s,
## sobrevoo ~2 s, grid com 3-2-1 de ~1 s cada, ~4 s entre a chegada e o resultado); a tela
## de local aqui é mais curta e se pula com o acelerador. A cena lê a fase e o aviso.

## A contagem terminou: os carros podem sair (RaceSimulator.go).
signal started()
## A corrida acabou de vez (depois da chegada): hora do resultado.
signal over()

enum Phase { LOCATION, FLYOVER, GRID, COUNTDOWN, RACING, FINISHED, OVER }

var location_s := 5.0
var flyover_s := 2.5
var grid_s := 1.0
var count_step_s := 1.0
var go_banner_s := 1.0
var finish_hold_s := 4.0

var phase := Phase.RACING
var _t := 0.0
var _go_t := INF


## `intro` = começa pela tela de local (o jogo); sem ela, já correndo (testes e prévias).
## `speed` multiplica o ritmo (prévias e testes rápidos).
func _init(intro: bool = true, speed: float = 1.0) -> void:
	phase = Phase.LOCATION if intro else Phase.RACING
	for key in ["location_s", "flyover_s", "grid_s", "count_step_s", "go_banner_s", "finish_hold_s"]:
		set(key, float(get(key)) / speed)


func advance(dt: float) -> void:
	_t += dt
	_go_t += dt
	match phase:
		Phase.LOCATION:
			if _done(location_s):
				_enter(Phase.FLYOVER)
		Phase.FLYOVER:
			if _done(flyover_s):
				_enter(Phase.GRID)
		Phase.GRID:
			if _done(grid_s):
				_enter(Phase.COUNTDOWN)
		Phase.COUNTDOWN:
			if _done(count_step_s * 3.0):
				_enter(Phase.RACING)
				_go_t = 0.0
				started.emit()
		Phase.FINISHED:
			if _done(finish_hold_s):
				_enter(Phase.OVER)
				over.emit()


## Acelerar na tela de local pula para o sobrevoo.
func skip() -> void:
	if phase == Phase.LOCATION:
		_enter(Phase.FLYOVER)


## A corrida acabou (RaceSimulator.race_finished): a câmera segue um pouco antes do fim.
func finish() -> void:
	if phase == Phase.RACING:
		_enter(Phase.FINISHED)


## Sobrevoo de 0 (longe, atrás do grid) a 1 (atrás do carro), desacelerando no fim.
func flyover_progress() -> float:
	match phase:
		Phase.LOCATION:
			return 0.0
		Phase.FLYOVER:
			var x := clampf(_t / flyover_s, 0.0, 1.0)
			return 1.0 - pow(1.0 - x, 3.0)
	return 1.0


## Aviso do roteiro no meio da tela: 3, 2, 1, GO! (vazio fora disso).
func banner() -> String:
	if phase == Phase.COUNTDOWN:
		return str(3 - mini(2, floori(_t / count_step_s)))
	if phase == Phase.RACING and _go_t < go_banner_s:
		return "GO!"
	return ""


## Os carros já podem andar (depois do GO).
func cars_free() -> bool:
	return phase == Phase.RACING or phase == Phase.FINISHED or phase == Phase.OVER


## Tempo no formato do cronômetro: 1'03"45 (minutos, segundos, centésimos, truncados).
static func clock(seconds: float) -> String:
	var cs := floori(seconds * 100.0 + 1e-6)
	return "%d'%02d\"%02d" % [cs / 6000, (cs / 100) % 60, cs % 100]


## Passou `seconds` na fase atual (com folga para a soma de passos em ponto flutuante).
func _done(seconds: float) -> bool:
	return _t >= seconds - 1e-6


func _enter(p: Phase) -> void:
	phase = p
	_t = 0.0
