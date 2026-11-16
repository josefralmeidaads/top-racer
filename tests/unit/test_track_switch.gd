extends GutTest
## Bug achado pelo usuário (2026-11-16): o F3 (track_next) não trocava a pista no jogo de
## verdade. O jogo abre por main.tscn (que tem a corrida dentro), e o F3 só agia com a corrida
## como cena principal. Agora troca nas duas cenas do jogo, e nunca nos testes (GUT).


func test_f3_troca_a_pista_no_jogo_e_na_cena_da_corrida() -> void:
	assert_true(RaceScene.switches_track_in("res://scenes/main.tscn"), "o jogo abre por main.tscn")
	assert_true(RaceScene.switches_track_in("res://scenes/race.tscn"), "a cena da corrida sozinha (prévias)")


func test_f3_nao_recarrega_outras_cenas() -> void:
	assert_false(RaceScene.switches_track_in(""), "cena sem arquivo (testes)")
	assert_false(RaceScene.switches_track_in("res://addons/gut/gui/GutRunner.tscn"))


func test_f3_passa_para_a_proxima_pista() -> void:
	assert_eq(TrackCatalog.next_id(&"las_vegas"), &"rio")
	assert_eq(TrackCatalog.next_id(&"rio"), &"las_vegas")
