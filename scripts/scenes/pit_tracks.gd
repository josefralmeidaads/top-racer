class_name PitTracks
extends Node2D
## Marcas dos pneus na neve, na cena de pit vista de cima: duas trilhas (as rodas de cima e
## as de baixo) da entrada do pit lane até onde o carro está. Desenhadas no chão, antes da
## troca de paleta do clima.

## Linhas (y) das trilhas e até onde elas vão (x), em px do chão.
var rows := PackedFloat32Array():
	set(value):
		rows = value
		queue_redraw()
var end_x: float = 0.0:
	set(value):
		if not is_equal_approx(value, end_x):
			end_x = value
			queue_redraw()


func _draw() -> void:
	var dark := TopRacerPalette.color(TopRacerPalette.GREY_DARK)
	var mid := TopRacerPalette.color(TopRacerPalette.GREY)
	for y in rows:
		var x := 0
		while x < int(end_x):
			# sulcos da banda: 5 px marcados, 1 de neve entre eles
			if x % 6 != 5:
				draw_rect(Rect2(x, roundf(y) - 1.0, 1, 1), mid)
				draw_rect(Rect2(x, roundf(y), 1, 2), dark)
			x += 1
