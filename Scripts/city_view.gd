extends Node2D

# --- REFERÊNCIAS ---
@onready var tile_map = $TileMapLayer
@onready var ghost_cursor = $GhostCursor
@onready var buildings_container = $BuildingsContainer

@export var casa_resource: Building_data # Arraste o resource criado no passo 1 aqui pelo Inspector
# --- ESTADO ---
var is_placing_mode: bool = false
var selected_building_data: Building_data = null

# Matriz para saber onde já tem prédio (evitar construir um em cima do outro)
# Chave: Vector2i (coordenada), Valor: Node do prédio
var occupied_cells = {} 

func _process(delta):
	if is_placing_mode:
		update_ghost_position()

func _unhandled_input(event):
	# Detecta toque ou clique para CONSTRUIR
	if is_placing_mode and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			try_place_building()
			
	# Para cancelar construção (Botão Direito ou Botão Voltar no Android)
	if is_placing_mode and event.is_action_pressed("ui_cancel"):
		cancel_placement()

# --- LÓGICA DE POSICIONAMENTO ---

func start_placement(building_res: Building_data):
	selected_building_data = building_res
	is_placing_mode = true
	
	# Configura o Fantasma
	ghost_cursor.texture = building_res.textura
	ghost_cursor.visible = true
	
	# Centraliza visualmente
	# Se o sprite for 64x64, o offset ajuda a alinhar
	ghost_cursor.offset = Vector2(0, -32) # Ajuste conforme seu asset

func update_ghost_position():
	# 1. Pega onde o mouse/dedo está no mundo
	var mouse_pos = get_global_mouse_position()
	
	# 2. Converte pixel -> coordenada de grade (Ex: 0,0 | 1,0)
	var grid_pos = tile_map.local_to_map(mouse_pos)
	
	# 3. Converte grade -> pixel centralizado (Snap to Grid)
	var snap_pos = tile_map.map_to_local(grid_pos)
	
	ghost_cursor.position = snap_pos
	
	# Feedback Visual: Vermelho se ocupado, Verde se livre
	if occupied_cells.has(grid_pos):
		ghost_cursor.modulate = Color(1, 0, 0, 0.5) # Vermelho
	else:
		ghost_cursor.modulate = Color(0, 1, 0, 0.5) # Verde

func try_place_building():
	var mouse_pos = get_global_mouse_position()
	var grid_pos = tile_map.local_to_map(mouse_pos)
	
	# 1. Validações
	if occupied_cells.has(grid_pos):
		print("Lugar ocupado!")
		return
		
	# Acessa o Singleton GameManager (que criamos antes) para checar dinheiro
	if GameManager.game_data["gold"] < selected_building_data.custo_ouro:
		print("Ouro insuficiente!")
		return
		
	# 2. Desconta Recursos
	GameManager.game_data["gold"] -= selected_building_data.custo_ouro
	# TODO: Salvar jogo aqui
	
	# 3. Cria o Prédio Real
	var new_building = selected_building_data.prefab.instantiate()
	buildings_container.add_child(new_building)
	new_building.position = tile_map.map_to_local(grid_pos)
	
	# Inicializa dados do prédio
	if new_building.has_method("setup"):
		new_building.setup(selected_building_data)
	
	# 4. Registra ocupação
	occupied_cells[grid_pos] = new_building
	
	if "id" in selected_building_data:
		GameManager.add_building_record(grid_pos, selected_building_data.id)
	else:
		GameManager.add_building_record(grid_pos, "desconhecido")
	
	print("Construído: " + selected_building_data.nome)
	
	# Opcional: Sair do modo construção após colocar um?
	# cancel_placement() 

func cancel_placement():
	is_placing_mode = false
	selected_building_data = null
	ghost_cursor.visible = false
	

func _on_button_pressed() -> void:
	start_placement(casa_resource)
