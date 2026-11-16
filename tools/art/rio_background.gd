extends RefCounted
@warning_ignore_start("integer_division")
## Fundo do Rio de Janeiro em camadas (pistas/05), de trás para a frente: céu (o do deserto),
## nuvens de tempo bom (cúmulos), a distância em panorama (serras na névoa, o Corcovado com
## o Cristo Redentor, o Pão de Açúcar e o Morro da Urca com o bondinho) e a frente em panorama
## (morros verdes, prédios da orla e o mar). Desenho nosso, de memória da paisagem (ADR-0002).
##
## As camadas em panorama dão uma volta inteira por volta da pista (Panorama): a coluna
## `largura × fração do giro` fica no meio da tela. Os marcos são postos onde o traçado do Rio
## manda: o Pão de Açúcar um pouco à esquerda do meio na reta da orla (com o mar à esquerda) e
## o Cristo no meio da reta do alto do morro (RioTrack.SEAFRONT, RioTrack.HILLTOP).
##
## Luz do alto à esquerda: encostas que sobem para a direita ao sol, as outras na sombra;
## sombra fria (névoa azul), luz quente (osso). Contrato de emenda: pintar com
## x_origin = largura dá os mesmos pixels que com 0 (tools/art/check_tiling.gd).

const Pal := preload("res://scripts/art/top_racer_palette.gd")

const CLOUDS_WIDTH: int = 512
const FAR_WIDTH: int = 512
const FAR_HEIGHT: int = 32
const NEAR_WIDTH: int = 768
const NEAR_HEIGHT: int = 24

## Onde cada marco aparece na tela (x de 256), entre o mini-mapa e o conta-giros.
const PAO_SCREEN_X: int = 100
const CRISTO_SCREEN_X: int = 112
## Linha do topo do Corcovado na camada distante (o pé do Cristo fica logo acima).
const CORCOVADO_TOP: int = 14
const SCREEN_CENTRE: int = 128


## Colunas dos marcos nas camadas, tiradas do traçado: {&"pao_de_acucar", &"cristo"} na
## camada distante e {&"orla", &"morro"} (meio da tela na orla e no alto do morro) na da frente.
static func anchors() -> Dictionary:
	var track := RioTrack.build()
	var turns := Panorama.turns(track)
	var seg := TrackData.SEGMENT_LENGTH_M
	var f_orla := Panorama.fraction(turns, track, (RioTrack.SEAFRONT.x + RioTrack.SEAFRONT.y) / 2.0 * seg)
	var f_hill := Panorama.fraction(turns, track, (RioTrack.HILLTOP.x + RioTrack.HILLTOP.y) / 2.0 * seg)
	return {
		&"pao_de_acucar": posmod(PAO_SCREEN_X + roundi(FAR_WIDTH * f_orla), FAR_WIDTH),
		&"cristo": posmod(CRISTO_SCREEN_X + roundi(FAR_WIDTH * f_hill), FAR_WIDTH),
		&"orla": posmod(SCREEN_CENTRE + roundi(NEAR_WIDTH * f_orla), NEAR_WIDTH),
		&"morro": posmod(SCREEN_CENTRE + roundi(NEAR_WIDTH * f_hill), NEAR_WIDTH),
	}


## Ruído 1D periódico em `width`, amostrado em x (espaçamento da grade `cell`, que divide
## `width`), com interpolação suave.
static func _noise(values: Array[float], cell: int, width: int, x: int) -> float:
	var n: int = values.size()
	var p: int = posmod(x, width)
	var i: int = p / cell
	var u: float = float(p % cell) / float(cell)
	u = u * u * (3.0 - 2.0 * u)
	return lerpf(values[i % n], values[(i + 1) % n], u)


static func _random_values(rng: RandomNumberGenerator, count: int) -> Array[float]:
	var out: Array[float] = []
	for i: int in count:
		out.append(rng.randf())
	return out


## Distância de `x` a `centre` dando a volta em `width` (com sinal: + à direita).
static func _wrap_dx(x: int, centre: int, width: int) -> int:
	var d: int = posmod(x - centre, width)
	return d - width if d > width / 2 else d


# ---------------------------------------------------------------------------------- nuvens

## 512×28 cúmulos de tempo bom: torres arredondadas de vários gomos, base reta e sombreada,
## topo ao sol à esquerda. Transparente no resto (a camada desliza devagar sozinha).
static func clouds(rng_seed: int, x_origin: int = 0) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var height: int = 28
	var canvas := PixelCanvas.new(CLOUDS_WIDTH, height)
	for i: int in 6:
		var centre_x: int = i * (CLOUDS_WIDTH / 6) + rng.randi_range(0, 40)
		var base_y: int = 14 + rng.randi_range(0, 9)
		var length: int = rng.randi_range(22, 46)
		var puffs: int = rng.randi_range(3, 5)
		var mask := {}
		for p: int in puffs:
			var t: float = (float(p) + 0.5) / float(puffs) - 0.5
			var px: int = centre_x + roundi(t * length)
			# os gomos do meio sobem mais (torre do cúmulo)
			var r: int = roundi((length / 4.0) * (1.0 - absf(t) * 0.9)) + rng.randi_range(0, 2)
			r = maxi(r, 3)
			for dy: int in range(-r, 1):
				var span: int = floori(sqrt(float(r * r - dy * dy)) + 0.3)
				for dx: int in range(-span, span + 1):
					mask[Vector2i(px + dx, base_y + dy)] = true
		for key: Vector2i in mask:
			var up: bool = mask.has(key + Vector2i(0, -1))
			var left: bool = mask.has(key + Vector2i(-1, 0))
			var right: bool = mask.has(key + Vector2i(1, 0))
			var below2: bool = mask.has(key + Vector2i(0, 2))
			var c: int = Pal.CLOUD
			if not up and not right:
				c = Pal.CLOUD # ombro do lado da sombra: sem borda branca
			if not up or (not left and mask.has(key + Vector2i(1, -1))):
				c = Pal.WHITE # topo e flanco esquerdo ao sol
			if not below2:
				c = Pal.CLOUD_SHADE # barriga sombreada (2 linhas)
			elif not right and up and not mask.has(key + Vector2i(1, 1)):
				c = Pal.CLOUD_SHADE # flanco direito na sombra
			if key.y < 0 or key.y >= height:
				continue
			canvas.set_px(posmod(key.x - x_origin, CLOUDS_WIDTH), key.y, c)
	return canvas


# ------------------------------------------------------------------------------- distância

## 512×32 distância: serras na névoa, o maciço da Tijuca com o Corcovado e o Cristo, e o Pão
## de Açúcar com o Morro da Urca e o bondinho. A linha de baixo encosta no horizonte.
static func far(rng_seed: int, x_origin: int = 0) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var w: int = FAR_WIDTH
	var h: int = FAR_HEIGHT
	var canvas := PixelCanvas.new(w, h)
	var marks := anchors()
	var pao: int = marks[&"pao_de_acucar"]
	var cristo: int = marks[&"cristo"]
	# 1) serras lá atrás (Niterói, Serra do Mar): baixas, claras, quase da cor do céu
	var back: Array[float] = _random_values(rng, 8) # célula 64
	var back_fine: Array[float] = _random_values(rng, 32) # célula 16
	for column: int in w:
		var x: int = column + x_origin
		var top: int = h - 5 - roundi((_noise(back, 64, w, x) * 0.8 + _noise(back_fine, 16, w, x) * 0.2) * 9.0)
		for y: int in range(top, h):
			canvas.set_px(column, y, Pal.CLOUD if y == top else Pal.CLOUD_SHADE)
	# 2) maciço da Tijuca: serra verde na névoa, subindo até o pico do Corcovado
	var ridge: Array[float] = _random_values(rng, 16) # célula 32
	var massif := PackedInt32Array()
	massif.resize(w)
	massif.fill(h)
	var corcovado := PackedInt32Array() # topo do cone do Corcovado (na frente da serra)
	corcovado.resize(w)
	corcovado.fill(h)
	for column: int in w:
		var x: int = column + x_origin
		var dx: int = _wrap_dx(x, cristo, w)
		var reach: int = 100
		if absi(dx) > reach:
			continue
		var t: float = 1.0 - float(absi(dx)) / float(reach)
		var top: float = h - 3.0 - t * t * 9.0 - _noise(ridge, 32, w, x) * 2.5 * t
		# o Corcovado (referências do usuário): agulha de granito com o paredão à direita e a
		# encosta da esquerda mais longa, com um ombro a meia altura
		# o cume é uma ponta de 3 px (o pedestal sobra 1 px de cada lado) que alarga ~2 px por linha
		var steep: float = 2.9 if dx > 0 else 1.53
		var peak: float = float(CORCOVADO_TOP) + pow(maxf(0.0, absf(dx) - 1.0), 0.85) * steep
		if dx < -9:
			peak -= 2.0 * clampf(1.0 - absf(dx + 15.0) / 6.0, 0.0, 1.0) # o ombro
		# os dois morros gêmeos lá na ponta da serra (arredondados, mais baixos)
		var twin: float = h
		for c: int in [-70, -61]:
			var d: float = float(dx - c) / 5.0
			twin = minf(twin, 19.0 + d * d * 1.6)
		massif[column] = roundi(minf(minf(top, peak), twin))
		corcovado[column] = roundi(peak)
	_paint_massif(canvas, massif, x_origin, cristo, corcovado)
	_paint_cristo(canvas, cristo, x_origin, massif[posmod(cristo - x_origin, w)] + 1)
	# 3) Morro da Urca (baixo, largo, verde) e o Pão de Açúcar
	_paint_urca_and_pao(canvas, pao, x_origin)
	return canvas


## Encostas do maciço: miolo verde azulado da mata na distância, encosta ao sol mais clara,
## encosta na sombra azul, e o paredão nu de granito logo abaixo do pico.
static func _paint_massif(canvas: PixelCanvas, top_of: PackedInt32Array, x_origin: int, peak_x: int, corcovado: PackedInt32Array) -> void:
	var w: int = canvas.width
	var h: int = canvas.height
	for column: int in w:
		var top: int = top_of[column]
		if top >= h:
			continue
		var x: int = column + x_origin
		# tendência da encosta em 4 colunas (o ruído miúdo não vira risco de sombra)
		var trend: int = top_of[posmod(column + 2, w)] - top_of[posmod(column - 2, w)]
		var dx: int = _wrap_dx(x, peak_x, w)
		for y: int in range(top, h):
			var depth: int = y - top
			var c: int = Pal.FROST_GREEN
			if trend >= 2:
				c = Pal.HAZE_DARK if depth < 3 else Pal.FROST_GREEN # encosta de costas para a luz
			elif depth == 0:
				c = Pal.HAZE_LIGHT # borda ao sol, na névoa
			# mata na névoa: copas em grupos de 2 px (luz em cima, sombra embaixo), desencontradas
			var p: int = posmod(x, w)
			if c == Pal.FROST_GREEN and depth >= 2 and y < h - 2:
				var cell: int = (p / 2 * 7 + y * 5) % 11
				if cell == 0 and trend < 2 and posmod(y, 2) == 0:
					c = Pal.HAZE_LIGHT # copa ao sol (traço de 2 px)
			if y >= corcovado[column]:
				c = _corcovado_px(dx, y, y - corcovado[column], corcovado, column, w)
			canvas.set_px(column, y, c)


## Um pixel do Corcovado (referências do usuário): faixas de **granito rosado** (lajes com a
## quina ao sol clara, o corpo malva, estrias verticais e o pé de cada laje na sombra da mata de
## cima) alternando, em diagonal, com faixas de **mata em bolotas** (copa com o topo lima, a luz
## à esquerda e a sombra embaixo à direita). A face da direita, de costas para o sol, fica um
## tom abaixo. Mata no cocuruto (onde fica a plataforma) e no pé do morro.
static func _corcovado_px(dx: int, y: int, depth: int, top_of: PackedInt32Array, column: int, w: int) -> int:
	var shade: int = 1 if dx > 2 else 0
	# o cume onde a plataforma assenta é de rocha nua (como no Corcovado de verdade): quina
	# clara ao sol, a face da direita na sombra; a mata começa logo abaixo e dos lados
	var below: int = y - CORCOVADO_TOP
	if below <= 6 and dx >= -1 - below and dx <= 1 + below and not (below >= 3 and dx < -below / 2 - 1):
		if depth == 0:
			return Pal.GRANITE_HI if dx < 1 else Pal.GRANITE_DARK
		if dx <= -1 - below / 3:
			return Pal.GRANITE_HI if depth == 1 else Pal.GRANITE_LIGHT
		if dx >= 2:
			return Pal.GRANITE_DARK if posmod(dx, 2) == 0 else Pal.GRANITE_SHADOW
		return Pal.GRANITE_LIGHT if dx < 1 else Pal.GRANITE
	var forest: bool = depth <= 1 or y >= FAR_HEIGHT - 3
	# borda de mata nas duas encostas (o granito fica no miolo, como nas referências)
	if top_of[posmod(column - 2, w)] > y or top_of[posmod(column + 2, w)] > y:
		forest = true
	# faixas em diagonal (descem para a direita): lajes de 6 linhas e mata de 3, com o desenho
	# quebrado de 3 em 3 colunas
	var jog: int = posmod((dx + 40) / 3 * 7, 3)
	var band: int = posmod(y - (dx + 40) / 2 + jog, 9)
	if not forest and band >= 6:
		forest = true
	if forest:
		return _forest_px(dx + 40, y, depth, shade)
	var rocks: Array[int] = [Pal.GRANITE_HI, Pal.GRANITE_LIGHT, Pal.GRANITE, Pal.GRANITE_DARK, Pal.GRANITE_SHADOW]
	var tone: int = 1
	if band == 0:
		tone = 3 # o pé da mata de cima faz sombra no alto da laje
	elif band == 1 and posmod(dx, 3) != 2:
		tone = 0 # a quina da laje ao sol
	elif posmod(dx * 2 + y + (dx + 40) / 5, 7) == 0:
		tone = 2 # rachadura curta em diagonal, acompanhando a encosta
	# o paredão da direita (perto da borda do morro) mais escuro
	var edge: int = top_of[posmod(column + 1, w)] - top_of[column]
	if dx > 0 and edge >= 1:
		tone = maxi(tone, 3)
	return rocks[mini(4, tone + shade)]


## Mata em bolotas (referências do usuário): copas em células de 4×3 desencontradas, topo lima
## de 2 px, luz à esquerda e sombra embaixo à direita; cada célula sorteia um tom (umas copas
## mais fundas, umas viram o vão de sombra). `u` é a coluna (≥ 0), `shade` desce um tom.
static func _forest_px(u: int, y: int, depth: int, shade: int) -> int:
	# bolotas de copa em células de 4×3 desencontradas; cada célula sorteia um tom (umas
	# copas mais escuras, umas viram o vão de sombra entre as copas)
	var row_cell: int = y / 3
	var shift: int = 2 if row_cell % 2 == 1 else 0
	var col_cell: int = (u + shift) / 4
	var cx: int = posmod(u + shift, 4)
	var cy: int = posmod(y, 3)
	var hv: int = posmod(col_cell * 7 + row_cell * 13 + col_cell * row_cell, 6)
	var greens: Array[int] = [Pal.GREEN_HI, Pal.GREEN_LIGHT, Pal.GREEN, Pal.GREEN_DARK, Pal.GREEN_DARK]
	var tone: int = 2
	if cy == 0:
		tone = 0 if cx == 1 or cx == 2 else 2
	elif cy == 1:
		tone = 1 if cx <= 1 else (2 if cx == 2 else 3)
	else:
		tone = 2 if cx == 0 else 3
	if hv == 0:
		tone += 1 # copa mais funda
	elif hv == 5 and depth > 1:
		tone = 3 if cy > 0 else 2 # vão de sombra entre as copas
	if depth == 0 and posmod(u, 2) == 1:
		tone = mini(tone, 1) # a borda do morro contra o céu, de copas claras
	return greens[mini(4, tone + shade)]


## O Cristo Redentor no alto do Corcovado: 8 px de altura, braços abertos (7 px), lado da luz
## branco e o da sombra cinza-claro, sobre um pedestal cinza.
static func _paint_cristo(canvas: PixelCanvas, centre: int, x_origin: int, peak_top: int) -> void:
	var foot: int = peak_top - 1 # pedestal encostado no pico
	# pedra-sabão clara ao sol (luz de cima à esquerda): realce, luz, corpo, sombra, sombra funda
	var day: Array[int] = [Pal.CLOUD, Pal.CLOUD, Pal.GREY_LIGHT, Pal.GREY, Pal.GREY_DARK]
	for p: Vector3i in cristo_pixels():
		canvas.set_px(posmod(centre + p.x - x_origin, canvas.width), foot - p.y, day[p.z])


## O Cristo Redentor (14 px de altura com o pedestal e a plataforma, braços de 13 px),
## desenhado em linhas de texto (de cima para baixo; coluna 6 = eixo da estátua; tons: 0 realce,
## 1 luz, 2 corpo, 3 sombra, 4 sombra funda; "." vazio). Luz do alto à esquerda. Detalhes (das
## referências do usuário): cabelo escuro dos lados e o rosto claro, a barba; os braços abertos
## com a manga larga caída por baixo; o manto em diagonal do ombro até o quadril; a túnica com
## as pregas; o pedestal com a porta escura; a plataforma com a escadaria clara no meio.
const CRISTO_ROWS: Array[String] = [
	".....313.....",
	".....213.....",
	"0111111122223",
	"2211111222333",
	"...3111223...",
	"....11223....",
	"....11223....",
	"....11233....",
	"....11233....",
	".....1123....",
	".....1123....",
	"....12233....",
	"....12333....",
	"....10023....",
]
const CRISTO_AXIS := 6


## O desenho em (dx, linha acima do pé, tom), lido de CRISTO_ROWS.
static func cristo_pixels() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var n: int = CRISTO_ROWS.size()
	for r: int in n:
		var row: String = CRISTO_ROWS[r]
		for i: int in row.length():
			var ch: String = row[i]
			if ch != ".":
				out.append(Vector3i(i - CRISTO_AXIS, n - 1 - r, ch.to_int()))
	return out


## Linha da cabeça (a mais alta) acima do pé.
const CRISTO_HEAD := 13
## Onde fica o pé do Cristo no sprite aceso (cristo_lit).
const CRISTO_LIT_ANCHOR := Vector2i(15, 24)
## Rampas do refletor por cor do mês (MonthLights): realce, luz, corpo, sombra, sombra funda, halo.
const CRISTO_RAMPS: Dictionary[String, Array] = {
	"branco": [Pal.WHITE, Pal.CLOUD, Pal.BONE, Pal.GREY_LIGHT, Pal.GREY, Pal.CLOUD_SHADE],
	"roxo": [Pal.CAR_PURPLE_HI, Pal.CAR_PURPLE_LIGHT, Pal.CAR_PURPLE, Pal.CAR_PURPLE_DARK, Pal.CAR_PURPLE_SHADOW, Pal.SUNSET_VIOLET],
	"azul_marinho": [Pal.CAR_BLUE_LIGHT, Pal.CAR_BLUE, Pal.CAR_BLUE_DARK, Pal.CAR_BLUE_SHADOW, Pal.NIGHT_SKY_TOP, Pal.CAR_BLUE_DARK],
	"azul": [Pal.CAR_BLUE_HI, Pal.CAR_BLUE_LIGHT, Pal.CAR_BLUE, Pal.CAR_BLUE_DARK, Pal.CAR_BLUE_SHADOW, Pal.CAR_BLUE],
	"amarelo": [Pal.WHITE, Pal.SUN, Pal.YELLOW, Pal.YELLOW_DARK, Pal.BROWN, Pal.AMBER],
	"vermelho": [Pal.CAR_RED_HI, Pal.CAR_RED_LIGHT, Pal.RED, Pal.RED_DARK, Pal.CAR_RED_SHADOW, Pal.RED],
	"dourado": [Pal.SUN, Pal.SUNSET_GLOW, Pal.AMBER, Pal.YELLOW_DARK, Pal.BROWN, Pal.AMBER],
	"rosa": [Pal.CAR_PURPLE_HI, Pal.CAR_RED_HI, Pal.MAGENTA, Pal.CAR_PURPLE_DARK, Pal.CAR_PURPLE_SHADOW, Pal.SUNSET_ROSE],
}


## 31×26 Cristo aceso pelos refletores (desenhado por cima da noite, alinhado pixel a pixel com
## o do fundo e com a **mesma silhueta** do Cristo apagado): a estátua na rampa da cor do mês com
## a luz vindo **do pé, como um refletor** (a túnica mais clara, a cabeça e os braços esmaecendo
## para cima); o pedestal e a plataforma ficam no tom do dia, sem brilho na base; o **halo**
## colorido é só a auréola em volta da cabeça (pedido do usuário: nada de
## fachos ou de pedra acesa no pé, que pareciam uma base sobre a montanha).
static func cristo_lit(ramp: Array) -> PixelCanvas:
	var canvas := PixelCanvas.new(31, 26)
	var a := CRISTO_LIT_ANCHOR
	var body := {}
	for p: Vector3i in cristo_pixels():
		body[Vector2i(a.x + p.x, a.y - p.y)] = p
	# halo: a auréola em volta da cabeça (arco de 1 px, sem encostar no rosto), acima dos braços
	var arms_top: int = a.y - (CRISTO_HEAD - 2)
	for y: int in range(0, arms_top):
		for x: int in canvas.width:
			var q := Vector2i(x, y)
			if body.has(q):
				continue
			var d: float = 99.0
			for k: Vector2i in body:
				if body[k].y >= CRISTO_HEAD - 1:
					d = minf(d, Vector2(q - k).length())
			if d > 1.0 and d <= 2.0:
				canvas.set_px(x, y, ramp[3])
	for q: Vector2i in body:
		var p: Vector3i = body[q]
		var tone: int = p.z
		# refletor no pé: a luz sobe pela estátua, forte na túnica e esmaecendo para cima
		# (pedestal e plataforma ficam no tom do dia: a base não brilha)
		if p.y >= 3 and p.y <= 7:
			tone = maxi(0, tone - 1)
		elif p.y >= 10 and tone <= 2:
			tone += 1
		canvas.set_px(q.x, q.y, ramp[tone])
	return canvas


## O Morro da Urca (à esquerda, baixo e redondo, coberto de mata) e o Pão de Açúcar (domo
## alto de granito com mata nos pés), ligados pelo cabo do bondinho com um carrinho vermelho.
static func _paint_urca_and_pao(canvas: PixelCanvas, pao: int, x_origin: int) -> void:
	var w: int = canvas.width
	var h: int = canvas.height
	var urca: int = pao - 19
	var top_of := _urca_pao_tops(pao, h)
	for x: int in top_of:
		var top: int = top_of[x]
		var l: int = top_of.get(x - 1, h)
		var r: int = top_of.get(x + 1, h)
		var on_pao: bool = absi(x - pao) <= 9 and top < h - 10
		for y: int in range(top, h):
			var depth: int = y - top
			var c: int
			if on_pao:
				var dx: int = x - pao
				# rampa do granito rosado: realce ao sol, luz, corpo malva, sombra violeta
				# (a divisa entre luz e sombra acompanha o domo: desce curvando para a esquerda)
				c = Pal.GRANITE_LIGHT
				if dx <= -6 + depth / 10 or (dx <= -4 and depth < 3):
					c = Pal.GRANITE_HI
				elif dx >= 5 - depth / 7:
					c = Pal.GRANITE_DARK
				elif dx >= 2 - depth / 8:
					c = Pal.GRANITE
				if depth == 0 and r > top:
					c = Pal.GRANITE # quina do topo descendo para a sombra
				# estrias verticais da chuva no granito (escorridos) e fendas horizontais rasas
				elif depth >= 2 and c == Pal.GRANITE_LIGHT and posmod(dx * 3 + 1, 5) == 0 and posmod(depth + dx * 5, 7) < 4:
					c = Pal.GRANITE
				elif depth >= 2 and c == Pal.GRANITE_HI and posmod(dx * 3 + 1, 5) == 0 and depth % 3 != 0:
					c = Pal.GRANITE_LIGHT
				elif depth >= 3 and posmod(depth * 5 + dx, 9) == 0 and c != Pal.GRANITE_DARK:
					c = Pal.GRANITE if c == Pal.GRANITE_LIGHT else (Pal.GRANITE_DARK if c == Pal.GRANITE else c)
				# mata nos pés do morro (faixa irregular) e um tufo no topo ao sol
				# (degraus de 2 colunas; verdes da névoa: mais claros que os morros da frente)
				var forest_line: int = h - 6 - posmod(floori(dx / 2.0) * 3, 5) / 2
				if y >= forest_line:
					c = _forest_px(dx + 40, y, y - forest_line, 1 if dx > 2 else 0)
				if y >= h - 2:
					c = Pal.FROST_GREEN
				if depth == 0 and dx >= -3 and dx <= 0:
					c = Pal.GREEN
			else:
				# Urca na névoa: miolo verde, borda ao sol clara, lado da sombra verde azulado
				var lit: bool = x <= urca
				c = _forest_px(posmod(x, 512) + 40, y, depth, 0 if lit else 1)
				if y >= h - 2:
					c = Pal.FROST_GREEN
			canvas.set_px(posmod(x - x_origin, w), y, c)
	# os cabos do bondinho (Praia Vermelha → Urca → Pão), 1 px, levemente caídos; os bondinhos
	# andam por cima deles no jogo (CablewayView), aqui só o cabo e as estações
	var routes := cableways(pao)
	for r: int in routes.size():
		var route: PackedVector2Array = routes[r]
		for i: int in route.size():
			var q := Vector2i(route[i].round())
			var cx: int = posmod(q.x - x_origin, w)
			# o 2º trecho passa por trás do ombro do Pão; o 1º corre rente à encosta da Urca
			if r == 1 and canvas.is_opaque(cx, q.y) and i > 0 and i < route.size() - 1:
				continue
			canvas.set_px(cx, q.y, Pal.GREY)
	# estações: na Praia Vermelha (no chão), no alto da Urca e no ombro do Pão, casinhas claras
	# com telhado e janela LAMP que acende à noite
	var stations: Array[Vector2i] = []
	for route: PackedVector2Array in cableways(pao):
		stations.append(Vector2i(route[0].round()))
		stations.append(Vector2i(route[route.size() - 1].round()))
	for st: Vector2i in stations:
		var roof: Array[int] = [Pal.GREY_LIGHT, Pal.GREY, Pal.GREY_DARK]
		var wall: Array[int] = [Pal.BONE, Pal.LAMP, Pal.GREY]
		for dx: int in 3:
			canvas.set_px(posmod(st.x - 1 + dx - x_origin, w), st.y, roof[dx])
			canvas.set_px(posmod(st.x - 1 + dx - x_origin, w), st.y + 1, wall[dx])


## Perfis da Urca e do Pão de Açúcar (linha do topo por coluna absoluta; ausente = vazio).
static func _urca_pao_tops(pao: int, h: int) -> Dictionary:
	var urca: int = pao - 19
	var top_of := {}
	for dx: int in range(-11, 12):
		# Urca: meia elipse achatada, 9 px de altura
		var t: float = float(dx) / 11.5
		top_of[urca + dx] = mini(top_of.get(urca + dx, h), roundi(h - 1 - 9.0 * sqrt(maxf(0.0, 1.0 - t * t))))
	for dx: int in range(-9, 10):
		# Pão de Açúcar: domo alto (22 px), paredes quase verticais, pé alargado
		var t: float = absf(float(dx) + 0.5) / 9.5
		var dome: float = 22.0 * pow(maxf(0.0, 1.0 - pow(t, 2.6)), 0.55)
		top_of[pao + dx] = mini(top_of.get(pao + dx, h), roundi(h - 1 - dome))
	return top_of


## Os cabos do bondinho do Pão de Açúcar (pistas/07i), em pixels da camada distante (x absoluto,
## sem `x_origin`), cada um da estação de baixo para a de cima: Praia Vermelha (no chão, à
## esquerda da Urca) → alto da Urca, e Urca → ombro do Pão. Um ponto por coluna, com a barriga
## do cabo caída no meio.
static func cableways(pao: int) -> Array[PackedVector2Array]:
	var h: int = FAR_HEIGHT
	var urca: int = pao - 19
	var top_of := _urca_pao_tops(pao, h)
	var ends: Array = [
		[Vector2(urca - 16, h - 3), Vector2(urca - 4, top_of[urca - 4] - 1), 0.6],
		[Vector2(urca - 2, top_of[urca - 2] - 1), Vector2(pao - 6, top_of[pao - 6] + 1), 2.0],
	]
	var out: Array[PackedVector2Array] = []
	for e: Array in ends:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var sag: float = e[2]
		var line := PackedVector2Array()
		var steps: int = roundi(b.x - a.x)
		for i: int in range(0, steps + 1):
			var t: float = float(i) / float(steps)
			line.append(Vector2(a.x + i, lerpf(a.y, b.y, t) + sag * 4.0 * t * (1.0 - t)))
		out.append(line)
	return out


# ----------------------------------------------------------------------------------- frente

## 768×24 frente: morros verdes com mata, os prédios da orla na frente deles e o mar (com
## brilhos) onde a orla olha. A linha de baixo encosta no horizonte.
static func near(rng_seed: int, x_origin: int = 0) -> PixelCanvas:
	var rng: RandomNumberGenerator = PixelCanvas.seeded_rng(rng_seed)
	var w: int = NEAR_WIDTH
	var h: int = NEAR_HEIGHT
	var canvas := PixelCanvas.new(w, h)
	var marks := anchors()
	var orla: int = marks[&"orla"]
	var morro: int = marks[&"morro"]
	# setores (relativos ao meio da tela na orla): o mar à esquerda, os prédios à direita
	var sea_from: int = orla - 240
	var sea_to: int = orla - 12
	var big: Array[float] = _random_values(rng, 12) # célula 64
	var small: Array[float] = _random_values(rng, 48) # célula 16
	var top_of := PackedInt32Array()
	top_of.resize(w)
	for column: int in w:
		var x: int = column + x_origin
		var hill: float = 6.0 + _noise(big, 64, w, x) * 9.0 + _noise(small, 16, w, x) * 2.5
		# o mar: sem morro; desce até a água perto dele
		var to_sea: int = mini(absi(_wrap_dx(x, sea_from, w)), absi(_wrap_dx(x, sea_to, w)))
		if _in_span(x, sea_from, sea_to, w):
			hill = 0.0
		elif to_sea < 24:
			hill *= float(to_sea) / 24.0
		# baixo na direção do Cristo (no alto do morro ele aparece por cima)
		var to_cristo: int = absi(_wrap_dx(x, morro - (CRISTO_SCREEN_X - SCREEN_CENTRE), w))
		if to_cristo < 56:
			hill = minf(hill, 1.0 + float(to_cristo) * 0.25)
		top_of[column] = h - 1 - roundi(hill) if hill >= 1.0 else h
	_paint_hills(canvas, top_of, x_origin)
	# casinhas nos morros, depois dos prédios da orla (janelas acendem à noite)
	for cluster: Vector2i in [Vector2i(orla + 222, 34), Vector2i(orla + 330, 30)]:
		_paint_hill_houses(canvas, top_of, cluster.x, cluster.y, x_origin)
	_paint_sea(canvas, sea_from, sea_to, x_origin)
	_paint_seafront(canvas, rng, sea_to + 8, x_origin)
	return canvas


## Casinhas encarapitadas no morro (`width` colunas a partir de `from`): telhado de barro ou
## laje, parede clara, uma janela por casa (WINDOW_WARM: vidro de dia, acesa à noite), em
## fileiras desencontradas que acompanham a encosta.
static func _paint_hill_houses(canvas: PixelCanvas, top_of: PackedInt32Array, from: int, width: int, x_origin: int) -> void:
	var w: int = canvas.width
	var h: int = canvas.height
	var roofs: Array[int] = [Pal.RED_DARK, Pal.BROWN, Pal.BROWN_LIGHT, Pal.GREY]
	var walls: Array[int] = [Pal.BONE, Pal.SAND_LIGHT, Pal.WHITE, Pal.SAND]
	for i: int in range(0, width, 4):
		var x: int = from + i
		var column: int = posmod(x - x_origin, w)
		var y: int = top_of[column] + 2 + posmod(i, 8) / 4
		var k: int = 0
		while y < h - 3:
			var hsh: int = posmod(posmod(x, w) * 7 + y * 13, 17)
			for dx: int in 3:
				var cc: int = posmod(x + dx - x_origin, w)
				if top_of[cc] >= y:
					continue
				canvas.set_px(cc, y, roofs[hsh % roofs.size()])
				var wall: int = walls[(hsh + k) % walls.size()]
				canvas.set_px(cc, y + 1, Pal.WINDOW_WARM if dx == 1 and hsh % 3 != 0 else wall)
			y += 3
			k += 1


static func _in_span(x: int, from: int, to: int, width: int) -> bool:
	return posmod(x - from, width) <= posmod(to - from, width)


## Morros com mata: miolo verde, borda de cima com copas (gomos de 2 px, a do sol mais
## clara), encosta de costas para a luz verde-escura e, por dentro, copas de árvore em
## fileiras desencontradas (topo claro, sombra embaixo à direita): textura de mata atlântica
## sem pixel solto e sem riscos verticais.
static func _paint_hills(canvas: PixelCanvas, top_of: PackedInt32Array, x_origin: int) -> void:
	var w: int = canvas.width
	var h: int = canvas.height
	var tops := PackedInt32Array()
	tops.resize(w)
	for column: int in w:
		var top: int = top_of[column]
		tops[column] = h
		if top >= h:
			continue
		var x: int = column + x_origin
		var p: int = posmod(x, w) # padrões sobre a coluna dada a volta: emenda sem costura
		# encosta pela média de 7 colunas (rampa em degraus não vira listra de sombra)
		# (> 0,4 px por coluna: encosta de verdade; menos que isso é quase plano, fica ao sol)
		var slope: float = (_mean_top(top_of, column + 1) - _mean_top(top_of, column - 1)) / 2.0
		var trend: int = 2 if slope > 0.4 else (-2 if slope < -0.1 else 0)
		var crown: bool = (p / 2) % 3 == 0 # gomo de 2 px a cada 6 colunas
		var t: int = top - (1 if crown and top < h - 3 else 0)
		tops[column] = t
		for y: int in range(t, h):
			var depth: int = y - t
			var c: int = Pal.GREEN
			if trend >= 2:
				c = Pal.GREEN_DARK if depth > 0 else Pal.GREEN
			elif depth == 0:
				c = Pal.GREEN_LIGHT
			elif depth == 1 and trend < 0:
				c = Pal.GREEN_LIGHT
			if y >= h - 1:
				c = Pal.GREEN_DARK
			canvas.set_px(column, y, c)
	# copas por dentro: fileiras a cada 3 linhas, uma copa por célula de 8 colunas, com a
	# posição sorteada na célula (hash da célula e da fileira: sem grade de papel de parede)
	for column: int in w:
		var x: int = column + x_origin
		var p: int = posmod(x, w)
		for y: int in range(3, h - 2, 3):
			var cell: int = p / 8
			var jitter: int = (cell * 37 + (y / 3) * 23 + cell * cell * 11) % 7
			if p % 8 != jitter or y < tops[column] + 2:
				continue
			var shade: bool = canvas.get_px(column, y) == Pal.GREEN_DARK
			for dx: int in range(-1, 2):
				var cc: int = posmod(column + dx, w)
				if y >= tops[cc] + 2:
					canvas.set_px(cc, y, Pal.GREEN if shade else Pal.GREEN_LIGHT)
			for dx: int in range(0, 2):
				var cc: int = posmod(column + 1 + dx, w)
				if y + 1 >= tops[cc] + 2 and y + 1 < h - 1:
					canvas.set_px(cc, y + 1, Pal.GREEN_DARK)


## Média do topo em 7 colunas em volta de `column` (vazio conta como o pé da camada).
static func _mean_top(top_of: PackedInt32Array, column: int) -> float:
	var w: int = top_of.size()
	var sum: int = 0
	for k: int in range(-3, 4):
		sum += top_of[posmod(column + k, w)]
	return sum / 7.0


## O mar: 4 linhas encostadas no horizonte, mais claro ao longe, com brilhos do sol em
## traços de 2–3 px (períodos que dividem a largura: emenda sem costura).
static func _paint_sea(canvas: PixelCanvas, from: int, to: int, x_origin: int) -> void:
	var w: int = canvas.width
	var h: int = canvas.height
	for column: int in w:
		var x: int = column + x_origin
		if not _in_span(x, from - 6, to + 6, w):
			continue
		if canvas.is_opaque(column, h - 3) and not _in_span(x, from, to, w):
			continue # o morro desce na frente da água
		canvas.set_px(column, h - 4, Pal.SKY_LOW)
		canvas.set_px(column, h - 3, Pal.SKY_LOW)
		canvas.set_px(column, h - 2, Pal.SKY_MID)
		canvas.set_px(column, h - 1, Pal.SKY_MID)
		# reflexo das luzes da orla perto da praia (traços verticais; de dia é um brilho claro na
		# água, à noite o clima os acende): só nos 48 px do mar que encostam na orla
		var to_shore: int = posmod(to - x, w)
		if to_shore < 48 and posmod(posmod(x, w) * 3, 7) < 2:
			canvas.set_px(column, h - 2, Pal.WINDOW_ORANGE)
			canvas.set_px(column, h - 1, Pal.WINDOW_WARM if posmod(posmod(x, w), 2) == 0 else Pal.WINDOW_ORANGE)
		if posmod(x, 24) < 3:
			canvas.set_px(column, h - 3, Pal.WHITE) # brilho do sol ao longe
		elif posmod(x + 11, 16) < 2:
			canvas.set_px(column, h - 1, Pal.SKY_LOW) # marola perto
		elif posmod(x + 5, 32) < 4:
			canvas.set_px(column, h - 2, Pal.SKY_LOW)


## Prédios da orla: fila de torres claras (osso, branco, areia), parede da luz à esquerda,
## lateral na sombra, janelas em grade (o clima acende algumas à noite) e laje com mureta,
## sobre a faixa de areia.
static func _paint_seafront(canvas: PixelCanvas, rng: RandomNumberGenerator, start: int, x_origin: int) -> void:
	var w: int = canvas.width
	var h: int = canvas.height
	var walls: Array[int] = [Pal.BONE, Pal.WHITE, Pal.SAND_LIGHT, Pal.BONE, Pal.GREY_LIGHT]
	var x: int = start
	var length: int = 210
	var k: int = 0
	while x < start + length:
		var bw: int = rng.randi_range(6, 12)
		var t: float = float(x - start) / float(length)
		var bh: int = roundi(rng.randi_range(9, 15) * (1.0 - 0.45 * t))
		var hotel: bool = k % 7 == 3 # um hotel mais alto, com letreiro no topo
		if hotel:
			bh += 3
		var top: int = h - 2 - bh
		var wall: int = walls[rng.randi_range(0, walls.size() - 1)]
		var balconies: bool = rng.randf() < 0.55
		for dx: int in bw:
			var column: int = posmod(x + dx - x_origin, w)
			for y: int in range(top, h - 1):
				var floor_row: int = (y - top) % 2
				var c: int = wall
				var shade_side: bool = dx >= bw - 2
				if shade_side:
					c = Pal.GREY if dx == bw - 1 else Pal.GREY_LIGHT # lateral na sombra
				if y == top:
					c = Pal.WHITE if not shade_side else Pal.GREY_LIGHT # laje ao sol
				elif dx > 0 and not shade_side and floor_row == 0 and y < h - 3:
					# janelas em pares (2 px): ~55% acesas à noite (amarela ou laranja), o resto
					# apagadas (vidro escuro); de dia o vidro reflete o céu
					var lit: int = (((x + dx) / 2) * 7 + y * 13 + k * 5) % 20
					c = Pal.WINDOW_WARM if lit < 7 else (Pal.WINDOW_ORANGE if lit < 11 else Pal.GREY)
				elif balconies and floor_row == 1 and y > top + 1 and y < h - 3 and not shade_side:
					c = Pal.WHITE if dx < bw / 2 else Pal.BONE # sacada (laje fina com a luz)
				canvas.set_px(column, y, c)
		# no telhado: caixa d'água ou antena; no hotel, o letreiro aceso (LAMP à noite)
		var roof: int = top - 1
		if hotel:
			for dx: int in range(1, bw - 1):
				canvas.set_px(posmod(x + dx - x_origin, w), roof, Pal.RED if dx % 3 != 0 else Pal.LAMP)
		elif rng.randf() < 0.5:
			canvas.set_px(posmod(x + 2 - x_origin, w), roof, Pal.GREY_LIGHT)
			canvas.set_px(posmod(x + 3 - x_origin, w), roof, Pal.GREY)
		elif bw >= 8:
			canvas.set_px(posmod(x + bw / 2 - x_origin, w), roof, Pal.GREY_DARK)
			canvas.set_px(posmod(x + bw / 2 - x_origin, w), roof - 1, Pal.GREY_DARK)
		x += bw + rng.randi_range(0, 2)
		k += 1
	# areia da praia na frente dos prédios e os postes da avenida (LAMP: acendem à noite)
	for dx: int in range(-4, length + 4):
		var column: int = posmod(start + dx - x_origin, w)
		canvas.set_px(column, h - 1, Pal.SAND_LIGHT)
		if posmod(start + dx, 6) == 0:
			canvas.set_px(column, h - 2, Pal.LAMP)
