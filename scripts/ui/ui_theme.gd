class_name UiTheme
extends RefCounted
## Tema compartido por los menús (tamaños de letra pensados para jugar en la tele).

const BG_COLOR := Color(0.15, 0.17, 0.23)


static func make() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 26
	return theme


static func make_label(text: String, font_size: int,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func make_button(text: String, min_size: Vector2 = Vector2(320, 56)) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	return button


static func stars_text(stars: int) -> String:
	return "★".repeat(stars) + "☆".repeat(maxi(4 - stars, 0))
