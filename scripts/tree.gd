extends Node2D

@export var item_resources: ItemData

func _on_area_2d_body_entered(body: Node2D) -> void:
	if not multiplayer.is_server():
		return
		
	if body.name.is_valid_int():
		if body.equipped_tool and body.equipped_tool.name == "axe":
			var peer_id = body.name.to_int()
			give_wood_to_player.rpc_id(peer_id)
			remove_tree.rpc()

@rpc("authority", "call_local")
func give_wood_to_player() -> void:
	Global.add_item(item_resources)

@rpc("authority", "call_local")
func remove_tree() -> void:
	queue_free()
