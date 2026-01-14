extends Control

# --- CONFIGURAÇÕES ---
const COR_NORMAL = Color.WHITE
const COR_DESABILITADO = Color("#957D95")

# Definição das Tarefas (Configuração Centralizada)
# cooldown: em segundos (3600 = 1 hora, 86400 = 1 dia)
var task_config = { }

# Configuração da Loja
var shop_config = [
	{ "id": "game_1h", "nome": "Jogar 1 Hora", "custo": 100 },
	{ "id": "serie_ep", "nome": "Ver 1 Ep. de Série", "custo": 50 },
	{ "id": "doce", "nome": "Comer um Doce", "custo": 30 },
	{ "id": "ifood", "nome": "Pedir Ifood", "custo": 300 }
]

# --- SAVEGAME ---
var game_data = {
	"gold": 0,
	"dopamine": 50.0,
	"last_run": { }
}

# --- VARIÁVEIS DE CONTROLE (RUNTIME) ---
var current_task_id = "" 
var time_left = 0.0

# --- REFERÊNCIAS ---
@onready var label_gold = $MarginContainer/VBoxContainer/LabelGold
@onready var bar_dopamine = $MarginContainer/VBoxContainer/DopamineBar
@onready var label_timer = $MarginContainer/VBoxContainer/TimerLabel
@onready var tasks_container = $MarginContainer/VBoxContainer/ScrollContainer/TaskContainer

# Referências da Loja
@onready var shop_layer = $ShopLayer
@onready var shop_items_container = $ShopLayer/Panel/MarginContainer/VBoxContainer/ScrollContainer/ShopItemsContainer
@onready var btn_shop_open = $MarginContainer/VBoxContainer/BtnShop 
@onready var btn_shop_close = $ShopLayer/Panel/MarginContainer/VBoxContainer/BtnFechar

# Referências do Creator
@onready var creator_layer = $CreateLayer
@onready var input_nome = $CreateLayer/Panel/MarginContainer/VBoxContainer/InputName
@onready var input_tipo = $CreateLayer/Panel/MarginContainer/VBoxContainer/InputTipo
@onready var input_value = $CreateLayer/Panel/MarginContainer/VBoxContainer/InputValue
@onready var input_cooldown = $CreateLayer/Panel/MarginContainer/VBoxContainer/InputCooldown

# --- READY ---

func _ready():
	input_tipo.add_item("Cronômetro (Tempo)", 0)
	input_tipo.add_item("Instantânea (Ouro)", 1)
	shop_layer.visible = false
	
	load_game() # Carrega o ouro e os cooldowns antigos
	if task_config.is_empty():
		create_default_tasks()
	refresh_task_list()
	update_ui()
	#check_cooldowns_visual() # Atualiza os botões ao abrir

func _process(delta):

	if current_task_id != "":
		if time_left > 0:
			time_left -= delta
			update_timer_visual()
		else:
			finish_task_timer()
	for btn in tasks_container.get_children():
		var t_id = btn.get_meta("task_id")
		update_single_button_visual(btn, t_id)


# --- CRUD DE TAREFAS

# Create
func create_default_tasks():
	add_new_task_to_dict("guitarra", "Tocar Guitarra", "timer", 30, 2)
	add_new_task_to_dict("louca", "Lavar Louça", "instant", 50, 20)
	save_game()

func _on_btn_salvar_tarefa_pressed():
	# Pegar valores dos inputs
	var nome = input_nome.text
	if nome == "": return
	var tipo_idx = input_tipo.selected
	var tipo_str = "timer" if tipo_idx == 0 else "instant"
	var valor = input_value.value
	var cooldown_horas = input_cooldown.value
	
	
	# Gerar um ID único para a tarefa
	var id = nome.to_snake_case() + str((randi() % 1000))
	
	# Adicionar ao dicionário
	add_new_task_to_dict(id, nome, tipo_str, valor, cooldown_horas)
	
	# Salva e atualiza
	save_game()
	refresh_task_list()
	close_creator()

func add_new_task_to_dict(id, nome, tipo, valor, cooldown_horas) -> void:
	var nova_tarefa = {
		"nome": nome,
		"tipo": tipo,
		"cooldown": cooldown_horas * 3600 
	}
	if tipo == "timer":
		nova_tarefa["duracao"] = valor * 60
	else:
		nova_tarefa["recompensa"] = valor
	task_config[id] = nova_tarefa


# Read

func refresh_task_list():
	for child in tasks_container.get_children():
		child.queue_free()
	
	for t_id in task_config:
		create_task_button(t_id, task_config[t_id])


func create_task_button(t_id, data):
	var btn = Button.new()
	btn.text = data["nome"]
	btn.set_meta("task_id", t_id)
	
	btn.add_theme_font_size_override("font_size", 24)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	
	btn.pressed.connect(try_start_task.bind(t_id))
	tasks_container.add_child(btn)
	


# Delete
func delete_task(task_id):
	task_config.erase(task_id)
	save_game()
	refresh_task_list()



func open_creator():
	creator_layer.visible = true
	# Limpa inputs
	input_nome.text = ""
	input_value.value = 0
	input_cooldown.value = 0

func close_creator():
	creator_layer.visible = false


# --- SISTEMA DE TAREFAS ---

func try_start_task(task_id):
	# 1. Bloqueio: Já existe tarefa rodando?
	if current_task_id != "":
		print("Já existe uma tarefa em andamento!")
		return

	# 2. Bloqueio: Está em Cooldown?
	var now = Time.get_unix_time_from_system()
	var last_time = game_data["last_run"].get(task_id, 0)
	var cooldown_time = task_config[task_id]["cooldown"]
	
	if (now - last_time) < cooldown_time:
		print("Tarefa em cooldown!")
		return

	# 3. Inicia a Tarefa
	start_task(task_id)

func start_task(task_id):
	current_task_id = task_id
	var config = task_config[task_id]
	
	if config["tipo"] == "timer":
		# Modo Cronometrado (Guitarra)
		time_left = config["duracao"]
		game_data["dopamine"] += 10 # Recompensa imediata por começar
		update_ui()
		
	elif config["tipo"] == "instant":
		# Modo Instantâneo (Louça) - Finaliza imediatamente
		complete_task(task_id)

func finish_task_timer():
	# Chamado quando o tempo acaba
	# Tocar som de sucesso aqui
	complete_task(current_task_id)

func complete_task(task_id):
	# Registra o tempo atual para o cooldown
	game_data["last_run"][task_id] = Time.get_unix_time_from_system()
	
	# Dá recompensas se houver
	if task_config[task_id].has("recompensa"):
		game_data["gold"] += task_config[task_id]["recompensa"]
		game_data["dopamine"] -= 5 # Custo de esforço
	
	# Reseta estado
	current_task_id = ""
	label_timer.text = "00:00"
	
	save_game() # Importante salvar logo após completar
	update_ui()

# --- UI E VISUAL ---

func update_timer_visual():
	var minutes = int(time_left) / 60
	var seconds = int(time_left) % 60
	label_timer.text = "%02d:%02d" % [minutes, seconds]

func update_ui():
	label_gold.text = "Ouro: " + str(game_data["gold"])
	bar_dopamine.value = game_data["dopamine"]

func update_single_button_visual(btn: Button, task_id: String):
	# Se tem OUTRA tarefa rodando que não é essa, desabilita
	if current_task_id != "" and current_task_id != task_id:
		btn.disabled = true
		btn.text = task_config[task_id]["nome"] # Garante que mostra o nome limpo
		return

	# Verifica Cooldown
	var now = Time.get_unix_time_from_system()
	var last = game_data["last_run"].get(task_id, 0)
	var cd = task_config[task_id]["cooldown"]
	var remaining = cd - (now - last)
	
	if remaining > 0:
		# ESTÁ EM COOLDOWN
		btn.disabled = true
		btn.modulate = COR_DESABILITADO
		
		var tempo_int = int(remaining)
		# Formatação bonita do tempo (HH:MM:SS)
		var horas = int(tempo_int / 3600)
		var minutos = int((tempo_int % 3600) / 60)
		var segundos = int(tempo_int % 60)
		
		var tempo_str = ""
		if horas > 0:
			tempo_str = "%02d:%02d:%02d" % [horas, minutos, segundos]
		else:
			tempo_str = "%02d:%02d" % [minutos, segundos]
			
		btn.text = task_config[task_id]["nome"] + " (" + tempo_str + ")"
	else:
		# ESTÁ DISPONÍVEL
		btn.disabled = false
		btn.modulate = COR_NORMAL
		btn.text = task_config[task_id]["nome"]

# --- SAVE SYSTEM (JSON) ---

func save_game():
	var file = FileAccess.open("user://savegame_v2.json", FileAccess.WRITE)
	var full_save = {
		"game_data": game_data,
		"task_config": task_config
	}
	file.store_string(JSON.stringify(full_save))

func load_game():
	if FileAccess.file_exists("user://savegame_v2.json"):
		var file = FileAccess.open("user://savegame_v2.json", FileAccess.READ)
		var content = JSON.parse_string(file.get_as_text())
		
		if content:
			if content.has("game_data"):
				var loaded_game = content["game_data"]
				for key in loaded_game:
					game_data[key] = loaded_game[key]
					
			if content.has("task_config"):
				task_config = content["task_config"]

# --- SISTEMA DE LOJA ---

func setup_shop():
	# Limpa itens antigos se houver
	for child in shop_items_container.get_children():
		child.queue_free()
	
	# Cria os itens dinamicamente
	for item in shop_config:
		create_shop_item_button(item)

func create_shop_item_button(item):
	var btn = Button.new()
	btn.text = item["nome"] + " ($" + str(item["custo"]) + ")"
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	
	# Aplica o estilo visual (opcional se o tema já cuida disso, mas bom garantir)
	# btn.add_theme_font_size_override("font_size", 24)
	
	# Conecta o clique do botão a uma função, passando o item junto
	btn.pressed.connect(try_buy_item.bind(item))
	
	shop_items_container.add_child(btn)

func open_shop():
	shop_layer.visible = true
	setup_shop() # Recarrega a lista para atualizar cores (se tiver dinheiro ou não)

func close_shop():
	shop_layer.visible = false

func try_buy_item(item):
	if game_data["gold"] >= item["custo"]:
		# Compra com sucesso
		game_data["gold"] -= item["custo"]
		game_data["dopamine"] += 15 # Comprar recompensa gera dopamina!
		
		# Feedback Visual (pode ser um som ou popup depois)
		print("Comprou: " + item["nome"])
		
		save_game()
		update_ui()
		open_shop() # Atualiza a lista (para desabilitar o que não pode mais comprar)
	else:
		# Sem dinheiro
		print("Dinheiro insuficiente!")
		# Aqui poderíamos piscar o texto de ouro em vermelho

# --- SINAIS DOS BOTÕES ---
