class_name I18n
extends RefCounted
## Idiomas del juego. El idioma "fuente" es el español rioplatense: los textos
## del código están en castellano y funcionan como claves de traducción.
## El inglés sale de StringsEn.MESSAGES.
##
## Cómo se usa:
##   - Textos fijos de Label/Button: se asignan en castellano y Godot los traduce
##     solo (auto_translate), incluso si se cambia el idioma con el menú abierto.
##   - Textos armados en código (con números, uniones, etc.): I18n.t("...") y
##     rearmarlos en NOTIFICATION_TRANSLATION_CHANGED.
##
## Para sumar un texto nuevo: escribirlo en castellano y agregar su traducción
## en scripts/i18n/strings_en.gd (tools/check_translations.py avisa si falta alguno).

const LANGUAGES: Array[String] = ["es", "en"]
const LOCALES := {"es": "es_AR", "en": "en_US"}

## Nombres de teclas: Godot los da en inglés (OS.get_keycode_string); en
## castellano se traducen estos.
const KEY_NAMES_ES := {
	"Space": "Espacio", "Up": "Arriba", "Down": "Abajo", "Left": "Izquierda",
	"Right": "Derecha", "Enter": "Enter", "Escape": "Esc", "Backspace": "Borrar",
	"Delete": "Supr", "Insert": "Insert", "Home": "Inicio", "End": "Fin",
	"PageUp": "RePág", "PageDown": "AvPág", "CapsLock": "Bloq Mayús",
	"Kp Enter": "Enter (numérico)", "Kp 0": "0 (numérico)", "Kp Period": ". (numérico)",
}

static var _registered := false


## Traduce un texto al idioma actual.
static func t(text: String) -> String:
	return String(TranslationServer.translate(text))


static func set_language(language: String) -> void:
	_register_translations()
	var locale: String = LOCALES.get(language, "es_AR")
	if TranslationServer.get_locale() != locale:
		TranslationServer.set_locale(locale)


## Idioma por defecto según el sistema operativo.
static func default_language() -> String:
	return "es" if OS.get_locale_language() == "es" else "en"


static func _register_translations() -> void:
	if _registered:
		return
	_registered = true
	var english := Translation.new()
	english.locale = "en"
	for source: String in StringsEn.MESSAGES:
		english.add_message(source, StringsEn.MESSAGES[source])
	# Los nombres de teclas ya vienen en inglés: se registran tal cual para que en
	# inglés no se use la traducción al castellano como respaldo.
	for source: String in KEY_NAMES_ES:
		if not StringsEn.MESSAGES.has(source):
			english.add_message(source, source)
	TranslationServer.add_translation(english)

	var spanish := Translation.new()
	spanish.locale = "es"
	for source: String in KEY_NAMES_ES:
		spanish.add_message(source, KEY_NAMES_ES[source])
	TranslationServer.add_translation(spanish)
