extends Node

# --- DADOS DO JOGO ---
# Esta é a "carteira" e o "banco de dados" do seu jogo.
var game_data = {
	"gold": 500,        # Começa com um pouco para testar
	"dopamine": 100,
	"buildings": []     # Lista para salvar onde estão os prédios (x, y, tipo)
}

const SAVE_PATH = "res://"

func _ready():
	load_game()

# --- SISTEMA DE SALVAMENTO (PERSISTÊNCIA) ---

func save_game():
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(game_data))
		print("Jogo salvo!")

func load_game():
	if FileAccess.file_exists(SAVE_PATH):
		var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
		var content = file.get_as_text()
		var loaded_data = JSON.parse_string(content)
		
		if loaded_data:
			# Atualiza os dados locais com o que veio do arquivo
			# Usamos merge para garantir que se adicionarmos chaves novas no futuro, o save antigo não quebre
			game_data.merge(loaded_data, true)
			print("Jogo carregado.")
	else:
		print("Save não encontrado. Iniciando novo jogo.")

# --- FUNÇÕES ÚTEIS PARA A CIDADE ---

func add_building_record(grid_pos: Vector2i, building_id: String):
	# Salva a posição e o tipo do prédio para recriar quando abrir o jogo de novo
	var record = {
		"x": grid_pos.x,
		"y": grid_pos.y,
		"id": building_id
	}
	game_data["buildings"].append(record)
	save_game()
