extends SceneTree
## Valida todo PNG em res://assets: cada pixel é totalmente transparente (alfa 0) ou
## opaco com uma cor da TopRacerPalette. Alfa parcial (anti-aliasing) ou cor fora da
## paleta falham. Saída 0 = tudo certo, 1 = alguma violação.
##
## Rodar:  godot --headless --path . -s res://tools/art/check_palette.gd

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const ROOT: String = "res://assets"


func _init() -> void:
	var files: Array[String] = []
	_collect(ROOT, files)
	files.sort()
	var bad_files: int = 0
	for path: String in files:
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		img.convert(Image.FORMAT_RGBA8)
		var off_palette: int = 0
		var partial_alpha: int = 0
		for y: int in img.get_height():
			for x: int in img.get_width():
				var c: Color = img.get_pixel(x, y)
				if c.a8 == 0:
					continue
				if c.a8 != 255:
					partial_alpha += 1
				elif Pal.index_of(c) < 0:
					off_palette += 1
		var ok: bool = off_palette == 0 and partial_alpha == 0
		if not ok:
			bad_files += 1
		print("%s %s (%dx%d, %d fora da paleta, %d alfa parcial)" % [
			"ok  " if ok else "FAIL", path, img.get_width(), img.get_height(), off_palette, partial_alpha])
	print("paleta: %d arquivos, %d com falha, paleta de %d cores" % [files.size(), bad_files, Pal.count()])
	quit(0 if bad_files == 0 and files.size() > 0 else 1)


func _collect(dir_path: String, out: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		if file_name.get_extension().to_lower() == "png":
			out.append(dir_path.path_join(file_name))
	for sub_dir: String in dir.get_directories():
		_collect(dir_path.path_join(sub_dir), out)
