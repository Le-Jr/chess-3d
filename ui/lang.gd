class_name Lang
extends RefCounted
## The interface language: English (the strings in the code) or Brazilian
## Portuguese. UI text goes through Lang.t("English text"), which looks the
## Portuguese up in PT; longer texts written in both languages (the tutorial)
## use Lang.pick(pt, en). Chosen in the main menu, saved with the settings.

const EN := "en"
const PT_BR := "pt"
## Every language, in menu order: [code, name in that language].
const LANGUAGES := [[PT_BR, "Português"], [EN, "English"]]

static var current: String = EN

const PT := {
	# Main menu
	"Play on one computer, or against the engine.": "Jogue a dois no mesmo computador, ou contra o motor.",
	"Language": "Idioma",
	"Mode": "Modo",
	"Two players": "Dois jogadores",
	"vs Computer": "vs Computador",
	"Play as": "Jogar de",
	"Random": "Sorteio",
	"Difficulty": "Dificuldade",
	"Easy": "Fácil",
	"Medium": "Médio",
	"Hard": "Difícil",
	"Stockfish executable (optional)": "Executável do Stockfish (opcional)",
	"Empty = built-in engine": "Vazio = motor embutido",
	"Look": "Visual",
	"Pieces": "Peças",
	"Rotate board each turn": "Girar o tabuleiro a cada lance",
	"Sound effects": "Efeitos sonoros",
	"Menu music": "Música do menu",
	"Start game": "Iniciar partida",
	"Learn to play": "Aprender a jogar",
	"Interactive tutorial: from zero to intermediate": "Tutorial interativo: do zero ao intermediário",
	"Quit": "Sair",
	"Classic wood": "Madeira clássica",
	"Marble": "Mármore",
	"Stylized flat": "Estilizado",
	"Antique metal": "Metal antigo",
	"Carved stone": "Pedra esculpida",
	"Classic (built-in)": "Clássico (embutido)",
	"Medieval (built-in)": "Medieval (embutido)",
	# Lesson list
	"From zero to intermediate: rules, tactics and endgames, on the board. %d of %d lessons done.":
		"Do zero ao intermediário: regras, táticas e finais, no tabuleiro. %d de %d lições concluídas.",
	"Start": "Começar",
	"Continue: %s": "Continuar: %s",
	"‹ Back": "‹ Voltar",
	# HUD
	"White": "Brancas",
	"Black": "Pretas",
	"%s to move": "Vez das %s",
	"Game over": "Fim de jogo",
	"Computer is thinking...": "O computador está pensando...",
	"Check!": "Xeque!",
	"Move %d": "Lance %d",
	"Chronicle": "Crônica",
	"Fallen": "Capturadas",
	"Camera angle": "Ângulo da câmera",
	"Camera angle: low and dramatic  <->  top-down": "Ângulo da câmera: baixo e dramático  <->  de cima",
	"Angle": "Ângulo",
	"Rotate each turn": "Girar a cada lance",
	"Undo": "Desfazer",
	"Flip": "Virar",
	"Flip board": "Virar tabuleiro",
	"New": "Nova",
	"New game": "Nova partida",
	"Menu": "Menu",
	"No moves yet": "Nenhum lance ainda",
	"Promote pawn to": "Promover o peão a",
	"Cancel": "Cancelar",
	"View board": "Ver tabuleiro",
	"Checkmate": "Xeque-mate",
	"Stalemate": "Afogamento",
	"Draw": "Empate",
	"The game is a draw": "A partida terminou empatada",
	"%s wins": "Vitória das %s",
	"%s is victorious": "Vitória das %s",
	"The 50-move rule": "Regra dos 50 lances",
	"Threefold repetition": "Repetição tripla",
	"Insufficient material": "Material insuficiente",
	"Pawn": "Peão",
	"Knight": "Cavalo",
	"Bishop": "Bispo",
	"Rook": "Torre",
	"Queen": "Dama",
	"King": "Rei",
}


## Sets the language (an unknown code falls back to English).
static func set_language(code: String) -> void:
	current = PT_BR if code == PT_BR else EN


static func is_pt() -> bool:
	return current == PT_BR


## The language of the system: Portuguese if it is set to Portuguese.
static func system_default() -> String:
	return PT_BR if OS.get_locale_language() == "pt" else EN


## `english` in the current language.
static func t(english: String) -> String:
	if current == PT_BR:
		return PT.get(english, english)
	return english


## Picks the text written for the current language.
static func pick(pt: String, en: String) -> String:
	return pt if current == PT_BR else en


## "White" / "Black" in the current language.
static func color_name(color: int) -> String:
	return t(Piece.color_name(color))


## Why a finished game ended, in a few words ("Threefold repetition").
static func draw_reason(state: GameState) -> String:
	match state.status:
		GameState.Status.STALEMATE:
			return t("Stalemate")
		GameState.Status.DRAW_FIFTY_MOVE:
			return t("The 50-move rule")
		GameState.Status.DRAW_REPETITION:
			return t("Threefold repetition")
		GameState.Status.DRAW_INSUFFICIENT_MATERIAL:
			return t("Insufficient material")
	return ""


## The status line of a game, like GameState.status_text but translated.
static func status_text(state: GameState) -> String:
	match state.status:
		GameState.Status.ONGOING:
			return t("%s to move") % color_name(state.side_to_move())
		GameState.Status.CHECKMATE:
			return "%s - %s" % [t("Checkmate"), t("%s wins") % color_name(state.winner)]
	return "%s: %s" % [t("Draw"), draw_reason(state)]
