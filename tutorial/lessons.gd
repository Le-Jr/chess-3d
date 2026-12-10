class_name Lessons
extends RefCounted
## The tutorial's curriculum, as plain data: chapters of lessons, each lesson
## a list of steps that TutorialController plays on the 3D board. Written for
## someone who has never played, up to intermediate tactics and endgames.
## Every text is written in Brazilian Portuguese and English (BBCode);
## _t(pt, en) picks the current language (Lang) when the data is built.
##
## Step keys (all optional except "text"):
##   text       What the panel says.
##   fen        Position to set up (otherwise the previous step's carries on).
##   practice   true = a practice position: kings optional, the game never ends,
##              and the student keeps the move (see GameState.practice).
##   student    "w" (default) or "b": the side the student plays.
##   marks      Squares tinted blue ("e4", ...).
##   show_moves A square: its piece's moves are shown as dots and rings.
##   type       "info" (default, just read), "find" (click squares),
##              "collect" (move onto every star), "move" (play the right
##              move(s)), "demo" (watch moves play by themselves), "play"
##              (play on against the engine until the goal).
##   targets    find: [{"squares": [...], "label": "..."}] in order.
##              collect: squares with a star (empty or with an enemy piece).
##   only       collect: piece letters allowed to move ("N", "RQ").
##   solution   collect: a sequence of student moves that collects every
##              star (hints and tests).
##   pre        move: moves played automatically before the student's turn.
##   line       move: [{"accept": [uci...] or "goal": "check" | "mate" |
##              "castle" | "promote" | "capture" | "any", "solution": uci (for
##              the tests), "reply": uci (the opponent's answer), "prompt":
##              text after the previous move, "wrong": {uci: text}}].
##   moves      demo: the moves to play.
##   goal       play: "mate" or "promote" (a promotion that cannot be taken
##              back at once).
##   level      play: engine difficulty (ChessAI.LEVELS index).
##   done       Text shown when the step is completed.

const EMPTY := "8/8/8/8/8/8/8/8 w - - 0 1"
const START := Board.START_FEN


## Chapters: [{"title", "lessons": [{"id", "title", "summary", "steps"}]}].
static func chapters() -> Array:
	return [
		{"title": _t("Primeiros passos", "First steps"), "lessons": [_board(), _pieces()]},
		{"title": _t("Como as peças se movem", "How the pieces move"),
			"lessons": [_rook(), _bishop(), _queen(), _king(), _knight(), _pawn()]},
		{"title": _t("Capturas e valor das peças", "Captures and piece values"), "lessons": [_capturing(), _values()]},
		{"title": _t("Xeque e xeque-mate", "Check and checkmate"), "lessons": [_check(), _mate(), _stalemate()]},
		{"title": _t("Regras especiais", "Special rules"), "lessons": [_castling(), _promotion(), _en_passant()]},
		{"title": _t("A abertura", "The opening"), "lessons": [_opening(), _scholars_mate()]},
		{"title": _t("Táticas", "Tactics"), "lessons": [_fork(), _pin(), _skewer(), _discovered(), _mate_in_two()]},
		{"title": _t("Finais", "Endgames"), "lessons": [_queen_mate(), _rook_mate(), _pawn_ending()]},
	]


## Every lesson in order, each with "chapter" (title) and "chapter_index".
static func flat() -> Array:
	var out := []
	var ci := 0
	for chapter: Dictionary in chapters():
		for lesson: Dictionary in chapter["lessons"]:
			var l := lesson.duplicate()
			l["chapter"] = chapter["title"]
			l["chapter_index"] = ci
			out.append(l)
		ci += 1
	return out


static func count() -> int:
	return flat().size()


static func lesson(index: int) -> Dictionary:
	var all := flat()
	return all[index] if index >= 0 and index < all.size() else {}


static func index_of(id: String) -> int:
	var all := flat()
	for i in all.size():
		if all[i]["id"] == id:
			return i
	return -1


static func _t(pt: String, en: String) -> String:
	return Lang.pick(pt, en)


# ------------------------------------------------------------ 1. first steps

static func _board() -> Dictionary:
	return {"id": "board", "title": _t("O tabuleiro", "The board"),
		"summary": _t("Casas, colunas, fileiras e nomes das casas.", "Squares, files, ranks and square names."),
		"steps": [
			{"fen": EMPTY, "practice": true,
				"text": _t("Bem-vindo ao xadrez! O jogo acontece num [b]tabuleiro de 64 casas[/b] (8 × 8), alternando casas claras e escuras.\n\nDois exércitos se enfrentam: as [b]Brancas[/b] e as [b]Pretas[/b]. Os jogadores alternam os lances, um de cada vez, e as Brancas sempre começam.\n\nO objetivo é dar [b]xeque-mate[/b] no rei adversário — você vai aprender o que é isso logo mais.",
					"Welcome to chess! The game is played on a [b]board of 64 squares[/b] (8 × 8), alternating light and dark.\n\nTwo armies face each other: [b]White[/b] and [b]Black[/b]. The players take turns, one move at a time, and White always moves first.\n\nThe goal is to [b]checkmate[/b] the enemy king — you will learn what that means soon.")},
			{"marks": ["h1", "a8"],
				"text": _t("O tabuleiro sempre fica com uma [b]casa clara no canto inferior direito[/b] de cada jogador.\n\nUma regrinha para lembrar: [i]\"clara à direita\"[/i].",
					"The board is always set up with a [b]light square in each player's bottom-right corner[/b].\n\nA little rhyme to remember it: [i]\"light on the right\"[/i].")},
			{"marks": ["a1", "a2", "a3", "a4", "a5", "a6", "a7", "a8"],
				"text": _t("As linhas verticais se chamam [b]colunas[/b] e recebem letras, de [b]a[/b] até [b]h[/b], da esquerda para a direita (do lado das Brancas).\n\nEm destaque: a coluna [b]a[/b].",
					"The vertical lines are called [b]files[/b] and are lettered [b]a[/b] to [b]h[/b], from left to right (seen from White's side).\n\nHighlighted: the [b]a[/b]-file.")},
			{"marks": ["a1", "b1", "c1", "d1", "e1", "f1", "g1", "h1"],
				"text": _t("As linhas horizontais se chamam [b]fileiras[/b] e recebem números, de [b]1[/b] (o lado das Brancas) até [b]8[/b] (o lado das Pretas).\n\nEm destaque: a fileira [b]1[/b].",
					"The horizontal lines are called [b]ranks[/b] and are numbered [b]1[/b] (White's side) to [b]8[/b] (Black's side).\n\nHighlighted: the [b]1st[/b] rank.")},
			{"marks": ["e4"],
				"text": _t("Juntando a letra da coluna e o número da fileira, cada casa ganha um nome. A casa em destaque é a [b]e4[/b]: coluna [b]e[/b], fileira [b]4[/b].\n\nAs letras e números estão escritos na moldura do tabuleiro.",
					"Put the file letter and the rank number together and every square has a name. The highlighted square is [b]e4[/b]: file [b]e[/b], rank [b]4[/b].\n\nThe letters and numbers are written on the board's frame.")},
			{"type": "find",
				"targets": [{"squares": ["d5"], "label": "d5"}, {"squares": ["b2"], "label": "b2"},
					{"squares": ["g7"], "label": "g7"}, {"squares": ["a8"], "label": "a8"},
					{"squares": ["f3"], "label": "f3"}],
				"text": _t("Sua vez! Clique nas casas pedidas. Use as letras e números da moldura para se orientar.",
					"Your turn! Click the squares asked for. Use the letters and numbers on the frame to find your way."),
				"done": _t("Perfeito! Você já sabe ler o tabuleiro.", "Perfect! You can read the board now.")},
		]}


static func _pieces() -> Dictionary:
	return {"id": "pieces", "title": _t("As peças", "The pieces"),
		"summary": _t("Os dois exércitos e a posição inicial.", "The two armies and the starting position."),
		"steps": [
			{"fen": START,
				"text": _t("Esta é a [b]posição inicial[/b]. Cada lado tem 16 peças: [b]8 peões, 2 torres, 2 cavalos, 2 bispos, 1 dama e 1 rei[/b].",
					"This is the [b]starting position[/b]. Each side has 16 pieces: [b]8 pawns, 2 rooks, 2 knights, 2 bishops, 1 queen and 1 king[/b].")},
			{"marks": ["a2", "b2", "c2", "d2", "e2", "f2", "g2", "h2", "a7", "b7", "c7", "d7", "e7", "f7", "g7", "h7"],
				"text": _t("Na frente, uma fileira de [b]peões[/b] — os soldados. São as peças mais numerosas e as de menor valor, mas podem decidir a partida.",
					"In front stands a row of [b]pawns[/b] — the foot soldiers. They are the most numerous and least valuable pieces, but they can decide the game.")},
			{"marks": ["a1", "h1", "a8", "h8"],
				"text": _t("Nos cantos ficam as [b]torres[/b].", "The [b]rooks[/b] stand in the corners.")},
			{"marks": ["b1", "g1", "b8", "g8"],
				"text": _t("Ao lado das torres, os [b]cavalos[/b].", "Next to the rooks, the [b]knights[/b].")},
			{"marks": ["c1", "f1", "c8", "f8"],
				"text": _t("Depois, os [b]bispos[/b].", "Then the [b]bishops[/b].")},
			{"marks": ["d1", "d8"],
				"text": _t("A [b]dama[/b] (ou rainha) fica na casa da sua própria cor: a dama branca numa casa clara (d1), a preta numa casa escura (d8).",
					"The [b]queen[/b] goes on her own color: the white queen on a light square (d1), the black queen on a dark one (d8).")},
			{"marks": ["e1", "e8"],
				"text": _t("E ao lado dela, o [b]rei[/b] — a peça mais importante do jogo. Se o seu rei for capturado sem escapatória (xeque-mate), você perde.",
					"And beside her, the [b]king[/b] — the most important piece of all. If your king is trapped with no escape (checkmate), you lose.")},
			{"type": "find",
				"targets": [{"squares": ["e1"], "label": _t("o rei branco", "the white king")},
					{"squares": ["d8"], "label": _t("a dama preta", "the black queen")},
					{"squares": ["c1", "f1"], "label": _t("um bispo branco", "a white bishop")},
					{"squares": ["b8", "g8"], "label": _t("um cavalo preto", "a black knight")},
					{"squares": ["a1", "h1"], "label": _t("uma torre branca", "a white rook")}],
				"text": _t("Vamos ver se você reconhece as peças. Clique na peça pedida.",
					"Let's see if you can tell the pieces apart. Click the piece asked for."),
				"done": _t("Ótimo! Agora vamos aprender como cada peça se move.", "Great! Now let's learn how each piece moves.")},
		]}


# ------------------------------------------------------------- 2. movement

static func _rook() -> Dictionary:
	return {"id": "rook", "title": _t("A torre", "The rook"),
		"summary": _t("Linhas retas, quantas casas quiser.", "Straight lines, as far as it likes."),
		"steps": [
			{"fen": "8/8/8/8/3R4/8/8/8 w - - 0 1", "practice": true, "show_moves": "d4",
				"text": _t("A [b]torre[/b] anda em [b]linha reta[/b]: para frente, para trás e para os lados, quantas casas quiser.\n\nOs pontos verdes mostram todas as casas para onde ela pode ir. Ela não pode pular outras peças.",
					"The [b]rook[/b] moves in [b]straight lines[/b]: forward, backward and sideways, as many squares as it likes.\n\nThe green dots show every square it can reach. It cannot jump over other pieces.")},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/R7 w - - 0 1", "practice": true,
				"targets": ["a5", "e5", "e8"], "solution": ["a1a5", "a5e5", "e5e8"],
				"text": _t("Colete as [b]estrelas[/b] com a torre!\n\nClique na torre para selecioná-la e depois clique na casa de destino.",
					"Collect the [b]stars[/b] with the rook!\n\nClick the rook to pick it up, then click the square to move to."),
				"done": _t("Muito bem!", "Well done!")},
			{"type": "collect", "fen": "8/8/8/8/3R4/8/8/8 w - - 0 1", "practice": true,
				"targets": ["d8", "h8", "h1", "a1"], "solution": ["d4d8", "d8h8", "h8h1", "h1a1"],
				"text": _t("Mais estrelas. Tente usar o menor número de lances possível.",
					"More stars. Try to use as few moves as possible."),
				"done": _t("Você domina a torre!", "You have mastered the rook!")},
		]}


static func _bishop() -> Dictionary:
	return {"id": "bishop", "title": _t("O bispo", "The bishop"),
		"summary": _t("Diagonais, sempre na mesma cor.", "Diagonals, always on one color."),
		"steps": [
			{"fen": "8/8/8/8/3B4/8/8/8 w - - 0 1", "practice": true, "show_moves": "d4",
				"text": _t("O [b]bispo[/b] anda nas [b]diagonais[/b], quantas casas quiser.\n\nRepare: um bispo que começa numa casa escura [b]nunca[/b] sai das casas escuras. Por isso cada lado tem um bispo de cada cor.",
					"The [b]bishop[/b] moves along [b]diagonals[/b], as many squares as it likes.\n\nNotice: a bishop that starts on a dark square [b]never[/b] leaves the dark squares. That is why each side has one bishop of each color.")},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/2B5 w - - 0 1", "practice": true,
				"targets": ["e3", "g5", "d8"], "solution": ["c1e3", "e3g5", "g5d8"],
				"text": _t("Colete as estrelas com o bispo das casas escuras.", "Collect the stars with the dark-squared bishop."),
				"done": _t("Isso!", "That's it!")},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/5B2 w - - 0 1", "practice": true,
				"targets": ["b5", "e8", "h5"], "solution": ["f1b5", "b5e8", "e8h5"],
				"text": _t("Agora com o bispo das casas claras.", "Now with the light-squared bishop."),
				"done": _t("Você domina o bispo!", "You have mastered the bishop!")},
		]}


static func _queen() -> Dictionary:
	return {"id": "queen", "title": _t("A dama", "The queen"),
		"summary": _t("Torre + bispo: a peça mais forte.", "Rook + bishop: the strongest piece."),
		"steps": [
			{"fen": "8/8/8/8/3Q4/8/8/8 w - - 0 1", "practice": true, "show_moves": "d4",
				"text": _t("A [b]dama[/b] é a peça mais poderosa: ela anda como a [b]torre[/b] e como o [b]bispo[/b] juntos — em linha reta ou na diagonal, quantas casas quiser.",
					"The [b]queen[/b] is the most powerful piece: she moves like the [b]rook[/b] and the [b]bishop[/b] combined — straight or diagonally, as far as she likes.")},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/3Q4 w - - 0 1", "practice": true,
				"targets": ["d7", "a4", "h4", "e7"], "solution": ["d1d7", "d7a4", "a4h4", "h4e7"],
				"text": _t("Colete as estrelas com a dama.", "Collect the stars with the queen."),
				"done": _t("Você domina a dama! Cuide bem dela: perder a dama costuma perder a partida.",
					"You have mastered the queen! Look after her: losing the queen usually loses the game.")},
		]}


static func _king() -> Dictionary:
	return {"id": "king", "title": _t("O rei", "The king"),
		"summary": _t("Uma casa em qualquer direção.", "One square in any direction."),
		"steps": [
			{"fen": "8/8/8/8/3K4/8/8/8 w - - 0 1", "practice": true, "show_moves": "d4",
				"text": _t("O [b]rei[/b] anda apenas [b]uma casa[/b], em qualquer direção.\n\nEle é lento, mas é a peça que você precisa proteger a qualquer custo. Mais tarde vamos ver que ele nunca pode ir para uma casa atacada.",
					"The [b]king[/b] moves just [b]one square[/b], in any direction.\n\nHe is slow, but he is the piece you must protect at all costs. Later you will see that he may never step onto an attacked square.")},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/4K3 w - - 0 1", "practice": true,
				"targets": ["e3", "g3", "g1"], "solution": ["e1e2", "e2e3", "e3f3", "f3g3", "g3g2", "g2g1"],
				"text": _t("Leve o rei até as estrelas, uma casa por vez.", "Walk the king to the stars, one square at a time."),
				"done": _t("Você domina o rei!", "You have mastered the king!")},
		]}


static func _knight() -> Dictionary:
	return {"id": "knight", "title": _t("O cavalo", "The knight"),
		"summary": _t("Em L, e pula as outras peças.", "In an L, jumping over pieces."),
		"steps": [
			{"fen": "8/8/8/8/3N4/8/8/8 w - - 0 1", "practice": true, "show_moves": "d4",
				"text": _t("O [b]cavalo[/b] anda em [b]\"L\"[/b]: duas casas numa direção e mais uma para o lado.\n\nÉ a única peça que [b]pula[/b] por cima das outras. E repare: a cada lance ele troca a cor da casa.",
					"The [b]knight[/b] moves in an [b]\"L\"[/b]: two squares one way, then one square to the side.\n\nIt is the only piece that [b]jumps[/b] over others. And notice: every move takes it to a square of the other color.")},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/1N6 w - - 0 1", "practice": true,
				"targets": ["c3", "e4", "f6"], "solution": ["b1c3", "c3e4", "e4f6"],
				"text": _t("Colete as estrelas com o cavalo.", "Collect the stars with the knight."),
				"done": _t("Boa!", "Nice!")},
			{"type": "collect", "fen": "8/8/3p4/8/8/8/PPP5/1N6 w - - 0 1", "practice": true, "only": "N",
				"targets": ["c3", "b5", "d6"], "solution": ["b1c3", "c3b5", "b5d6"],
				"text": _t("O cavalo pula por cima dos peões. Colete as estrelas — a última está num peão preto: pousar nele é [b]capturá-lo[/b].",
					"The knight jumps over the pawns. Collect the stars — the last one sits on a black pawn: landing on it [b]captures[/b] it."),
				"done": _t("Você domina o cavalo, a peça mais traiçoeira do tabuleiro!",
					"You have mastered the knight, the trickiest piece on the board!")},
		]}


static func _pawn() -> Dictionary:
	return {"id": "pawn", "title": _t("O peão", "The pawn"),
		"summary": _t("Avança reto, captura na diagonal.", "Moves straight, captures diagonally."),
		"steps": [
			{"fen": "8/8/8/8/8/8/4P3/8 w - - 0 1", "practice": true, "show_moves": "e2",
				"text": _t("O [b]peão[/b] só anda [b]para frente[/b], uma casa por vez — nunca para trás.\n\nNo seu [b]primeiro lance[/b], cada peão pode avançar [b]duas casas[/b] se quiser.",
					"The [b]pawn[/b] only moves [b]forward[/b], one square at a time — never backward.\n\nOn its [b]first move[/b], each pawn may advance [b]two squares[/b] if you like.")},
			{"type": "collect", "fen": "8/8/8/8/8/8/4P3/8 w - - 0 1", "practice": true,
				"targets": ["e4", "e6"], "solution": ["e2e4", "e4e5", "e5e6"],
				"text": _t("Avance o peão até as estrelas. Comece com o passo duplo!", "March the pawn to the stars. Start with the double step!"),
				"done": _t("Boa!", "Nice!")},
			{"fen": "8/8/8/3ppp2/4P3/8/8/8 w - - 0 1", "practice": true, "show_moves": "e4",
				"text": _t("O peão é a única peça que [b]captura de um jeito diferente de como anda[/b]: ele captura [b]na diagonal[/b], uma casa à frente.\n\nAqui o peão branco não pode avançar (há um peão na frente), mas pode capturar em d5 ou f5.",
					"The pawn is the only piece that [b]captures differently from how it moves[/b]: it captures [b]diagonally[/b], one square ahead.\n\nHere the white pawn cannot advance (a pawn blocks it), but it can capture on d5 or f5.")},
			{"type": "collect", "fen": "8/8/2p5/3p4/4P3/8/8/8 w - - 0 1", "practice": true,
				"targets": ["d5", "c6"], "solution": ["e4d5", "d5c6"],
				"text": _t("Capture os dois peões pretos.", "Capture both black pawns."),
				"done": _t("Você domina o peão! Ele ainda tem dois segredos (promoção e en passant), que veremos no capítulo de regras especiais.",
					"You have mastered the pawn! It still has two secrets (promotion and en passant), coming up in the special rules chapter.")},
		]}


# ---------------------------------------------------- 3. captures and value

static func _capturing() -> Dictionary:
	return {"id": "capturing", "title": _t("Capturando", "Capturing"),
		"summary": _t("Tome as peças do adversário.", "Take your opponent's pieces."),
		"steps": [
			{"fen": "1n4b1/8/8/8/8/8/1p6/R5n1 w - - 0 1", "practice": true,
				"text": _t("Para [b]capturar[/b], mova sua peça para a casa ocupada por uma peça adversária. A peça capturada sai do jogo.\n\nAs peças capturam do mesmo jeito que andam (exceto o peão, como você viu).",
					"To [b]capture[/b], move your piece onto a square occupied by an enemy piece. The captured piece leaves the game.\n\nPieces capture the same way they move (except the pawn, as you saw).")},
			{"type": "collect", "fen": "1n4b1/8/8/8/8/8/1p6/R5n1 w - - 0 1", "practice": true,
				"targets": ["g1", "g8", "b8", "b2"], "solution": ["a1g1", "g1g8", "g8b8", "b8b2"],
				"text": _t("Capture todas as peças pretas com a torre.", "Capture every black piece with the rook."),
				"done": _t("Limpou o tabuleiro!", "Board cleared!")},
			{"type": "collect", "fen": "2n5/8/8/5b2/8/8/2r5/1Q6 w - - 0 1", "practice": true,
				"targets": ["c2", "f5", "c8"], "solution": ["b1c2", "c2f5", "f5c8"],
				"text": _t("Agora capture a torre, o bispo e o cavalo com a dama.", "Now capture the rook, the bishop and the knight with the queen."),
				"done": _t("Excelente!", "Excellent!")},
		]}


static func _values() -> Dictionary:
	return {"id": "values", "title": _t("O valor das peças", "Piece values"),
		"summary": _t("Troque bem: ganhe mais do que perde.", "Trade well: win more than you lose."),
		"steps": [
			{"fen": EMPTY, "practice": true,
				"text": _t("Nem toda peça vale o mesmo. Use estes valores aproximados para decidir trocas:\n\n• Peão: [b]1[/b]\n• Cavalo: [b]3[/b]\n• Bispo: [b]3[/b]\n• Torre: [b]5[/b]\n• Dama: [b]9[/b]\n• Rei: não tem preço — ele não pode ser trocado.\n\nTrocar um cavalo (3) por uma torre (5) é bom negócio. Perder a dama por um peão é um desastre.",
					"Not every piece is worth the same. Use these rough values to judge trades:\n\n• Pawn: [b]1[/b]\n• Knight: [b]3[/b]\n• Bishop: [b]3[/b]\n• Rook: [b]5[/b]\n• Queen: [b]9[/b]\n• King: priceless — he can never be traded.\n\nGiving a knight (3) for a rook (5) is a good deal. Losing your queen for a pawn is a disaster.")},
			{"type": "move", "fen": "6k1/8/2r5/5p2/3N4/8/8/6K1 w - - 0 1",
				"line": [{"accept": ["d4c6"], "solution": "d4c6",
					"wrong": {"d4f5": _t("O peão vale só 1 — há algo melhor ao alcance do cavalo.",
						"The pawn is only worth 1 — there is something better within the knight's reach.")}}],
				"text": _t("Seu cavalo pode capturar duas peças. Qual vale mais? Capture-a!",
					"Your knight can capture two pieces. Which one is worth more? Take it!"),
				"done": _t("Isso! Uma torre (5) vale muito mais que um peão (1).", "Right! A rook (5) is worth much more than a pawn (1).")},
			{"type": "move", "fen": "6k1/8/2p5/3p3n/8/8/8/3Q2K1 w - - 0 1",
				"line": [{"accept": ["d1h5"], "solution": "d1h5",
					"wrong": {"d1d5": _t("Cuidado: esse peão está [b]defendido[/b] pelo peão c6. Você ganharia 1 e perderia a dama (9)!",
						"Careful: that pawn is [b]defended[/b] by the c6 pawn. You would win 1 and lose your queen (9)!")}}],
				"text": _t("Uma peça [b]defendida[/b] é uma peça que, se capturada, pode ser recapturada.\n\nSua dama pode capturar o peão d5 ou o cavalo h5. Qual captura é segura?",
					"A [b]defended[/b] piece is one that can be recaptured if you take it.\n\nYour queen can take the d5 pawn or the h5 knight. Which capture is safe?"),
				"done": _t("Perfeito! O cavalo estava indefeso: você ganhou 3 pontos de graça.",
					"Perfect! The knight was undefended: you won 3 points for free.")},
		]}


# --------------------------------------------------- 4. check and checkmate

static func _check() -> Dictionary:
	return {"id": "check", "title": _t("Xeque", "Check"),
		"summary": _t("Atacar o rei, e como se defender.", "Attacking the king, and how to defend."),
		"steps": [
			{"fen": "4k3/8/8/8/8/8/8/4R1K1 b - - 0 1",
				"text": _t("Quando o rei está sendo atacado, dizemos que ele está em [b]xeque[/b].\n\nAqui a torre branca ataca o rei preto pela coluna e. O jogador em xeque é [b]obrigado[/b] a se defender no lance seguinte.",
					"When a king is attacked, he is in [b]check[/b].\n\nHere the white rook attacks the black king along the e-file. A player in check [b]must[/b] deal with it on the very next move.")},
			{"type": "move", "fen": "4k3/8/8/8/8/8/8/R5K1 w - - 0 1",
				"line": [{"goal": "check", "solution": "a1e1"}],
				"text": _t("Sua vez: dê [b]xeque[/b] no rei preto com a torre.", "Your turn: give [b]check[/b] to the black king with the rook."),
				"done": _t("Xeque! Repare como o rei fica destacado em vermelho.", "Check! See how the king lights up in red.")},
			{"fen": EMPTY, "practice": true,
				"text": _t("Há [b]três maneiras[/b] de sair de um xeque:\n\n1. [b]Capturar[/b] a peça que dá o xeque;\n2. [b]Bloquear[/b] o ataque, colocando uma peça no caminho;\n3. [b]Fugir[/b] com o rei para uma casa segura.\n\nVamos praticar cada uma.",
					"There are [b]three ways[/b] out of check:\n\n1. [b]Capture[/b] the checking piece;\n2. [b]Block[/b] the attack by putting a piece in the way;\n3. [b]Run[/b] with the king to a safe square.\n\nLet's practise each one.")},
			{"type": "move", "fen": "4k3/8/8/4r3/8/2B5/8/4K3 w - - 0 1",
				"line": [{"accept": ["c3e5"], "solution": "c3e5"}],
				"text": _t("A torre preta dá xeque no seu rei. [b]Capture[/b] a torre!", "The black rook is checking your king. [b]Capture[/b] it!"),
				"done": _t("Atacante eliminado!", "Attacker removed!")},
			{"type": "move", "fen": "4r2k/8/8/8/8/2N5/8/4K3 w - - 0 1",
				"line": [{"accept": ["c3e2", "c3e4"], "solution": "c3e2"}],
				"text": _t("Xeque de novo! Agora não dá para capturar a torre. [b]Bloqueie[/b] o xeque com o cavalo.",
					"Check again! This time the rook cannot be taken. [b]Block[/b] the check with the knight."),
				"done": _t("Bloqueado!", "Blocked!")},
			{"type": "move", "fen": "4r2k/8/8/8/8/8/8/4K3 w - - 0 1",
				"line": [{"goal": "any", "solution": "e1d2"}],
				"text": _t("Sem peças para ajudar: [b]fuja[/b] com o rei para uma casa que a torre não ataca.\n\nO jogo só deixa você fazer lances legais — o rei nunca pode ficar em xeque.",
					"No pieces to help: [b]run[/b] with the king to a square the rook does not attack.\n\nThe game only lets you make legal moves — the king may never stay in check."),
				"done": _t("Salvo! Lembre-se: é proibido fazer um lance que deixe o próprio rei em xeque.",
					"Safe! Remember: you may never make a move that leaves your own king in check.")},
		]}


static func _mate() -> Dictionary:
	return {"id": "mate", "title": _t("Xeque-mate", "Checkmate"),
		"summary": _t("O xeque sem saída: fim de jogo.", "Check with no way out: game over."),
		"steps": [
			{"fen": "R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1",
				"text": _t("[b]Xeque-mate[/b] é um xeque do qual não há como escapar: não dá para capturar, bloquear nem fugir. Quem leva xeque-mate [b]perde a partida[/b].\n\nAqui o rei preto está em xeque pela torre e seus próprios peões o prendem. É mate!",
					"[b]Checkmate[/b] is a check with no escape: you cannot capture, block or run. Whoever gets checkmated [b]loses the game[/b].\n\nHere the black king is in check from the rook and his own pawns hem him in. It's mate!")},
			{"type": "move", "fen": "6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1",
				"line": [{"goal": "mate", "solution": "a1a8"}],
				"text": _t("Dê xeque-mate em [b]um lance[/b]. Dica: o rei preto está preso atrás dos peões.",
					"Checkmate in [b]one move[/b]. Clue: the black king is stuck behind his pawns."),
				"done": _t("Xeque-mate! Este é o famoso [b]mate do corredor[/b].", "Checkmate! This is the famous [b]back-rank mate[/b].")},
			{"type": "move", "fen": "k7/8/1K6/8/8/8/8/7Q w - - 0 1",
				"line": [{"goal": "mate", "solution": "h1h8"}],
				"text": _t("Dê xeque-mate em um lance. Seu rei ajuda a dama a cercar o rei preto.",
					"Checkmate in one. Your king helps the queen box in the black king."),
				"done": _t("Mate! Dama e rei trabalhando juntos.", "Mate! Queen and king working together.")},
			{"type": "move", "fen": "6rk/6pp/8/6N1/8/8/8/6K1 w - - 0 1",
				"line": [{"goal": "mate", "solution": "g5f7"}],
				"text": _t("Um desafio: dê xeque-mate com o [b]cavalo[/b]. O rei preto está cercado pelas próprias peças.",
					"A challenge: checkmate with the [b]knight[/b]. The black king is surrounded by his own pieces."),
				"done": _t("Incrível! Este é o [b]mate sufocado[/b].", "Brilliant! This is the [b]smothered mate[/b].")},
		]}


static func _stalemate() -> Dictionary:
	return {"id": "stalemate", "title": _t("Afogamento e empates", "Stalemate and draws"),
		"summary": _t("Quando ninguém vence.", "When nobody wins."),
		"steps": [
			{"fen": "k7/2Q5/1K6/8/8/8/8/8 b - - 0 1",
				"text": _t("Atenção a esta armadilha! As Pretas jogam, mas o rei [b]não está em xeque[/b] e [b]não tem nenhum lance legal[/b]: todas as casas estão atacadas.\n\nIsso se chama [b]afogamento[/b] e o resultado é [b]empate[/b] — mesmo com as Brancas muito na frente!",
					"Watch out for this trap! It is Black's move, but the king is [b]not in check[/b] and has [b]no legal move[/b]: every square is attacked.\n\nThis is called [b]stalemate[/b] and the game is a [b]draw[/b] — even though White is far ahead!")},
			{"fen": EMPTY, "practice": true,
				"text": _t("A partida também termina empatada quando:\n\n• a mesma posição se repete [b]três vezes[/b];\n• passam-se [b]50 lances[/b] sem captura nem movimento de peão;\n• não há peças suficientes para dar mate (por exemplo, rei contra rei);\n• os jogadores combinam o empate.",
					"A game is also drawn when:\n\n• the same position occurs [b]three times[/b];\n• [b]50 moves[/b] go by without a capture or a pawn move;\n• neither side has enough pieces left to mate (king against king, for example);\n• the players agree to a draw.")},
			{"type": "move", "fen": "k7/8/1K6/8/8/8/2Q5/8 w - - 0 1",
				"line": [{"goal": "mate", "solution": "c2c8",
					"wrong": {"c2c7": _t("Isso seria [b]afogamento[/b]: o rei preto não teria lances, sem estar em xeque. Empate!",
						"That would be [b]stalemate[/b]: the black king would have no moves without being in check. A draw!")}}],
				"text": _t("Dê xeque-mate em um lance — e [b]não[/b] afogue o rei!", "Checkmate in one — and do [b]not[/b] stalemate the king!"),
				"done": _t("Mate, sem cair na armadilha do afogamento.", "Mate, without falling into the stalemate trap.")},
		]}


# ------------------------------------------------------- 5. special rules

static func _castling() -> Dictionary:
	return {"id": "castling", "title": _t("O roque", "Castling"),
		"summary": _t("Rei e torre num só lance.", "King and rook in one move."),
		"steps": [
			{"fen": "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1", "marks": ["e1", "g1", "c1"],
				"text": _t("O [b]roque[/b] é um lance especial em que o rei e uma torre se movem juntos: o rei anda [b]duas casas[/b] em direção à torre, e a torre pula para o outro lado dele.\n\nSó é permitido se:\n• nem o rei nem essa torre se moveram antes;\n• não há peças entre eles;\n• o rei não está em xeque, nem passa ou cai numa casa atacada.",
					"[b]Castling[/b] is a special move in which the king and a rook move together: the king steps [b]two squares[/b] toward the rook, and the rook hops over to his other side.\n\nIt is only allowed if:\n• neither the king nor that rook has moved before;\n• there are no pieces between them;\n• the king is not in check, and does not pass through or land on an attacked square.")},
			{"type": "move", "fen": "4k3/8/8/8/8/8/5PPP/4K2R w K - 0 1",
				"line": [{"goal": "castle", "solution": "e1g1"}],
				"text": _t("Faça o [b]roque pequeno[/b] (do lado do rei): clique no rei e depois na casa [b]g1[/b].",
					"Castle [b]kingside[/b] (the short side): click the king, then the [b]g1[/b] square."),
				"done": _t("Roque feito! O rei fica protegido atrás dos peões e a torre entra em jogo.",
					"Castled! The king is tucked away behind his pawns and the rook joins the game.")},
			{"type": "move", "fen": "4k3/8/8/8/8/8/PPP5/R3K3 w Q - 0 1",
				"line": [{"goal": "castle", "solution": "e1c1"}],
				"text": _t("Agora o [b]roque grande[/b] (do lado da dama): o rei vai para [b]c1[/b].",
					"Now castle [b]queenside[/b] (the long side): the king goes to [b]c1[/b]."),
				"done": _t("Perfeito! Na prática, faça o roque cedo para proteger o seu rei.",
					"Perfect! In your games, castle early to keep your king safe.")},
		]}


static func _promotion() -> Dictionary:
	return {"id": "promotion", "title": _t("Promoção", "Promotion"),
		"summary": _t("O peão que chega ao fim vira outra peça.", "A pawn that reaches the end becomes another piece."),
		"steps": [
			{"fen": "8/4P3/8/8/8/8/k7/4K3 w - - 0 1", "marks": ["e8"],
				"text": _t("Quando um peão chega à [b]última fileira[/b], ele é [b]promovido[/b]: vira uma dama, torre, bispo ou cavalo, à sua escolha. Quase sempre escolhemos a dama.\n\nPor isso um peão que avança sem ser parado pode ser muito perigoso.",
					"When a pawn reaches the [b]last rank[/b], it is [b]promoted[/b]: it becomes a queen, rook, bishop or knight, your choice. We nearly always pick the queen.\n\nThat is why a pawn marching up the board unopposed is so dangerous.")},
			{"type": "move",
				"line": [{"goal": "promote", "solution": "e7e8q"}],
				"text": _t("Avance o peão para [b]e8[/b] e escolha a dama.", "Push the pawn to [b]e8[/b] and choose the queen."),
				"done": _t("Uma nova dama! Agora você tem uma peça de 9 pontos.", "A new queen! You now have a 9-point piece.")},
		]}


static func _en_passant() -> Dictionary:
	return {"id": "en_passant", "title": _t("En passant", "En passant"),
		"summary": _t("A captura de passagem do peão.", "The pawn's capture in passing."),
		"steps": [
			{"fen": "4k3/3p4/8/4P3/8/8/8/4K3 b - - 0 1",
				"text": _t("O último segredo do peão: a captura [b]en passant[/b] (\"de passagem\", em francês).\n\nSe um peão adversário avança [b]duas casas[/b] e para [b]ao lado[/b] do seu peão, você pode capturá-lo como se ele tivesse andado só uma casa — mas [b]só no lance imediatamente seguinte[/b].",
					"The pawn's last secret: the [b]en passant[/b] capture (French for \"in passing\").\n\nIf an enemy pawn advances [b]two squares[/b] and lands [b]right beside[/b] your pawn, you may capture it as if it had moved only one square — but [b]only on the very next move[/b].")},
			{"type": "move", "pre": ["d7d5"],
				"line": [{"accept": ["e5d6"], "solution": "e5d6",
					"wrong": {"e5e6": _t("Avançar é possível, mas você perderia a chance de capturar en passant!",
						"You can advance, but you would miss your chance to capture en passant!")}}],
				"text": _t("As Pretas acabaram de jogar d7–d5, passando ao lado do seu peão. Capture [b]en passant[/b]: mova seu peão para [b]d6[/b].",
					"Black has just played d7–d5, passing right by your pawn. Capture [b]en passant[/b]: move your pawn to [b]d6[/b]."),
				"done": _t("En passant! O peão preto saiu do tabuleiro mesmo sem você pousar na casa dele.",
					"En passant! The black pawn left the board even though you never landed on its square.")},
		]}


# ---------------------------------------------------------- 6. the opening

static func _opening() -> Dictionary:
	return {"id": "opening", "title": _t("Princípios da abertura", "Opening principles"),
		"summary": _t("Centro, desenvolvimento e roque.", "Center, development and castling."),
		"steps": [
			{"fen": START, "marks": ["d4", "e4", "d5", "e5"],
				"text": _t("A [b]abertura[/b] são os primeiros lances da partida. Três princípios guiam um bom começo:\n\n1. [b]Controle o centro[/b] (as casas d4, e4, d5 e e5);\n2. [b]Desenvolva[/b] as peças: tire cavalos e bispos da fileira de trás;\n3. Faça o [b]roque[/b] cedo para proteger o rei.\n\nE evite mexer a dama cedo demais ou mover a mesma peça várias vezes.",
					"The [b]opening[/b] is the first few moves of the game. Three principles make for a good start:\n\n1. [b]Control the center[/b] (the squares d4, e4, d5 and e5);\n2. [b]Develop[/b] your pieces: bring knights and bishops off the back rank;\n3. [b]Castle[/b] early to keep the king safe.\n\nAnd avoid bringing the queen out too early or moving the same piece again and again.")},
			{"type": "move", "fen": START,
				"line": [
					{"accept": ["e2e4"], "solution": "e2e4", "reply": "e7e5"},
					{"accept": ["g1f3"], "solution": "g1f3", "reply": "b8c6",
						"prompt": _t("As Pretas responderam e5. Agora [b]desenvolva o cavalo do rei[/b] para f3 — ele ataca o peão e5.",
							"Black answered e5. Now [b]develop the king's knight[/b] to f3 — it attacks the e5 pawn.")},
					{"accept": ["f1c4"], "solution": "f1c4", "reply": "f8c5",
						"prompt": _t("O cavalo preto defendeu o peão. Desenvolva o [b]bispo para c4[/b], mirando a casa fraca f7.",
							"The black knight defended the pawn. Develop the [b]bishop to c4[/b], aiming at the weak f7 square.")},
					{"goal": "castle", "solution": "e1g1",
						"prompt": _t("Cavalo e bispo fora: o caminho está livre. Faça o [b]roque[/b]!",
							"Knight and bishop are out: the way is clear. [b]Castle[/b]!")},
				],
				"text": _t("Vamos jogar uma abertura clássica. Comece ocupando o centro: avance o [b]peão do rei duas casas[/b] (e2–e4).",
					"Let's play a classic opening. Start by taking the center: push the [b]king's pawn two squares[/b] (e2–e4)."),
				"done": _t("Você jogou a Abertura Italiana seguindo os três princípios: centro, desenvolvimento e roque.",
					"You have played the Italian Game following all three principles: center, development and castling.")},
		]}


static func _scholars_mate() -> Dictionary:
	return {"id": "scholars_mate", "title": _t("O mate do pastor", "Scholar's mate"),
		"summary": _t("A armadilha mais famosa — e como evitá-la.", "The most famous trap — and how to avoid it."),
		"steps": [
			{"type": "demo", "fen": START,
				"moves": ["e2e4", "e7e5", "f1c4", "b8c6", "d1h5", "g8f6", "h5f7"],
				"text": _t("Assista: este é o [b]mate do pastor[/b], que pega muitos iniciantes. A dama e o bispo brancos atacam juntos a casa [b]f7[/b], que só o rei preto defende.",
					"Watch: this is [b]Scholar's mate[/b], which catches many beginners. White's queen and bishop team up against the [b]f7[/b] square, defended only by the black king.")},
			{"type": "move", "student": "b",
				"fen": "r1bqkbnr/pppp1ppp/2n5/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR b KQkq - 3 3",
				"line": [{"accept": ["g7g6", "d8e7", "d8f6"], "solution": "g7g6",
					"wrong": {"g8f6": _t("Cavalo f6?? ataca a dama, mas deixa f7 sem defesa: Dxf7 é xeque-mate!",
						"Knight f6?? attacks the queen but leaves f7 undefended: Qxf7 is checkmate!")}}],
				"text": _t("Agora você joga com as [b]Pretas[/b]. As Brancas ameaçam Dxf7, xeque-mate. Defenda a casa [b]f7[/b] — ou expulse a dama!",
					"Now you play [b]Black[/b]. White threatens Qxf7, checkmate. Defend the [b]f7[/b] square — or chase the queen away!"),
				"done": _t("Defendido! Contra a dama que sai cedo, desenvolva suas peças atacando-a: ela vira alvo.",
					"Defended! Against an early queen, develop your pieces with tempo by attacking her: she becomes a target.")},
		]}


# --------------------------------------------------------------- 7. tactics

static func _fork() -> Dictionary:
	return {"id": "fork", "title": _t("O garfo", "The fork"),
		"summary": _t("Atacar duas peças ao mesmo tempo.", "Attacking two pieces at once."),
		"steps": [
			{"fen": "6k1/5ppp/2q5/3N4/8/8/5PPP/6K1 w - - 0 1",
				"text": _t("Um [b]garfo[/b] (ou ataque duplo) é um lance que ataca [b]duas peças ao mesmo tempo[/b]. O adversário só consegue salvar uma.\n\nO cavalo é o rei dos garfos, porque ataca em várias direções e não pode ser bloqueado.",
					"A [b]fork[/b] (or double attack) is a move that attacks [b]two pieces at once[/b]. Your opponent can only save one.\n\nThe knight is the king of forks: it attacks in many directions and cannot be blocked.")},
			{"type": "move",
				"line": [
					{"accept": ["d5e7"], "solution": "d5e7", "reply": "g8h8"},
					{"accept": ["e7c6"], "solution": "e7c6",
						"prompt": _t("O rei teve que fugir do xeque. Agora colha o fruto do garfo!",
							"The king had to step out of check. Now collect the reward of your fork!")},
				],
				"text": _t("Encontre o garfo de cavalo que ataca o [b]rei[/b] e a [b]dama[/b] pretos ao mesmo tempo.",
					"Find the knight fork that attacks the black [b]king[/b] and [b]queen[/b] at the same time."),
				"done": _t("Garfo real! Você ganhou a dama por nada.", "A royal fork! You won the queen for nothing.")},
		]}


static func _pin() -> Dictionary:
	return {"id": "pin", "title": _t("A cravada", "The pin"),
		"summary": _t("Uma peça presa diante de outra mais valiosa.", "A piece stuck in front of a more valuable one."),
		"steps": [
			{"fen": "4k3/pp3ppp/2n5/1B6/3P4/8/5PPP/6K1 w - - 0 1", "marks": ["b5", "c6", "e8"],
				"text": _t("Uma [b]cravada[/b] acontece quando uma peça não pode sair do lugar porque exporia uma peça mais valiosa atrás dela.\n\nAqui o bispo branco crava o cavalo preto: se o cavalo sair de c6, o rei ficaria em xeque — o que é proibido.",
					"A [b]pin[/b] is when a piece cannot move because it would expose a more valuable piece behind it.\n\nHere the white bishop pins the black knight: if the knight left c6, its king would be in check — which is not allowed.")},
			{"type": "move",
				"line": [{"accept": ["d4d5"], "solution": "d4d5"}],
				"text": _t("Aproveite a cravada: ataque o cavalo com uma peça de menor valor. Ele não pode fugir!",
					"Exploit the pin: attack the knight with a less valuable piece. It cannot run away!"),
				"done": _t("O cavalo cravado está perdido. Ataque o que não pode se mover!",
					"The pinned knight is lost. Attack what cannot move!")},
		]}


static func _skewer() -> Dictionary:
	return {"id": "skewer", "title": _t("O espeto", "The skewer"),
		"summary": _t("Ataque a peça da frente, ganhe a de trás.", "Hit the front piece, win the one behind."),
		"steps": [
			{"fen": "4q3/8/8/8/4k3/8/8/R6K w - - 0 1",
				"text": _t("O [b]espeto[/b] é o contrário da cravada: você ataca uma peça valiosa (muitas vezes o rei), ela é obrigada a sair da frente, e você captura a peça que estava atrás.",
					"The [b]skewer[/b] is a pin in reverse: you attack a valuable piece (often the king), it has to get out of the way, and you capture the piece that was behind it.")},
			{"type": "move",
				"line": [
					{"accept": ["a1e1"], "solution": "a1e1", "reply": "e4d5"},
					{"accept": ["e1e8"], "solution": "e1e8",
						"prompt": _t("O rei saiu da coluna. O que ficou desprotegido atrás dele?",
							"The king has left the file. What did he leave unprotected behind him?")},
				],
				"text": _t("O rei e a dama pretos estão na mesma coluna. Dê um xeque que [b]espete[/b] os dois.",
					"The black king and queen are on the same file. Give a check that [b]skewers[/b] them both."),
				"done": _t("Espeto! Você ganhou a dama.", "Skewered! You won the queen.")},
		]}


static func _discovered() -> Dictionary:
	return {"id": "discovered", "title": _t("Ataque descoberto", "Discovered attack"),
		"summary": _t("Mova uma peça e revele outra.", "Move one piece to unleash another."),
		"steps": [
			{"fen": "6k1/7q/8/8/4N3/8/5PPP/1B4K1 w - - 0 1", "marks": ["b1", "e4", "h7"],
				"text": _t("No [b]ataque descoberto[/b], uma peça sai da frente de outra e revela um ataque escondido. Se a peça que se move também ataca algo, são duas ameaças de uma vez!\n\nRepare: o bispo em b1 mira a dama em h7, mas o seu próprio cavalo está no caminho.",
					"In a [b]discovered attack[/b], one piece moves out of another's way and unleashes a hidden attack. If the moving piece also attacks something, that's two threats at once!\n\nLook: the bishop on b1 is aimed at the queen on h7, but your own knight is in the way.")},
			{"type": "move",
				"line": [
					{"accept": ["e4f6"], "solution": "e4f6", "reply": "g8f8"},
					{"accept": ["b1h7", "f6h7"], "solution": "b1h7",
						"prompt": _t("As Pretas tiveram que cuidar do xeque. A diagonal do bispo está aberta!",
							"Black had to deal with the check. The bishop's diagonal is open!")},
				],
				"text": _t("Mova o cavalo [b]dando xeque[/b] e descubra o ataque do bispo contra a dama.",
					"Move the knight [b]with check[/b] and uncover the bishop's attack on the queen."),
				"done": _t("Xeque descoberto! Uma das armas mais fortes do xadrez.", "Discovered check! One of the strongest weapons in chess.")},
		]}


static func _mate_in_two() -> Dictionary:
	return {"id": "mate_in_two", "title": _t("Mate em dois", "Mate in two"),
		"summary": _t("Planeje dois lances à frente.", "Plan two moves ahead."),
		"steps": [
			{"type": "move", "fen": "7k/8/8/8/8/8/R7/1R4K1 w - - 0 1",
				"line": [
					{"accept": ["a2a7", "b1b7"], "solution": "a2a7", "reply": "h8g8",
						"wrong": {"b1b8": _t("Xeque, mas o rei escapa por g7 ou h7. Primeiro feche a sétima fileira!",
							"Check, but the king slips out via g7 or h7. Seal off the seventh rank first!")}},
					{"goal": "mate", "solution": "b1b8",
						"prompt": _t("O rei só pôde ir para g8. Agora o mate!", "The king could only go to g8. Now mate!")},
				],
				"text": _t("As Brancas dão mate em [b]dois lances[/b] com as torres — a técnica da [b]escadinha[/b].\n\nPrimeiro, use uma torre para prender o rei na última fileira, sem dar xeque.",
					"White mates in [b]two moves[/b] with the rooks — the [b]ladder[/b] technique.\n\nFirst, use one rook to trap the king on the last rank, without giving check."),
				"done": _t("Mate em dois! Pensar antes de dar xeque faz toda a diferença.", "Mate in two! Thinking before you check makes all the difference.")},
		]}


# --------------------------------------------------------------- 8. endgames

static func _queen_mate() -> Dictionary:
	return {"id": "queen_mate", "title": _t("Mate com dama e rei", "Queen and king mate"),
		"summary": _t("Contra o computador.", "Against the computer."),
		"steps": [
			{"fen": "8/8/8/4k3/8/8/8/Q3K3 w - - 0 1",
				"text": _t("Você ficou com dama e rei contra o rei sozinho. A técnica:\n\n1. Use a dama para [b]encurralar[/b] o rei inimigo numa caixa cada vez menor, a um lance de cavalo de distância dele;\n2. Quando ele estiver na borda, traga o [b]seu rei[/b] para perto;\n3. Dê o mate com a dama protegida pelo rei.\n\n[b]Cuidado com o afogamento[/b]: deixe sempre uma casa livre para o rei preto até o mate.",
					"You have queen and king against a lone king. The technique:\n\n1. Use the queen to [b]box in[/b] the enemy king, shrinking the box while staying a knight's move away from him;\n2. Once he is on the edge, bring [b]your king[/b] closer;\n3. Mate with the queen, protected by your king.\n\n[b]Beware of stalemate[/b]: always leave the black king a free square until the mate.")},
			{"type": "play", "goal": "mate", "level": 1,
				"text": _t("Agora é para valer: dê xeque-mate contra o computador. Sem pressa!",
					"Now for real: checkmate the computer. Take your time!"),
				"done": _t("Xeque-mate! Você sabe vencer com dama e rei.", "Checkmate! You know how to win with queen and king.")},
		]}


static func _rook_mate() -> Dictionary:
	return {"id": "rook_mate", "title": _t("Mate com torre e rei", "Rook and king mate"),
		"summary": _t("Contra o computador.", "Against the computer."),
		"steps": [
			{"fen": "8/8/8/4k3/8/8/8/R3K3 w - - 0 1",
				"text": _t("Com torre e rei o mate é mais trabalhoso, mas segue a mesma ideia:\n\n1. Use a torre para [b]cortar[/b] o rei inimigo, prendendo-o num pedaço do tabuleiro;\n2. Aproxime o seu rei, ficando [b]de frente[/b] para o rei adversário (oposição);\n3. Quando os reis se encaram, o xeque da torre empurra o rei inimigo uma fileira para trás;\n4. Na borda, o mesmo xeque é mate.\n\nSe o rei preto ameaçar a torre, afaste-a para o outro lado do tabuleiro.",
					"With rook and king the mate takes more work, but the idea is the same:\n\n1. Use the rook to [b]cut off[/b] the enemy king, trapping him in part of the board;\n2. Bring your king closer until it stands [b]face to face[/b] with the enemy king (the opposition);\n3. When the kings face each other, a rook check drives the enemy king back one rank;\n4. On the edge, that same check is mate.\n\nIf the black king attacks your rook, move it away to the far side of the board.")},
			{"type": "play", "goal": "mate", "level": 1,
				"text": _t("Dê xeque-mate com torre e rei contra o computador.", "Checkmate the computer with rook and king."),
				"done": _t("Mate com torre! Esta técnica aparece em muitas partidas reais.", "Rook mate! This technique comes up in many real games.")},
		]}


static func _pawn_ending() -> Dictionary:
	return {"id": "pawn_ending", "title": _t("Coroando o peão", "Queening the pawn"),
		"summary": _t("Rei e peão contra rei.", "King and pawn against king."),
		"steps": [
			{"fen": "4k3/8/4K3/8/4P3/8/8/8 w - - 0 1",
				"text": _t("No final de rei e peão contra rei, o seu [b]rei[/b] precisa ir [b]na frente[/b] do peão, abrindo caminho.\n\nAqui o rei branco já está bem posicionado. Use-o para afastar o rei preto e avance o peão até ele ser promovido.\n\nDica: a [b]oposição[/b] — reis frente a frente com uma casa entre eles — obriga o rei adversário a ceder espaço quando é ele quem tem que jogar.",
					"In king and pawn against king, your [b]king[/b] has to walk [b]in front of[/b] the pawn, clearing the way.\n\nHere the white king is already well placed. Use it to push the black king aside and march the pawn until it promotes.\n\nTip: the [b]opposition[/b] — kings face to face with one square between them — forces the enemy king to give way when it is his turn to move.")},
			{"type": "play", "goal": "promote", "level": 1,
				"text": _t("Promova o peão sem que o rei preto consiga capturar a nova dama.",
					"Promote the pawn without letting the black king capture the new queen."),
				"done": _t("Coroado! Você completou o curso. Agora volte ao menu e jogue contra o computador — comece no nível Fácil.",
					"Queened! You have finished the course. Now head back to the menu and play the computer — start on Easy.")},
		]}
