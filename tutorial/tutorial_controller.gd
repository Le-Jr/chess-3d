class_name TutorialController
extends Node
## Runs a tutorial lesson (see Lessons) inside the game scene: sets up each
## step's position, decides which clicks and moves are allowed, plays the
## opponent's answers, gives feedback and hints, and records finished lessons.
## The game scene asks it before every human move (allow_move), hands it
## every square click first (consume_click) and tells it when a move has
## finished playing (on_move_finished).

signal step_entered(index: int)
signal step_completed(index: int)
signal lesson_completed(index: int)

## Pause before the opponent's answer and between demo moves (seconds).
const REPLY_DELAY := 0.55
const DEMO_DELAY := 1.0
const PIECE_LETTERS := "PNBRQK"

var game: ChessGame
var panel: TutorialPanel
var lesson_index := -1
var lesson: Dictionary
var step_index := 0
var step: Dictionary
## The current step is done (the forward button is enabled).
var completed := false
## The step failed (a "play" goal missed) and has to be restarted.
var failed := false

var _student := Piece.WHITE
var _line_index := 0
var _find_index := 0
var _targets: Array[int] = []   # collect: stars left
var _found: PackedInt32Array    # find: squares found so far
var _auto_playing := false      # moves are playing by themselves
var _token := 0                 # bumped on every step change


func start(scene: ChessGame, index: int) -> void:
	game = scene
	panel = TutorialPanel.new()
	panel.name = "TutorialPanel"
	game.add_child(panel)
	panel.next_pressed.connect(next)
	panel.back_pressed.connect(back)
	panel.hint_pressed.connect(hint)
	panel.restart_pressed.connect(restart)
	panel.lessons_pressed.connect(func() -> void: game.go_to_menu())
	open_lesson(index)


func set_layout(mode: int) -> void:
	if panel != null:
		panel.set_layout(mode)


func open_lesson(index: int) -> void:
	lesson_index = clampi(index, 0, Lessons.count() - 1)
	lesson = Lessons.lesson(lesson_index)
	GameSettings.tutorial_lesson = lesson_index
	enter_step(0)


func steps() -> Array:
	return lesson["steps"]


## Starts step `index` of the current lesson from its initial position.
func enter_step(index: int) -> void:
	_token += 1
	game.cancel_ai()
	step_index = clampi(index, 0, steps().size() - 1)
	step = steps()[step_index]
	completed = false
	failed = false
	_line_index = 0
	_find_index = 0
	_targets.clear()
	_found = PackedInt32Array()
	_auto_playing = false
	_student = Piece.BLACK if step.get("student", "w") == "b" else Piece.WHITE

	var source := _position_source(step_index)
	game.load_position(source["fen"], source["practice"])
	game.camera_rig.face_side(_student)
	var board := game.board_view
	board.show_hint(PackedInt32Array())
	board.show_marks(_squares(step.get("marks", [])))
	board.show_stars(PackedInt32Array())
	if step.has("show_moves"):
		game.show_moves_of(Board.sq_from_name(step["show_moves"]))

	panel.show_step(Lang.pick("Capítulo %d · %s", "Chapter %d · %s") % [lesson["chapter_index"] + 1, lesson["chapter"]],
			lesson["title"], step_index, steps().size(), step["text"])
	match _type():
		"info":
			completed = true
		"find":
			_prompt_find()
		"collect":
			for s in _squares(step["targets"]):
				_targets.append(s)
			board.show_stars(PackedInt32Array(_targets))
		"move":
			if step.has("pre"):
				_auto_play(step["pre"], REPLY_DELAY * 1.6, _after_pre)
		"demo":
			_auto_play(step["moves"], DEMO_DELAY, _complete)
		"play":
			if game.state.side_to_move() != _student:
				game.start_ai(step.get("level", 1))
	_refresh_buttons()
	step_entered.emit(step_index)


func next() -> void:
	if not completed:
		return
	if step_index < steps().size() - 1:
		enter_step(step_index + 1)
	elif lesson_index < Lessons.count() - 1:
		open_lesson(lesson_index + 1)
	else:
		game.go_to_menu()


func back() -> void:
	if step_index > 0:
		enter_step(step_index - 1)


func restart() -> void:
	enter_step(step_index)


## Shows where to look: the squares of a good move, or of the target.
func hint() -> void:
	if completed or _auto_playing:
		return
	var board := game.board_view
	match _type():
		"find":
			var target: Dictionary = step["targets"][_find_index]
			board.show_hint(_squares(target["squares"]))
		"collect":
			var m := _move_onto_star()
			if m != Move.NONE:
				board.show_hint(PackedInt32Array([Move.from_sq(m), Move.to_sq(m)]))
				panel.set_feedback(Lang.pick("Mova a peça destacada para a estrela.", "Move the highlighted piece onto the star."))
			else:
				var from := _student_piece_square()
				board.show_hint(PackedInt32Array([from]))
				panel.set_feedback(Lang.pick("Nenhuma estrela está a um lance de distância: aproxime-se primeiro.", "No star is one move away: get closer first."))
		"move":
			var m := _good_move(_line()[_line_index])
			if m != Move.NONE:
				board.show_hint(PackedInt32Array([Move.from_sq(m), Move.to_sq(m)]))
				panel.set_feedback(Lang.pick("Experimente a peça destacada.", "Try the highlighted piece."))
		"play":
			panel.set_feedback(Lang.pick("Releia a técnica no passo anterior (botão Voltar).", "Read the technique again in the previous step (Back button)."))


# ------------------------------------------------------------ game hooks ---

## The student's side is to move and the step is waiting for them.
func is_student_turn() -> bool:
	return game.state.side_to_move() == _student and not _auto_playing


## A square was clicked. Returns true if the tutorial used the click (the
## game then ignores it).
func consume_click(square: int) -> bool:
	if _type() != "find" or completed:
		return false
	if square == -1:
		return true
	var target: Dictionary = step["targets"][_find_index]
	if _squares(target["squares"]).has(square):
		game.sfx.play(Sfx.Sound.SELECT)
		_found.append(square)
		game.board_view.show_marks(_found)
		game.board_view.show_hint(PackedInt32Array())
		_find_index += 1
		if _find_index >= step["targets"].size():
			_complete()
		else:
			_prompt_find(Lang.pick("Isso! ", "Right! "))
	else:
		panel.set_feedback(Lang.pick("Essa é a casa [b]%s[/b]. Procure: [b]%s[/b].", "That is [b]%s[/b]. Look for: [b]%s[/b].") % [Board.sq_name(square), target["label"]],
				TutorialPanel.Feedback.ERROR)
	return true


## Asked before the student's move is played. Returns false to refuse it
## (with feedback in the panel).
func allow_move(m: int) -> bool:
	if failed:
		panel.set_feedback(Lang.pick("Clique em [b]Recomeçar[/b] para tentar de novo.", "Click [b]Restart[/b] to try again."), TutorialPanel.Feedback.ERROR)
		return false
	if completed or _type() in ["info", "demo", "find"]:
		if _type() != "find":
			panel.set_feedback(Lang.pick("Clique em [b]Avançar[/b] para continuar.", "Click [b]Next[/b] to continue."))
		return false
	match _type():
		"collect":
			var only: String = step.get("only", "")
			var type := Piece.type_of(game.state.board.piece_at(Move.from_sq(m)))
			if only != "" and not only.contains(PIECE_LETTERS[type - 1]):
				panel.set_feedback(Lang.pick("Neste exercício, mova apenas: [b]%s[/b].", "In this exercise, move only: [b]%s[/b].") % _piece_names(only),
						TutorialPanel.Feedback.ERROR)
				return false
		"move":
			var element: Dictionary = _line()[_line_index]
			if not _satisfies(m, element):
				var uci := Move.to_uci(m)
				var wrong: Dictionary = element.get("wrong", {})
				var text: String = wrong.get(uci, wrong.get(uci.left(4), Lang.pick("Não é esse lance. Tente de novo — ou peça uma [b]Dica[/b].", "That's not the move. Try again — or ask for a [b]Hint[/b].")))
				panel.set_feedback(text, TutorialPanel.Feedback.ERROR)
				game.sfx.play(Sfx.Sound.GAME_OVER)
				return false
	return true


## A move (anyone's) has finished playing on the board.
func on_move_finished(m: int) -> void:
	if _auto_playing:
		return  # _auto_play carries on by itself
	game.board_view.show_hint(PackedInt32Array())
	var mover := Piece.opposite(game.state.side_to_move())
	match _type():
		"collect":
			_targets.erase(Move.to_sq(m))
			game.board_view.show_stars(PackedInt32Array(_targets))
			if _targets.is_empty():
				_complete()
				return
			panel.set_feedback((Lang.pick("Falta %d.", "%d left.") if _targets.size() == 1 else Lang.pick("Faltam %d.", "%d left.")) % _targets.size())
			# Practice: the student keeps the move.
			game.hand_turn_to(_student)
			if game.state.legal_moves().is_empty():
				panel.set_feedback(Lang.pick("Sem lances possíveis! Clique em [b]Recomeçar[/b].", "No moves left! Click [b]Restart[/b]."), TutorialPanel.Feedback.ERROR)
				failed = true
		"move":
			if mover != _student:
				return
			var element: Dictionary = _line()[_line_index]
			_line_index += 1
			if element.has("reply"):
				_auto_play([element["reply"]], REPLY_DELAY, _advance_line)
			else:
				_advance_line()
		"play":
			_judge_play(m, mover)
	_refresh_buttons()


# ------------------------------------------------------------- internals ---

func _type() -> String:
	return step.get("type", "info")


func _line() -> Array:
	return step.get("line", [])


# The FEN (and practice flag) this step starts from: its own, or the closest
# earlier step's.
func _position_source(index: int) -> Dictionary:
	for i in range(index, -1, -1):
		var s: Dictionary = steps()[i]
		if s.has("fen"):
			return {"fen": s["fen"], "practice": s.get("practice", false)}
	return {"fen": Board.START_FEN, "practice": false}


func _after_pre() -> void:
	panel.set_feedback(Lang.pick("Sua vez!", "Your move!"))
	_refresh_buttons()


func _advance_line() -> void:
	if _line_index >= _line().size():
		_complete()
		return
	var element: Dictionary = _line()[_line_index]
	panel.set_feedback(element.get("prompt", Lang.pick("Boa! Continue.", "Good! Keep going.")), TutorialPanel.Feedback.SUCCESS)
	_refresh_buttons()


func _judge_play(m: int, mover: int) -> void:
	var state := game.state
	if step.get("goal", "mate") == "promote" and mover == _student and Move.is_promotion(m):
		if _can_be_captured(Move.to_sq(m)):
			_fail(Lang.pick("A nova peça pode ser capturada pelo rei! Tente de novo.", "The new piece can be captured by the king! Try again."))
		else:
			_complete()
		return
	if state.is_game_over():
		if state.status == GameState.Status.CHECKMATE and state.winner == _student:
			_complete()
		elif state.status == GameState.Status.STALEMATE:
			_fail(Lang.pick("[b]Afogamento![/b] O rei preto não tinha lances e não estava em xeque: empate.", "[b]Stalemate![/b] The black king had no moves and was not in check: a draw."))
		else:
			_fail(Lang.pick("A partida terminou empatada (%s).", "The game ended in a draw (%s).") % Lang.draw_reason(state).to_lower())
		return
	if mover == _student:
		game.start_ai(step.get("level", 1))


func _fail(text: String) -> void:
	failed = true
	game.cancel_ai()
	panel.set_feedback(text + "\n" + Lang.pick("Clique em [b]Recomeçar[/b].", "Click [b]Restart[/b]."), TutorialPanel.Feedback.ERROR)
	_refresh_buttons()


func _complete() -> void:
	completed = true
	_auto_playing = false
	var text: String = step.get("done", "")
	if _type() == "demo" and text == "":
		text = Lang.pick("Clique em [b]Avançar[/b] quando quiser.", "Click [b]Next[/b] when you are ready.")
	elif text == "":
		text = Lang.pick("Muito bem!", "Well done!")
	var last := step_index == steps().size() - 1
	if last:
		TutorialProgress.mark_done(lesson["id"])
		text += "\n\n" + Lang.pick("[b]Lição concluída![/b]", "[b]Lesson complete![/b]")
	panel.set_feedback(text, TutorialPanel.Feedback.SUCCESS)
	if _type() != "info":
		game.sfx.play(Sfx.Sound.PROMOTE if last else Sfx.Sound.SELECT)
	_refresh_buttons()
	step_completed.emit(step_index)
	if last:
		lesson_completed.emit(lesson_index)


func _prompt_find(prefix: String = "") -> void:
	var target: Dictionary = step["targets"][_find_index]
	panel.set_feedback(("%s" + Lang.pick("Clique em: [b]%s[/b]", "Click: [b]%s[/b]")) % [prefix, target["label"]],
			TutorialPanel.Feedback.SUCCESS if prefix != "" else TutorialPanel.Feedback.NEUTRAL)


# Plays `ucis` one by one (opponent answers, demos), then calls `on_done`.
# Instant when animations are off (tests).
func _auto_play(ucis: Array, delay: float, on_done: Callable) -> void:
	var token := _token
	_auto_playing = true
	_refresh_buttons()
	for uci: String in ucis:
		if GameSettings.animations:
			await get_tree().create_timer(delay).timeout
			while game.is_busy():
				await get_tree().process_frame
		if token != _token:
			return
		var m := game.state.find_uci(uci)
		if m == Move.NONE:
			push_warning("Tutorial: illegal move %s in lesson %s" % [uci, lesson["id"]])
			break
		var before := game.finished_moves
		game.play_move(m)
		while game.finished_moves == before:
			await get_tree().process_frame
			if token != _token:
				return
	if token != _token:
		return
	_auto_playing = false
	on_done.call()


func _refresh_buttons() -> void:
	var last_step := step_index == steps().size() - 1
	var label := Lang.pick("Avançar ›", "Next ›")
	if last_step:
		label = Lang.pick("Próxima lição ›", "Next lesson ›") if lesson_index < Lessons.count() - 1 else Lang.pick("Voltar às lições", "Back to lessons")
	panel.set_buttons(step_index > 0, completed, label,
			not completed and not _auto_playing and _type() in ["find", "collect", "move", "play"],
			_type() != "info")


func _satisfies(m: int, element: Dictionary) -> bool:
	return satisfies(game.state, m, element)


## Does `m`, played in `state`, meet a "move" step's line element?
static func satisfies(state: GameState, m: int, element: Dictionary) -> bool:
	if element.has("accept"):
		var uci := Move.to_uci(m)
		return element["accept"].has(uci) or element["accept"].has(uci.left(4))
	var goal: String = element.get("goal", "any")
	match goal:
		"any":
			return true
		"castle":
			return Move.is_castle(m)
		"promote":
			return Move.is_promotion(m)
		"capture":
			return Move.is_capture(m)
	var probe := GameState.new()
	probe.reset(state.to_fen(), state.practice)
	if not probe.make_move(m):
		return false
	match goal:
		"check":
			return probe.is_check()
		"mate":
			return probe.status == GameState.Status.CHECKMATE
	return false


# A legal move that meets the element (for hints).
func _good_move(element: Dictionary) -> int:
	for m in game.state.legal_moves():
		if _satisfies(m, element):
			if Move.is_promotion(m) and Move.promotion(m) != Piece.QUEEN:
				continue
			return m
	return Move.NONE


func _move_onto_star() -> int:
	var only: String = step.get("only", "")
	for m in game.state.legal_moves():
		var type := Piece.type_of(game.state.board.piece_at(Move.from_sq(m)))
		if only != "" and not only.contains(PIECE_LETTERS[type - 1]):
			continue
		if _targets.has(Move.to_sq(m)):
			return m
	return Move.NONE


func _student_piece_square() -> int:
	for m in game.state.legal_moves():
		return Move.from_sq(m)
	return -1


# Could the side to move capture whatever stands on `square`?
func _can_be_captured(square: int) -> bool:
	for m in game.state.legal_moves():
		if Move.to_sq(m) == square:
			return true
	return false


func _piece_names(letters: String) -> String:
	var names := []
	for ch in letters:
		names.append(Lang.t(UiStyle.PIECE_NAMES[PIECE_LETTERS.find(ch) + 1]).to_lower())
	return ", ".join(names)


static func _squares(names: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for n: String in names:
		out.append(Board.sq_from_name(n))
	return out
