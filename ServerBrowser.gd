extends Control

signal back_to_menu

@onready var server_list: ItemList = $Panel/VBoxContainer/ServerList
@onready var ip_line_edit: LineEdit = $Panel/VBoxContainer/HBoxContainer2/IPLineEdit
@onready var connect_button: Button = $Panel/VBoxContainer/HBoxContainer2/ConnectButton
@onready var back_button: Button = $Panel/VBoxContainer/BackButton

const DEFAULT_PORT = 10567

func _ready():
	connect_button.pressed.connect(_on_connect_pressed)
	back_button.pressed.connect(_on_back)

func _on_connect_pressed():
	var ip = ip_line_edit.text.strip_edges()
	if ip == "":
		ip = "127.0.0.1"
	var peer = ENetMultiplayerPeer.new()
	peer.create_client(ip, DEFAULT_PORT)
	get_tree().set_multiplayer_peer(peer)
	get_tree().multiplayer_peer.connection_succeeded.connect(_on_connected)
	get_tree().multiplayer_peer.connection_failed.connect(_on_connection_failed)

func _on_connected():
	print("Подключён к серверу!")
	get_tree().change_scene_to_file("res://scenes/TerminalScene.tscn")

func _on_connection_failed():
	printerr("Не удалось подключиться к серверу")
	get_tree().set_multiplayer_peer(null)

func _on_back():
	back_to_menu.emit()
	visible = false
