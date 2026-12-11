extends CanvasLayer

@export var tab_panel: Control
@export var players_list: VBoxContainer
@export var chat_history: RichTextLabel
@export var chat_input: LineEdit

func _ready() -> void:
	if tab_panel:
		tab_panel.hide()
	if chat_input:
		chat_input.text_submitted.connect(_on_chat_submitted)

func _process(_delta: float) -> void:
	if not tab_panel:
		return
		
	if Input.is_action_pressed("ui_focus_next"):
		if not tab_panel.visible:
			update_players_list()
			tab_panel.show()
	else:
		if tab_panel.visible:
			tab_panel.hide()

func update_players_list() -> void:
	if not players_list:
		return
		
	for child in players_list.get_children():
		child.queue_free()
		
	for node in get_tree().current_scene.get_children():
		if node.name.is_valid_int():
			var lbl = Label.new()
			var nick = node.get_node("NameLabel").text
			lbl.text = "%s (ID: %s)" % [nick, node.name]
			players_list.add_child(lbl)

func _on_chat_submitted(new_text: String) -> void:
	var msg = new_text.strip_edges()
	if msg == "":
		chat_input.release_focus()
		return
		
	receive_message.rpc(Global.player_name, msg)
	chat_input.clear()
	chat_input.release_focus()

@rpc("any_peer", "call_local")
func receive_message(sender_name: String, message: String) -> void:
	if chat_history:
		chat_history.text += "\n[%s]: %s" % [sender_name, message]
