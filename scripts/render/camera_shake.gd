class_name CameraShake
extends RefCounted
## Tremida de câmera por trauma (skill game-feel; Eiserloh, GDC 2016), só visual: o
## simulador não sabe dela (ADR-0004). Batidas somam trauma; o tremor é trauma² (toque
## leve quase não mexe, batida forte sacode), em senos somados de ritmos diferentes (liso,
## nunca um zumbido aleatório quadro a quadro), arredondado a pixels inteiros, e decai em
## tempo real até parar exatamente no centro.

## Trauma perdido por segundo.
var decay: float = 1.6
## Deslocamento máximo (px) com trauma 1.
var max_offset := Vector2(3, 2)
## Força escolhida pelo jogador (0 desliga; acessibilidade).
var strength: float = 1.0
var trauma: float = 0.0
var _t: float = 0.0


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


## Avança `real_dt` segundos e devolve o deslocamento da câmera neste quadro (px inteiros).
func step(real_dt: float) -> Vector2:
	if trauma <= 0.0:
		return Vector2.ZERO
	trauma = maxf(trauma - decay * real_dt, 0.0)
	_t += real_dt * 30.0
	var shake := trauma * trauma * clampf(strength, 0.0, 1.0)
	return Vector2(max_offset.x * shake * sin(_t * 1.7), max_offset.y * shake * sin(_t * 2.3)).round()
