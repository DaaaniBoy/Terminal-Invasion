class_name L
extends RefCounted
## Tradução. Os textos do jogo são escritos em português e servem de chave;
## em inglês, L.t() procura a tradução em I18n.EN. Chaves sem tradução ficam em
## `missing` (verificado pelo teste tests/test_i18n).

const LANGS := {"pt": "PORTUGUÊS", "en": "ENGLISH"}

static var lang := "pt"
static var missing := {}


static func t(s: String) -> String:
	if lang == "pt" or s == "":
		return s
	if I18n.EN.has(s):
		return I18n.EN[s]
	missing[s] = true
	return s


## Tradução + formatação: L.f("Nó %d", [3])
static func f(s: String, args) -> String:
	return t(s) % args
