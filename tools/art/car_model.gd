extends RefCounted
@warning_ignore_start("integer_division")
## Modelos dos carros em faces planas, renderizados em pixel art por script (ADR-0006):
## projeção ortográfica vista de trás e um pouco de cima, z-buffer e 5 tons por cor
## (sombra, escuro, médio, claro, brilho). O tom de cada pixel vem da luz na face (do alto
## à esquerda), de um degradê em faixas (mais claro em cima, mais escuro embaixo) e de um
## fio de brilho na aresta de cima de cada face, como nos sprites de 16 bits. Assim cada
## quadro é o carro de verdade girado: virando aparece a lateral do lado da curva e a roda
## dianteira esterçada; na subida aparece mais tampa e teto, na descida menos.
## Desenhos nossos (arquétipos da época, sem marca nem modelo real; ADR-0006).
##
## Unidades = pixels. Eixos: x para a direita, y para cima, z para a frente; origem no
## chão, no meio do eixo traseiro (o carro gira em torno dele: os pneus de trás quase não
## saem do lugar entre os quadros).

const Pal := preload("res://scripts/art/top_racer_palette.gd")

const FRAME := Vector2i(88, 44)
const ANCHOR := Vector2(44.0, 41.0)
const ELEVATION_DEG := 7.0
const LIGHT := Vector3(-0.4, 1.0, -0.35)

enum Mat { BODY, GLASS, TIRE_A, TIRE_B, RIM, TRIM, DARK, LAMP, PLATE, PIPE, WELL, SEAT }

## Cor da lataria de cada carro (5 tons, do mais escuro ao brilho).
const BODY_RAMPS: Dictionary = {
	&"vermelho": [Pal.CAR_RED_SHADOW, Pal.RED_DARK, Pal.RED, Pal.CAR_RED_LIGHT, Pal.CAR_RED_HI],
	&"branco": [Pal.CAR_WHITE_SHADOW, Pal.CAR_WHITE_DARK, Pal.CAR_WHITE, Pal.CAR_WHITE_LIGHT, Pal.CAR_WHITE_HI],
	&"roxo": [Pal.CAR_PURPLE_SHADOW, Pal.CAR_PURPLE_DARK, Pal.CAR_PURPLE, Pal.CAR_PURPLE_LIGHT, Pal.CAR_PURPLE_HI],
	&"azul": [Pal.CAR_BLUE_SHADOW, Pal.CAR_BLUE_DARK, Pal.CAR_BLUE, Pal.CAR_BLUE_LIGHT, Pal.CAR_BLUE_HI],
}
## Os outros materiais (5 tons cada).
const RAMPS: Dictionary = {
	Mat.GLASS: [Pal.INK, Pal.HAZE_DARK, Pal.HAZE_DARK, Pal.HAZE, Pal.GLASS_HI],
	Mat.TIRE_A: [Pal.INK, Pal.INK, Pal.INK, Pal.GREY_DARK, Pal.GREY_DARK],
	Mat.TIRE_B: [Pal.GREY_DARK, Pal.GREY_DARK, Pal.GREY, Pal.GREY, Pal.GREY_LIGHT],
	Mat.RIM: [Pal.GREY_DARK, Pal.GREY, Pal.GREY_LIGHT, Pal.GREY_LIGHT, Pal.WHITE],
	Mat.TRIM: [Pal.INK, Pal.GREY_DARK, Pal.GREY, Pal.GREY_LIGHT, Pal.GREY_LIGHT],
	Mat.DARK: [Pal.INK, Pal.INK, Pal.GREY_DARK, Pal.GREY_DARK, Pal.GREY],
	Mat.LAMP: [Pal.TAIL_LIGHT, Pal.TAIL_LIGHT, Pal.TAIL_LIGHT, Pal.TAIL_LIGHT, Pal.TAIL_LIGHT],
	Mat.PLATE: [Pal.BONE, Pal.BONE, Pal.BONE, Pal.BONE, Pal.WHITE],
	Mat.PIPE: [Pal.GREY, Pal.GREY_LIGHT, Pal.GREY_LIGHT, Pal.GREY_LIGHT, Pal.WHITE],
	Mat.WELL: [Pal.INK, Pal.INK, Pal.INK, Pal.INK, Pal.INK],
	Mat.SEAT: [Pal.INK, Pal.BROWN_DARK, Pal.BROWN_DARK, Pal.BROWN, Pal.BROWN_LIGHT],
}

const WHEEL_SIDES := 12
## Fases da banda de rodagem e distância (px) entre as linhas claras: a cada fase as
## linhas descem 1 px, como a borracha passando de cima para baixo com o carro andando.
const TREAD_PHASES := 3
const TREAD_PERIOD := 3
const REAR_Z := -10.0


## Forma de um carro: as medidas que mudam de um modelo para outro.
class Shape:
	var half_w := 24.0
	var front_z := 70.0
	var front_axle_z := 52.0
	## Base da carroceria: o pneu aparece só abaixo dela (≈ 20% da altura do carro visto de
	## trás; o original mostra ~13%, medido no emulador em 2026-11-14). Para-choque, difusor,
	## escapes e o ponto da chama do nitro acompanham esta altura.
	var sill_y := 5.5
	var rear_top := 15.0
	var nose_top := 13.0
	var nose_inset := 3.0
	## Tampa traseira (de REAR_Z até deck_end_z) e onde começa a cabine.
	var deck_y := 17.0
	var deck_end_z := 20.0
	## Cabine: base e teto (meias larguras, alturas, z); open_top = sem teto (targa).
	var cabin_base_hw := 18.0
	var cabin_roof_hw := 13.0
	var cabin_rear_z := 18.0
	var cabin_roof_rear_z := 28.0
	var cabin_roof_front_z := 38.0
	var cabin_front_z := 46.0
	var roof_y := 23.0
	var open_top := false
	## Aerofólio alto sobre suportes (muscle).
	var wing := false
	## Lanternas: blocos (meia largura externa e interna) ou pares redondos.
	var lamp_outer := 22.0
	var lamp_inner := 10.0
	var round_lamps := false
	## Escapes (x de cada um) e pneus (raio, largura).
	var exhausts: Array[float] = [-14.0, -10.0, 10.0, 14.0]
	var wheel_r := 7.0
	var wheel_w := 12.0
	## Quanto o pneu passa da lateral da carroceria (a vista de cima mostra um pouco mais).
	var wheel_out := 0.4
	var side_intake := true
	## Detalhes que tiram o carro do genérico: retrovisores, frisos nas lanternas,
	## para-choque cromado, defletor no teto e paralamas traseiros alargados.
	var mirrors := true
	var lamp_slats := false
	var chrome_bumper := false
	var roof_spoiler := false
	var flares := false


## Formas dos 4 carros.
static func shape_of(id: StringName) -> Shape:
	var s := Shape.new()
	s.lamp_slats = true
	match id:
		&"branco":
			# GT de motor dianteiro: bolha de vidro mais à frente, traseira cheia e alta,
			# lanternas redondas aos pares, um escape de cada lado
			s.half_w = 23.0
			s.front_z = 74.0
			s.front_axle_z = 56.0
			s.rear_top = 17.0
			s.deck_y = 18.0
			s.deck_end_z = 12.0
			s.cabin_base_hw = 19.0
			s.cabin_roof_hw = 14.0
			s.cabin_rear_z = 10.0
			s.cabin_roof_rear_z = 22.0
			s.cabin_roof_front_z = 34.0
			s.cabin_front_z = 44.0
			s.roof_y = 25.0
			s.round_lamps = true
			s.exhausts = [-17.0, 17.0]
			s.side_intake = false
			s.lamp_slats = false
			s.chrome_bumper = true
			s.roof_spoiler = true
		&"roxo":
			# muscle de cauda longa com aerofólio alto, pneus gordos e escapes no meio
			s.half_w = 25.0
			s.rear_top = 15.0
			s.deck_y = 16.0
			s.deck_end_z = 24.0
			s.cabin_rear_z = 22.0
			s.cabin_roof_rear_z = 30.0
			s.roof_y = 22.0
			s.wing = true
			s.wheel_w = 13.0
			s.exhausts = [-7.0, -3.0, 3.0, 7.0]
			s.lamp_outer = 23.0
			s.lamp_inner = 12.0
			s.side_intake = false
			s.lamp_slats = false
			s.flares = true
		&"azul":
			# targa aberto e baixo, com dois encostos e arco de segurança
			s.half_w = 23.0
			s.rear_top = 14.0
			s.deck_y = 15.0
			s.nose_top = 11.0
			s.open_top = true
			s.roof_y = 21.0
			s.lamp_outer = 21.0
			s.lamp_inner = 11.0
			s.exhausts = [-9.0]
			s.lamp_slats = false
			s.mirrors = true
	return s


## Vista de cima (cena de pit): o mesmo modelo, câmera olhando para baixo, frente para a
## direita e o lado esquerdo do carro para o alto. TOP_SCALE px por unidade do modelo.
const TOP_SCALE := 0.66
const TOP_FRAME := Vector2i(60, 40)
## Na vista de cima o pneu passa um pouco mais da lateral (para a troca aparecer).
const TOP_WHEEL_OUT := 3.0


## Render do carro `id` visto de cima. `skip_wheels`: rodas sem pneu (bits de `_faces`).
## `wheels` volta com o centro de cada roda na tela (trás-esq., trás-dir., frente-esq.,
## frente-dir.), e `front` com o meio do para-choque da frente.
static func render_top(id: StringName, skip_wheels: int = 0) -> Render:
	var s := shape_of(id)
	s.wheel_out = TOP_WHEEL_OUT
	var faces := _faces(s, 0, 0.0, skip_wheels)
	var r := Render.new()
	r.size = TOP_FRAME
	var mid_z := (REAR_Z + s.front_z) / 2.0
	r.anchor = Vector2(TOP_FRAME.x / 2.0 - mid_z * TOP_SCALE, TOP_FRAME.y / 2.0)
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
	var light := LIGHT.normalized()
	for fi in faces.size():
		var f := faces[fi]
		var pts: Array[Vector3] = []
		for p in f.points:
			pts.append(_view_top(p))
		var normal := (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
		if normal.z >= 0.0:
			continue
		var world_n := (f.points[1] - f.points[0]).cross(f.points[2] - f.points[0]).normalized()
		while r.normals.size() <= fi:
			r.normals.append(Vector3.ZERO)
		r.normals[fi] = world_n
		_raster(pts, f.points, f.bias, f.mat, _level(world_n.dot(light)), fi, r, zbuf)
	_shade_top(r, s)
	_details_top(r, s)
	var cx: float = s.half_w + s.wheel_out - s.wheel_w / 2.0
	for z in [0.0, s.front_axle_z]:
		for side in [-1.0, 1.0]:
			var v := _view_top(Vector3(side * cx, s.wheel_r, z))
			r.rear_tires.append(Vector2(r.anchor.x + v.x, r.anchor.y - v.y))
	var fv := _view_top(Vector3(0.0, s.nose_top, s.front_z))
	r.front = Vector2(r.anchor.x + fv.x, r.anchor.y - fv.y)
	return r


## Câmera de cima: x da tela = frente do carro, y da tela = lado esquerdo para o alto,
## profundidade = altura (o mais alto fica na frente). Rotação própria (sem espelhar).
static func _view_top(p: Vector3) -> Vector3:
	return Vector3(p.z, -p.x, -p.y) * TOP_SCALE


## Tons da vista de cima: quanto mais alto, mais claro (teto e capô claros, laterais e
## para-lamas mais escuros); vidro com reflexo em faixa; bordas com luz vinda do alto à
## esquerda.
static func _shade_top(r: Render, s: Shape) -> void:
	var shade := r.shade.duplicate()
	var w := r.size.x
	for y in r.size.y:
		for x in w:
			var i := y * w + x
			var m := r.mat[i]
			if m != Mat.BODY and m != Mat.GLASS:
				continue
			var nrm := r.normals[r.face[i]]
			var t := clampf((r.height[i] - s.sill_y) / maxf(s.roof_y - s.sill_y, 1.0), 0.0, 1.0)
			var v: float
			if m == Mat.GLASS:
				v = 1.2 + 0.8 * t
				if posmod(x + 2 * y, 11) < 2:
					v += 1.6
			else:
				v = 1.0 + 1.5 * t + 0.6 * clampf(nrm.y, 0.0, 1.0)
			var up := y == 0 or r.face[i - w] != r.face[i]
			var left := x == 0 or r.face[i - 1] != r.face[i]
			var down := y == r.size.y - 1 or r.face[i + w] != r.face[i]
			# sombra de 1 px do que está mais alto logo atrás ou acima (aerofólio, cabine)
			var occluded := (x > 0 and r.mat[i - 1] >= 0 and r.height[i - 1] - r.height[i] > 2.0) \
					or (y > 0 and r.mat[i - w] >= 0 and r.height[i - w] - r.height[i] > 2.0)
			if occluded:
				v = 0.2
			elif up or left:
				v += 0.9
			elif down:
				v -= 0.7
			shade[i] = clampi(_quantize(v, x, y), 0, 4)
	r.shade = shade


## Detalhes que só a vista de cima mostra, pintados sobre a lataria já renderizada (não
## mudam a vista de trás): faróis na frente, lanternas na traseira, vinco do capô, frestas
## das portas, tampa do combustível do lado direito (onde o frentista encaixa o bico) e,
## nos carros com entrada de ar, as grelhas da tampa do motor.
static func _details_top(r: Render, s: Shape) -> void:
	var nose_hw := s.half_w - s.nose_inset
	for side in [-1.0, 1.0]:
		# faróis: lentes claras nos cantos da frente
		_paint_top(r, s, Vector2(side * (nose_hw - 8.0), side * (nose_hw - 2.0)), Vector2(s.front_z - 4.0, s.front_z - 0.5), Mat.GLASS, 4)
		# lanternas: filete vermelho nos cantos de trás
		_paint_top(r, s, Vector2(side * s.lamp_inner, side * (s.lamp_outer + 1.0)), Vector2(REAR_Z, REAR_Z + 1.6), Mat.LAMP, 2)
		# frestas das portas (dianteira e traseira), da lateral até a cabine
		for z in [s.cabin_front_z - 2.0, s.cabin_rear_z + 2.0]:
			_paint_top(r, s, Vector2(side * (s.cabin_base_hw + 1.0), side * (s.half_w - 0.5)), Vector2(z - 0.5, z + 0.5), Mat.BODY, 0)
	# vinco do capô
	_paint_top(r, s, Vector2(-0.6, 0.6), Vector2(s.cabin_front_z + 3.0, s.front_z - 6.0), Mat.BODY, 1)
	# tampa do combustível: lado direito do carro, entre as rodas
	var fz := s.front_axle_z / 2.0
	_paint_top(r, s, Vector2(s.half_w - 4.5, s.half_w - 1.0), Vector2(fz - 2.0, fz + 2.0), Mat.RIM, 1)
	_paint_top(r, s, Vector2(s.half_w - 3.5, s.half_w - 2.0), Vector2(fz - 1.0, fz + 1.0), Mat.DARK, 1)
	if s.side_intake:
		# grelhas na tampa do motor, atrás da cabine
		for k in 4:
			var z := s.cabin_rear_z - 3.5 - k * 3.03
			for side in [-1.0, 1.0]:
				_paint_top(r, s, Vector2(side * 4.5, side * 11.0), Vector2(z - 0.2, z + 0.2), Mat.DARK, 1)


## Pinta um retângulo do modelo (x de `xs.x` a `xs.y`, z de `zs.x` a `zs.y`) visto de cima,
## só onde já há lataria (não muda a silhueta).
static func _paint_top(r: Render, s: Shape, xs: Vector2, zs: Vector2, mat: int, shade: int) -> void:
	var a := _view_top(Vector3(minf(xs.x, xs.y), 0.0, minf(zs.x, zs.y)))
	var b := _view_top(Vector3(maxf(xs.x, xs.y), 0.0, maxf(zs.x, zs.y)))
	var p0 := Vector2(r.anchor.x + minf(a.x, b.x), r.anchor.y - maxf(a.y, b.y))
	var p1 := Vector2(r.anchor.x + maxf(a.x, b.x), r.anchor.y - minf(a.y, b.y))
	for y in range(floori(p0.y), maxi(ceili(p1.y), floori(p0.y) + 1)):
		for x in range(floori(p0.x), maxi(ceili(p1.x), floori(p0.x) + 1)):
			if x < 0 or y < 0 or x >= r.size.x or y >= r.size.y:
				continue
			var i := y * r.size.x + x
			if r.mat[i] == Mat.BODY:
				r.mat[i] = mat
				r.shade[i] = shade


## Uma face plana convexa (normal para fora).
class Face:
	var points: Array[Vector3]
	var mat: int
	var bias: float

	func _init(pts: Array[Vector3], material: int, depth_bias: float = 0.0) -> void:
		points = pts
		mat = material
		bias = depth_bias


## Resultado de um render: por pixel, o material, o tom (0..4), a face (-1 = vazio) e a
## altura no modelo; os pontos de referência na tela.
class Render:
	var mat := PackedInt32Array()
	var shade := PackedInt32Array()
	var face := PackedInt32Array()
	var height := PackedFloat32Array()
	## Normal de cada face já girada (para o tom por pixel).
	var normals: Array[Vector3] = []
	var exhausts: Array[Vector2] = []
	## Fase da banda de rodagem deste quadro.
	var phase := 0
	## Tamanho do quadro e onde fica a origem do modelo na tela (vista de trás: FRAME/ANCHOR;
	## vista de cima: o tamanho do carro de cima).
	var size := FRAME
	var anchor := ANCHOR
	## Pixels de tela por unidade do modelo (1 = o quadro grande).
	var scale := 1.0
	var rear_tires: Array[Vector2] = []
	var lamps: Array[Vector2] = []
	var front := Vector2.ZERO


## `scale` < 1 desenha o mesmo modelo menor, direto no tamanho pedido (os carros de longe:
## tamanhos prontos sem reamostrar); os pontos de referência só valem em escala 1.
static func render(id: StringName, yaw_deg: float, pitch_deg: float, phase: int, scale: float = 1.0) -> Render:
	var s := shape_of(id)
	var faces := _faces(s, phase, yaw_deg)
	var r := Render.new()
	r.phase = phase
	if scale != 1.0:
		r.scale = scale
		r.size = Vector2i(ceili(FRAME.x * scale), ceili(FRAME.y * scale))
		r.anchor = ANCHOR * scale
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
	var light := LIGHT.normalized()
	for fi in faces.size():
		var f := faces[fi]
		var pts: Array[Vector3] = []
		for p in f.points:
			pts.append(_view(p, yaw_deg, pitch_deg))
		var normal := (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
		if normal.z >= 0.0:
			continue
		var world_n := _rotate((f.points[1] - f.points[0]).cross(f.points[2] - f.points[0]).normalized(), yaw_deg, pitch_deg)
		while r.normals.size() <= fi:
			r.normals.append(Vector3.ZERO)
		r.normals[fi] = world_n
		_raster(pts, f.points, f.bias, f.mat, _level(world_n.dot(light)), fi, r, zbuf)
	_rims_and_bands(r, s)
	# a chama sai do primeiro e do último escape (num escape só, as duas no mesmo lugar);
	# com 4 escapes (2 por lado), do meio de cada par: o fogo dos dois se mistura
	var flames: Array[float] = [s.exhausts[0], s.exhausts[-1]]
	if s.exhausts.size() == 4:
		flames = [(s.exhausts[0] + s.exhausts[1]) / 2.0, (s.exhausts[2] + s.exhausts[3]) / 2.0]
	for x in flames:
		r.exhausts.append(_screen(_view(Vector3(x, s.sill_y - 1.5, REAR_Z), yaw_deg, pitch_deg)))
	for side in [-1.0, 1.0]:
		var tx: float = side * (s.half_w + s.wheel_out - s.wheel_w / 2.0)
		r.rear_tires.append(_screen(_view(Vector3(tx, 1.0, -2.0), yaw_deg, pitch_deg)))
	r.front = _screen(_view(Vector3(0.0, 2.0, s.front_z), yaw_deg, pitch_deg))
	for side in [-1.0, 1.0]:
		var lx: float = (s.lamp_outer - 6.5) if s.round_lamps else (s.lamp_outer + s.lamp_inner) / 2.0
		r.lamps.append(_screen(_view(Vector3(side * lx, 11.25, REAR_Z), yaw_deg, pitch_deg)))
	return r


## Cor da paleta de cada pixel (-1 = transparente).
static func colors(r: Render, id: StringName, braking: bool, dirty: bool) -> PackedInt32Array:
	var body: Array = BODY_RAMPS[id]
	var out := PackedInt32Array()
	out.resize(r.mat.size())
	for i in r.mat.size():
		var m := r.mat[i]
		if m < 0:
			out[i] = -1
			continue
		var ramp: Array = body if m == Mat.BODY else RAMPS[m]
		var c: int = ramp[r.shade[i]]
		var tire := m == Mat.TIRE_A or m == Mat.TIRE_B
		if tire:
			# borracha escura com linhas claras que descem 1 px por fase
			c = Pal.TREAD_LINE if posmod(i / r.size.x - r.phase, TREAD_PERIOD) == 0 else RAMPS[Mat.TIRE_A][r.shade[i]]
		if m == Mat.LAMP and braking:
			c = Pal.BRAKE_LIGHT
		elif m == Mat.PLATE and _plate_letter(r, i):
			c = Pal.GREY # letras da placa: traços de 1 px na linha do meio
		elif dirty and tire:
			var h := _hash(i % r.size.x, i / r.size.x)
			if h < 0.24:
				c = Pal.GREEN if h < 0.11 else (Pal.GREEN_DARK if h < 0.18 else Pal.BROWN)
		out[i] = c
	return out


## Tom final de cada pixel da lataria e do vidro, a partir de um tom contínuo (em faixas):
## - traseira (face virada para a câmera): escura embaixo, clara em cima, com um vinco
##   claro de 1 px no meio e filete de brilho na aresta de cima;
## - tampas e teto (viradas para cima): claras, brilho na aresta;
## - laterais: o tom da luz, um pouco mais claro no alto;
## - volume: a borda esquerda de cada linha (de onde vem a luz) clareia e a direita escurece;
## - vidro: escuro no alto, mais claro embaixo, com um reflexo diagonal.
static func _rims_and_bands(r: Render, s: Shape) -> void:
	var shade := r.shade.duplicate()
	var span := maxf(s.rear_top - s.sill_y, 1.0)
	for y in r.size.y:
		for x in r.size.x:
			var i := y * r.size.x + x
			var m := r.mat[i]
			if m != Mat.BODY and m != Mat.GLASS:
				continue
			var n := r.normals[r.face[i]]
			var t := clampf((r.height[i] - s.sill_y) / span, 0.0, 1.4)
			var v: float = r.shade[i]
			if m == Mat.GLASS:
				var t_glass := clampf((r.height[i] - s.rear_top) / maxf(s.roof_y - s.rear_top, 1.0), 0.0, 1.0)
				v = 1.2 + 0.9 * (1.0 - t_glass)
				if posmod(x - 2 * y, 13) < 2:
					v += 1.6
				elif _headrest(r, x, y, t_glass):
					v = -2.0 # encosto escuro (o volume não clareia)
			elif -n.z > 0.6:
				v = 0.6 + 1.9 * pow(clampf(t, 0.0, 1.0), 0.9)
				if absf(t - 0.42) < 0.5 / span:
					v = 3.2
			elif n.y > 0.6:
				v = 2.0
			else:
				v = minf(v, 2.0)
			v += _edge_light(r, x, y, m)
			var rim := y == 0 or r.face[i - r.size.x] != r.face[i]
			if rim and v >= 1.0:
				v = maxf(v + 1.2, 3.4)
			shade[i] = clampi(_quantize(v, x, y), 0, 4)
	r.shade = shade


## Pixel do miolo da placa (cercado de placa nos 4 lados) em coluna par: vira um traço
## das letras.
static func _plate_letter(r: Render, i: int) -> bool:
	var x := i % r.size.x
	if x % 2 == 1 or x < 1 or x >= r.size.x - 1 or i < r.size.x or i >= r.mat.size() - r.size.x:
		return false
	for d in [1, -1, r.size.x, -r.size.x]:
		if r.mat[i + d] != Mat.PLATE:
			return false
	return true


## Encostos dos bancos vistos pelo vidro de trás (realismo, skill pixel-art-studio): duas
## manchas escuras na parte de baixo do vidro, a ~1/4 e ~3/4 da largura do vidro na linha.
static func _headrest(r: Render, x: int, y: int, t_glass: float) -> bool:
	if t_glass > 0.42:
		return false
	var row := y * r.size.x
	var x0 := x
	while x0 > 0 and r.mat[row + x0 - 1] == Mat.GLASS:
		x0 -= 1
	var x1 := x
	while x1 < r.size.x - 1 and r.mat[row + x1 + 1] == Mat.GLASS:
		x1 += 1
	var w := x1 - x0 + 1
	if w < 10:
		return false
	var u := (x - x0 + 0.5) / w
	return (u > 0.2 and u < 0.36) or (u > 0.64 and u < 0.8)


## Tom contínuo -> tom da rampa, em faixas sólidas (sem granular a pintura).
static func _quantize(v: float, _x: int, _y: int) -> int:
	return roundi(v)


## Volume arredondado: perto da borda esquerda da peça (luz) clareia, da direita escurece.
static func _edge_light(r: Render, x: int, y: int, m: int) -> float:
	var row := y * r.size.x
	for d in [1, 2]:
		if x - d < 0 or r.mat[row + x - d] != m:
			return 1.0 if d == 1 else 0.5
		if x + d >= r.size.x or r.mat[row + x + d] != m:
			return -1.1 if d == 1 else -0.6
	return 0.0


# --- modelo ----------------------------------------------------------------------------

## `skip_wheels`: rodas sem pneu (bits: 1 trás-esquerda, 2 trás-direita, 4 frente-esquerda,
## 8 frente-direita), só com o cubo (a equipe tirou o pneu no pit).
static func _faces(s: Shape, phase: int, yaw_deg: float, skip_wheels: int = 0) -> Array[Face]:
	var f: Array[Face] = []
	var hw := s.half_w
	var nose_hw := hw - s.nose_inset
	var sill := s.sill_y
	# casco em cunha
	f.append_array(_hexa(
		[Vector3(-hw, sill, REAR_Z), Vector3(hw, sill, REAR_Z), Vector3(hw, s.rear_top, REAR_Z), Vector3(-hw, s.rear_top, REAR_Z)],
		[Vector3(-nose_hw, sill, s.front_z), Vector3(nose_hw, sill, s.front_z), Vector3(nose_hw, s.nose_top, s.front_z), Vector3(-nose_hw, s.nose_top, s.front_z)],
		Mat.BODY))
	# tampa traseira até a cabine
	f.append_array(_hexa(
		[Vector3(-hw + 2.0, s.rear_top, REAR_Z + 1.0), Vector3(hw - 2.0, s.rear_top, REAR_Z + 1.0), Vector3(hw - 3.0, s.deck_y, REAR_Z + 2.0), Vector3(-hw + 3.0, s.deck_y, REAR_Z + 2.0)],
		[Vector3(-hw + 3.0, s.rear_top - 2.0, s.deck_end_z), Vector3(hw - 3.0, s.rear_top - 2.0, s.deck_end_z), Vector3(hw - 5.0, s.deck_y, s.deck_end_z), Vector3(-hw + 5.0, s.deck_y, s.deck_end_z)],
		Mat.BODY))
	if s.open_top:
		_open_cockpit(f, s)
	else:
		_cabin(f, s)
	# capô descendo até o nariz
	f.append(Face.new(_ccw([Vector3(-hw + 5.0, s.rear_top - 1.0, s.cabin_front_z), Vector3(hw - 5.0, s.rear_top - 1.0, s.cabin_front_z), Vector3(nose_hw, s.nose_top, s.front_z), Vector3(-nose_hw, s.nose_top, s.front_z)], Vector3.UP), Mat.BODY, 0.2))
	if s.wing:
		_wing(f, s)
	_details(f, s)
	_rear_face(f, s)
	# entrada de ar lateral e caixas de roda
	for side in [-1.0, 1.0]:
		var x: float = side * (hw + 0.05)
		if s.side_intake:
			f.append(Face.new(_ccw([Vector3(x, 9.0, 14.0), Vector3(x, 9.0, 34.0), Vector3(x, 12.5, 30.0), Vector3(x, 12.5, 18.0)], Vector3(side, 0, 0)), Mat.DARK, 0.3))
		for wz in [0.0, s.front_axle_z]:
			f.append(Face.new(_ccw([Vector3(x, sill - 1.0, wz - 9.0), Vector3(x, sill - 1.0, wz + 9.0), Vector3(x, sill + 5.0, wz + 6.0), Vector3(x, sill + 5.0, wz - 6.0)], Vector3(side, 0, 0)), Mat.WELL, 0.3))
	var steer := clampf(yaw_deg * 1.6, -22.0, 22.0)
	for side in [-1.0, 1.0]:
		var cx: float = side * (hw + s.wheel_out - s.wheel_w / 2.0)
		var bit := 1 if side < 0.0 else 2
		for axle in 2:
			var z: float = 0.0 if axle == 0 else s.front_axle_z
			if skip_wheels & (bit << (2 * axle)) != 0:
				# cubo da roda à mostra, no lado de fora da carroceria
				var hx: float = side * (hw + s.wheel_out - 2.0)
				f.append(Face.new(_ccw([Vector3(hx - 1.5, s.wheel_r + 1.0, z - 3.0), Vector3(hx + 1.5, s.wheel_r + 1.0, z - 3.0), Vector3(hx + 1.5, s.wheel_r + 1.0, z + 3.0), Vector3(hx - 1.5, s.wheel_r + 1.0, z + 3.0)], Vector3.UP), Mat.RIM, 0.2))
				continue
			f.append_array(_wheel(Vector3(cx, s.wheel_r, z), side, 0.0 if axle == 0 else steer, phase, s))
	return f


static func _cabin(f: Array[Face], s: Shape) -> void:
	var rg: Array[Vector3] = [Vector3(-s.cabin_base_hw, s.deck_y - 1.0, s.cabin_rear_z), Vector3(s.cabin_base_hw, s.deck_y - 1.0, s.cabin_rear_z),
		Vector3(s.cabin_roof_hw, s.roof_y, s.cabin_roof_rear_z), Vector3(-s.cabin_roof_hw, s.roof_y, s.cabin_roof_rear_z)]
	var fg: Array[Vector3] = [Vector3(-s.cabin_base_hw, s.rear_top - 1.0, s.cabin_front_z), Vector3(s.cabin_base_hw, s.rear_top - 1.0, s.cabin_front_z),
		Vector3(s.cabin_roof_hw, s.roof_y, s.cabin_roof_front_z), Vector3(-s.cabin_roof_hw, s.roof_y, s.cabin_roof_front_z)]
	f.append(Face.new(_ccw(rg, Vector3(0, 0.4, -1)), Mat.GLASS))
	f.append(Face.new(_ccw(fg, Vector3(0, 0.6, 1)), Mat.GLASS))
	f.append(Face.new(_ccw([rg[3], rg[2], fg[2], fg[3]], Vector3.UP), Mat.BODY))
	f.append(Face.new(_ccw([rg[0], rg[3], fg[3], fg[0]], Vector3.LEFT), Mat.GLASS))
	f.append(Face.new(_ccw([rg[1], rg[2], fg[2], fg[1]], Vector3.RIGHT), Mat.GLASS))
	# colunas traseiras da cor do carro, emoldurando o vidro
	for side in [-1.0, 1.0]:
		var b: float = s.cabin_base_hw
		var t: float = s.cabin_roof_hw
		f.append(Face.new(_ccw([Vector3(side * b, s.deck_y - 1.0, s.cabin_rear_z), Vector3(side * (b - 3.0), s.deck_y - 1.0, s.cabin_rear_z),
			Vector3(side * (t - 2.0), s.roof_y, s.cabin_roof_rear_z), Vector3(side * t, s.roof_y, s.cabin_roof_rear_z)], Vector3(0, 0.4, -1)), Mat.BODY, 0.3))


## Targa aberto: banco à vista, dois encostos carenados e o arco de segurança.
static func _open_cockpit(f: Array[Face], s: Shape) -> void:
	var z0 := s.cabin_rear_z
	f.append(Face.new(_ccw([Vector3(-16.0, s.deck_y - 0.5, z0), Vector3(16.0, s.deck_y - 0.5, z0), Vector3(16.0, s.deck_y - 0.5, s.cabin_front_z), Vector3(-16.0, s.deck_y - 0.5, s.cabin_front_z)], Vector3.UP), Mat.SEAT, 0.1))
	for side in [-1.0, 1.0]:
		var xa: float = minf(side * 4.0, side * 13.0)
		var xb: float = maxf(side * 4.0, side * 13.0)
		f.append_array(_hexa(
			[Vector3(xa, s.deck_y, z0), Vector3(xb, s.deck_y, z0), Vector3(xb - 1.0, s.roof_y, z0 + 4.0), Vector3(xa + 1.0, s.roof_y, z0 + 4.0)],
			[Vector3(xa, s.deck_y, z0 + 12.0), Vector3(xb, s.deck_y, z0 + 12.0), Vector3(xb - 1.0, s.roof_y - 1.0, z0 + 10.0), Vector3(xa + 1.0, s.roof_y - 1.0, z0 + 10.0)],
			Mat.BODY))
	# arco de segurança prateado
	f.append_array(_hexa(
		[Vector3(-15.0, s.roof_y + 1.0, z0 + 6.0), Vector3(15.0, s.roof_y + 1.0, z0 + 6.0), Vector3(15.0, s.roof_y + 3.0, z0 + 6.0), Vector3(-15.0, s.roof_y + 3.0, z0 + 6.0)],
		[Vector3(-15.0, s.roof_y + 1.0, z0 + 8.0), Vector3(15.0, s.roof_y + 1.0, z0 + 8.0), Vector3(15.0, s.roof_y + 3.0, z0 + 8.0), Vector3(-15.0, s.roof_y + 3.0, z0 + 8.0)],
		Mat.TRIM))
	# para-brisa baixo
	f.append(Face.new(_ccw([Vector3(-17.0, s.rear_top - 1.0, s.cabin_front_z), Vector3(17.0, s.rear_top - 1.0, s.cabin_front_z), Vector3(15.0, s.roof_y - 2.0, s.cabin_front_z - 6.0), Vector3(-15.0, s.roof_y - 2.0, s.cabin_front_z - 6.0)], Vector3(0, 0.5, -1)), Mat.GLASS))


## Retrovisores, defletor no teto e paralamas alargados.
static func _details(f: Array[Face], s: Shape) -> void:
	if s.mirrors:
		for side in [-1.0, 1.0]:
			var x0: float = side * (s.cabin_base_hw + 0.5)
			var x1: float = side * (s.cabin_base_hw + 4.0)
			var y0 := s.rear_top + 1.0
			var z0 := s.cabin_front_z - 6.0
			# a parte de trás do espelho é escura (é o que se vê de trás)
			f.append_array(_hexa(
				[Vector3(minf(x0, x1), y0, z0), Vector3(maxf(x0, x1), y0, z0), Vector3(maxf(x0, x1), y0 + 3.0, z0), Vector3(minf(x0, x1), y0 + 3.0, z0)],
				[Vector3(minf(x0, x1), y0, z0 + 3.0), Vector3(maxf(x0, x1), y0, z0 + 3.0), Vector3(maxf(x0, x1), y0 + 3.0, z0 + 3.0), Vector3(minf(x0, x1), y0 + 3.0, z0 + 3.0)],
				Mat.BODY))
			f.append(Face.new(_ccw([Vector3(minf(x0, x1) + 0.5, y0 + 0.5, z0 - 0.05), Vector3(maxf(x0, x1) - 0.5, y0 + 0.5, z0 - 0.05), Vector3(maxf(x0, x1) - 0.5, y0 + 2.5, z0 - 0.05), Vector3(minf(x0, x1) + 0.5, y0 + 2.5, z0 - 0.05)], Vector3(0, 0, -1)), Mat.DARK, 0.4))
	if s.roof_spoiler and not s.open_top:
		var z := s.cabin_roof_rear_z
		f.append_array(_hexa(
			[Vector3(-s.cabin_roof_hw, s.roof_y, z - 1.0), Vector3(s.cabin_roof_hw, s.roof_y, z - 1.0), Vector3(s.cabin_roof_hw, s.roof_y + 1.5, z - 1.0), Vector3(-s.cabin_roof_hw, s.roof_y + 1.5, z - 1.0)],
			[Vector3(-s.cabin_roof_hw, s.roof_y, z + 3.0), Vector3(s.cabin_roof_hw, s.roof_y, z + 3.0), Vector3(s.cabin_roof_hw, s.roof_y + 0.5, z + 3.0), Vector3(-s.cabin_roof_hw, s.roof_y + 0.5, z + 3.0)],
			Mat.BODY))
	if s.flares:
		for side in [-1.0, 1.0]:
			var xa: float = side * s.half_w
			var xb: float = side * (s.half_w + 2.5)
			f.append_array(_hexa(
				[Vector3(minf(xa, xb), s.sill_y, -7.0), Vector3(maxf(xa, xb), s.sill_y, -7.0), Vector3(maxf(xa, xb), s.rear_top - 2.0, -6.0), Vector3(minf(xa, xb), s.rear_top - 1.0, -6.0)],
				[Vector3(minf(xa, xb), s.sill_y, 10.0), Vector3(maxf(xa, xb), s.sill_y, 10.0), Vector3(maxf(xa, xb), s.rear_top - 2.0, 9.0), Vector3(minf(xa, xb), s.rear_top - 1.0, 9.0)],
				Mat.BODY))


## Aerofólio alto sobre dois suportes, com espaço vazado embaixo.
static func _wing(f: Array[Face], s: Shape) -> void:
	var y0 := s.deck_y + 5.0
	f.append_array(_hexa(
		[Vector3(-s.half_w, y0, REAR_Z - 1.0), Vector3(s.half_w, y0, REAR_Z - 1.0), Vector3(s.half_w, y0 + 2.5, REAR_Z - 1.0), Vector3(-s.half_w, y0 + 2.5, REAR_Z - 1.0)],
		[Vector3(-s.half_w, y0 + 1.0, REAR_Z + 6.0), Vector3(s.half_w, y0 + 1.0, REAR_Z + 6.0), Vector3(s.half_w, y0 + 2.0, REAR_Z + 6.0), Vector3(-s.half_w, y0 + 2.0, REAR_Z + 6.0)],
		Mat.BODY))
	for side in [-1.0, 1.0]:
		var x: float = side * 15.0
		f.append_array(_hexa(
			[Vector3(x - 1.0, s.rear_top, REAR_Z + 1.0), Vector3(x + 1.0, s.rear_top, REAR_Z + 1.0), Vector3(x + 1.0, y0, REAR_Z + 1.0), Vector3(x - 1.0, y0, REAR_Z + 1.0)],
			[Vector3(x - 1.0, s.rear_top, REAR_Z + 4.0), Vector3(x + 1.0, s.rear_top, REAR_Z + 4.0), Vector3(x + 1.0, y0, REAR_Z + 4.0), Vector3(x - 1.0, y0, REAR_Z + 4.0)],
			Mat.DARK))


## Traseira: faixa escura com lanternas e placa lisa, para-choque, difusor e escapes.
static func _rear_face(f: Array[Face], s: Shape) -> void:
	var z := REAR_Z
	var hw := s.half_w
	f.append(_rect_rear(-hw + 1.0, hw - 1.0, 9.0, 13.0, z, Mat.DARK))
	for side in [-1.0, 1.0]:
		if s.round_lamps:
			for k in 2:
				var cx: float = side * (s.lamp_outer - 3.0 - k * 7.0)
				f.append(_rect_rear(cx - 2.5, cx + 2.5, 9.5, 12.5, z, Mat.LAMP, 0.6))
		else:
			f.append(_rect_rear(side * s.lamp_outer, side * s.lamp_inner, 10.0, 12.5, z, Mat.LAMP, 0.6))
			if s.lamp_slats:
				f.append(_rect_rear(side * s.lamp_outer, side * s.lamp_inner, 11.0, 11.5, z, Mat.DARK, 0.8))
	f.append(_rect_rear(-5.5, 5.5, 9.5, 12.5, z, Mat.PLATE, 0.6))
	f.append(_rect_rear(-hw, hw, s.sill_y, s.sill_y + 1.0, z, Mat.RIM if s.chrome_bumper else Mat.TRIM))
	f.append(_rect_rear(-11.0, 11.0, s.sill_y - 2.0, s.sill_y, z + 1.0, Mat.TRIM))
	for x in s.exhausts:
		f.append(_rect_rear(x - 2.0, x + 2.0, s.sill_y - 2.5, s.sill_y - 0.5, z - 0.2, Mat.PIPE, 0.8))
		f.append(_rect_rear(x - 1.0, x + 1.0, s.sill_y - 2.0, s.sill_y - 1.0, z - 0.3, Mat.DARK, 1.0))


static func _rect_rear(x0: float, x1: float, y0: float, y1: float, z: float, mat: int, bias: float = 0.4) -> Face:
	var pts: Array[Vector3] = [Vector3(minf(x0, x1), y0, z), Vector3(maxf(x0, x1), y0, z), Vector3(maxf(x0, x1), y1, z), Vector3(minf(x0, x1), y1, z)]
	return Face.new(_ccw(pts, Vector3(0, 0, -1)), mat, bias)


## Roda: prisma de WHEEL_SIDES lados no eixo x; as faixas da banda alternam com a fase.
static func _wheel(center: Vector3, side: float, steer_deg: float, phase: int, s: Shape) -> Array[Face]:
	var out: Array[Face] = []
	var hw := s.wheel_w / 2.0
	var ring_in: Array[Vector3] = []
	var ring_out: Array[Vector3] = []
	var hub: Array[Vector3] = []
	for k in WHEEL_SIDES:
		var a := TAU * (k + 2.0 * phase / TREAD_PHASES) / WHEEL_SIDES
		var dy := cos(a) * s.wheel_r
		var dz := sin(a) * s.wheel_r
		ring_in.append(_steer(center, Vector3(-side * hw, dy, dz), steer_deg))
		ring_out.append(_steer(center, Vector3(side * hw, dy, dz), steer_deg))
		hub.append(_steer(center, Vector3(side * (hw + 0.1), dy * 0.5, dz * 0.5), steer_deg))
	for k in WHEEL_SIDES:
		var k2 := (k + 1) % WHEEL_SIDES
		var quad: Array[Vector3] = [ring_in[k], ring_in[k2], ring_out[k2], ring_out[k]]
		var mid := (ring_in[k] + ring_out[k2]) / 2.0 - center
		out.append(Face.new(_ccw(quad, Vector3(0, mid.y, mid.z)), Mat.TIRE_A if k % 2 == 0 else Mat.TIRE_B))
	var outward := _steer(Vector3.ZERO, Vector3(side, 0, 0), steer_deg)
	out.append(Face.new(_ccw(ring_out, outward), Mat.TIRE_A))
	out.append(Face.new(_ccw(ring_in, -outward), Mat.TIRE_A))
	out.append(Face.new(_ccw(hub, outward), Mat.RIM, 0.2))
	return out


static func _steer(center: Vector3, offset: Vector3, steer_deg: float) -> Vector3:
	return center + offset.rotated(Vector3.UP, deg_to_rad(steer_deg))


static func _hexa(rear: Array, front: Array, mat: int) -> Array[Face]:
	var out: Array[Face] = []
	var c := Vector3.ZERO
	for p in rear + front:
		c += p
	c /= 8.0
	var quads := [rear, front, [rear[0], rear[1], front[1], front[0]], [rear[3], rear[2], front[2], front[3]],
		[rear[0], rear[3], front[3], front[0]], [rear[1], rear[2], front[2], front[1]]]
	for q in quads:
		var pts: Array[Vector3] = []
		var mid := Vector3.ZERO
		for p in q:
			pts.append(p)
			mid += p
		mid /= 4.0
		out.append(Face.new(_ccw(pts, mid - c), mat))
	return out


static func _ccw(pts: Array, outward: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p in pts:
		out.append(p)
	var n := (out[1] - out[0]).cross(out[2] - out[0])
	if n.dot(outward) < 0.0:
		out.reverse()
	return out


# --- câmera e raster -------------------------------------------------------------------

static func _rotate(p: Vector3, yaw_deg: float, pitch_deg: float) -> Vector3:
	var q := p.rotated(Vector3.RIGHT, -deg_to_rad(pitch_deg))
	return q.rotated(Vector3.UP, deg_to_rad(yaw_deg))


static func _view(p: Vector3, yaw_deg: float, pitch_deg: float) -> Vector3:
	var q := _rotate(p, yaw_deg, pitch_deg)
	var e := deg_to_rad(ELEVATION_DEG)
	return Vector3(q.x, q.y * cos(e) + q.z * sin(e), q.z * cos(e) - q.y * sin(e))


static func _screen(v: Vector3) -> Vector2:
	return Vector2(ANCHOR.x + v.x, ANCHOR.y - v.y)


## Tom pela luz na face (0..3; o 4, brilho, fica para as arestas).
static func _level(d: float) -> int:
	if d > 0.75:
		return 3
	if d > 0.42:
		return 2
	if d > 0.12:
		return 1
	return 0


static func _raster(pts: Array[Vector3], model_pts: Array[Vector3], bias: float, mat: int, level: int, face_id: int, r: Render, zbuf: PackedFloat32Array) -> void:
	var scr: Array[Vector3] = []
	for v in pts:
		var sp := Vector2(r.anchor.x + v.x * r.scale, r.anchor.y - v.y * r.scale)
		scr.append(Vector3(sp.x, sp.y, v.z - bias))
	for t in range(1, scr.size() - 1):
		_tri(scr[0], scr[t], scr[t + 1], Vector3(model_pts[0].y, model_pts[t].y, model_pts[t + 1].y), mat, level, face_id, r, zbuf)


static func _tri(a: Vector3, b: Vector3, c: Vector3, heights: Vector3, mat: int, level: int, face_id: int, r: Render, zbuf: PackedFloat32Array) -> void:
	var area := (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
	if absf(area) < 1e-6:
		return
	var x0 := maxi(0, floori(minf(a.x, minf(b.x, c.x))))
	var x1 := mini(r.size.x - 1, ceili(maxf(a.x, maxf(b.x, c.x))))
	var y0 := maxi(0, floori(minf(a.y, minf(b.y, c.y))))
	var y1 := mini(r.size.y - 1, ceili(maxf(a.y, maxf(b.y, c.y))))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var px := x + 0.5
			var py := y + 0.5
			var w0 := ((b.x - px) * (c.y - py) - (b.y - py) * (c.x - px)) / area
			var w1 := ((c.x - px) * (a.y - py) - (c.y - py) * (a.x - px)) / area
			var w2 := 1.0 - w0 - w1
			if w0 < -1e-4 or w1 < -1e-4 or w2 < -1e-4:
				continue
			var depth := w0 * a.z + w1 * b.z + w2 * c.z
			var i := y * r.size.x + x
			if depth < zbuf[i]:
				zbuf[i] = depth
				r.mat[i] = mat
				r.shade[i] = level
				r.face[i] = face_id
				r.height[i] = w0 * heights.x + w1 * heights.y + w2 * heights.z


static func _hash(x: int, y: int) -> float:
	var h := (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(h & 0xffff) / 65535.0
