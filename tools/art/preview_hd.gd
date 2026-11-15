extends SceneTree
## Prévia da arte HD (só para revisão, não entra no jogo): grava em `--out=<png>` os quadros
## do carro HD (5 viradas no plano, freando, sujo, subida e descida) na escala `--scale=`.
## godot --headless --path . -s res://tools/art/preview_hd.gd -- --id=vermelho --scale=1.0 --out=/tmp/hd.png

const HD := preload("res://tools/art/car_hd.gd")
const Car := preload("res://tools/art/car_art.gd")


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var id := StringName(args.get("id", "vermelho"))
	var scale := float(args.get("scale", "1.0"))
	var out: String = args.get("out", "/tmp/hd.png")
	var f := Vector2i(int(args.get("fw", "88")), int(args.get("fh", "44")))
	var anchor := Vector2(float(args.get("ax", "44")), float(args.get("ay", "41")))
	var shots: Array = []
	for yaw in Car.YAWS_DEG:
		shots.append([yaw, 0.0, false, false])
	shots.append([0.0, 0.0, true, false])
	shots.append([0.0, 0.0, false, true])
	shots.append([0.0, 5.0, false, false])
	shots.append([0.0, -5.0, false, false])
	var sheet := PixelCanvas.new(f.x * shots.size(), f.y)
	for k in shots.size():
		var s: Array = shots[k]
		var r = HD.render(id, s[0], s[1], 0, scale, f, anchor)
		var c := PixelCanvas.new(f.x, f.y)
		var cols: PackedInt32Array = HD.colors(r, id, s[2], s[3])
		for i in cols.size():
			if cols[i] >= 0:
				c.set_px(i % f.x, i / f.x, cols[i])
		c.outline(TopRacerPalette.INK)
		sheet.blit(c, k * f.x, 0)
	sheet.save_png(out)
	print("ok ", out)
	quit()
