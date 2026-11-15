class_name ArtIdentity
extends RefCounted
## Chave da identidade visual (experimento `experiment/high-fidelity-pixel-art`): arte
## original ou nova identidade HD. Só troca os recursos de arte (folhas dos carros e o que
## sai delas: vista de cima no pit, efeitos); simulador, regras e cenas são os mesmos.
##
## Como escolher (o primeiro que existir vale):
## 1. linha de comando: `-- --art=hd` ou `-- --art=classic`;
## 2. Project Settings `top_racer/art/identity` = "hd" ou "classic";
## 3. padrão: "classic" (a arte original).
## Um carro sem arte HD pronta continua com a original, mesmo no modo HD.

const SETTING := "top_racer/art/identity"
const HD := &"hd"
const CLASSIC := &"classic"
const CLASSIC_DIR := "res://resources/cars/"
const HD_DIR := "res://resources/cars_hd/"


static func current() -> StringName:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--art="):
			return HD if a.trim_prefix("--art=") == "hd" else CLASSIC
	if ProjectSettings.has_setting(SETTING):
		return HD if str(ProjectSettings.get_setting(SETTING)) == "hd" else CLASSIC
	return CLASSIC


static func is_hd() -> bool:
	return current() == HD


## Caminho da folha do carro `id` na identidade `mode` (padrão: a atual), com volta para a
## original quando o carro ainda não tem arte HD.
static func car_sheet_path(id: StringName, mode: StringName = &"") -> String:
	var m := current() if mode == &"" else mode
	if m == HD:
		var p := HD_DIR + "%s.tres" % id
		if ResourceLoader.exists(p):
			return p
	return CLASSIC_DIR + "%s.tres" % id


## Versão HD de uma textura da arte original (mesmo nome em assets/sprites/hd/<pasta>/),
## ou a própria textura se não houver.
static func hd_texture(tex: Texture2D) -> Texture2D:
	if tex == null or not tex.resource_path.begins_with("res://assets/sprites/"):
		return tex
	var p := tex.resource_path.replace("res://assets/sprites/", "res://assets/sprites/hd/")
	return load(p) if ResourceLoader.exists(p) else tex


## Troca, na árvore de `root`, as texturas dos Sprite2D pelas versões HD que existirem.
static func apply_hd_textures(root: Node) -> void:
	for n in root.find_children("*", "Sprite2D", true, false):
		var s := n as Sprite2D
		s.texture = hd_texture(s.texture)
