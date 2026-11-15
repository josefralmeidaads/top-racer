extends RefCounted
@warning_ignore_start("integer_division")
## Identidade visual HD (experimento `experiment/high-fidelity-pixel-art`, 2026-11-15).
##
## Mesmo princípio do carro original (ADR-0006: modelo 3D nosso renderizado em pixel art
## por script, determinístico), com o acabamento das referências aprovadas:
## - modelo bem mais detalhado (aerofólio com placas laterais, tampa do motor com grelhas,
##   painel traseiro em tela com 4 lanternas redondas, difusor com aletas, escapes redondos,
##   entradas de ar laterais, cabine baixa);
## - rampa de 8 tons na lataria (fundo, sombra, escuro, meio, base, claro, brilho, especular),
##   com faixa especular na aresta de cima, vinco claro, sombra de oclusão sob o aerofólio
##   e base escura;
## - lanternas desenhadas em 2D por cima do render (aro, lente, miolo e reflexo), para ficarem
##   redondas em qualquer quadro; freando a lente acende e o miolo fica quase branco;
## - tela (mesh) em xadrez, grelhas em listras, aletas do difusor.
## O carro original (car_model.gd) não muda: este arquivo só é usado pela arte HD.
##
## Unidades e câmera iguais às do car_model.gd (x direita, y cima, z frente; origem no chão,
## meio do eixo traseiro); `px_scale` = pixels por unidade (1,0 = tamanho do carro original).

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const Model := preload("res://tools/art/car_model.gd")

const FRAME := Model.FRAME
const ANCHOR := Model.ANCHOR
const REAR_Z := Model.REAR_Z
const M := Model.Mat

## Materiais só da arte HD (depois dos de Model.Mat).
const MESH := 20
const LOUVER := 21
const GAP := 22
const FIN := 23
const LAMP_RING := 24
const LAMP_LENS := 25
const LAMP_CORE := 26
const LAMP_SPEC := 27
const PIPE_RING := 28
const PIPE_HOLE := 29
const REFLECTOR := 30

## Vermelho em 8 tons (fundo → especular).
const RED8: Array[int] = [Pal.HD_RED_DEEP, Pal.CAR_RED_SHADOW, Pal.RED_DARK, Pal.HD_RED_MID,
	Pal.RED, Pal.CAR_RED_LIGHT, Pal.CAR_RED_HI, Pal.HD_RED_SPEC]
const BODY8: Dictionary = {&"vermelho": RED8}
const GLASS6: Array[int] = [Pal.INK, Pal.NIGHT_SILHOUETTE, Pal.HAZE_DARK, Pal.GREY, Pal.HAZE, Pal.GLASS_HI]

## Escala e quadro da arte HD no jogo: 2 px por unidade (o carro fica com ~100×60 px, o
## tamanho dos carros das referências), quadro 176×80 com o pé em (88, 74).
const HD_PX := 2.0
const HD_FRAME := Vector2i(176, 80)
const HD_ANCHOR := Vector2(88.0, 74.0)

## Ids com arte HD pronta (o resto continua com a arte original).
const HD_IDS: Array[StringName] = [&"vermelho"]


## Medidas da F40 HD (unidades do modelo). Só o vermelho tem forma HD neste corte.
class Shape:
	var half_w := 24.0
	var sill_y := 5.5
	var rear_top := 14.6
	var front_z := 76.0
	var front_axle_z := 54.0
	var nose_top := 10.5
	var nose_inset := 3.5
	var deck_y := 17.0
	var cabin_base_hw := 14.0
	var cabin_roof_hw := 10.5
	var cabin_rear_z := 22.0
	var cabin_roof_rear_z := 32.0
	var cabin_roof_front_z := 42.0
	var cabin_front_z := 51.0
	var roof_y := 24.0
	## Aerofólio: face de trás de wing_y0 a wing_y1, de REAR_Z a wing_z1.
	var wing_y0 := 17.6
	var wing_y1 := 20.6
	var wing_z1 := REAR_Z + 6.0
	## Painel em tela e lanternas redondas (x dos centros, y, raio).
	var mesh_y0 := 8.8
	var mesh_y1 := 13.4
	var lamp_xs: Array[float] = [12.6, 18.4]
	var lamp_y := 11.1
	var lamp_r := 2.75
	## Escapes redondos (2 pares) e difusor.
	var exhausts: Array[float] = [-7.6, -3.6, 3.6, 7.6]
	var pipe_y := 3.7
	var pipe_r := 1.9
	var wheel_r := 7.2
	## Rodas da frente menores (como na F40), escondidas pelos para-lamas.
	var front_wheel_r := 6.3
	var wheel_w := 12.5
	var wheel_out := 0.4


static func shape_of(_id: StringName) -> Shape:
	return Shape.new()


static func has_hd(id: StringName) -> bool:
	return HD_IDS.has(id)


# --- render vista de trás -------------------------------------------------------------

## Câmera um pouco mais alta que a do carro original (7°): aparece o topo do aerofólio e da
## tampa do motor, como nas referências.
const ELEVATION_DEG := 10.0


static func _view(p: Vector3, yaw_deg: float, pitch_deg: float) -> Vector3:
	var q := Model._rotate(p, yaw_deg, pitch_deg)
	var e := deg_to_rad(ELEVATION_DEG)
	return Vector3(q.x, q.y * cos(e) + q.z * sin(e), q.z * cos(e) - q.y * sin(e))


## Render do carro HD visto de trás, no quadro `frame` com o pé em `anchor`.
static func render(id: StringName, yaw_deg: float, pitch_deg: float, phase: int, px_scale: float = 1.0,
		frame: Vector2i = FRAME, anchor: Vector2 = ANCHOR) -> Model.Render:
	var s := shape_of(id)
	var faces := _faces(s, phase, yaw_deg)
	var r := Model.Render.new()
	r.phase = phase
	r.scale = px_scale
	r.size = frame
	r.anchor = anchor
	_raster_all(r, faces, func(p: Vector3) -> Vector3: return _view(p, yaw_deg, pitch_deg),
			func(n: Vector3) -> Vector3: return Model._rotate(n, yaw_deg, pitch_deg))
	_shade_rear(r, s)
	_decals_rear(r, s, yaw_deg, pitch_deg)
	var to_screen := func(p: Vector3) -> Vector2:
		var v := _view(p, yaw_deg, pitch_deg)
		return Vector2(r.anchor.x + v.x * px_scale, r.anchor.y - v.y * px_scale)
	for k in 2:
		var x := (s.exhausts[2 * k] + s.exhausts[2 * k + 1]) / 2.0
		r.exhausts.append(to_screen.call(Vector3(x, s.pipe_y, REAR_Z)))
	for side in [-1.0, 1.0]:
		var tx: float = side * (s.half_w + s.wheel_out - s.wheel_w / 2.0)
		r.rear_tires.append(to_screen.call(Vector3(tx, 1.0, -2.0)))
	# de onde sai o facho do farol: acima do teto (senão a troca de paleta do facho pinta o
	# carro; lição do HANDOFF)
	r.front = to_screen.call(Vector3(0.0, s.roof_y + 0.5, s.cabin_roof_front_z))
	for side in [-1.0, 1.0]:
		var lx: float = side * (s.lamp_xs[0] + s.lamp_xs[1]) / 2.0
		r.lamps.append(to_screen.call(Vector3(lx, s.lamp_y, REAR_Z)))
	return r


static func _raster_all(r: Model.Render, faces: Array, view: Callable, rot: Callable) -> void:
	var n := r.size.x * r.size.y
	r.mat.resize(n)
	r.mat.fill(-1)
	r.shade.resize(n)
	r.face.resize(n)
	r.face.fill(-1)
	r.height.resize(n)
	var zbuf := PackedFloat32Array()
	zbuf.resize(n)
	zbuf.fill(INF)
	var light := Model.LIGHT.normalized()
	for fi in faces.size():
		var f: Model.Face = faces[fi]
		var pts: Array[Vector3] = []
		for p in f.points:
			pts.append(view.call(p))
		var normal := (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
		if normal.z >= 0.0:
			continue
		var world_n: Vector3 = rot.call((f.points[1] - f.points[0]).cross(f.points[2] - f.points[0]).normalized())
		while r.normals.size() <= fi:
			r.normals.append(Vector3.ZERO)
		r.normals[fi] = world_n
		Model._raster(pts, f.points, f.bias, f.mat, Model._level(world_n.dot(light)), fi, r, zbuf)


## Distância (px, até `cap`) do pixel `i` até sair do mesmo material na direção (dx, dy).
static func _run(r: Model.Render, x: int, y: int, dx: int, dy: int, cap: int) -> int:
	var m := r.mat[y * r.size.x + x]
	for d in range(1, cap + 1):
		var nx := x + dx * d
		var ny := y + dy * d
		if nx < 0 or ny < 0 or nx >= r.size.x or ny >= r.size.y or r.mat[ny * r.size.x + nx] != m:
			return d
	return cap + 1


## Tom (0..7) de cada pixel da lataria e (0..5) do vidro: tom da face + volume em almofada
## (perto da borda de cima/esquerda de cada painel clareia, de baixo/direita escurece, numa
## faixa proporcional à escala) + filete especular nas arestas de cima + reflexo diagonal.
static func _shade_rear(r: Model.Render, s: Shape) -> void:
	var w := r.size.x
	var shade := r.shade.duplicate()
	var span := s.rear_top - s.sill_y
	var cap := maxi(2, roundi(2.2 * r.scale))
	for y in r.size.y:
		for x in w:
			var i := y * w + x
			var m := r.mat[i]
			if m == LOUVER:
				# grelhas da tampa do motor: lâminas claras sobre o fundo escuro
				shade[i] = 2 if y % maxi(2, roundi(r.scale)) == 0 else 0
				continue
			if m != M.BODY and m != M.GLASS:
				continue
			var nrm := r.normals[r.face[i]]
			var h := r.height[i]
			var up_edge := y == 0 or r.face[i - w] != r.face[i]
			var v: float
			if m == M.GLASS:
				v = 1.0 + 1.2 * clampf((s.roof_y - h) / maxf(s.roof_y - s.deck_y, 1.0), 0.0, 1.0)
				if -nrm.z > 0.3:
					# vidro de trás com persiana (lâminas horizontais), como a F40
					var period := maxi(2, roundi(1.6 * r.scale))
					v = 2.0 if y % period == 0 else 0.0
					if posmod(x - 2 * y, roundi(9 * r.scale)) < r.scale and y % period == 0:
						v = 4.0
				elif posmod(x - 2 * y, roundi(9 * r.scale)) < r.scale:
					v += 2.2
				if up_edge:
					v = 0.0
				shade[i] = clampi(roundi(v), 0, 5)
				continue
			if -nrm.z > 0.6:
				var t := clampf((h - s.sill_y) / span, 0.0, 1.3)
				v = 1.7 + 2.7 * t
			elif nrm.y > 0.55:
				v = 4.4 + 0.5 * clampf(nrm.y, 0.0, 1.0)
			else:
				v = 3.0 if nrm.x < -0.3 else 1.4
				v += 0.8 * clampf((h - s.sill_y) / span, 0.0, 1.0)
			# volume em almofada
			var dl := _run(r, x, y, -1, 0, cap)
			var dr := _run(r, x, y, 1, 0, cap)
			var du := _run(r, x, y, 0, -1, cap)
			var dd := _run(r, x, y, 0, 1, cap)
			v += 1.1 * (1.0 - float(dl - 1) / cap) - 1.5 * (1.0 - float(dr - 1) / cap)
			v += 0.7 * (1.0 - float(du - 1) / cap) - 1.3 * (1.0 - float(dd - 1) / cap)
			if up_edge and (nrm.y > 0.3 or -nrm.z > 0.6):
				v = maxf(v + 2.0, 6.2)
			# reflexo diagonal do céu na lataria (faixa estreita)
			if posmod(x + y * 2, roundi(37 * r.scale)) < maxi(1, roundi(r.scale * 0.8)) and v > 3.0:
				v += 1.5
			# oclusão: logo abaixo de uma peça mais alta (aerofólio, para-choque)
			if y > 0 and r.mat[i - w] >= 0 and r.face[i - w] != r.face[i] and r.height[i - w] - h > 1.2:
				v = minf(v, 1.0)
			shade[i] = clampi(roundi(v), 0, 7)
	r.shade = shade


## Detalhes da traseira pintados como decalques vetoriais no plano da traseira (z = REAR_Z):
## cada pixel da face de trás é levado de volta para (x, y) do modelo e o desenho decide o
## material. Lanternas redondas (aro, lente, anel interno, miolo), painel em tela, placa,
## refletores, vinco do para-choque, aletas do difusor e escapes cromados.
static func _decals_rear(r: Model.Render, s: Shape, yaw_deg: float, pitch_deg: float) -> void:
	var o := _view(Vector3(0, 0, REAR_Z), yaw_deg, pitch_deg)
	var u := _view(Vector3(1, 0, REAR_Z), yaw_deg, pitch_deg) - o
	var vv := _view(Vector3(0, 1, REAR_Z), yaw_deg, pitch_deg) - o
	var det := u.x * vv.y - vv.x * u.y
	var w := r.size.x
	for py in r.size.y:
		for px in w:
			var i := py * w + px
			if r.face[i] < 0 or r.mat[i] == M.TIRE_A or r.mat[i] == M.TIRE_B or r.mat[i] == M.GLASS or r.mat[i] == M.WELL:
				continue
			if -r.normals[r.face[i]].z < 0.6:
				continue
			var sx := (px + 0.5 - r.anchor.x) / r.scale - o.x
			var sy := (r.anchor.y - py - 0.5) / r.scale - o.y
			var x := (sx * vv.y - vv.x * sy) / det
			var y := (u.x * sy - sx * u.y) / det
			var d := _decal(s, x, y, r.scale)
			if d.x >= 0:
				r.mat[i] = d.x
				r.shade[i] = d.y


## Material e tom do desenho da traseira em (x, y) do modelo; (-1, 0) = nada (fica a lataria).
static func _decal(s: Shape, x: float, y: float, ps: float) -> Vector2i:
	var hw := s.half_w
	var px := 1.0 / ps
	# lanternas redondas
	for lx in s.lamp_xs:
		var d := Vector2(absf(x) - lx, y - s.lamp_y).length() / s.lamp_r
		if d <= 1.0:
			if d > 0.84:
				# aro escuro com brilho cromado no alto
				return Vector2i(M.TRIM, 3 if y > s.lamp_y + s.lamp_r * 0.6 else 0)
			if d > 0.6:
				return Vector2i(LAMP_LENS, 0)
			if d > 0.34:
				# anel interno mais escuro, com um "C" claro do lado da luz
				var ang := atan2(y - s.lamp_y, absf(x) - lx)
				return Vector2i(LAMP_SPEC if ang > 1.6 and ang < 2.9 else LAMP_RING, 0)
			return Vector2i(LAMP_CORE, 0)
	# painel em tela entre as lanternas (moldura escura de 1 px)
	if y >= s.mesh_y0 and y <= s.mesh_y1 and absf(x) <= hw - 2.4:
		if y < s.mesh_y0 + px or y > s.mesh_y1 - px or absf(x) > hw - 2.4 - px:
			return Vector2i(M.DARK, 0)
		return Vector2i(MESH, 0)
	# vinco claro logo abaixo da tela e sombra embaixo do para-choque
	if absf(y - (s.mesh_y0 - 0.55)) < 0.5 * px and absf(x) < hw - 1.0:
		return Vector2i(M.BODY, 6)
	# placa: moldura escura, fundo claro, letras em pontos escuros
	if absf(x) <= 5.0 and y >= 5.4 and y <= 8.6:
		if absf(x) > 5.0 - px or y < 5.4 + px or y > 8.6 - px:
			return Vector2i(M.TRIM, 1)
		var gx := posmod(floori((x + 5.0) * ps), 3)
		if y > 6.3 and y < 7.8 and absf(x) < 3.9 and gx != 2:
			return Vector2i(M.TRIM, 1)
		return Vector2i(M.PLATE, 0)
	# refletores retangulares nos cantos do para-choque, com 3 pontos vermelhos
	var rx := absf(x)
	if rx >= hw - 6.2 and rx <= hw - 2.6 and y >= 6.3 and y <= 7.9:
		var dots := absf(y - 7.1) < 0.45 and posmod(floori((rx - (hw - 6.2)) * ps), 3) == 1
		return Vector2i(REFLECTOR, 2 if dots else 0)
	# difusor: aletas verticais e os escapes
	if y < s.sill_y - 0.15 and absf(x) <= 12.8 and y >= 1.6:
		for ex in s.exhausts:
			var d := Vector2(x - ex, y - s.pipe_y).length() / s.pipe_r
			if d <= 1.0:
				if d > 0.62:
					return Vector2i(PIPE_RING, 2 if y > s.pipe_y else 0)
				return Vector2i(PIPE_HOLE, 1 if d > 0.42 else 0)
		return Vector2i(FIN, 1 if posmod(floori(x * ps), maxi(2, roundi(ps * 1.6))) == 0 else 0)
	return Vector2i(-1, 0)


## Cor da paleta de cada pixel (-1 = transparente).
static func colors(r: Model.Render, id: StringName, braking: bool, dirty: bool) -> PackedInt32Array:
	var body: Array = BODY8[id]
	var out := PackedInt32Array()
	out.resize(r.mat.size())
	var w := r.size.x
	for i in r.mat.size():
		var m := r.mat[i]
		var c := -1
		match m:
			-1:
				c = -1
			M.BODY:
				c = body[r.shade[i]]
			M.GLASS:
				c = GLASS6[r.shade[i]]
			M.TIRE_A, M.TIRE_B:
				if r.face[i] >= 0 and absf(r.normals[r.face[i]].x) > 0.7:
					# flanco do pneu: borracha lisa, com a borda de cima clara
					c = Pal.GREY_DARK if r.shade[i] >= 3 else Pal.INK
				else:
					c = Pal.TREAD_LINE if posmod(i / w - r.phase * maxi(1, roundi(r.scale)), Model.TREAD_PERIOD * maxi(1, roundi(r.scale))) == 0 else (Pal.GREY_DARK if r.shade[i] >= 1 else Pal.INK)
					if dirty:
						var hh := Model._hash(i % w, i / w)
						if hh < 0.24:
							c = Pal.GREEN if hh < 0.11 else (Pal.GREEN_DARK if hh < 0.18 else Pal.BROWN)
			M.RIM:
				c = [Pal.GREY_DARK, Pal.GREY, Pal.GREY_LIGHT, Pal.GREY_LIGHT, Pal.WHITE][mini(r.shade[i], 4)]
			M.TRIM:
				c = [Pal.INK, Pal.GREY_DARK, Pal.GREY, Pal.GREY_LIGHT, Pal.GREY_LIGHT][mini(r.shade[i], 4)]
			M.DARK:
				c = [Pal.INK, Pal.INK, Pal.GREY_DARK, Pal.GREY_DARK, Pal.GREY][mini(r.shade[i], 4)]
			GAP:
				# vão sob o aerofólio: fundo escuro com as lâminas da tampa do motor
				c = Pal.GREY_DARK if (i / w) % maxi(2, roundi(r.scale)) == 0 and (i % w) % 2 == 0 else Pal.INK
			M.WELL:
				c = Pal.INK
			M.PLATE:
				c = Pal.BONE
			MESH:
				c = Pal.GREY_DARK if (i % w + i / w) % 2 == 0 else Pal.INK
			LOUVER:
				c = [Pal.INK, Pal.GREY_DARK, Pal.GREY][mini(r.shade[i], 2)]
			FIN:
				c = Pal.GREY_DARK if r.shade[i] == 1 else Pal.INK
			LAMP_RING:
				c = Pal.YELLOW if braking else Pal.RED_DARK
			LAMP_LENS:
				c = Pal.ORANGE if braking else Pal.TAIL_LIGHT
			LAMP_CORE:
				c = Pal.HD_LAMP_CORE if braking else Pal.HD_TAIL_CORE
			LAMP_SPEC:
				c = Pal.HD_LAMP_CORE if braking else Pal.ORANGE
			PIPE_RING:
				c = Pal.WHITE if r.shade[i] == 2 else Pal.GREY_LIGHT
			PIPE_HOLE:
				c = Pal.GREY_DARK if r.shade[i] == 1 else Pal.INK
			REFLECTOR:
				c = Pal.RED if r.shade[i] >= 2 else Pal.INK
			_:
				c = Pal.GREY
		out[i] = c
	return out


# --- modelo ----------------------------------------------------------------------------

static func _faces(s: Shape, phase: int, yaw_deg: float, skip_wheels: int = 0, top_view: bool = false) -> Array:
	var f: Array = []
	var hw := s.half_w
	var nose_hw := hw - s.nose_inset
	var sill := s.sill_y
	# casco em cunha: traseira larga, cintura afinando até o nariz baixo
	f.append_array(Model._hexa(
		[Vector3(-hw, sill, REAR_Z), Vector3(hw, sill, REAR_Z), Vector3(hw, s.rear_top, REAR_Z), Vector3(-hw, s.rear_top, REAR_Z)],
		[Vector3(-nose_hw, sill, s.front_z), Vector3(nose_hw, sill, s.front_z), Vector3(nose_hw, s.nose_top, s.front_z), Vector3(-nose_hw, s.nose_top, s.front_z)],
		M.BODY))
	# tampa do motor (quase plana) até a cabine, com as grelhas no meio
	f.append_array(Model._hexa(
		[Vector3(-hw + 1.0, s.rear_top, REAR_Z + 0.5), Vector3(hw - 1.0, s.rear_top, REAR_Z + 0.5), Vector3(hw - 2.0, s.deck_y - 0.6, REAR_Z + 1.0), Vector3(-hw + 2.0, s.deck_y - 0.6, REAR_Z + 1.0)],
		[Vector3(-hw + 3.0, s.rear_top - 1.0, s.cabin_rear_z + 2.0), Vector3(hw - 3.0, s.rear_top - 1.0, s.cabin_rear_z + 2.0), Vector3(hw - 5.0, s.deck_y, s.cabin_rear_z + 2.0), Vector3(-hw + 5.0, s.deck_y, s.cabin_rear_z + 2.0)],
		M.BODY))
	var lz0 := REAR_Z + 7.5
	var lz1 := s.cabin_rear_z - 0.5
	f.append(Model.Face.new(Model._ccw([Vector3(-12.0, s.deck_y + 0.02, lz0), Vector3(12.0, s.deck_y + 0.02, lz0), Vector3(11.0, s.deck_y + 0.02, lz1), Vector3(-11.0, s.deck_y + 0.02, lz1)], Vector3.UP), LOUVER, 0.3))
	_cabin(f, s)
	# capô baixo até o nariz
	f.append(Model.Face.new(Model._ccw([Vector3(-hw + 5.0, s.rear_top - 1.5, s.cabin_front_z), Vector3(hw - 5.0, s.rear_top - 1.5, s.cabin_front_z), Vector3(nose_hw, s.nose_top, s.front_z), Vector3(-nose_hw, s.nose_top, s.front_z)], Vector3.UP), M.BODY, 0.2))
	# para-lamas dianteiros cobrindo as rodas da frente (o capô é mais baixo que o pneu)
	for side in [-1.0, 1.0]:
		var x_in: float = side * (hw - 9.0)
		var x_out: float = side * (hw - 1.6)
		var x_top: float = side * (hw - 3.2)
		var fz := s.front_axle_z
		var top := s.front_wheel_r * 2.0 + 0.6
		f.append_array(Model._hexa(
			[Vector3(minf(x_in, x_out), sill, fz - 10.0), Vector3(maxf(x_in, x_out), sill, fz - 10.0), Vector3(maxf(x_in, x_top), top, fz - 7.0), Vector3(minf(x_in, x_top), top, fz - 7.0)],
			[Vector3(minf(x_in, x_out), sill, fz + 10.0), Vector3(maxf(x_in, x_out), sill, fz + 10.0), Vector3(maxf(x_in, x_top), top - 0.8, fz + 7.0), Vector3(minf(x_in, x_top), top - 0.8, fz + 7.0)],
			M.BODY))
	_wing(f, s)
	_rear_face(f, s)
	_mirrors(f, s)
	for side in [-1.0, 1.0]:
		var x: float = side * (hw + 0.05)
		# entrada de ar (NACA) no para-lama traseiro e a da porta
		f.append(Model.Face.new(Model._ccw([Vector3(x, 8.5, 12.0), Vector3(x, 8.5, 30.0), Vector3(x, 12.8, 27.0), Vector3(x, 12.8, 16.0)], Vector3(side, 0, 0)), M.DARK, 0.3))
		for wz in [0.0, s.front_axle_z]:
			f.append(Model.Face.new(Model._ccw([Vector3(x, sill - 1.0, wz - 9.5), Vector3(x, sill - 1.0, wz + 9.5), Vector3(x, sill + 5.5, wz + 6.5), Vector3(x, sill + 5.5, wz - 6.5)], Vector3(side, 0, 0)), M.WELL, 0.3))
	var steer := clampf(yaw_deg * 1.6, -22.0, 22.0)
	var wheel_out := Model.TOP_WHEEL_OUT if top_view else s.wheel_out
	var ms := Model.Shape.new()
	ms.wheel_r = s.wheel_r
	ms.wheel_w = s.wheel_w
	for side in [-1.0, 1.0]:
		var bit := 1 if side < 0.0 else 2
		for axle in 2:
			var z: float = 0.0 if axle == 0 else s.front_axle_z
			# bitola da frente mais estreita (a traseira larga esconde as rodas da frente)
			var inset := 0.0 if axle == 0 or top_view else 2.5
			var cx: float = side * (hw + wheel_out - s.wheel_w / 2.0 - inset)
			if skip_wheels & (bit << (2 * axle)) != 0:
				var hx: float = side * (hw + wheel_out - 2.0)
				f.append(Model.Face.new(Model._ccw([Vector3(hx - 1.5, s.wheel_r + 1.0, z - 3.0), Vector3(hx + 1.5, s.wheel_r + 1.0, z - 3.0), Vector3(hx + 1.5, s.wheel_r + 1.0, z + 3.0), Vector3(hx - 1.5, s.wheel_r + 1.0, z + 3.0)], Vector3.UP), M.RIM, 0.2))
				continue
			ms.wheel_r = s.wheel_r if axle == 0 else s.front_wheel_r
			f.append_array(Model._wheel(Vector3(cx, ms.wheel_r, z), side, 0.0 if axle == 0 else steer, phase, ms))
	return f


static func _cabin(f: Array, s: Shape) -> void:
	var rg: Array[Vector3] = [Vector3(-s.cabin_base_hw, s.deck_y - 0.5, s.cabin_rear_z), Vector3(s.cabin_base_hw, s.deck_y - 0.5, s.cabin_rear_z),
		Vector3(s.cabin_roof_hw, s.roof_y, s.cabin_roof_rear_z), Vector3(-s.cabin_roof_hw, s.roof_y, s.cabin_roof_rear_z)]
	var fg: Array[Vector3] = [Vector3(-s.cabin_base_hw - 1.0, s.rear_top - 1.5, s.cabin_front_z), Vector3(s.cabin_base_hw + 1.0, s.rear_top - 1.5, s.cabin_front_z),
		Vector3(s.cabin_roof_hw, s.roof_y, s.cabin_roof_front_z), Vector3(-s.cabin_roof_hw, s.roof_y, s.cabin_roof_front_z)]
	f.append(Model.Face.new(Model._ccw(rg, Vector3(0, 0.4, -1)), M.GLASS))
	f.append(Model.Face.new(Model._ccw(fg, Vector3(0, 0.6, 1)), M.GLASS))
	f.append(Model.Face.new(Model._ccw([rg[3], rg[2], fg[2], fg[3]], Vector3.UP), M.BODY))
	f.append(Model.Face.new(Model._ccw([rg[0], rg[3], fg[3], fg[0]], Vector3.LEFT), M.GLASS))
	f.append(Model.Face.new(Model._ccw([rg[1], rg[2], fg[2], fg[1]], Vector3.RIGHT), M.GLASS))
	# colunas traseiras largas, da cor do carro (a F40 tem a janela de trás pequena)
	for side in [-1.0, 1.0]:
		var b := s.cabin_base_hw
		var t := s.cabin_roof_hw
		f.append(Model.Face.new(Model._ccw([Vector3(side * b, s.deck_y - 0.5, s.cabin_rear_z), Vector3(side * (b - 4.0), s.deck_y - 0.5, s.cabin_rear_z),
			Vector3(side * (t - 2.5), s.roof_y, s.cabin_roof_rear_z), Vector3(side * t, s.roof_y, s.cabin_roof_rear_z)], Vector3(0, 0.4, -1)), M.BODY, 0.3))


## Aerofólio de largura inteira, apoiado nas placas laterais (extensão dos para-lamas), com
## o vão escuro embaixo mostrando a tampa do motor.
static func _wing(f: Array, s: Shape) -> void:
	var hw := s.half_w
	f.append_array(Model._hexa(
		[Vector3(-hw, s.wing_y0, REAR_Z), Vector3(hw, s.wing_y0, REAR_Z), Vector3(hw, s.wing_y1, REAR_Z), Vector3(-hw, s.wing_y1, REAR_Z)],
		[Vector3(-hw + 1.0, s.wing_y0 + 0.6, s.wing_z1), Vector3(hw - 1.0, s.wing_y0 + 0.6, s.wing_z1), Vector3(hw - 1.0, s.wing_y1 - 0.2, s.wing_z1), Vector3(-hw + 1.0, s.wing_y1 - 0.2, s.wing_z1)],
		M.BODY))
	for side in [-1.0, 1.0]:
		var xa: float = side * (hw - 3.0)
		var xb: float = side * hw
		f.append_array(Model._hexa(
			[Vector3(minf(xa, xb), s.rear_top - 0.2, REAR_Z), Vector3(maxf(xa, xb), s.rear_top - 0.2, REAR_Z), Vector3(maxf(xa, xb), s.wing_y0 + 0.1, REAR_Z), Vector3(minf(xa, xb), s.wing_y0 + 0.1, REAR_Z)],
			[Vector3(minf(xa, xb), s.rear_top - 0.2, s.wing_z1 + 4.0), Vector3(maxf(xa, xb), s.rear_top - 0.2, s.wing_z1 + 4.0), Vector3(maxf(xa, xb), s.wing_y0 + 0.1, s.wing_z1), Vector3(minf(xa, xb), s.wing_y0 + 0.1, s.wing_z1)],
			M.BODY))
	# vão entre a tampa e o aerofólio (escuro, um pouco para dentro)
	f.append(_rect_rear(-hw + 3.0, hw - 3.0, s.rear_top - 0.2, s.wing_y0 + 0.05, REAR_Z + 1.2, GAP, 0.1))


## Traseira: painel em tela com as lanternas, para-choque com refletores e placa, difusor
## com aletas e escapes.
static func _rear_face(f: Array, s: Shape) -> void:
	var z := REAR_Z
	var hw := s.half_w
	f.append(_rect_rear(-hw + 0.5, hw - 0.5, s.sill_y - 0.2, s.sill_y + 0.5, z, M.TRIM, 0.5))
	# difusor (no mesmo plano da traseira: os decalques desenham aletas e escapes nele)
	f.append(_rect_rear(-12.8, 12.8, 1.6, s.sill_y - 0.15, z, FIN, 0.3))


static func _mirrors(f: Array, s: Shape) -> void:
	for side in [-1.0, 1.0]:
		var x0: float = side * (s.cabin_base_hw + 2.0)
		var x1: float = side * (s.cabin_base_hw + 4.0)
		var y0 := s.rear_top + 0.6
		var z0 := s.cabin_front_z - 7.0
		f.append_array(Model._hexa(
			[Vector3(minf(x0, x1), y0, z0), Vector3(maxf(x0, x1), y0, z0), Vector3(maxf(x0, x1), y0 + 2.0, z0), Vector3(minf(x0, x1), y0 + 2.0, z0)],
			[Vector3(minf(x0, x1), y0, z0 + 3.0), Vector3(maxf(x0, x1), y0, z0 + 3.0), Vector3(maxf(x0, x1), y0 + 2.0, z0 + 3.0), Vector3(minf(x0, x1), y0 + 2.0, z0 + 3.0)],
			M.BODY))


static func _rect_rear(x0: float, x1: float, y0: float, y1: float, z: float, mat: int, bias: float = 0.4) -> Model.Face:
	var pts: Array[Vector3] = [Vector3(minf(x0, x1), y0, z), Vector3(maxf(x0, x1), y0, z), Vector3(maxf(x0, x1), y1, z), Vector3(minf(x0, x1), y1, z)]
	return Model.Face.new(Model._ccw(pts, Vector3(0, 0, -1)), mat, bias)


# --- vista de cima (cena de pit) --------------------------------------------------------

## Vista de cima HD: maior que a original (0,9 px por unidade) e com o comprimento esticado
## 1,2× (o modelo é encurtado para a vista de trás; de cima a F40 é longa e baixa).
const TOP_SCALE := 0.9
const TOP_STRETCH := 1.2
const TOP_FRAME := Vector2i(100, 54)


static func _view_top(p: Vector3) -> Vector3:
	return Vector3(p.z * TOP_STRETCH, -p.x, -p.y) * TOP_SCALE


## O mesmo modelo HD visto de cima (frente para a direita, lado esquerdo para o alto).
## `skip_wheels`: rodas sem pneu (bits 1 trás-esq., 2 trás-dir., 4 frente-esq., 8 frente-dir.).
static func render_top(id: StringName, skip_wheels: int = 0) -> Model.Render:
	var s := shape_of(id)
	var faces := _faces(s, 0, 0.0, skip_wheels, true)
	var r := Model.Render.new()
	r.size = TOP_FRAME
	var mid_z := (REAR_Z + s.front_z) / 2.0
	r.anchor = Vector2(TOP_FRAME.x / 2.0 - mid_z * TOP_SCALE * TOP_STRETCH, TOP_FRAME.y / 2.0)
	_raster_all(r, faces, func(p: Vector3) -> Vector3: return _view_top(p), func(n: Vector3) -> Vector3: return n)
	_plan_mask(r)
	_shade_top(r, s)
	_details_top(r, s)
	var cx: float = s.half_w + Model.TOP_WHEEL_OUT - s.wheel_w / 2.0
	for z in [0.0, s.front_axle_z]:
		for side in [-1.0, 1.0]:
			var v := _view_top(Vector3(side * cx, s.wheel_r, z))
			r.rear_tires.append(Vector2(r.anchor.x + v.x, r.anchor.y - v.y))
	var fv := _view_top(Vector3(0.0, s.nose_top, s.front_z))
	r.front = Vector2(r.anchor.x + fv.x, r.anchor.y - fv.y)
	return r


## Planta da F40 vista de cima (meia largura por z): para-lamas traseiros largos, cintura
## estreita nas portas, para-lamas dianteiros e o nariz afinando.
static func plan_half_width(z: float) -> float:
	if z < 14.0:
		return 24.0
	if z < 38.0:
		return lerpf(24.0, 21.2, (z - 14.0) / 24.0)
	if z < 46.0:
		return 21.2
	if z < 52.0:
		return lerpf(21.2, 23.0, (z - 46.0) / 6.0)
	if z < 62.0:
		return 23.0
	return lerpf(23.0, 17.0, clampf((z - 62.0) / 14.0, 0.0, 1.0))


## Recorta a lataria pela planta (rodas e cubos ficam).
static func _plan_mask(r: Model.Render) -> void:
	var w := r.size.x
	for y in r.size.y:
		for x in w:
			var i := y * w + x
			var m := r.mat[i]
			if m < 0 or m == M.TIRE_A or m == M.TIRE_B or m == M.RIM:
				continue
			var mx := (y + 0.5 - r.anchor.y) / TOP_SCALE
			var mz := (x + 0.5 - r.anchor.x) / (TOP_SCALE * TOP_STRETCH)
			if absf(mx) > plan_half_width(mz) + 0.3:
				r.mat[i] = -1


## Tons de cima: quanto mais alto, mais claro; arestas de cima/esquerda com brilho, de
## baixo/direita escuras; sombra de 1 px do que é mais alto (aerofólio, cabine); grelhas
## em listras; vidro escuro com reflexo.
static func _shade_top(r: Model.Render, s: Shape) -> void:
	var shade := r.shade.duplicate()
	var w := r.size.x
	for y in r.size.y:
		for x in w:
			var i := y * w + x
			var m := r.mat[i]
			if m == LOUVER:
				shade[i] = 0 if x % 2 == 0 else 2
				continue
			if m != M.BODY and m != M.GLASS:
				continue
			var nrm := r.normals[r.face[i]]
			var t := clampf((r.height[i] - s.sill_y) / maxf(s.roof_y - s.sill_y, 1.0), 0.0, 1.0)
			var up := y == 0 or r.face[i - w] != r.face[i]
			var left := x == 0 or r.face[i - 1] != r.face[i]
			var down := y == r.size.y - 1 or r.face[i + w] != r.face[i]
			var right := x == w - 1 or r.face[i + 1] != r.face[i]
			var occluded := (x > 0 and r.mat[i - 1] >= 0 and r.height[i - 1] - r.height[i] > 1.5) \
					or (y > 0 and r.mat[i - w] >= 0 and r.height[i - w] - r.height[i] > 1.5)
			var v: float
			if m == M.GLASS:
				v = 0.4 + 1.2 * t
				if posmod(x + 2 * y, 13) < 2:
					v += 2.6
				if occluded:
					v = 0.0
				shade[i] = clampi(roundi(v), 0, 5)
				continue
			v = 2.2 + 1.8 * t + 0.5 * clampf(nrm.y, 0.0, 1.0)
			# volume da carroceria inteira (corpo arredondado): luz do alto (lado esquerdo do
			# carro), sombra embaixo; frestas entre painéis com filete claro em cima
			var du := _run_body(r, x, y, 0, -1, 4)
			var dd := _run_body(r, x, y, 0, 1, 4)
			var dl := _run_body(r, x, y, -1, 0, 3)
			var drr := _run_body(r, x, y, 1, 0, 3)
			v += 1.6 * (1.0 - float(du - 1) / 4.0) - 2.0 * (1.0 - float(dd - 1) / 4.0)
			v += 0.5 * (1.0 - float(dl - 1) / 3.0) - 0.8 * (1.0 - float(drr - 1) / 3.0)
			if occluded:
				v = minf(v, 1.0)
			elif up or left:
				v += 1.0
			elif down or right:
				v -= 0.8
			shade[i] = clampi(roundi(v), 0, 7)
	r.shade = shade
	_round_corners(r)


## Distância até sair do carro (qualquer material) na direção (dx, dy), até `cap`.
static func _run_body(r: Model.Render, x: int, y: int, dx: int, dy: int, cap: int) -> int:
	for d in range(1, cap + 1):
		var nx := x + dx * d
		var ny := y + dy * d
		if nx < 0 or ny < 0 or nx >= r.size.x or ny >= r.size.y or r.mat[ny * r.size.x + nx] < 0:
			return d
	return cap + 1


## Cantos de lataria arredondados: tira o pixel de canto convexo (vazio em dois lados
## vizinhos), duas passadas.
static func _round_corners(r: Model.Render) -> void:
	var w := r.size.x
	for _pass in 2:
		var cut: Array[int] = []
		for y in range(1, r.size.y - 1):
			for x in range(1, w - 1):
				var i := y * w + x
				if r.mat[i] != M.BODY:
					continue
				var e := [r.mat[i - 1] < 0, r.mat[i + 1] < 0, r.mat[i - w] < 0, r.mat[i + w] < 0]
				if (e[0] or e[1]) and (e[2] or e[3]):
					cut.append(i)
		for i in cut:
			r.mat[i] = -1


## Pinta um retângulo (x de xs.x a xs.y, z de zs.x a zs.y) visto de cima, só sobre a lataria.
static func _paint_top(r: Model.Render, xs: Vector2, zs: Vector2, mat: int, shade: int) -> void:
	var a := _view_top(Vector3(minf(xs.x, xs.y), 0.0, minf(zs.x, zs.y)))
	var b := _view_top(Vector3(maxf(xs.x, xs.y), 0.0, maxf(zs.x, zs.y)))
	var p0 := Vector2(r.anchor.x + minf(a.x, b.x), r.anchor.y - maxf(a.y, b.y))
	var p1 := Vector2(r.anchor.x + maxf(a.x, b.x), r.anchor.y - minf(a.y, b.y))
	for y in range(floori(p0.y), maxi(ceili(p1.y), floori(p0.y) + 1)):
		for x in range(floori(p0.x), maxi(ceili(p1.x), floori(p0.x) + 1)):
			if x < 0 or y < 0 or x >= r.size.x or y >= r.size.y:
				continue
			var i := y * r.size.x + x
			if r.mat[i] == M.BODY:
				r.mat[i] = mat
				r.shade[i] = shade


## Detalhes só da vista de cima: faróis retangulares nos cantos da frente, lanternas, tomadas
## de ar NACA no capô e nas laterais, frestas das portas, tampa do combustível (lado direito,
## onde o frentista encaixa o bico) e a sombra do aerofólio.
static func _details_top(r: Model.Render, s: Shape) -> void:
	var nose_hw := s.half_w - s.nose_inset
	for side in [-1.0, 1.0]:
		_paint_top(r, Vector2(side * (nose_hw - 9.0), side * (nose_hw - 2.5)), Vector2(s.front_z - 5.0, s.front_z - 1.0), M.GLASS, 4)
		_paint_top(r, Vector2(side * (s.half_w - 6.5), side * (s.half_w - 1.0)), Vector2(REAR_Z, REAR_Z + 1.5), LAMP_LENS, 0)
		# tomadas de ar do capô (NACA) e da lateral, atrás da porta
		_paint_top(r, Vector2(side * 3.0, side * 7.0), Vector2(s.front_z - 16.0, s.front_z - 9.0), M.DARK, 0)
		_paint_top(r, Vector2(side * (s.half_w - 3.5), side * (s.half_w - 0.6)), Vector2(14.0, 28.0), M.DARK, 1)
		for z in [s.cabin_front_z - 1.0, s.cabin_rear_z + 3.0]:
			_paint_top(r, Vector2(side * (s.cabin_base_hw + 1.0), side * (s.half_w - 0.6)), Vector2(z - 0.4, z + 0.4), M.BODY, 1)
	var fz := s.front_axle_z / 2.0 + 4.0
	_paint_top(r, Vector2(s.half_w - 5.0, s.half_w - 1.2), Vector2(fz - 2.0, fz + 2.0), M.RIM, 2)
	_paint_top(r, Vector2(s.half_w - 4.0, s.half_w - 2.2), Vector2(fz - 1.0, fz + 1.0), M.DARK, 1)


# --- efeitos HD -------------------------------------------------------------------------

## Halo das duas lanternas de um lado (2 quadros: aceso, freando). O meio fica vazio para a
## lente desenhada aparecer; xadrez de cores da paleta (sem transparência parcial).
static func lamp_glow(ps: float = 1.0) -> PixelCanvas:
	var fw := maxi(3, roundi(19 * ps)) | 1
	var fh := maxi(3, roundi(11 * ps)) | 1
	var c := PixelCanvas.new(fw * 2, fh)
	# anel em volta do par de lanternas de um lado (as lentes ficam à mostra no meio)
	var inner := Vector2(6.1, 3.0) * ps
	for frame in 2:
		var outer := (Vector2(7.2, 4.0) if frame == 0 else Vector2(9.0, 5.2)) * ps
		for y in fh:
			for x in fw:
				var p := Vector2(x + 0.5 - fw / 2.0, y + 0.5 - fh / 2.0)
				var di := Vector2(p.x / inner.x, p.y / inner.y).length()
				var do := Vector2(p.x / outer.x, p.y / outer.y).length()
				if di < 1.0 or do >= 1.0:
					continue
				# 0 junto das lentes, 1 na borda de fora: faixas sólidas que esfriam
				var t := clampf((di - 1.0) / maxf(di / do - 1.0, 0.001), 0.0, 1.0)
				var col := Pal.TAIL_LIGHT
				if frame == 1:
					col = Pal.BRAKE_LIGHT if t < 0.4 else (Pal.TAIL_LIGHT if t < 0.75 else Pal.CAR_RED_LIGHT)
				c.set_px(frame * fw + x, y, col)
	return c


## Chama do nitro de um par de escapes (4 quadros): língua de fogo em aglomerados de pixels,
## núcleo quase branco, amarelo, laranja e borda vermelha, que abre para baixo e tremula.
static func flame(frame: int, ps: float = 1.0) -> PixelCanvas:
	var w := maxi(3, roundi(20 * ps))
	var h := maxi(3, roundi(18 * ps))
	var c := PixelCanvas.new(w, h)
	var rng := PixelCanvas.seeded_rng(7301 + frame * 31)
	var length := (14.0 + (frame % 2) * 3.0 + rng.randf_range(-1.0, 1.0)) * ps
	var layers: Array[Vector3] = [Vector3(Pal.RED, 8.5, 0.0), Vector3(Pal.ORANGE, 6.5, 0.6), Vector3(Pal.YELLOW, 4.4, 1.2), Vector3(Pal.HD_LAMP_CORE, 2.4, 1.6), Vector3(Pal.WHITE, 1.1, 2.0)]
	var wobble: Array[float] = []
	for y in h:
		wobble.append(rng.randf_range(-0.9, 0.9))
	for layer in layers:
		var half_max: float = layer.y * ps
		for y in h:
			var t := float(y) / length
			if t > 1.0:
				continue
			var shape := sin(minf(t * 1.25, 1.0) * PI * 0.92)
			var half := half_max * (0.35 + 0.65 * shape) * (1.0 - 0.55 * t * t) + wobble[y] * 0.6 * ps
			if y < layer.z * ps:
				continue
			var cx := w / 2.0 + wobble[(y + frame) % h] * 0.5 * t * ps
			for x in w:
				if absf(x + 0.5 - cx) < half:
					c.set_px(x, y, int(layer.x))
	# línguas soltas na ponta (aglomerados de 2 px)
	for k in 3:
		var tx := roundi(w / 2.0 + rng.randf_range(-4.0, 4.0) * ps)
		var ty := roundi(length + rng.randf_range(-1.0, 2.0) * ps)
		for dy in 2:
			for dx in 2:
				if c.inside(tx + dx, ty + dy):
					c.set_px(tx + dx, ty + dy, Pal.ORANGE if k == 0 else Pal.RED)
	return c


## Reflexo do fogo no asfalto (4 quadros): miolo amarelo, anel laranja e borda vermelha
## pontilhada; maior que o da arte original (um par de escapes por chama).
static func nitro_glow(ps: float = 1.0) -> PixelCanvas:
	var w := maxi(3, roundi(38 * ps))
	var h := maxi(3, roundi(11 * ps))
	var c := PixelCanvas.new(w * 4, h)
	for frame in 4:
		var rng := PixelCanvas.seeded_rng(7601 + frame * 13)
		var rx := (17.5 + rng.randf_range(-1.5, 1.0)) * ps
		var ry := (4.6 + rng.randf_range(-0.4, 0.4)) * ps
		for y in h:
			for x in w:
				var d := Vector2((x + 0.5 - w / 2.0) / rx, (y + 0.5 - h / 2.0) / ry).length()
				var col := -1
				if d < 0.28:
					col = Pal.HD_LAMP_CORE
				elif d < 0.5:
					col = Pal.YELLOW
				elif d < 0.72:
					col = Pal.ORANGE
				elif d < 0.88 and (x + y + frame) % 2 == 0:
					col = Pal.ORANGE
				elif d < 1.0 and (x + 2 * y + frame) % 4 == 0:
					col = Pal.RED
				if col >= 0:
					c.set_px(frame * w + x, y, col)
	return c


# --- folhas ------------------------------------------------------------------------------

const YAWS_DEG: Array[float] = [-13.0, -6.0, 0.0, 6.0, 13.0]
const PITCHES_DEG: Array[float] = [-5.0, 0.0, 5.0]
const VARIANTS := 4
const PHASES := Model.TREAD_PHASES


static func _canvas(cols: PackedInt32Array, size: Vector2i) -> PixelCanvas:
	var c := PixelCanvas.new(size.x, size.y)
	for i in cols.size():
		if cols[i] >= 0:
			c.set_px(i % size.x, i / size.x, cols[i])
	c.outline(Pal.INK)
	return c


## Folha vista de trás no mesmo arranjo da original: coluna = virada × 3 + fase, linha =
## inclinação × 4 + variação (normal, freando, sujo, sujo e freando).
static func rear_sheet(id: StringName, ps: float, frame: Vector2i, anchor: Vector2) -> PixelCanvas:
	var sheet := PixelCanvas.new(frame.x * YAWS_DEG.size() * PHASES, frame.y * PITCHES_DEG.size() * VARIANTS)
	for pi in PITCHES_DEG.size():
		for yi in YAWS_DEG.size():
			for phase in PHASES:
				var r := render(id, YAWS_DEG[yi], PITCHES_DEG[pi], phase, ps, frame, anchor)
				for v in VARIANTS:
					sheet.blit(_canvas(colors(r, id, v % 2 == 1, v >= 2), frame), (yi * PHASES + phase) * frame.x, (pi * VARIANTS + v) * frame.y)
	return sheet


static func rear_anchors(id: StringName, ps: float, frame: Vector2i, anchor: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pi in PITCHES_DEG.size():
		for yi in YAWS_DEG.size():
			var r := render(id, YAWS_DEG[yi], PITCHES_DEG[pi], 0, ps, frame, anchor)
			out.append({exhausts = r.exhausts, rear_tires = r.rear_tires, lamps = r.lamps, front = r.front})
	return out


## Carros de longe (mesmas escalas e arranjo da original), desenhados direto em cada tamanho.
static func far_sheet(id: StringName, ps: float, frame: Vector2i, anchor: Vector2, scales: Array[float]) -> Dictionary:
	var rows: Array[Array] = []
	var width := 0
	var height := 0
	for sc in scales:
		var size := Vector2i(ceili(frame.x * sc), ceili(frame.y * sc))
		var frames: Array[PixelCanvas] = []
		var bottom := 0
		for yi in YAWS_DEG.size():
			var r := render(id, YAWS_DEG[yi], 0.0, 0, ps * sc, size, anchor * sc)
			for v in 2:
				var c := _canvas(colors(r, id, v == 1, false), size)
				frames.append(c)
				bottom = maxi(bottom, _last_row(c) + 1)
		rows.append([frames, bottom])
		width = maxi(width, frames[0].width * frames.size())
		height += bottom
	var sheet := PixelCanvas.new(width, height)
	var rects: Array[Rect2i] = []
	var y := 0
	for row in rows:
		var frames: Array = row[0]
		var h: int = row[1]
		for k in frames.size():
			var c: PixelCanvas = frames[k]
			var cut := PixelCanvas.new(c.width, h)
			cut.blit(c, 0, 0)
			sheet.blit(cut, k * c.width, y)
			rects.append(Rect2i(k * c.width, y, c.width, h))
		y += h
	return {canvas = sheet, rects = rects}


static func _last_row(c: PixelCanvas) -> int:
	for y in range(c.height - 1, -1, -1):
		for x in c.width:
			if c.is_opaque(x, y):
				return y
	return -1


static func top_sheet(id: StringName) -> PixelCanvas:
	var f := TOP_FRAME
	var sheet := PixelCanvas.new(f.x * 16, f.y)
	for mask in 16:
		var r := render_top(id, mask)
		sheet.blit(_canvas(colors(r, id, false, false), f), mask * f.x, 0)
	return sheet


static func top_shadow(id: StringName) -> PixelCanvas:
	var f := TOP_FRAME
	var r := render_top(id, 0)
	var c := PixelCanvas.new(f.x, f.y)
	for i in r.mat.size():
		if r.mat[i] >= 0:
			c.set_px(i % f.x, i / f.x, Pal.ASPHALT_DARK)
	return c


static func top_anchors(id: StringName) -> Dictionary:
	var r := render_top(id, 0)
	var mid := Vector2(TOP_FRAME) / 2.0
	var wheels := PackedVector2Array()
	for p in r.rear_tires:
		wheels.append(p - mid)
	return {wheels = wheels, front = r.front - mid}
