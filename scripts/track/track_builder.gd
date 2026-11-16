class_name TrackBuilder
extends RefCounted
## Monta uma TrackData por trechos (reta, curva, morro), com entrada e saída
## suavizadas para a pista não ter "quinas". Cada método devolve o próprio builder.

enum Side { LEFT = -1, RIGHT = 1 }

## Distância lateral mínima (em meias larguras de pista) entre dois objetos do mesmo
## lado num segmento, para um não esconder o outro.
const MIN_LATERAL_GAP := 0.6

var _track := TrackData.new()


func add_straight(count: int) -> TrackBuilder:
	return _add_road(0, count, 0, 0.0, 0.0)


## Curva com `enter` segmentos de entrada, `hold` no máximo e `leave` de saída.
## A entrada já curva no 1º segmento e a saída termina em reta (curva 0). Com `height_m`,
## sobe (ou desce, se negativo) ao longo da curva, com ease-in-out (curva contornando um morro).
func add_curve(enter: int, hold: int, leave: int, curve: float, height_m: float = 0.0) -> TrackBuilder:
	return _add_road(enter, hold, leave, curve, height_m)


## Trecho reto que sobe (ou desce, se negativo) `height_m` com ease-in-out.
func add_hill(count: int, height_m: float) -> TrackBuilder:
	return _add_road(0, count, 0, 0.0, height_m)


## Marca o pit lane (faixa à direita) do segmento `entry` ao `exit`, inclusive.
func mark_pit(entry: int, exit: int) -> TrackBuilder:
	_track.pit_entry_segment = entry
	_track.pit_exit_segment = exit
	for i in range(entry, exit + 1):
		_track.segments[i].surface = SegmentData.Surface.PIT
	return self


## Marca um túnel do segmento `first` ao `last`, inclusive.
func mark_tunnel(first: int, last: int) -> TrackBuilder:
	_track.mark_tunnel(first, last)
	return self


## Marca a orla (calçadão e areia à esquerda) do segmento `first` ao `last`, inclusive.
func mark_seafront(first: int, last: int) -> TrackBuilder:
	for i in range(first, last + 1):
		_track.segments[posmod(i, _track.segments.size())].seafront = true
	return self


func add_object(segment_index: int, kind: StringName, offset: float) -> TrackBuilder:
	_track.segments[segment_index].objects.append(RoadsideObject.create(kind, offset))
	return self


## Põe placas de curva com chevron do lado de fora de cada curva, `leads` segmentos
## antes do começo dela (ex.: [20, 14, 8]). Chame depois de montar todos os trechos.
func place_curve_signs(leads: Array[int], offset: float = 1.3) -> TrackBuilder:
	var n := _track.segments.size()
	for i in n:
		if not _track.is_curve_start(i):
			continue
		var curve := _track.segments[i].curve
		var kind := RoadsideObject.CURVE_SIGN_RIGHT if curve > 0.0 else RoadsideObject.CURVE_SIGN_LEFT
		for lead in leads:
			add_object(posmod(i - lead, n), kind, -signf(curve) * offset)
	return self


## Põe a placa "PITS" à direita, `lead` segmentos antes da entrada do pit.
## Chame depois de mark_pit.
func place_pit_sign(lead: int, offset: float = 1.3) -> TrackBuilder:
	var index := posmod(_track.pit_entry_segment - lead, _track.segments.size())
	return add_object(index, RoadsideObject.PIT_SIGN, offset)


## Espalha `kind` de um lado da pista a cada `every` segmentos a partir de `phase`.
## Ver scatter_mix.
func scatter(kind: StringName, side: int, every: int, phase: int, offset_range: Vector2, rng_seed: int) -> TrackBuilder:
	return scatter_mix([kind], side, every, phase, offset_range, rng_seed)


## Espalha objetos sorteados de `kinds` (repetir um tipo na lista aumenta a chance dele)
## de um lado da pista (`side`: TrackBuilder.Side), a cada `every` segmentos a partir de
## `phase`, afastados entre `offset_range.x` e `offset_range.y` larguras de pista
## (semente fixa: a mesma pista sai sempre igual). Pula o pit lane do lado direito e os
## lugares a menos de MIN_LATERAL_GAP de outro objeto do mesmo lado (placas visíveis).
## Com `only`, só nos segmentos em que `only.call(i)` é verdadeiro (ex.: só na orla).
func scatter_mix(kinds: Array[StringName], side: int, every: int, phase: int, offset_range: Vector2, rng_seed: int,
		only: Callable = Callable()) -> TrackBuilder:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	for i in range(phase, _track.segments.size(), every):
		var kind := kinds[rng.randi_range(0, kinds.size() - 1)]
		var offset := side * rng.randf_range(offset_range.x, offset_range.y)
		if side == Side.RIGHT and _track.segments[i].surface == SegmentData.Surface.PIT:
			continue
		if only.is_valid() and not only.call(i):
			continue
		if not _has_room(i, offset):
			continue
		add_object(i, kind, offset)
	return self


## Fila regular de `kind` (postes, por exemplo) a cada `every` segmentos, sempre na
## mesma posição lateral `offset`. Chame antes de scatter: a fila não pula lugares.
func row(kind: StringName, every: int, phase: int, offset: float, only: Callable = Callable()) -> TrackBuilder:
	for i in range(phase, _track.segments.size(), every):
		if only.is_valid() and not only.call(i):
			continue
		add_object(i, kind, offset)
	return self


## Cabe um objeto em `offset` no segmento (nenhum outro do mesmo lado a menos de MIN_LATERAL_GAP).
func has_room(segment_index: int, offset: float) -> bool:
	return _has_room(segment_index, offset)


func _has_room(segment_index: int, offset: float) -> bool:
	for o in _track.segments[segment_index].objects:
		if signf(o.offset) == signf(offset) and absf(o.offset - offset) < MIN_LATERAL_GAP:
			return false
	return true


## Objetos altos e finos (postes, placas): do mesmo lado e quase na mesma linha lateral, a
## menos de TALL_WINDOW segmentos, eles se empilham num bloco só ao longe (pedido do usuário).
const TALL_KINDS: Array[StringName] = [&"street_lamp", &"curve_sign_left", &"curve_sign_right", &"pit_sign",
	&"street_sign", &"pole"]
const TALL_WINDOW := 6
const TALL_LATERAL := 0.5


## Filtro para scatter/row: o segmento `i` não tem objeto alto (TALL_KINDS) do lado `side`
## perto de `offset_abs` (menos de TALL_LATERAL) a até TALL_WINDOW segmentos para trás ou para
## a frente (dando a volta).
func clear_of_tall(side: int, offset_abs: float) -> Callable:
	return func(i: int) -> bool:
		var n := _track.segments.size()
		for k in range(-TALL_WINDOW, TALL_WINDOW + 1):
			for o in _track.segments[posmod(i + k, n)].objects:
				if TALL_KINDS.has(o.kind) and signf(o.offset) == side and absf(absf(o.offset) - offset_abs) < TALL_LATERAL:
					return false
		return true


## A pista montada até aqui (para filtros que olham os segmentos já marcados).
func track() -> TrackData:
	return _track


func build() -> TrackData:
	return _track


func _add_road(enter: int, hold: int, leave: int, curve: float, height_m: float) -> TrackBuilder:
	var total := enter + hold + leave
	var start_y := _last_elevation()
	for i in total:
		var segment := SegmentData.new()
		if i < enter:
			segment.curve = lerpf(0.0, curve, _ease_in_out(float(i + 1) / enter))
		elif i < enter + hold:
			segment.curve = curve
		else:
			segment.curve = lerpf(curve, 0.0, _ease_in_out(float(i - enter - hold + 1) / leave))
		segment.elevation_m = lerpf(start_y, start_y + height_m, _ease_in_out(float(i + 1) / total))
		_track.segments.append(segment)
	return self


func _last_elevation() -> float:
	return _track.segments[-1].elevation_m if not _track.segments.is_empty() else 0.0


static func _ease_in_out(t: float) -> float:
	return -cos(t * PI) / 2.0 + 0.5
