class_name Lobby
extends Control

signal start_game_requested
signal back_to_menu_requested

@onready var name_input: LineEdit = $Panel/VBox/NameRow/NameInput
@onready var instruction_btn: Button = $Panel/VBox/ToolsRow/InstructionBtn
@onready var wifi_ap_btn: Button = $Panel/VBox/ToolsRow/WifiApBtn
@onready var firewall_btn: Button = $Panel/VBox/ToolsRow/FirewallBtn

@onready var host_port_input: LineEdit = $Panel/VBox/HostSection/VBox/HBox/PortInput
@onready var host_btn: Button = $Panel/VBox/HostSection/VBox/HBox/HostButton
@onready var ip_info_label: Label = $Panel/VBox/HostSection/VBox/IpBox/IpInfoLabel
@onready var refresh_ip_btn: Button = $Panel/VBox/HostSection/VBox/IpBox/RefreshIpBtn
@onready var copy_ip_btn: Button = $Panel/VBox/HostSection/VBox/IpBox/CopyIpBtn

@onready var discovery_list: VBoxContainer = $Panel/VBox/DiscoverySection/VBox/DiscoveryList

@onready var client_ip_input: LineEdit = $Panel/VBox/JoinSection/VBox/HBox/IpInput
@onready var client_port_input: LineEdit = $Panel/VBox/JoinSection/VBox/HBox/PortInput
@onready var join_btn: Button = $Panel/VBox/JoinSection/VBox/BtnRow/JoinButton
@onready var cancel_net_btn: Button = $Panel/VBox/JoinSection/VBox/BtnRow/CancelNetBtn

@onready var status_label: Label = $Panel/VBox/StatusLabel
@onready var back_btn: Button = $Panel/VBox/BackBtn

# Модальное окно инструкции
@onready var instruction_modal: PanelContainer = $InstructionModal
@onready var close_instruction_btn: Button = $InstructionModal/VBox/CloseBtn

var detected_ip: String = "127.0.0.1"

func _ready() -> void:
	instruction_modal.visible = false
	instruction_btn.pressed.connect(func(): instruction_modal.visible = true)
	close_instruction_btn.pressed.connect(func(): instruction_modal.visible = false)
	
	wifi_ap_btn.pressed.connect(_on_wifi_ap_pressed)
	firewall_btn.pressed.connect(_on_firewall_pressed)
	refresh_ip_btn.pressed.connect(_refresh_ips)
	
	host_btn.pressed.connect(_on_host_pressed)
	join_btn.pressed.connect(_on_join_pressed)
	cancel_net_btn.pressed.connect(_on_cancel_net_pressed)
	copy_ip_btn.pressed.connect(_on_copy_ip_pressed)
	
	back_btn.pressed.connect(func():
		NetworkManager.stop_discovery_listen()
		NetworkManager.disconnect_game()
		_reset_buttons()
		back_to_menu_requested.emit()
	)
	
	visibility_changed.connect(_on_visibility_changed)
	
	NetworkManager.connection_succeeded.connect(_on_connection_succeeded)
	NetworkManager.connection_failed.connect(_on_connection_failed)
	NetworkManager.connection_failed_reason.connect(_on_connection_failed_reason)
	NetworkManager.peer_connected.connect(_on_peer_connected)
	NetworkManager.players_updated.connect(_on_players_updated)
	NetworkManager.server_disconnected.connect(_on_server_disconnected)
	NetworkManager.discovered_hosts_updated.connect(_on_discovered_hosts_updated)
	
	if OS.get_name() != "Windows":
		wifi_ap_btn.visible = false
		firewall_btn.visible = false
	
	_refresh_ips()

func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_refresh_ips()
		_reset_buttons()
		if not NetworkManager.is_host:
			NetworkManager.start_discovery_listen()
	else:
		NetworkManager.stop_discovery_listen()

func _refresh_ips() -> void:
	var std_ips = NetworkManager.get_all_local_ips(false)
	var apipa_ips = NetworkManager.get_all_local_ips(true)
	detected_ip = NetworkManager.get_local_ip()
	
	var display_parts: Array = []
	for ip in std_ips:
		if ip != detected_ip:
			display_parts.append(ip)
	if std_ips.is_empty():
		for ip in apipa_ips:
			if ip != detected_ip:
				display_parts.append(ip)
	
	if display_parts.size() > 0:
		ip_info_label.text = "Ваш IP: %s (альт: %s)" % [detected_ip, ", ".join(display_parts)]
	else:
		var suffix = " [Bluetooth/LAN]" if detected_ip.begins_with("169.254.") else ""
		ip_info_label.text = "Ваш IP для второго игрока: %s%s" % [detected_ip, suffix]
	
	if detected_ip != "127.0.0.1" and (client_ip_input.text.strip_edges() == "127.0.0.1" or client_ip_input.text.strip_edges().is_empty()):
		client_ip_input.text = detected_ip

func _reset_buttons() -> void:
	host_btn.disabled = false
	join_btn.disabled = false
	cancel_net_btn.visible = false

func set_initial_name(pname: String) -> void:
	name_input.text = pname

func _on_copy_ip_pressed() -> void:
	DisplayServer.clipboard_set(detected_ip)
	status_label.text = "IP скопирован в буфер обмена: " + detected_ip
	status_label.modulate = Color("#38d9a9")

func _on_wifi_ap_pressed() -> void:
	if OS.get_name() != "Windows":
		return
	_exit_fullscreen_for_windows_dialog()
	var script_path = ProjectSettings.globalize_path("res://tools/wifi_direct_ap.ps1")
	OS.create_process("cmd.exe", ["/c", "start", "Necromant Wi-Fi Direct", "powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", script_path])
	status_label.text = "Запущено окно Wi-Fi Direct (сеть NecromantBattle, пароль 12345678). Вернуть полный экран: F11."
	status_label.modulate = Color("#4dabf7")

func _on_firewall_pressed() -> void:
	if OS.get_name() != "Windows":
		return
	_exit_fullscreen_for_windows_dialog()
	var script_path = ProjectSettings.globalize_path("res://tools/fix_firewall.ps1")
	var exe_path = OS.get_executable_path()
	OS.create_process("powershell.exe", ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", script_path, "-GodotExe", exe_path])
	status_label.text = "Открыт запрос прав Администратора для добавления правил Брандмауэра (вернуть полный экран: F11)."
	status_label.modulate = Color("#ffd43b")

func _exit_fullscreen_for_windows_dialog() -> void:
	var mode = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _on_host_pressed() -> void:
	_refresh_ips()
	var player_name = name_input.text.strip_edges()
	if player_name.is_empty():
		player_name = "Некромант 1"
		
	var port = int(host_port_input.text)
	if port <= 0:
		port = 7777
		
	status_label.text = "Запуск сервера на порту %d..." % port
	status_label.modulate = Color("#ffd43b")
	
	var err = NetworkManager.host_game(port, player_name)
	if err == OK:
		status_label.text = "Сервер запущен (порт %d)! Маяк автопоиска включён. Ваш IP: %s" % [port, detected_ip]
		status_label.modulate = Color("#38d9a9")
		host_btn.disabled = true
		join_btn.disabled = true
		cancel_net_btn.visible = true
	else:
		status_label.text = "Ошибка запуска сервера: код %d (возможно, порт уже занят)" % err
		status_label.modulate = Color("#e03131")

func _on_join_pressed() -> void:
	var ip = client_ip_input.text.strip_edges()
	var port = int(client_port_input.text)
	if port <= 0:
		port = 7777
	_connect_to(ip, port)

func _connect_to(ip: String, port: int) -> void:
	var player_name = name_input.text.strip_edges()
	if player_name.is_empty():
		player_name = "Некромант 2"
	if ip.is_empty():
		ip = "127.0.0.1"
	
	client_ip_input.text = ip
	client_port_input.text = str(port)
	
	status_label.text = "Подключение к %s:%d (ожидание ответа до 8 сек)..." % [ip, port]
	status_label.modulate = Color("#ffd43b")
	
	var err = NetworkManager.join_game(ip, port, player_name)
	if err != OK:
		status_label.text = "Ошибка соединения: код %d" % err
		status_label.modulate = Color("#e03131")
		_reset_buttons()
	else:
		host_btn.disabled = true
		join_btn.disabled = true
		cancel_net_btn.visible = true

func _on_cancel_net_pressed() -> void:
	NetworkManager.disconnect_game()
	_reset_buttons()
	if is_visible_in_tree():
		NetworkManager.start_discovery_listen()
	status_label.text = "Сетевое действие отменено. Готов к подключению."
	status_label.modulate = Color("#adb5bd")

func _on_discovered_hosts_updated(hosts: Dictionary) -> void:
	for child in discovery_list.get_children():
		child.queue_free()
	
	if hosts.is_empty():
		var lbl = Label.new()
		lbl.text = "Серверы рядом пока не найдены... (порт 7778)"
		lbl.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65, 1))
		lbl.add_theme_font_size_override("font_size", 11)
		discovery_list.add_child(lbl)
		return
	
	for ip_key in hosts.keys():
		var info = hosts[ip_key]
		var h_ip: String = info.ip
		var h_port: int = info.port
		var h_name: String = info.name
		
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		
		var lbl = Label.new()
		lbl.text = "🏰 %s  (%s:%d)" % [h_name, h_ip, h_port]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_color_override("font_color", Color("#38d9a9"))
		lbl.add_theme_font_size_override("font_size", 12)
		row.add_child(lbl)
		
		var btn = Button.new()
		btn.text = "Войти ➔"
		btn.custom_minimum_size = Vector2(95, 26)
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func(): _connect_to(h_ip, h_port))
		row.add_child(btn)
		
		discovery_list.add_child(row)

func _on_connection_succeeded() -> void:
	status_label.text = "Успешное подключение! Ожидание синхронизации..."
	status_label.modulate = Color("#38d9a9")
	cancel_net_btn.visible = false

func _on_connection_failed() -> void:
	_reset_buttons()
	if is_visible_in_tree():
		NetworkManager.start_discovery_listen()

func _on_connection_failed_reason(reason: String) -> void:
	status_label.text = reason
	status_label.modulate = Color("#e03131")

func _on_server_disconnected() -> void:
	status_label.text = "Соединение с сервером разорвано."
	status_label.modulate = Color("#e03131")
	_reset_buttons()
	if is_visible_in_tree():
		NetworkManager.start_discovery_listen()

func _on_peer_connected(peer_id: int) -> void:
	print("[Lobby] Пир подключен: ", peer_id)

func _on_players_updated() -> void:
	var count = NetworkManager.players.size()
	if count >= 2:
		status_label.text = "Оба игрока подключены! Запуск матча..."
		status_label.modulate = Color("#38d9a9")
		cancel_net_btn.visible = false
		await get_tree().create_timer(0.5).timeout
		start_game_requested.emit()
