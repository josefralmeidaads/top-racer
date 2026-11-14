class_name CarInput
extends RefCounted
## Comando de um piloto para um passo do simulador (a cena traduz as ações do Input Map nisto).

var accelerate: bool = false
var brake: bool = false
## Volante: -1 (todo à esquerda) a +1 (todo à direita).
var steer: float = 0.0
## Botões do câmbio MANUAL, como estão (segurados ou não): o simulador troca uma marcha
## só quando o botão é apertado, não enquanto fica segurado.
var gear_up: bool = false
var gear_down: bool = false
## Botão do nitro como está: aciona um nitro quando é apertado.
var nitro: bool = false
