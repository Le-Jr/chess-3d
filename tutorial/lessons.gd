class_name Lessons
extends RefCounted
## The tutorial's curriculum, as plain data: chapters of lessons, each lesson
## a list of steps that TutorialController plays on the 3D board. Written for
## someone who has never played, up to intermediate tactics and endgames.
## The text is Brazilian Portuguese (BBCode).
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
##              "castle" | "promote" | "capture", "solution": uci (for the
##              hint and the tests), "reply": uci (the opponent's answer),
##              "prompt": text after the previous move, "wrong": {uci: text}}].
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
		{"title": "Primeiros passos", "lessons": [_board(), _pieces()]},
		{"title": "Como as peças se movem", "lessons": [_rook(), _bishop(), _queen(), _king(), _knight(), _pawn()]},
		{"title": "Capturas e valor das peças", "lessons": [_capturing(), _values()]},
		{"title": "Xeque e xeque-mate", "lessons": [_check(), _mate(), _stalemate()]},
		{"title": "Regras especiais", "lessons": [_castling(), _promotion(), _en_passant()]},
		{"title": "A abertura", "lessons": [_opening(), _scholars_mate()]},
		{"title": "Táticas", "lessons": [_fork(), _pin(), _skewer(), _discovered(), _mate_in_two()]},
		{"title": "Finais", "lessons": [_queen_mate(), _rook_mate(), _pawn_ending()]},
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


# ------------------------------------------------------- 1. primeiros passos

static func _board() -> Dictionary:
	return {"id": "board", "title": "O tabuleiro", "summary": "Casas, colunas, fileiras e nomes das casas.",
		"steps": [
			{"fen": EMPTY, "practice": true,
				"text": "Bem-vindo ao xadrez! O jogo acontece num [b]tabuleiro de 64 casas[/b] (8 × 8), alternando casas claras e escuras.\n\nDois exércitos se enfrentam: as [b]Brancas[/b] e as [b]Pretas[/b]. Os jogadores alternam os lances, um de cada vez, e as Brancas sempre começam.\n\nO objetivo é dar [b]xeque-mate[/b] no rei adversário — você vai aprender o que é isso logo mais."},
			{"marks": ["h1", "a8"],
				"text": "O tabuleiro sempre fica com uma [b]casa clara no canto inferior direito[/b] de cada jogador.\n\nUma regrinha para lembrar: [i]\"clara à direita\"[/i]."},
			{"marks": ["a1", "a2", "a3", "a4", "a5", "a6", "a7", "a8"],
				"text": "As linhas verticais se chamam [b]colunas[/b] e recebem letras, de [b]a[/b] até [b]h[/b], da esquerda para a direita (do lado das Brancas).\n\nEm destaque: a coluna [b]a[/b]."},
			{"marks": ["a1", "b1", "c1", "d1", "e1", "f1", "g1", "h1"],
				"text": "As linhas horizontais se chamam [b]fileiras[/b] e recebem números, de [b]1[/b] (o lado das Brancas) até [b]8[/b] (o lado das Pretas).\n\nEm destaque: a fileira [b]1[/b]."},
			{"marks": ["e4"],
				"text": "Juntando a letra da coluna e o número da fileira, cada casa ganha um nome. A casa em destaque é a [b]e4[/b]: coluna [b]e[/b], fileira [b]4[/b].\n\nAs letras e números estão escritos na moldura do tabuleiro."},
			{"type": "find",
				"targets": [{"squares": ["d5"], "label": "d5"}, {"squares": ["b2"], "label": "b2"},
					{"squares": ["g7"], "label": "g7"}, {"squares": ["a8"], "label": "a8"},
					{"squares": ["f3"], "label": "f3"}],
				"text": "Sua vez! Clique nas casas pedidas. Use as letras e números da moldura para se orientar.",
				"done": "Perfeito! Você já sabe ler o tabuleiro."},
		]}


static func _pieces() -> Dictionary:
	return {"id": "pieces", "title": "As peças", "summary": "Os dois exércitos e a posição inicial.",
		"steps": [
			{"fen": START,
				"text": "Esta é a [b]posição inicial[/b]. Cada lado tem 16 peças: [b]8 peões, 2 torres, 2 cavalos, 2 bispos, 1 dama e 1 rei[/b]."},
			{"marks": ["a2", "b2", "c2", "d2", "e2", "f2", "g2", "h2", "a7", "b7", "c7", "d7", "e7", "f7", "g7", "h7"],
				"text": "Na frente, uma fileira de [b]peões[/b] — os soldados. São as peças mais numerosas e as de menor valor, mas podem decidir a partida."},
			{"marks": ["a1", "h1", "a8", "h8"],
				"text": "Nos cantos ficam as [b]torres[/b]."},
			{"marks": ["b1", "g1", "b8", "g8"],
				"text": "Ao lado das torres, os [b]cavalos[/b]."},
			{"marks": ["c1", "f1", "c8", "f8"],
				"text": "Depois, os [b]bispos[/b]."},
			{"marks": ["d1", "d8"],
				"text": "A [b]dama[/b] (ou rainha) fica na casa da sua própria cor: a dama branca numa casa clara (d1), a preta numa casa escura (d8)."},
			{"marks": ["e1", "e8"],
				"text": "E ao lado dela, o [b]rei[/b] — a peça mais importante do jogo. Se o seu rei for capturado sem escapatória (xeque-mate), você perde."},
			{"type": "find",
				"targets": [{"squares": ["e1"], "label": "o rei branco"}, {"squares": ["d8"], "label": "a dama preta"},
					{"squares": ["c1", "f1"], "label": "um bispo branco"}, {"squares": ["b8", "g8"], "label": "um cavalo preto"},
					{"squares": ["a1", "h1"], "label": "uma torre branca"}],
				"text": "Vamos ver se você reconhece as peças. Clique na peça pedida.",
				"done": "Ótimo! Agora vamos aprender como cada peça se move."},
		]}


# ---------------------------------------------------------- 2. movimentos

static func _rook() -> Dictionary:
	return {"id": "rook", "title": "A torre", "summary": "Linhas retas, quantas casas quiser.",
		"steps": [
			{"fen": "8/8/8/8/3R4/8/8/8 w - - 0 1", "practice": true, "show_moves": "d4",
				"text": "A [b]torre[/b] anda em [b]linha reta[/b]: para frente, para trás e para os lados, quantas casas quiser.\n\nOs pontos verdes mostram todas as casas para onde ela pode ir. Ela não pode pular outras peças."},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/R7 w - - 0 1", "practice": true,
				"targets": ["a5", "e5", "e8"], "solution": ["a1a5", "a5e5", "e5e8"],
				"text": "Colete as [b]estrelas[/b] com a torre!\n\nClique na torre para selecioná-la e depois clique na casa de destino.",
				"done": "Muito bem!"},
			{"type": "collect", "fen": "8/8/8/8/3R4/8/8/8 w - - 0 1", "practice": true,
				"targets": ["d8", "h8", "h1", "a1"], "solution": ["d4d8", "d8h8", "h8h1", "h1a1"],
				"text": "Mais estrelas. Tente usar o menor número de lances possível.",
				"done": "Você domina a torre!"},
		]}


static func _bishop() -> Dictionary:
	return {"id": "bishop", "title": "O bispo", "summary": "Diagonais, sempre na mesma cor.",
		"steps": [
			{"fen": "8/8/8/8/3B4/8/8/8 w - - 0 1", "practice": true, "show_moves": "d4",
				"text": "O [b]bispo[/b] anda nas [b]diagonais[/b], quantas casas quiser.\n\nRepare: um bispo que começa numa casa escura [b]nunca[/b] sai das casas escuras. Por isso cada lado tem um bispo de cada cor."},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/2B5 w - - 0 1", "practice": true,
				"targets": ["e3", "g5", "d8"], "solution": ["c1e3", "e3g5", "g5d8"],
				"text": "Colete as estrelas com o bispo das casas escuras.",
				"done": "Isso!"},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/5B2 w - - 0 1", "practice": true,
				"targets": ["b5", "e8", "h5"], "solution": ["f1b5", "b5e8", "e8h5"],
				"text": "Agora com o bispo das casas claras.",
				"done": "Você domina o bispo!"},
		]}


static func _queen() -> Dictionary:
	return {"id": "queen", "title": "A dama", "summary": "Torre + bispo: a peça mais forte.",
		"steps": [
			{"fen": "8/8/8/8/3Q4/8/8/8 w - - 0 1", "practice": true, "show_moves": "d4",
				"text": "A [b]dama[/b] é a peça mais poderosa: ela anda como a [b]torre[/b] e como o [b]bispo[/b] juntos — em linha reta ou na diagonal, quantas casas quiser."},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/3Q4 w - - 0 1", "practice": true,
				"targets": ["d7", "a4", "h4", "e7"], "solution": ["d1d7", "d7a4", "a4h4", "h4e7"],
				"text": "Colete as estrelas com a dama.",
				"done": "Você domina a dama! Cuide bem dela: perder a dama costuma perder a partida."},
		]}


static func _king() -> Dictionary:
	return {"id": "king", "title": "O rei", "summary": "Uma casa em qualquer direção.",
		"steps": [
			{"fen": "8/8/8/8/3K4/8/8/8 w - - 0 1", "practice": true, "show_moves": "d4",
				"text": "O [b]rei[/b] anda apenas [b]uma casa[/b], em qualquer direção.\n\nEle é lento, mas é a peça que você precisa proteger a qualquer custo. Mais tarde vamos ver que ele nunca pode ir para uma casa atacada."},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/4K3 w - - 0 1", "practice": true,
				"targets": ["e3", "g3", "g1"], "solution": ["e1e2", "e2e3", "e3f3", "f3g3", "g3g2", "g2g1"],
				"text": "Leve o rei até as estrelas, uma casa por vez.",
				"done": "Você domina o rei!"},
		]}


static func _knight() -> Dictionary:
	return {"id": "knight", "title": "O cavalo", "summary": "Em L, e pula as outras peças.",
		"steps": [
			{"fen": "8/8/8/8/3N4/8/8/8 w - - 0 1", "practice": true, "show_moves": "d4",
				"text": "O [b]cavalo[/b] anda em [b]\"L\"[/b]: duas casas numa direção e mais uma para o lado.\n\nÉ a única peça que [b]pula[/b] por cima das outras. E repare: a cada lance ele troca a cor da casa."},
			{"type": "collect", "fen": "8/8/8/8/8/8/8/1N6 w - - 0 1", "practice": true,
				"targets": ["c3", "e4", "f6"], "solution": ["b1c3", "c3e4", "e4f6"],
				"text": "Colete as estrelas com o cavalo.",
				"done": "Boa!"},
			{"type": "collect", "fen": "8/8/3p4/8/8/8/PPP5/1N6 w - - 0 1", "practice": true, "only": "N",
				"targets": ["c3", "b5", "d6"], "solution": ["b1c3", "c3b5", "b5d6"],
				"text": "O cavalo pula por cima dos peões. Colete as estrelas — a última está num peão preto: pousar nele é [b]capturá-lo[/b].",
				"done": "Você domina o cavalo, a peça mais traiçoeira do tabuleiro!"},
		]}


static func _pawn() -> Dictionary:
	return {"id": "pawn", "title": "O peão", "summary": "Avança reto, captura na diagonal.",
		"steps": [
			{"fen": "8/8/8/8/8/8/4P3/8 w - - 0 1", "practice": true, "show_moves": "e2",
				"text": "O [b]peão[/b] só anda [b]para frente[/b], uma casa por vez — nunca para trás.\n\nNo seu [b]primeiro lance[/b], cada peão pode avançar [b]duas casas[/b] se quiser."},
			{"type": "collect", "fen": "8/8/8/8/8/8/4P3/8 w - - 0 1", "practice": true,
				"targets": ["e4", "e6"], "solution": ["e2e4", "e4e5", "e5e6"],
				"text": "Avance o peão até as estrelas. Comece com o passo duplo!",
				"done": "Boa!"},
			{"fen": "8/8/8/3ppp2/4P3/8/8/8 w - - 0 1", "practice": true, "show_moves": "e4",
				"text": "O peão é a única peça que [b]captura de um jeito diferente de como anda[/b]: ele captura [b]na diagonal[/b], uma casa à frente.\n\nAqui o peão branco não pode avançar (há um peão na frente), mas pode capturar em d5 ou f5."},
			{"type": "collect", "fen": "8/8/2p5/3p4/4P3/8/8/8 w - - 0 1", "practice": true,
				"targets": ["d5", "c6"], "solution": ["e4d5", "d5c6"],
				"text": "Capture os dois peões pretos.",
				"done": "Você domina o peão! Ele ainda tem dois segredos (promoção e en passant), que veremos no capítulo de regras especiais."},
		]}


# ----------------------------------------------------- 3. capturas e valor

static func _capturing() -> Dictionary:
	return {"id": "capturing", "title": "Capturando", "summary": "Tome as peças do adversário.",
		"steps": [
			{"fen": "1n4b1/8/8/8/8/8/1p6/R5n1 w - - 0 1", "practice": true,
				"text": "Para [b]capturar[/b], mova sua peça para a casa ocupada por uma peça adversária. A peça capturada sai do jogo.\n\nAs peças capturam do mesmo jeito que andam (exceto o peão, como você viu)."},
			{"type": "collect", "fen": "1n4b1/8/8/8/8/8/1p6/R5n1 w - - 0 1", "practice": true,
				"targets": ["g1", "g8", "b8", "b2"], "solution": ["a1g1", "g1g8", "g8b8", "b8b2"],
				"text": "Capture todas as peças pretas com a torre.",
				"done": "Limpou o tabuleiro!"},
			{"type": "collect", "fen": "2n5/8/8/5b2/8/8/2r5/1Q6 w - - 0 1", "practice": true,
				"targets": ["c2", "f5", "c8"], "solution": ["b1c2", "c2f5", "f5c8"],
				"text": "Agora capture a torre, o bispo e o cavalo com a dama.",
				"done": "Excelente!"},
		]}


static func _values() -> Dictionary:
	return {"id": "values", "title": "O valor das peças", "summary": "Troque bem: ganhe mais do que perde.",
		"steps": [
			{"fen": EMPTY, "practice": true,
				"text": "Nem toda peça vale o mesmo. Use estes valores aproximados para decidir trocas:\n\n• Peão: [b]1[/b]\n• Cavalo: [b]3[/b]\n• Bispo: [b]3[/b]\n• Torre: [b]5[/b]\n• Dama: [b]9[/b]\n• Rei: não tem preço — ele não pode ser trocado.\n\nTrocar um cavalo (3) por uma torre (5) é bom negócio. Perder a dama por um peão é um desastre."},
			{"type": "move", "fen": "6k1/8/2r5/5p2/3N4/8/8/6K1 w - - 0 1",
				"line": [{"accept": ["d4c6"], "solution": "d4c6",
					"wrong": {"d4f5": "O peão vale só 1 — há algo melhor ao alcance do cavalo."}}],
				"text": "Seu cavalo pode capturar duas peças. Qual vale mais? Capture-a!",
				"done": "Isso! Uma torre (5) vale muito mais que um peão (1)."},
			{"type": "move", "fen": "6k1/8/2p5/3p3n/8/8/8/3Q2K1 w - - 0 1",
				"line": [{"accept": ["d1h5"], "solution": "d1h5",
					"wrong": {"d1d5": "Cuidado: esse peão está [b]defendido[/b] pelo peão c6. Você ganharia 1 e perderia a dama (9)!"}}],
				"text": "Uma peça [b]defendida[/b] é uma peça que, se capturada, pode ser recapturada.\n\nSua dama pode capturar o peão d5 ou o cavalo h5. Qual captura é segura?",
				"done": "Perfeito! O cavalo estava indefeso: você ganhou 3 pontos de graça."},
		]}


# --------------------------------------------------- 4. xeque e xeque-mate

static func _check() -> Dictionary:
	return {"id": "check", "title": "Xeque", "summary": "Atacar o rei, e como se defender.",
		"steps": [
			{"fen": "4k3/8/8/8/8/8/8/4R1K1 b - - 0 1",
				"text": "Quando o rei está sendo atacado, dizemos que ele está em [b]xeque[/b].\n\nAqui a torre branca ataca o rei preto pela coluna e. O jogador em xeque é [b]obrigado[/b] a se defender no lance seguinte."},
			{"type": "move", "fen": "4k3/8/8/8/8/8/8/R5K1 w - - 0 1",
				"line": [{"goal": "check", "solution": "a1e1"}],
				"text": "Sua vez: dê [b]xeque[/b] no rei preto com a torre.",
				"done": "Xeque! Repare como o rei fica destacado em vermelho."},
			{"fen": EMPTY, "practice": true,
				"text": "Há [b]três maneiras[/b] de sair de um xeque:\n\n1. [b]Capturar[/b] a peça que dá o xeque;\n2. [b]Bloquear[/b] o ataque, colocando uma peça no caminho;\n3. [b]Fugir[/b] com o rei para uma casa segura.\n\nVamos praticar cada uma."},
			{"type": "move", "fen": "4k3/8/8/4r3/8/2B5/8/4K3 w - - 0 1",
				"line": [{"accept": ["c3e5"], "solution": "c3e5"}],
				"text": "A torre preta dá xeque no seu rei. [b]Capture[/b] a torre!",
				"done": "Atacante eliminado!"},
			{"type": "move", "fen": "4r2k/8/8/8/8/2N5/8/4K3 w - - 0 1",
				"line": [{"accept": ["c3e2", "c3e4"], "solution": "c3e2"}],
				"text": "Xeque de novo! Agora não dá para capturar a torre. [b]Bloqueie[/b] o xeque com o cavalo.",
				"done": "Bloqueado!"},
			{"type": "move", "fen": "4r2k/8/8/8/8/8/8/4K3 w - - 0 1",
				"line": [{"goal": "any", "solution": "e1d2"}],
				"text": "Sem peças para ajudar: [b]fuja[/b] com o rei para uma casa que a torre não ataca.\n\nO jogo só deixa você fazer lances legais — o rei nunca pode ficar em xeque.",
				"done": "Salvo! Lembre-se: é proibido fazer um lance que deixe o próprio rei em xeque."},
		]}


static func _mate() -> Dictionary:
	return {"id": "mate", "title": "Xeque-mate", "summary": "O xeque sem saída: fim de jogo.",
		"steps": [
			{"fen": "R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1",
				"text": "[b]Xeque-mate[/b] é um xeque do qual não há como escapar: não dá para capturar, bloquear nem fugir. Quem leva xeque-mate [b]perde a partida[/b].\n\nAqui o rei preto está em xeque pela torre e seus próprios peões o prendem. É mate!"},
			{"type": "move", "fen": "6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1",
				"line": [{"goal": "mate", "solution": "a1a8"}],
				"text": "Dê xeque-mate em [b]um lance[/b]. Dica: o rei preto está preso atrás dos peões.",
				"done": "Xeque-mate! Este é o famoso [b]mate do corredor[/b]."},
			{"type": "move", "fen": "k7/8/1K6/8/8/8/8/7Q w - - 0 1",
				"line": [{"goal": "mate", "solution": "h1h8"}],
				"text": "Dê xeque-mate em um lance. Seu rei ajuda a dama a cercar o rei preto.",
				"done": "Mate! Dama e rei trabalhando juntos."},
			{"type": "move", "fen": "6rk/6pp/8/6N1/8/8/8/6K1 w - - 0 1",
				"line": [{"goal": "mate", "solution": "g5f7"}],
				"text": "Um desafio: dê xeque-mate com o [b]cavalo[/b]. O rei preto está cercado pelas próprias peças.",
				"done": "Incrível! Este é o [b]mate sufocado[/b]."},
		]}


static func _stalemate() -> Dictionary:
	return {"id": "stalemate", "title": "Afogamento e empates", "summary": "Quando ninguém vence.",
		"steps": [
			{"fen": "k7/2Q5/1K6/8/8/8/8/8 b - - 0 1",
				"text": "Atenção a esta armadilha! As Pretas jogam, mas o rei [b]não está em xeque[/b] e [b]não tem nenhum lance legal[/b]: todas as casas estão atacadas.\n\nIsso se chama [b]afogamento[/b] e o resultado é [b]empate[/b] — mesmo com as Brancas muito na frente!"},
			{"fen": EMPTY, "practice": true,
				"text": "A partida também termina empatada quando:\n\n• a mesma posição se repete [b]três vezes[/b];\n• passam-se [b]50 lances[/b] sem captura nem movimento de peão;\n• não há peças suficientes para dar mate (por exemplo, rei contra rei);\n• os jogadores combinam o empate."},
			{"type": "move", "fen": "k7/8/1K6/8/8/8/2Q5/8 w - - 0 1",
				"line": [{"goal": "mate", "solution": "c2c8",
					"wrong": {"c2c7": "Isso seria [b]afogamento[/b]: o rei preto não teria lances, sem estar em xeque. Empate!"}}],
				"text": "Dê xeque-mate em um lance — e [b]não[/b] afogue o rei!",
				"done": "Mate, sem cair na armadilha do afogamento."},
		]}


# ------------------------------------------------------ 5. regras especiais

static func _castling() -> Dictionary:
	return {"id": "castling", "title": "O roque", "summary": "Rei e torre num só lance.",
		"steps": [
			{"fen": "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1", "marks": ["e1", "g1", "c1"],
				"text": "O [b]roque[/b] é um lance especial em que o rei e uma torre se movem juntos: o rei anda [b]duas casas[/b] em direção à torre, e a torre pula para o outro lado dele.\n\nSó é permitido se:\n• nem o rei nem essa torre se moveram antes;\n• não há peças entre eles;\n• o rei não está em xeque, nem passa ou cai numa casa atacada."},
			{"type": "move", "fen": "4k3/8/8/8/8/8/5PPP/4K2R w K - 0 1",
				"line": [{"goal": "castle", "solution": "e1g1"}],
				"text": "Faça o [b]roque pequeno[/b] (do lado do rei): clique no rei e depois na casa [b]g1[/b].",
				"done": "Roque feito! O rei fica protegido atrás dos peões e a torre entra em jogo."},
			{"type": "move", "fen": "4k3/8/8/8/8/8/PPP5/R3K3 w Q - 0 1",
				"line": [{"goal": "castle", "solution": "e1c1"}],
				"text": "Agora o [b]roque grande[/b] (do lado da dama): o rei vai para [b]c1[/b].",
				"done": "Perfeito! Na prática, faça o roque cedo para proteger o seu rei."},
		]}


static func _promotion() -> Dictionary:
	return {"id": "promotion", "title": "Promoção", "summary": "O peão que chega ao fim vira outra peça.",
		"steps": [
			{"fen": "8/4P3/8/8/8/8/k7/4K3 w - - 0 1", "marks": ["e8"],
				"text": "Quando um peão chega à [b]última fileira[/b], ele é [b]promovido[/b]: vira uma dama, torre, bispo ou cavalo, à sua escolha. Quase sempre escolhemos a dama.\n\nPor isso um peão que avança sem ser parado pode ser muito perigoso."},
			{"type": "move",
				"line": [{"goal": "promote", "solution": "e7e8q"}],
				"text": "Avance o peão para [b]e8[/b] e escolha a dama.",
				"done": "Uma nova dama! Agora você tem uma peça de 9 pontos."},
		]}


static func _en_passant() -> Dictionary:
	return {"id": "en_passant", "title": "En passant", "summary": "A captura de passagem do peão.",
		"steps": [
			{"fen": "4k3/3p4/8/4P3/8/8/8/4K3 b - - 0 1",
				"text": "O último segredo do peão: a captura [b]en passant[/b] (\"de passagem\", em francês).\n\nSe um peão adversário avança [b]duas casas[/b] e para [b]ao lado[/b] do seu peão, você pode capturá-lo como se ele tivesse andado só uma casa — mas [b]só no lance imediatamente seguinte[/b]."},
			{"type": "move", "pre": ["d7d5"],
				"line": [{"accept": ["e5d6"], "solution": "e5d6",
					"wrong": {"e5e6": "Avançar é possível, mas você perderia a chance de capturar en passant!"}}],
				"text": "As Pretas acabaram de jogar d7–d5, passando ao lado do seu peão. Capture [b]en passant[/b]: mova seu peão para [b]d6[/b].",
				"done": "En passant! O peão preto saiu do tabuleiro mesmo sem você pousar na casa dele."},
		]}


# ------------------------------------------------------------- 6. abertura

static func _opening() -> Dictionary:
	return {"id": "opening", "title": "Princípios da abertura", "summary": "Centro, desenvolvimento e roque.",
		"steps": [
			{"fen": START, "marks": ["d4", "e4", "d5", "e5"],
				"text": "A [b]abertura[/b] são os primeiros lances da partida. Três princípios guiam um bom começo:\n\n1. [b]Controle o centro[/b] (as casas d4, e4, d5 e e5);\n2. [b]Desenvolva[/b] as peças: tire cavalos e bispos da fileira de trás;\n3. Faça o [b]roque[/b] cedo para proteger o rei.\n\nE evite mexer a dama cedo demais ou mover a mesma peça várias vezes."},
			{"type": "move", "fen": START,
				"line": [
					{"accept": ["e2e4"], "solution": "e2e4", "reply": "e7e5"},
					{"accept": ["g1f3"], "solution": "g1f3", "reply": "b8c6",
						"prompt": "As Pretas responderam e5. Agora [b]desenvolva o cavalo do rei[/b] para f3 — ele ataca o peão e5."},
					{"accept": ["f1c4"], "solution": "f1c4", "reply": "f8c5",
						"prompt": "O cavalo preto defendeu o peão. Desenvolva o [b]bispo para c4[/b], mirando a casa fraca f7."},
					{"goal": "castle", "solution": "e1g1",
						"prompt": "Cavalo e bispo fora: o caminho está livre. Faça o [b]roque[/b]!"},
				],
				"text": "Vamos jogar uma abertura clássica. Comece ocupando o centro: avance o [b]peão do rei duas casas[/b] (e2–e4).",
				"done": "Você jogou a Abertura Italiana seguindo os três princípios: centro, desenvolvimento e roque."},
		]}


static func _scholars_mate() -> Dictionary:
	return {"id": "scholars_mate", "title": "O mate do pastor", "summary": "A armadilha mais famosa — e como evitá-la.",
		"steps": [
			{"type": "demo", "fen": START,
				"moves": ["e2e4", "e7e5", "f1c4", "b8c6", "d1h5", "g8f6", "h5f7"],
				"text": "Assista: este é o [b]mate do pastor[/b], que pega muitos iniciantes. A dama e o bispo brancos atacam juntos a casa [b]f7[/b], que só o rei preto defende."},
			{"type": "move", "student": "b",
				"fen": "r1bqkbnr/pppp1ppp/2n5/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR b KQkq - 3 3",
				"line": [{"accept": ["g7g6", "d8e7", "d8f6"], "solution": "g7g6",
					"wrong": {"g8f6": "Cavalo f6?? ataca a dama, mas deixa f7 sem defesa: Dxf7 é xeque-mate!"}}],
				"text": "Agora você joga com as [b]Pretas[/b]. As Brancas ameaçam Dxf7, xeque-mate. Defenda a casa [b]f7[/b] — ou expulse a dama!",
				"done": "Defendido! Contra a dama que sai cedo, desenvolva suas peças atacando-a: ela vira alvo."},
		]}


# --------------------------------------------------------------- 7. táticas

static func _fork() -> Dictionary:
	return {"id": "fork", "title": "O garfo", "summary": "Atacar duas peças ao mesmo tempo.",
		"steps": [
			{"fen": "6k1/5ppp/2q5/3N4/8/8/5PPP/6K1 w - - 0 1",
				"text": "Um [b]garfo[/b] (ou ataque duplo) é um lance que ataca [b]duas peças ao mesmo tempo[/b]. O adversário só consegue salvar uma.\n\nO cavalo é o rei dos garfos, porque ataca em várias direções e não pode ser bloqueado."},
			{"type": "move",
				"line": [
					{"accept": ["d5e7"], "solution": "d5e7", "reply": "g8h8"},
					{"accept": ["e7c6"], "solution": "e7c6",
						"prompt": "O rei teve que fugir do xeque. Agora colha o fruto do garfo!"},
				],
				"text": "Encontre o garfo de cavalo que ataca o [b]rei[/b] e a [b]dama[/b] pretos ao mesmo tempo.",
				"done": "Garfo real! Você ganhou a dama por nada."},
		]}


static func _pin() -> Dictionary:
	return {"id": "pin", "title": "A cravada", "summary": "Uma peça presa diante de outra mais valiosa.",
		"steps": [
			{"fen": "4k3/pp3ppp/2n5/1B6/3P4/8/5PPP/6K1 w - - 0 1", "marks": ["b5", "c6", "e8"],
				"text": "Uma [b]cravada[/b] acontece quando uma peça não pode sair do lugar porque exporia uma peça mais valiosa atrás dela.\n\nAqui o bispo branco crava o cavalo preto: se o cavalo sair de c6, o rei ficaria em xeque — o que é proibido."},
			{"type": "move",
				"line": [{"accept": ["d4d5"], "solution": "d4d5"}],
				"text": "Aproveite a cravada: ataque o cavalo com uma peça de menor valor. Ele não pode fugir!",
				"done": "O cavalo cravado está perdido. Ataque o que não pode se mover!"},
		]}


static func _skewer() -> Dictionary:
	return {"id": "skewer", "title": "O espeto", "summary": "Ataque a peça da frente, ganhe a de trás.",
		"steps": [
			{"fen": "4q3/8/8/8/4k3/8/8/R6K w - - 0 1",
				"text": "O [b]espeto[/b] é o contrário da cravada: você ataca uma peça valiosa (muitas vezes o rei), ela é obrigada a sair da frente, e você captura a peça que estava atrás."},
			{"type": "move",
				"line": [
					{"accept": ["a1e1"], "solution": "a1e1", "reply": "e4d5"},
					{"accept": ["e1e8"], "solution": "e1e8",
						"prompt": "O rei saiu da coluna. O que ficou desprotegido atrás dele?"},
				],
				"text": "O rei e a dama pretos estão na mesma coluna. Dê um xeque que [b]espete[/b] os dois.",
				"done": "Espeto! Você ganhou a dama."},
		]}


static func _discovered() -> Dictionary:
	return {"id": "discovered", "title": "Ataque descoberto", "summary": "Mova uma peça e revele outra.",
		"steps": [
			{"fen": "6k1/7q/8/8/4N3/8/5PPP/1B4K1 w - - 0 1", "marks": ["b1", "e4", "h7"],
				"text": "No [b]ataque descoberto[/b], uma peça sai da frente de outra e revela um ataque escondido. Se a peça que se move também ataca algo, são duas ameaças de uma vez!\n\nRepare: o bispo em b1 mira a dama em h7, mas o seu próprio cavalo está no caminho."},
			{"type": "move",
				"line": [
					{"accept": ["e4f6"], "solution": "e4f6", "reply": "g8f8"},
					{"accept": ["b1h7", "f6h7"], "solution": "b1h7",
						"prompt": "As Pretas tiveram que cuidar do xeque. A diagonal do bispo está aberta!"},
				],
				"text": "Mova o cavalo [b]dando xeque[/b] e descubra o ataque do bispo contra a dama.",
				"done": "Xeque descoberto! Uma das armas mais fortes do xadrez."},
		]}


static func _mate_in_two() -> Dictionary:
	return {"id": "mate_in_two", "title": "Mate em dois", "summary": "Planeje dois lances à frente.",
		"steps": [
			{"type": "move", "fen": "7k/8/8/8/8/8/R7/1R4K1 w - - 0 1",
				"line": [
					{"accept": ["a2a7", "b1b7"], "solution": "a2a7", "reply": "h8g8",
						"wrong": {"b1b8": "Xeque, mas o rei escapa por g7 ou h7. Primeiro feche a sétima fileira!"}},
					{"goal": "mate", "solution": "b1b8",
						"prompt": "O rei só pôde ir para g8. Agora o mate!"},
				],
				"text": "As Brancas dão mate em [b]dois lances[/b] com as torres — a técnica da [b]escadinha[/b].\n\nPrimeiro, use uma torre para prender o rei na última fileira, sem dar xeque.",
				"done": "Mate em dois! Pensar antes de dar xeque faz toda a diferença."},
		]}


# ---------------------------------------------------------------- 8. finais

static func _queen_mate() -> Dictionary:
	return {"id": "queen_mate", "title": "Mate com dama e rei", "summary": "Contra o computador.",
		"steps": [
			{"fen": "8/8/8/4k3/8/8/8/Q3K3 w - - 0 1",
				"text": "Você ficou com dama e rei contra o rei sozinho. A técnica:\n\n1. Use a dama para [b]encurralar[/b] o rei inimigo numa caixa cada vez menor, a um lance de cavalo de distância dele;\n2. Quando ele estiver na borda, traga o [b]seu rei[/b] para perto;\n3. Dê o mate com a dama protegida pelo rei.\n\n[b]Cuidado com o afogamento[/b]: deixe sempre uma casa livre para o rei preto até o mate."},
			{"type": "play", "goal": "mate", "level": 1,
				"text": "Agora é para valer: dê xeque-mate contra o computador. Sem pressa!",
				"done": "Xeque-mate! Você sabe vencer com dama e rei."},
		]}


static func _rook_mate() -> Dictionary:
	return {"id": "rook_mate", "title": "Mate com torre e rei", "summary": "Contra o computador.",
		"steps": [
			{"fen": "8/8/8/4k3/8/8/8/R3K3 w - - 0 1",
				"text": "Com torre e rei o mate é mais trabalhoso, mas segue a mesma ideia:\n\n1. Use a torre para [b]cortar[/b] o rei inimigo, prendendo-o num pedaço do tabuleiro;\n2. Aproxime o seu rei, ficando [b]de frente[/b] para o rei adversário (oposição);\n3. Quando os reis se encaram, o xeque da torre empurra o rei inimigo uma fileira para trás;\n4. Na borda, o mesmo xeque é mate.\n\nSe o rei preto ameaçar a torre, afaste-a para o outro lado do tabuleiro."},
			{"type": "play", "goal": "mate", "level": 1,
				"text": "Dê xeque-mate com torre e rei contra o computador.",
				"done": "Mate com torre! Esta técnica aparece em muitas partidas reais."},
		]}


static func _pawn_ending() -> Dictionary:
	return {"id": "pawn_ending", "title": "Coroando o peão", "summary": "Rei e peão contra rei.",
		"steps": [
			{"fen": "4k3/8/4K3/8/4P3/8/8/8 w - - 0 1",
				"text": "No final de rei e peão contra rei, o seu [b]rei[/b] precisa ir [b]na frente[/b] do peão, abrindo caminho.\n\nAqui o rei branco já está bem posicionado. Use-o para afastar o rei preto e avance o peão até ele ser promovido.\n\nDica: a [b]oposição[/b] — reis frente a frente com uma casa entre eles — obriga o rei adversário a ceder espaço quando é ele quem tem que jogar."},
			{"type": "play", "goal": "promote", "level": 1,
				"text": "Promova o peão sem que o rei preto consiga capturar a nova dama.",
				"done": "Coroado! Você completou o curso. Agora volte ao menu e jogue contra o computador — comece no nível Easy."},
		]}
