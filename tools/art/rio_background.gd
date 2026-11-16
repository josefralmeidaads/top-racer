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
	for column: int in w:
		var x: int = column + x_origin
		var dx: int = _wrap_dx(x, cristo, w)
		var reach: int = 100
		if absi(dx) > reach:
			continue
		var t: float = 1.0 - float(absi(dx)) / float(reach)
		var top: float = h - 3.0 - t * t * 8.0 - _noise(ridge, 32, w, x) * 3.0 * t
		# o Corcovado: pico de granito, paredão íngreme à direita, encosta mais suave à esquerda
		var steep: float = 0.95 if dx > 0 else 0.6
		var peak: float = 12.0 + pow(absf(dx), 1.25) * steep
		# os dois morros gêmeos lá na ponta da serra (arredondados, mais baixos)
		var twin: float = h
		for c: int in [-70, -61]:
			var d: float = float(dx - c) / 5.0
			twin = minf(twin, 19.0 + d * d * 1.6)
		massif[column] = roundi(minf(minf(top, peak), twin))
	_paint_massif(canvas, massif, x_origin, cristo)
	_paint_cristo(canvas, cristo, x_origin, massif[posmod(cristo - x_origin, w)] + 1)
	# 3) Morro da Urca (baixo, largo, verde) e o Pão de Açúcar
	_paint_urca_and_pao(canvas, pao, x_origin)
	return canvas


## Encostas do maciço: miolo verde azulado da mata na distância, encosta ao sol mais clara,
## encosta na sombra azul, e o paredão nu de granito logo abaixo do pico.
static func _paint_massif(canvas: PixelCanvas, top_of: PackedInt32Array, x_origin: int, peak_x: int) -> void:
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
			# o pico: granito nu (face ao sol clara, paredão da direita na sombra)
			if absi(dx) <= 5 and y < top_of[posmod(column, w)] + 5 and y < 20:
				if dx < 0:
					c = Pal.GREY_LIGHT if depth < 2 else Pal.GREY
				else:
					c = Pal.GREY if dx < 2 else Pal.HAZE_DARK
			canvas.set_px(column, y, c)


## O Cristo Redentor no alto do Corcovado: 8 px de altura, braços abertos (7 px), lado da luz
## branco e o da sombra cinza-claro, sobre um pedestal cinza.
static func _paint_cristo(canvas: PixelCanvas, centre: int, x_origin: int, peak_top: int) -> void:
	var foot: int = peak_top - 1 # pedestal encostado no pico
	var day: Array[int] = [Pal.WHITE, Pal.GREY_LIGHT, Pal.GREY, Pal.HAZE_DARK]
	for p: Vector3i in CRISTO:
		canvas.set_px(posmod(centre + p.x - x_origin, canvas.width), foot - p.y, day[p.z])


## O Cristo: (dx, linha acima do pé, tom 0 luz / 1 corpo / 2 sombra / 3 sombra funda). Corpo
## de 2 px (luz | sombra), braços de 8 px abertos na altura dos ombros, cabeça de 2 px, manto
## que alarga no pé, pedestal. O mesmo desenho de dia (cores da pedra) e aceso (cor do mês).
const CRISTO: Array[Vector3i] = [
	Vector3i(0, 9, 0), Vector3i(1, 9, 1),
	Vector3i(-3, 8, 0), Vector3i(-2, 8, 0), Vector3i(-1, 8, 0), Vector3i(0, 8, 0), Vector3i(1, 8, 1),
	Vector3i(2, 8, 1), Vector3i(3, 8, 1), Vector3i(4, 8, 2),
	Vector3i(0, 7, 0), Vector3i(1, 7, 1), Vector3i(0, 6, 0), Vector3i(1, 6, 1), Vector3i(0, 5, 0), Vector3i(1, 5, 1),
	Vector3i(-1, 4, 0), Vector3i(0, 4, 0), Vector3i(1, 4, 1), Vector3i(2, 4, 2),
	Vector3i(-1, 3, 0), Vector3i(0, 3, 0), Vector3i(1, 3, 1), Vector3i(2, 3, 2),
	Vector3i(-1, 2, 1), Vector3i(0, 2, 1), Vector3i(1, 2, 2), Vector3i(2, 2, 3),
	Vector3i(-1, 1, 2), Vector3i(0, 1, 2), Vector3i(1, 1, 2), Vector3i(2, 1, 3),
	Vector3i(-2, 0, 2), Vector3i(-1, 0, 2), Vector3i(0, 0, 2), Vector3i(1, 0, 3), Vector3i(2, 0, 3), Vector3i(3, 0, 3),
]
## Onde fica o pé do Cristo no sprite aceso (cristo_lit).
const CRISTO_LIT_ANCHOR := Vector2i(11, 16)
## Rampas do refletor por cor do mês (MonthLights): luz, corpo, sombra, halo.
const CRISTO_RAMPS: Dictionary[String, Array] = {
	"branco": [Pal.WHITE, Pal.BONE, Pal.GREY_LIGHT, Pal.CLOUD_SHADE],
	"roxo": [Pal.CAR_PURPLE_LIGHT, Pal.CAR_PURPLE, Pal.CAR_PURPLE_DARK, Pal.SUNSET_VIOLET],
	"azul_marinho": [Pal.CAR_BLUE_LIGHT, Pal.CAR_BLUE, Pal.CAR_BLUE_DARK, Pal.CAR_BLUE_SHADOW],
	"azul": [Pal.CAR_BLUE_HI, Pal.CAR_BLUE_LIGHT, Pal.CAR_BLUE, Pal.CAR_BLUE_DARK],
	"amarelo": [Pal.SUN, Pal.YELLOW, Pal.YELLOW_DARK, Pal.AMBER],
	"vermelho": [Pal.CAR_RED_HI, Pal.RED, Pal.RED_DARK, Pal.RED_DARK],
	"dourado": [Pal.SUNSET_GLOW, Pal.AMBER, Pal.YELLOW_DARK, Pal.YELLOW_DARK],
	"rosa": [Pal.CAR_PURPLE_HI, Pal.MAGENTA, Pal.CAR_PURPLE_DARK, Pal.SUNSET_ROSE],
}


## 24×22 Cristo aceso pelo refletor (desenhado por cima da noite, alinhado pixel a pixel com o
## do fundo): a estátua na rampa da cor do mês, a luz vinda de baixo (a base e o manto mais
## claros que o normal), um halo pontilhado colado na estátua e uma auréola rala mais fora,
## e o topo da pedra lambido pela luz dos refletores.
static func cristo_lit(ramp: Array) -> PixelCanvas:
	var canvas := PixelCanvas.new(24, 22)
	var a := CRISTO_LIT_ANCHOR
	var body := {}
	for p: Vector3i in CRISTO:
		body[Vector2i(a.x + p.x, a.y - p.y)] = p.z
	# auréola: pontilhada a até 3,5 px da estátua; halo cheio a 1 px
	for y: int in canvas.height:
		for x: int in canvas.width:
			var q := Vector2i(x, y)
			if body.has(q):
				continue
			var d: float = 99.0
			for k: Vector2i in body:
				d = minf(d, Vector2(q - k).length())
			# (leve: a silhueta em cruz tem de continuar legível)
			if d <= 1.0 and posmod(x + y, 2) == 0:
				canvas.set_px(x, y, ramp[3])
			elif d > 1.5 and d <= 2.6 and posmod(x, 2) == 0 and posmod(y, 2) == 0 and y <= a.y:
				canvas.set_px(x, y, ramp[3])
	# a estátua: refletores na base → o manto e o pedestal ficam claros (tom 2 → corpo)
	for q: Vector2i in body:
		var tone: int = body[q]
		var lift: bool = q.y >= a.y - 2 and tone >= 2
		canvas.set_px(q.x, q.y, ramp[mini(tone - (1 if lift else 0), 2)])
	# topo da pedra iluminado logo abaixo do pedestal (2 linhas que se abrem)
	for dy: int in range(1, 3):
		for dx: int in range(-2 - dy, 4 + dy):
			if posmod(dx + dy, 2) == 0 or dy == 1:
				canvas.set_px(a.x + dx, a.y + dy, ramp[2] if dy == 1 else ramp[3])
	return canvas


## O Morro da Urca (à esquerda, baixo e redondo, coberto de mata) e o Pão de Açúcar (domo
## alto de granito com mata nos pés), ligados pelo cabo do bondinho com um carrinho vermelho.
static func _paint_urca_and_pao(canvas: PixelCanvas, pao: int, x_origin: int) -> void:
	var w: int = canvas.width
	var h: int = canvas.height
	var urca: int = pao - 19
	# perfis (linha do topo por coluna, h = vazio)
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
				# rampa do granito: osso ao sol, cinza-claro, cinza, sombra azul-escura
				# (a divisa entre luz e sombra acompanha o domo: desce curvando para a esquerda)
				c = Pal.GREY_LIGHT
				if dx <= -6 + depth / 10 or (dx <= -4 and depth < 3):
					c = Pal.BONE
				elif dx >= 5 - depth / 7:
					c = Pal.HAZE_DARK
				elif dx >= 2 - depth / 8:
					c = Pal.GREY
				if depth == 0 and r > top:
					c = Pal.GREY # quina do topo descendo para a sombra
				# mata nos pés do morro (faixa irregular) e um tufo no topo ao sol
				# (degraus de 2 colunas; verdes da névoa: mais claros que os morros da frente)
				var forest_line: int = h - 6 - posmod(floori(dx / 2.0) * 3, 5) / 2
				if y >= forest_line:
					c = Pal.GREEN if dx > 0 else Pal.GREEN_LIGHT
				if y >= h - 2:
					c = Pal.FROST_GREEN
				if depth == 0 and dx >= -3 and dx <= 0:
					c = Pal.GREEN
			else:
				# Urca na névoa: miolo verde, borda ao sol clara, lado da sombra verde azulado
				var lit: bool = x <= urca
				c = Pal.GREEN if lit else Pal.FROST_GREEN
				if depth == 0:
					c = Pal.GREEN_LIGHT if lit else Pal.GREEN
				elif lit and depth < 2 and l > y - 1:
					c = Pal.GREEN_LIGHT
				if y >= h - 2:
					c = Pal.FROST_GREEN
			canvas.set_px(posmod(x - x_origin, w), y, c)
	# cabo do bondinho: do alto da Urca ao ombro do Pão (linha de 1 px, levemente caída)
	var a := Vector2(urca + 3, top_of[urca + 3] - 1)
	var b := Vector2(pao - 6, top_of[pao - 6] + 1)
	var steps: int = roundi(b.x - a.x)
	for i: int in range(0, steps + 1):
		var t: float = float(i) / float(steps)
		var y: float = lerpf(a.y, b.y, t) + 2.0 * t * (1.0 - t) * 2.0 # catenária rasa
		var cx: int = roundi(a.x) + i
		if canvas.is_opaque(posmod(cx - x_origin, w), roundi(y)) and i > 0 and i < steps:
			continue
		canvas.set_px(posmod(cx - x_origin, w), roundi(y), Pal.GREY)
	# carrinho do bondinho no meio do cabo, pendurado (2×2, vermelho com teto escuro)
	var mid: int = roundi(a.x) + steps / 2
	var my: int = roundi(lerpf(a.y, b.y, 0.5) + 1.0)
	canvas.set_px(posmod(mid - x_origin, w), my + 1, Pal.RED)
	canvas.set_px(posmod(mid + 1 - x_origin, w), my + 1, Pal.RED_DARK)
	canvas.set_px(posmod(mid - x_origin, w), my + 2, Pal.RED_DARK)
	canvas.set_px(posmod(mid + 1 - x_origin, w), my + 2, Pal.RED_DARK)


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
		if to_cristo < 40:
			hill = minf(hill, 2.0 + float(to_cristo) * 0.3)
		top_of[column] = h - 1 - roundi(hill) if hill >= 1.0 else h
	_paint_hills(canvas, top_of, x_origin)
	_paint_sea(canvas, sea_from, sea_to, x_origin)
	_paint_seafront(canvas, rng, sea_to + 8, x_origin)
	return canvas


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
	while x < start + length:
		var bw: int = rng.randi_range(6, 12)
		var t: float = float(x - start) / float(length)
		var bh: int = roundi(rng.randi_range(9, 15) * (1.0 - 0.45 * t))
		var top: int = h - 2 - bh
		var wall: int = walls[rng.randi_range(0, walls.size() - 1)]
		for dx: int in bw:
			var column: int = posmod(x + dx - x_origin, w)
			for y: int in range(top, h - 1):
				var c: int = wall
				if dx >= bw - 2:
					c = Pal.GREY if dx == bw - 1 else Pal.GREY_LIGHT # lateral na sombra
				if y == top:
					c = Pal.WHITE if dx < bw - 2 else Pal.GREY_LIGHT # laje ao sol
				elif dx > 0 and dx < bw - 2 and (y - top) % 2 == 0 and y < h - 3:
					# janelas acesas em pares (2 px): sem pixel solto na fachada
					var lit: int = ((x + dx) / 2) * 7 + y * 13
					c = Pal.WINDOW_WARM if lit % 4 == 0 else Pal.GREY
				canvas.set_px(column, y, c)
		x += bw + rng.randi_range(0, 2)
	# areia da praia na frente dos prédios
	for dx: int in range(-4, length + 4):
		canvas.set_px(posmod(start + dx - x_origin, w), h - 1, Pal.SAND_LIGHT)
