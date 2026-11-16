class_name MonthLights
extends RefCounted
## Cor do refletor do Cristo à noite pela campanha do mês no Brasil (pistas/07g; decisão do
## usuário: calendário completo). Puro.
##   Jan Branco (saúde mental), Fev Roxo, Mar Azul-marinho, Abr Azul, Mai Amarelo (trânsito),
##   Jun Vermelho (doação de sangue), Jul Amarelo, Ago Dourado, Set Amarelo (prevenção ao
##   suicídio), Out Rosa, Nov Azul (saúde do homem), Dez Vermelho.

const NAMES: Array[String] = ["branco", "roxo", "azul_marinho", "azul", "amarelo", "vermelho",
	"amarelo", "dourado", "amarelo", "rosa", "azul", "vermelho"]


static func color_name(month: int) -> String:
	return NAMES[clampi(month, 1, 12) - 1]


## O mês escolhido (1–12) vale mais que o do computador; fora disso, o do computador.
static func resolve(chosen: int, today_month: int) -> int:
	return chosen if chosen >= 1 and chosen <= 12 else today_month


## O mês do computador.
static func today_month() -> int:
	return int(Time.get_date_dict_from_system()["month"])


const MONTHS: Array[String] = ["JANEIRO", "FEVEREIRO", "MARCO", "ABRIL", "MAIO", "JUNHO", "JULHO", "AGOSTO",
	"SETEMBRO", "OUTUBRO", "NOVEMBRO", "DEZEMBRO"]
## Nome da cor no aviso (fonte do HUD sem acentos).
const COLOR_LABELS: Dictionary[String, String] = {
	"branco": "BRANCO", "roxo": "ROXO", "azul_marinho": "AZUL-MARINHO", "azul": "AZUL", "amarelo": "AMARELO",
	"vermelho": "VERMELHO", "dourado": "DOURADO", "rosa": "ROSA",
}


## Prévia (F4): o mês seguinte; do automático (0), o seguinte ao do computador.
static func next_month(month: int) -> int:
	var m := resolve(month, today_month())
	return m % 12 + 1


## "OUTUBRO ROSA": o mês e a cor da campanha, para o aviso na tela.
static func label(month: int) -> String:
	var m := clampi(month, 1, 12)
	return "%s %s" % [MONTHS[m - 1], COLOR_LABELS[color_name(m)]]
