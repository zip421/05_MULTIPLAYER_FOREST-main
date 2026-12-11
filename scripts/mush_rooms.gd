extends Node2D

@export var item_resources: ItemData

func _on_area_2d_body_entered(body: Node2D) -> void:
	# Если мы НЕ сервер — мы не имеем права удалять гриб
	if not multiplayer.is_server():
		return
		
	if body.name.is_valid_int(): # Если это игрок (у него имя - числовой ID)
		var peer_id = body.name.to_int()
		give_item_to_player.rpc_id(peer_id)
		remove_object.rpc()

@rpc("authority", "call_local")
func give_item_to_player() -> void:
	Global.add_item(item_resources)

@rpc("authority", "call_local")
func remove_object() -> void:
	queue_free()
