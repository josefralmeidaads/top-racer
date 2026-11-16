extends GutTest
## Pistas 01: ficha por pista (TrackDef) e catálogo. Las Vegas vira a primeira ficha sem
## mudar nada: mesmo traçado, mesmo tema, mesmos climas na mesma ordem.

const LV_WEATHERS: Array[String] = ["arido", "tarde", "noite", "escuro", "chuva", "tempestade", "gelo", "gelo_noite"]


func test_las_vegas_e_a_primeira_ficha() -> void:
	assert_eq(TrackCatalog.ids()[0], &"las_vegas")
	var def := TrackCatalog.def(&"las_vegas")
	assert_eq(def.id, &"las_vegas")
	assert_eq(def.display_name, "Las Vegas")
	assert_eq(def.country, "EUA")


func test_ficha_monta_o_mesmo_tracado() -> void:
	var a := TrackCatalog.def(&"las_vegas").build()
	var b := LasVegasTrack.build()
	assert_eq(a.segments.size(), b.segments.size())
	assert_eq(a.laps, b.laps)
	assert_eq(a.length_m(), b.length_m())
	assert_eq(_objects(a), _objects(b), "mesmos objetos de beira")
	assert_eq(a.pit_exit_segment, b.pit_exit_segment)


func test_tema_e_climas_de_las_vegas() -> void:
	var def := TrackCatalog.def(&"las_vegas")
	assert_eq(def.theme.resource_path, "res://resources/themes/desert.tres")
	var names: Array[String] = []
	for w in def.weathers:
		names.append(w.resource_path.get_file().get_basename())
	assert_eq(names, LV_WEATHERS, "os climas de Las Vegas, na ordem do F2")
	assert_eq(def.tunnel_lighting.resource_path, "res://resources/weather/tunel.tres")


func test_pista_desconhecida_cai_em_las_vegas() -> void:
	assert_eq(TrackCatalog.def(&"atlantida").id, &"las_vegas")
	assert_eq(TrackCatalog.def(&"").id, &"las_vegas")


func test_proxima_pista_da_volta_no_catalogo() -> void:
	var ids := TrackCatalog.ids()
	assert_eq(TrackCatalog.next_id(ids[ids.size() - 1]), ids[0], "depois da última, a primeira")
	assert_eq(TrackCatalog.next_id(&"atlantida"), ids[0])


func _objects(t: TrackData) -> int:
	var n := 0
	for seg in t.segments:
		n += seg.objects.size()
	return n


func test_tarde_vem_logo_depois_do_dia() -> void:
	var def := TrackCatalog.def(&"las_vegas")
	assert_eq(def.weathers[1].resource_path, "res://resources/weather/tarde.tres", "F2: dia, tarde, noite...")
