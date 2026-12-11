extends CanvasLayer

var peer = ENetMultiplayerPeer.new()
@export var player_scene: PackedScene
@export var network_layer: CanvasLayer
@export var ip_input: LineEdit
@export var name_input: LineEdit

func _ready():
	multiplayer.peer_connected.connect(add_player)
	multiplayer.peer_disconnected.connect(remove_player)

func _on_host_btn_pressed():
	save_player_name()
	peer.create_server(7000)
	multiplayer.multiplayer_peer = peer
	add_player(1)
	network_layer.hide()

func _on_join_btn_pressed():
	save_player_name()
	var ip = ip_input.text.strip_edges()
	if ip == "":
		ip = "127.0.0.1"
	peer.create_client(ip, 7000)
	multiplayer.multiplayer_peer = peer
	network_layer.hide()

func save_player_name():
	if name_input and name_input.text.strip_edges() != "":
		Global.player_name = name_input.text.strip_edges()
	else:
		Global.player_name = "Player"

func add_player(id):
	if not multiplayer.is_server():
		return
	var p = player_scene.instantiate()
	p.name = str(id)
	
	var spawn_point = get_tree().current_scene.find_child("SpawnPoint", true, false)
	var base_pos = spawn_point.global_position if spawn_point else Vector2(350, 250)
	var final_pos = base_pos + Vector2(randf_range(-15, 15), randf_range(-15, 15))
	
	p.position = final_pos
	get_parent().add_child(p)
	p.global_position = final_pos
  	


func remove_player(id):
	var p = get_parent().get_node_or_null(str(id))
	if p: 
		p.queue_free()
