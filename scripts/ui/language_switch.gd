class_name LanguageSwitch
extends HBoxContainer
## Selector de idioma con banderas: [🇦🇷 Español]  [🇺🇸 English].
## Cambia el idioma al instante y lo guarda.

const FLAGS := {
	"es": "res://assets/ui/flags/ar.svg",
	"en": "res://assets/ui/flags/us.svg",
}
## Cada idioma se nombra en sí mismo (no se traduce).
const NAMES := {"es": "Español (AR)", "en": "English (US)"}

var first_button: Button

var _buttons := {}   # idioma -> Button


func _ready() -> void:
	add_theme_constant_override("separation", 16)
	var group := ButtonGroup.new()
	for language: String in I18n.LANGUAGES:
		var button := Button.new()
		button.text = NAMES[language]
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(240, 64)
		button.add_theme_constant_override("icon_max_width", 54)
		button.add_theme_constant_override("h_separation", 12)
		var flag := load(FLAGS[language]) as Texture2D
		if flag != null:
			button.icon = flag
		button.button_pressed = Settings.language == language
		button.pressed.connect(_select.bind(language))
		add_child(button)
		_buttons[language] = button
		if first_button == null:
			first_button = button


func _select(language: String) -> void:
	if Settings.language == language:
		return
	Settings.language = language
	Settings.apply()
	Settings.save()
