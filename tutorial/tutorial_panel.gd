class_name TutorialPanel
extends CanvasLayer
## The lesson panel shown in place of the HUD's side panel during the
## tutorial: where you are in the course, what to do, feedback on your moves,
## and the step buttons. Purely presentational - TutorialController drives it.

signal next_pressed
signal back_pressed
signal hint_pressed
signal restart_pressed
signal lessons_pressed

enum Feedback { NEUTRAL, SUCCESS, ERROR }

const COLOR_SUCCESS := Color(0.55, 0.85, 0.45)
const COLOR_ERROR := Color(1.0, 0.52, 0.40)

var _panel: PanelContainer
var _chapter: Label
var _title: Label
var _step: Label
var _text: RichTextLabel
var _feedback: RichTextLabel
var _back: Button
var _hint: Button
var _restart: Button
var _next: Button
var _lessons: Button
var _layout: int = -1


func _init() -> void:
	layer = 11
	_build()
	set_layout(UiLayout.Mode.WIDE)


## Places the panel where the HUD's side panel goes in this layout (beside
## the board, or under it on a phone held upright).
func set_layout(mode: int) -> void:
	if mode == _layout:
		return
	_layout = mode
	var inset := Hud.panel_inset(mode)
	var compact := mode != UiLayout.Mode.WIDE
	if mode == UiLayout.Mode.PORTRAIT:
		_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_panel.offset_left = Hud.PANEL_MARGIN
		_panel.offset_right = -Hud.PANEL_MARGIN
		_panel.offset_top = -inset.y
		_panel.offset_bottom = -Hud.PANEL_MARGIN
	else:
		_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		_panel.offset_left = -inset.x
		_panel.offset_right = -Hud.PANEL_MARGIN
		_panel.offset_top = Hud.PANEL_MARGIN
		_panel.offset_bottom = -Hud.PANEL_MARGIN
	_panel.add_theme_stylebox_override("panel", UiStyle.panel(6, 10 if compact else 16))
	_title.add_theme_font_size_override("font_size", 19 if compact else 23)
	_text.add_theme_font_size_override("normal_font_size", 15 if compact else 16)
	_text.add_theme_font_size_override("bold_font_size", 15 if compact else 16)
	_text.add_theme_font_size_override("italics_font_size", 15 if compact else 16)
	var grid := _back.get_parent() as GridContainer
	grid.columns = 4 if mode == UiLayout.Mode.PORTRAIT else 2


func show_step(chapter: String, title: String, step: int, steps: int, text: String) -> void:
	_chapter.text = chapter.to_upper()
	_title.text = title
	_step.text = Lang.pick("Passo %d de %d", "Step %d of %d") % [step + 1, steps]
	_text.text = text
	_text.scroll_to_line(0)
	set_feedback("")


func set_feedback(text: String, kind: Feedback = Feedback.NEUTRAL) -> void:
	_feedback.visible = text != ""
	var color := UiStyle.TEXT
	match kind:
		Feedback.SUCCESS:
			color = COLOR_SUCCESS
		Feedback.ERROR:
			color = COLOR_ERROR
	_feedback.add_theme_color_override("default_color", color)
	_feedback.text = text


## `next_label` is the text of the forward button ("" = hide it).
func set_buttons(can_back: bool, can_next: bool, next_label: String, show_hint: bool,
		show_restart: bool) -> void:
	_back.disabled = not can_back
	_next.disabled = not can_next
	_next.text = next_label
	_next.visible = next_label != ""
	if can_next:
		UiStyle.style_primary(_next, 15)
	else:
		UiStyle.style_button(_next, 15)
	_hint.disabled = not show_hint
	_restart.disabled = not show_restart


# For tests.
func feedback_text() -> String:
	return _feedback.get_parsed_text() if _feedback.visible else ""


func body_text() -> String:
	return _text.get_parsed_text()


func step_label() -> String:
	return _step.text


func next_button() -> Button:
	return _next


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.name = "TutorialPanel"
	_panel.theme = UiStyle.theme()
	UiStyle.decorate(_panel)
	add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)

	_chapter = UiStyle.make_label("", 12, UiStyle.TEXT_DIM)
	box.add_child(_chapter)
	_title = UiStyle.make_title("", 23)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_title)
	_step = UiStyle.make_label("", 13, UiStyle.TEXT_DIM)
	box.add_child(_step)

	_text = _make_rich_text()
	_text.name = "LessonText"
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.custom_minimum_size = Vector2(0, 60)
	_text.scroll_active = true
	box.add_child(_text)

	_feedback = _make_rich_text()
	_feedback.name = "Feedback"
	_feedback.fit_content = true
	_feedback.scroll_active = false
	_feedback.visible = false
	box.add_child(_feedback)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	_back = _add_button(grid, Lang.pick("‹ Voltar", "‹ Back"), back_pressed)
	_hint = _add_button(grid, Lang.pick("Dica", "Hint"), hint_pressed)
	_restart = _add_button(grid, Lang.pick("Recomeçar", "Restart"), restart_pressed)
	_next = _add_button(grid, Lang.pick("Avançar ›", "Next ›"), next_pressed)
	_next.name = "NextButton"
	_lessons = _add_button(box, Lang.pick("Lições", "Lessons"), lessons_pressed)


func _make_rich_text() -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.add_theme_font_override("normal_font", UiStyle.body_font())
	var bold := FontVariation.new()
	bold.base_font = UiStyle.body_font()
	bold.variation_embolden = 0.8
	r.add_theme_font_override("bold_font", bold)
	var italic := FontVariation.new()
	italic.base_font = UiStyle.body_font()
	italic.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	r.add_theme_font_override("italics_font", italic)
	r.add_theme_color_override("default_color", UiStyle.TEXT)
	r.add_theme_font_size_override("normal_font_size", 16)
	r.add_theme_font_size_override("bold_font_size", 16)
	r.add_theme_font_size_override("italics_font_size", 16)
	return r


func _add_button(parent: Control, text: String, emits: Signal) -> Button:
	var b := UiStyle.make_button(text, 15)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void: emits.emit())
	parent.add_child(b)
	return b
