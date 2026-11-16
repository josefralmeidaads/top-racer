extends GutTest
## Pistas/07h (pedido do usuário, com as referências de pixel art do Corcovado): o fundo do Rio
## com o Cristo de 14 px no alto do Corcovado de granito rosado com mata, o Pão de Açúcar no
## mesmo granito, e a noite apagando o granito (sem montanha clara contra o céu escuro).

const RioBackground := preload("res://tools/art/rio_background.gd")
const P := preload("res://scripts/art/top_racer_palette.gd")
const SEED := 7

const GRANITO: Array[int] = [P.GRANITE_HI, P.GRANITE_LIGHT, P.GRANITE, P.GRANITE_DARK, P.GRANITE_SHADOW]


func _conta(canvas: PixelCanvas, centro: int, raio: int, cores: Array[int]) -> int:
	var n: int = 0
	for dx: int in range(-raio, raio + 1):
		for y: int in canvas.height:
			if cores.has(canvas.get_px(posmod(centro + dx, canvas.width), y)):
				n += 1
	return n


func test_rampa_do_granito_escurece_e_esfria() -> void:
	for i: int in GRANITO.size() - 1:
		var a: Color = P.color(GRANITO[i])
		var b: Color = P.color(GRANITO[i + 1])
		assert_gt(a.get_luminance(), b.get_luminance(), "tom %d mais claro que o %d" % [i, i + 1])
	# giro de matiz: a sombra puxa para o violeta (mais azul que vermelho), o realce para o quente
	var hi := P.RGB5[GRANITE_HI_INDEX()]
	var sh := P.RGB5[P.GRANITE_SHADOW]
	assert_gt(hi.x, hi.z, "realce quente")
	assert_gt(sh.z, sh.x, "sombra fria")


func GRANITE_HI_INDEX() -> int:
	return P.GRANITE_HI


func test_cristo_de_14_px_com_o_pe_no_cume_do_corcovado() -> void:
	assert_eq(RioBackground.CRISTO_ROWS.size(), 14, "14 linhas com pedestal e plataforma")
	assert_eq(RioBackground.CRISTO_HEAD, RioBackground.CRISTO_ROWS.size() - 1)
	var far: PixelCanvas = RioBackground.far(SEED)
	var c: int = RioBackground.anchors()[&"cristo"]
	var foot: int = RioBackground.CORCOVADO_TOP # a plataforma assenta na linha do cume
	assert_true(far.is_opaque(c, foot), "plataforma do Cristo")
	assert_true(far.is_opaque(c, foot + 1), "cume do morro logo embaixo")
	assert_true(far.is_opaque(c, foot - RioBackground.CRISTO_HEAD), "cabeça")
	assert_false(far.is_opaque(c, foot - RioBackground.CRISTO_HEAD - 1), "céu acima da cabeça")
	# o morro tem pelo menos 16 px abaixo do pé (a montanha aparece, não só o Cristo)
	assert_gte(far.height - 1 - foot, 16)


func test_corcovado_e_pao_de_granito_com_mata() -> void:
	var far: PixelCanvas = RioBackground.far(SEED)
	var marks := RioBackground.anchors()
	var verdes: Array[int] = [P.GREEN_HI, P.GREEN_LIGHT, P.GREEN, P.GREEN_DARK]
	assert_gt(_conta(far, marks[&"cristo"], 14, GRANITO), 40, "lajes de granito no Corcovado")
	assert_gt(_conta(far, marks[&"cristo"], 14, verdes), 80, "mata em bolotas no Corcovado")
	assert_gt(_conta(far, marks[&"pao_de_acucar"], 9, GRANITO), 150, "Pão de Açúcar de granito")


func test_noite_apaga_o_granito() -> void:
	var noite: WeatherPreset = load("res://resources/weather/noite.tres")
	var dia: WeatherPreset = load("res://resources/weather/arido.tres")
	for g: int in GRANITO:
		assert_eq(dia.palette_map[g], g, "de dia o granito é ele mesmo")
		var luz: float = P.color(noite.palette_map[g]).get_luminance()
		assert_lt(luz, 0.25, "à noite o granito %s vira silhueta" % P.NAMES[g])


## Pedido do usuário: o Cristo aceso tem a mesma silhueta do apagado, a luz vem do pé como um
## refletor e nada brilha na base (nem fachos, nem pedra acesa): não pode parecer uma base
## sobre a montanha. O halo é só a auréola, acima dos braços.
func test_cristo_aceso_mesma_silhueta_e_base_sem_brilho() -> void:
	var lit: PixelCanvas = RioBackground.cristo_lit(RioBackground.CRISTO_RAMPS["rosa"])
	var a: Vector2i = RioBackground.CRISTO_LIT_ANCHOR
	var corpo := {}
	for p: Vector3i in RioBackground.cristo_pixels():
		corpo[Vector2i(a.x + p.x, a.y - p.y)] = true
		assert_true(lit.is_opaque(a.x + p.x, a.y - p.y), "corpo inteiro aceso")
	var linha_dos_bracos: int = a.y - (RioBackground.CRISTO_HEAD - 3)
	for y: int in lit.height:
		for x: int in lit.width:
			if corpo.has(Vector2i(x, y)) or not lit.is_opaque(x, y):
				continue
			assert_lt(y, linha_dos_bracos, "fora do corpo só a auréola, acima dos braços (%d,%d)" % [x, y])
