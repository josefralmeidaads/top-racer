extends SceneTree
## Prévia da vista de cima HD (revisão): grava `--out=` com os quadros 0, 1, 3, 15.
const HD := preload("res://tools/art/car_hd.gd")

func _init() -> void:
	var out := "/tmp/top.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var f := HD.TOP_FRAME
	var masks := [0, 1, 3, 15]
	var c := PixelCanvas.new(f.x * masks.size(), f.y)
	for k in masks.size():
		var r = HD.render_top(&"vermelho", masks[k])
		c.blit(HD._canvas(HD.colors(r, &"vermelho", false, false), f), k * f.x, 0)
	c.save_png(out)
	quit()
