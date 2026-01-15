extends Node2D

var data: Building_data

func setup(new_data: Building_data):
	data = new_data
	var sprite = $Sprite2D
	sprite.texture = data.textura
	
	var texture_size = data.textura.get_size()
	sprite.offset = Vector2(-texture_size.x / 2, - texture_size.y)
	# Aqui futuramente você colocará lógica de "produzir recursos"
