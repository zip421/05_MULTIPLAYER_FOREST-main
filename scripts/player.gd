extends CharacterBody2D

var speed = 40
var is_sitting = false
var equipped_tool: ItemData

@export var anim: AnimatedSprite2D
@export var hand: Sprite2D
@export var item_resources: ItemData
@export var item_world_scene: PackedScene

@onready var name_label = $NameLabel
@onready var camera = $Camera2D # Убедись, что узел камеры внутри игрока называется Camera2D

func _enter_tree():
	# Назначаем владельца узла по его имени (ID пира) сразу при входе в дерево сцены
	set_multiplayer_authority(name.to_int())

@rpc("any_peer", "call_local")
func setup_nickname(nick: String) -> void:
	name_label.text = nick

func _ready():
	# Настраиваем камеру, ник и стартовый инвентарь только для СВОЕГО персонажа
	if is_multiplayer_authority():
		setup_nickname.rpc(Global.player_name)
		if camera:
			camera.enabled = true
			camera.make_current()
		Global.add_item(item_resources)
	else:
		if camera:
			camera.enabled = false

@rpc("any_peer", "call_local")
func sync_hand_texture(icon_path: String) -> void:
	if icon_path == "":
		hand.texture = null
	else:
		hand.texture = load(icon_path)


func _physics_process(_delta):
	# Запрещаем физику и управление чужим персонажем
	if not is_multiplayer_authority():
		return
	# Если сейчас открыто текстовое поле ввода (чат) — не двигаем персонажа
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return

	var input = Vector2(
		Input.get_action_strength('ui_right') - Input.get_action_strength('ui_left'),
		Input.get_action_strength('ui_down') - Input.get_action_strength('ui_up')
	)
	velocity = input.normalized() * speed
	
	if is_sitting:
		velocity = Vector2.ZERO
		move_and_slide()
		return
		
	if input.x > 0:
		anim.flip_h = true
		hand.flip_h = true
		hand.position.x = abs(hand.position.x)
	elif input.x < 0:
		anim.flip_h = false
		hand.flip_h = false
		hand.position.x = -abs(hand.position.x)
		
	if input != Vector2.ZERO:
		anim.play('walk')
	else:
		anim.play('idle')
	
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	# Обязательно блокируем ввод кнопок для чужих персонажей!
	if not is_multiplayer_authority():
		return

	if event.is_action_pressed('next_item'):
		change_selection(1)
	if event.is_action_pressed('prev_item'):
		change_selection(-1)
	if event.is_action_pressed('item_to_drop'):
		drop_item()
		
	if event.is_action_pressed('use_tool'):
		var tool_item = null
		for item in Global.inventory:
			if item.is_tool:
				tool_item = item
				break
				
		if tool_item != null:
			if equipped_tool == tool_item:
				equipped_tool = null
				sync_hand_texture.rpc("")
			else:
				equipped_tool = tool_item
				sync_hand_texture.rpc(tool_item.icon.resource_path)

				
		if tool_item != null:
			if equipped_tool == tool_item:
				hand.texture = null
				equipped_tool = null
			else:
				hand.texture = tool_item.icon
				equipped_tool = tool_item

	if event.is_action_pressed('interact'):
		is_sitting = !is_sitting
		anim.play('sit' if is_sitting else 'idle')

func update_hand_visual():
	if Global.inventory.is_empty():
		equipped_tool = null
		sync_hand_texture.rpc("")
		return
		
	var item = Global.inventory[Global.active_slot_index]
	if item and item.icon:
		equipped_tool = item if item.is_tool else null
		sync_hand_texture.rpc(item.icon.resource_path)
	else:
		equipped_tool = null
		sync_hand_texture.rpc("")

func change_selection(direction: int):
	if Global.inventory.is_empty(): 
		return
	
	Global.active_slot_index = (Global.active_slot_index + direction) % Global.inventory.size()
	if Global.active_slot_index < 0: 
		Global.active_slot_index = Global.inventory.size() - 1
	
	Global.update_selection_visual.emit()
	update_hand_visual()

func drop_item():
	if Global.inventory.size() > 0:
		var item_to_drop = Global.inventory[Global.active_slot_index]
		Global.inventory.remove_at(Global.active_slot_index)
		
		spawn_dropped_item(item_to_drop)
		
		Global.active_slot_index = clamp(Global.active_slot_index, 0, Global.inventory.size() - 1)
		Global.inventory_updated.emit()
		update_hand_visual()

func spawn_dropped_item(item_to_drop: ItemData):
	var new_item = item_world_scene.instantiate()
	new_item.item_resources = item_to_drop
	
	var random_offset = Vector2(randf_range(-15, 15), randf_range(-15, 15))
	new_item.position = self.position + random_offset
	
	get_tree().current_scene.add_child(new_item)
