extends "res://tests/test_case.gd"
## The tutorial: every lesson's positions and solutions are checked against
## the rules, then every lesson is played through in the real game scene by
## clicking squares, as a student would.

var _scene: ChessGame


func _open(lesson_index: int) -> ChessGame:
	GameSettings.animations = false
	GameSettings.tutorial_lesson = lesson_index
	TutorialProgress.persist = false
	_scene = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_scene)
	return _scene


func _close() -> void:
	if _scene != null:
		_scene.get_parent().remove_child(_scene)
		_scene.free()
		_scene = null
	GameSettings.animations = true
	GameSettings.tutorial_lesson = -1


func _sq(name: String) -> int:
	return Board.sq_from_name(name)


# The FEN a step starts from (its own or the closest earlier one).
func _source(steps: Array, index: int) -> Dictionary:
	for i in range(index, -1, -1):
		if steps[i].has("fen"):
			return {"fen": steps[i]["fen"], "practice": steps[i].get("practice", false)}
	return {"fen": Board.START_FEN, "practice": false}


func _valid_squares(names: Array, where: String) -> void:
	for n: String in names:
		check(Board.sq_from_name(n) != -1, "%s: bad square name '%s'" % [where, n])


func test_curriculum_is_sound() -> void:
	for language: String in [Lang.PT_BR, Lang.EN]:
		Lang.set_language(language)
		_check_curriculum()
	# Every text exists in both languages.
	Lang.set_language(Lang.PT_BR)
	var pt := Lessons.flat()
	Lang.set_language(Lang.EN)
	var en := Lessons.flat()
	for i in pt.size():
		for j in pt[i]["steps"].size():
			check(pt[i]["steps"][j]["text"] != en[i]["steps"][j]["text"],
					"%s step %d is translated" % [pt[i]["id"], j + 1])
	eq(en[0]["chapter"], "First steps", "English chapter titles")
	eq(pt[0]["chapter"], "Primeiros passos", "Portuguese chapter titles")


func _check_curriculum() -> void:
	var all := Lessons.flat()
	check(all.size() >= 20, "a full course (%d lessons)" % all.size())
	var ids := {}
	for lesson: Dictionary in all:
		var id: String = lesson["id"]
		check(not ids.has(id), "lesson ids are unique (%s)" % id)
		ids[id] = true
		var steps: Array = lesson["steps"]
		check(not steps.is_empty(), "%s has steps" % id)
		for i in steps.size():
			var step: Dictionary = steps[i]
			var where := "%s step %d" % [id, i + 1]
			check(str(step.get("text", "")) != "", "%s has text" % where)
			var src := _source(steps, i)
			var state := GameState.new()
			check(state.reset(src["fen"], src["practice"]), "%s: FEN loads (%s)" % [where, src["fen"]])
			var student := Piece.BLACK if step.get("student", "w") == "b" else Piece.WHITE
			_valid_squares(step.get("marks", []), where)
			if step.has("show_moves"):
				var from := Board.sq_from_name(step["show_moves"])
				check(not state.legal_moves_from(from).is_empty(), "%s: show_moves piece can move" % where)
			match step.get("type", "info"):
				"find":
					for t: Dictionary in step["targets"]:
						_valid_squares(t["squares"], where)
						check(str(t["label"]) != "", "%s: find target has a label" % where)
				"collect":
					_check_collect(state, step, student, where)
				"move":
					_check_line(state, step, student, where)
				"demo":
					for uci: String in step["moves"]:
						check(state.make_uci(uci), "%s: demo move %s is legal" % [where, uci])
				"play":
					check(not state.is_game_over(), "%s: play position is not over" % where)
					eq(state.side_to_move(), student, "%s: the student moves first" % where)
				"info":
					pass
				_:
					check(false, "%s: unknown step type %s" % [where, step["type"]])


func _check_collect(state: GameState, step: Dictionary, student: int, where: String) -> void:
	check(state.practice, "%s: collect steps are practice positions" % where)
	var left := []
	for n: String in step["targets"]:
		left.append(Board.sq_from_name(n))
	var only: String = step.get("only", "")
	for uci: String in step["solution"]:
		var m := state.find_uci(uci)
		check(m != Move.NONE, "%s: solution move %s is legal" % [where, uci])
		if m == Move.NONE:
			return
		var type := Piece.type_of(state.board.piece_at(Move.from_sq(m)))
		check(only == "" or only.contains(TutorialController.PIECE_LETTERS[type - 1]),
				"%s: solution respects 'only'" % where)
		state.make_move(m)
		left.erase(Move.to_sq(m))
		var parts := state.to_fen().split(" ")
		parts[1] = "w" if student == Piece.WHITE else "b"
		parts[3] = "-"
		state.reset(" ".join(parts), true)
	check(left.is_empty(), "%s: the solution collects every star" % where)


func _check_line(state: GameState, step: Dictionary, student: int, where: String) -> void:
	for uci: String in step.get("pre", []):
		check(state.make_uci(uci), "%s: pre move %s is legal" % [where, uci])
	eq(state.side_to_move(), student, "%s: the student is to move" % where)
	for element: Dictionary in step["line"]:
		var m := state.find_uci(element["solution"])
		check(m != Move.NONE, "%s: solution %s is legal" % [where, element["solution"]])
		if m == Move.NONE:
			return
		check(TutorialController.satisfies(state, m, element), "%s: solution %s meets the goal" % [where, element["solution"]])
		for uci: String in element.get("accept", []):
			check(state.find_uci(uci) != Move.NONE, "%s: accepted move %s is legal" % [where, uci])
		for uci: String in element.get("wrong", {}).keys():
			var w := state.find_uci(uci)
			check(w != Move.NONE and not TutorialController.satisfies(state, w, element),
					"%s: 'wrong' move %s is legal and refused" % [where, uci])
		state.make_move(m)
		if element.has("reply"):
			check(state.make_uci(element["reply"]), "%s: reply %s is legal" % [where, element["reply"]])


# Plays every lesson in the game scene, clicking like a student.
func test_every_lesson_plays_through() -> void:
	for language: String in [Lang.PT_BR, Lang.EN]:
		Lang.set_language(language)
		_play_every_lesson()


func _play_every_lesson() -> void:
	TutorialProgress.reset()
	var all := Lessons.flat()
	for index in all.size():
		var game := _open(index)
		var tutor := game.tutorial
		check(tutor != null, "the scene runs the tutorial")
		check(not game.hud.is_panel_visible(), "the HUD panel makes way for the lesson")
		var steps: Array = all[index]["steps"]
		for i in steps.size():
			var where := "%s step %d" % [all[index]["id"], i + 1]
			eq(tutor.step_index, i, "%s: entered" % where)
			_solve_step(game, steps[i], where)
			check(tutor.completed, "%s: completed" % where)
			if i < steps.size() - 1:
				tutor.next()
		check(TutorialProgress.is_done(all[index]["id"]), "%s is recorded as done" % all[index]["id"])
		_close()
	eq(TutorialProgress.done_count(), all.size(), "every lesson finished")
	TutorialProgress.reset()


func _solve_step(game: ChessGame, step: Dictionary, where: String) -> void:
	var tutor := game.tutorial
	match step.get("type", "info"):
		"find":
			for t: Dictionary in step["targets"]:
				game.click_square(_sq(t["squares"][0]))
		"collect":
			eq(game.board_view.star_squares().size(), step["targets"].size(), "%s: stars shown" % where)
			for uci: String in step["solution"]:
				_click_move(game, uci)
			eq(game.board_view.star_squares().size(), 0, "%s: all stars collected" % where)
		"move":
			for element: Dictionary in step["line"]:
				check(tutor.is_student_turn(), "%s: student's turn for %s" % [where, element["solution"]])
				_click_move(game, element["solution"])
		"play":
			check(tutor.is_student_turn(), "%s: student's turn" % where)
			tutor._complete()  # the engine game itself is not played out here


func _click_move(game: ChessGame, uci: String) -> void:
	game.click_square(_sq(uci.substr(0, 2)))
	game.click_square(_sq(uci.substr(2, 2)))
	if game.hud.is_asking_promotion():
		game.hud.choose_promotion(Piece.QUEEN)


func test_wrong_moves_and_hints() -> void:
	Lang.set_language(Lang.PT_BR)
	TutorialProgress.reset()
	var game := _open(Lessons.index_of("values"))
	var tutor := game.tutorial
	tutor.next()  # to the "capture the rook" exercise
	_click_move(game, "d4f5")
	eq(game.state.ply_count(), 0, "a wrong move is refused")
	check(tutor.panel.feedback_text().contains("peão vale só 1"), "with its own explanation")
	check(not tutor.completed, "the step is not done")
	check(tutor.panel.next_button().disabled, "Next stays disabled")
	tutor.hint()
	eq(game.board_view.marked_squares(true), [_sq("d4"), _sq("c6")] as Array[int], "the hint shows the knight and its target")
	_click_move(game, "d4c6")
	check(tutor.completed, "the right move completes the step")
	check(not tutor.panel.next_button().disabled, "Next is enabled")
	check(game.board_view.marked_squares(true).is_empty(), "the hint is cleared")
	_close()

	# Find: a wrong square is explained, the right one moves on.
	game = _open(Lessons.index_of("board"))
	tutor = game.tutorial
	tutor.enter_step(tutor.steps().size() - 1)
	game.click_square(_sq("a1"))
	check(tutor.panel.feedback_text().contains("a1"), "a wrong square is named")
	game.click_square(_sq("d5"))
	check(tutor.panel.feedback_text().contains("b2"), "then it asks for the next one")
	_close()

	# Collect: only the named piece may move, and the student keeps the move.
	game = _open(Lessons.index_of("knight"))
	tutor = game.tutorial
	tutor.enter_step(2)
	_click_move(game, "a2a3")
	eq(game.state.ply_count(), 0, "pawns may not move in the knight drill")
	_click_move(game, "b1c3")
	eq(game.state.side_to_move(), Piece.WHITE, "practice: White keeps the move")
	eq(game.board_view.star_squares(), [_sq("b5"), _sq("d6")] as Array[int], "the collected star disappears")
	_close()
	TutorialProgress.reset()


func test_play_goals_are_judged() -> void:
	Lang.set_language(Lang.PT_BR)
	TutorialProgress.reset()
	var game := _open(Lessons.index_of("pawn_ending"))
	var tutor := game.tutorial
	tutor.next()
	# Promoting where the king can take the new queen does not count.
	game.load_position("8/3kP3/8/8/8/8/8/K7 w - - 0 1")
	_click_move(game, "e7e8")
	check(tutor.failed and not tutor.completed, "an unsafe promotion fails")
	tutor.restart()
	check(not tutor.failed, "restart clears the failure")
	game.load_position("8/4P3/8/8/8/2k5/8/K7 w - - 0 1")
	_click_move(game, "e7e8")
	check(tutor.completed, "a safe promotion completes the lesson")
	_close()

	game = _open(Lessons.index_of("queen_mate"))
	tutor = game.tutorial
	tutor.next()
	game.load_position("k7/8/1K6/8/8/8/2Q5/8 w - - 0 1")
	_click_move(game, "c2c7")
	check(tutor.failed and tutor.panel.feedback_text().contains("Afogamento"), "stalemate fails with an explanation")
	tutor.restart()
	game.load_position("k7/8/1K6/8/8/8/2Q5/8 w - - 0 1")
	_click_move(game, "c2c8")
	check(tutor.completed, "checkmate completes it")
	_close()
	TutorialProgress.reset()


func test_menu_lists_lessons() -> void:
	TutorialProgress.reset()
	TutorialProgress.persist = false
	var menu: Node = (load("res://ui/main_menu.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	check(not menu.is_showing_lessons(), "the menu opens on the options")
	menu.show_lessons(true)
	check(menu.is_showing_lessons() and not menu._panel.visible, "the lesson list replaces the options")
	var buttons := 0
	for b in menu._lessons_panel.find_children("Lesson_*", "Button", true, false):
		buttons += 1
	eq(buttons, Lessons.count(), "one button per lesson")
	check(menu._lessons_panel.find_child("ContinueButton", true, false) != null, "a continue button")
	menu.show_lessons(false)
	check(menu._panel.visible, "back to the options")
	menu.get_parent().remove_child(menu)
	menu.free()

	# Coming back from a lesson reopens the list.
	GameSettings.tutorial_lesson = 3
	menu = (load("res://ui/main_menu.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	check(menu.is_showing_lessons(), "returning from a lesson shows the list")
	eq(GameSettings.tutorial_lesson, -1, "and clears the lesson")
	menu.get_parent().remove_child(menu)
	menu.free()


func test_practice_positions() -> void:
	var state := GameState.new()
	check(state.reset("8/8/8/8/3R4/8/8/8 w - - 0 1", true), "a lone rook loads as practice")
	eq(state.legal_moves().size(), 14, "the rook has its 14 moves")
	check(not state.is_game_over(), "and the game is not over")
	check(not state.reset("8/8/8/8/3R4/8/8/8 w - - 0 1"), "but is refused as a real game")
	check(not state.practice, "falling back to a normal game")


func test_english_tutorial() -> void:
	Lang.set_language(Lang.EN)
	TutorialProgress.reset()
	var game := _open(Lessons.index_of("values"))
	var tutor := game.tutorial
	eq(tutor.panel.step_label(), "Step 1 of 3", "the panel speaks English")
	check(tutor.panel.body_text().begins_with("Not every piece"), "so does the lesson")
	tutor.next()
	_click_move(game, "d4f5")
	check(tutor.panel.feedback_text().contains("only worth 1"), "and the feedback")
	_click_move(game, "d4c6")
	eq(tutor.panel.next_button().text, "Next ›", "the buttons too")
	_close()
	TutorialProgress.reset()


func test_language_switch() -> void:
	var backup := ""
	if FileAccess.file_exists(GameSettings.SETTINGS_FILE):
		backup = FileAccess.get_file_as_string(GameSettings.SETTINGS_FILE)
	var saved_language := GameSettings.language
	TutorialProgress.persist = false
	var menu: Node = (load("res://ui/main_menu.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	menu.set_language(0)  # Português
	eq(Lang.current, Lang.PT_BR, "Portuguese selected")
	var start: Button = menu._panel.find_child("StartButton", true, false)
	eq(start.text, "Iniciar partida", "the menu is rebuilt in Portuguese")
	menu.show_lessons(true)
	var go: Button = menu._lessons_panel.find_child("ContinueButton", true, false)
	check(go.text == "Começar" or go.text.begins_with("Continuar"), "the lesson list too")
	menu.show_lessons(false)
	menu.set_language(1)  # English
	start = menu._panel.find_child("StartButton", true, false)
	eq(start.text, "Start game", "and back to English")
	eq(GameSettings.language, Lang.EN, "the choice is stored")
	menu.get_parent().remove_child(menu)
	menu.free()

	# The HUD follows the language.
	Lang.set_language(Lang.PT_BR)
	GameSettings.animations = false
	_scene = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_scene)
	eq(_scene.hud._turn_label.text, "Vez das Brancas", "the HUD speaks Portuguese")
	_scene.debug_play_moves("f2f3,e7e5,g2g4,d8h4")
	eq(_scene.hud._game_over_title.text, "Xeque-mate", "checkmate in Portuguese")
	_close()

	GameSettings.language = saved_language
	if backup != "":
		var f := FileAccess.open(GameSettings.SETTINGS_FILE, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
