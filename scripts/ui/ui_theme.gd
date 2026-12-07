class_name UiTheme
extends RefCounted
## Tema y piezas compartidas por los menús.

const BG_COLOR := Color(0.15, 0.17, 0.23)
const ACCENT_COLOR := Color(1.0, 0.85, 0.4)
const CONTENT_WIDTH := 760.0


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


## Arma una pantalla de menú a pantalla completa:
##   título fijo arriba · contenido con scroll en el medio · pie fijo abajo.
## El scroll aparece solo si el contenido no entra, y sigue al foco al navegar
## con teclado o joystick (follow_focus).
## Devuelve {"root": Control, "content": VBoxContainer, "footer": HBoxContainer}.
static func build_screen(parent: Node, title: String, opaque_bg: bool = true) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = make()
	parent.add_child(root)

	var bg := ColorRect.new()
	bg.color = BG_COLOR if opaque_bg else Color(0, 0, 0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 32)
	for side in ["margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 20)
	root.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	margin.add_child(layout)

	if not title.is_empty():
		layout.add_child(make_label(title, 48))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	layout.add_child(scroll)

	var scroll_center := CenterContainer.new()
	scroll_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(scroll_center)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	scroll_center.add_child(content)

	var footer_center := CenterContainer.new()
	layout.add_child(footer_center)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	footer_center.add_child(footer)

	return {"root": root, "content": content, "footer": footer}


static func make_section_label(text: String) -> Label:
	var label := make_label(text, 24, HORIZONTAL_ALIGNMENT_LEFT)
	label.add_theme_color_override("font_color", ACCENT_COLOR)
	return label
