extends CanvasLayer


@export var casa_resource: Building_data # Arraste o resource criado no passo 1 aqui pelo Inspector

func _on_btn_construir_casa_pressed():
	start_placement(casa_resource)
