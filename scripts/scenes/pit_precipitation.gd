class_name PitPrecipitation
extends Node2D
## Chuva, tempestade ou neve na cena de pit vista de cima, com as partículas da pista (só
## cores da paleta): gotas caindo em diagonal com o vento e respingos no chão do box, ou
## flocos descendo devagar. Fica por cima de tudo, parada na tela.

enum Kind { NONE, RAIN, STORM, SNOW }

## Gotas na chuva e na tempestade (a tempestade tem mais e mais rápidas).
@export var rain_amount: int = 70
@export var storm_amount: int = 140

var kind: Kind = Kind.NONE:
	set(value):
		kind = value
		if is_node_ready():
			_apply()

@onready var _rain: CPUParticles2D = $Rain
@onready var _splash: CPUParticles2D = $Splash
@onready var _snow: CPUParticles2D = $Snow


func _ready() -> void:
	_apply()


func _apply() -> void:
	var wet := kind == Kind.RAIN or kind == Kind.STORM
	for p: CPUParticles2D in [_rain, _splash]:
		p.visible = wet
		p.emitting = wet
	if wet:
		_rain.amount = storm_amount if kind == Kind.STORM else rain_amount
		_splash.amount = _rain.amount / 3
	_snow.visible = kind == Kind.SNOW
	_snow.emitting = kind == Kind.SNOW
