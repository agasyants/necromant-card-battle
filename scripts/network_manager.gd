extends Node

# Синглтон сетевого взаимодействия (ENet Multiplayer + UDP автопоиск в локальной сети)

signal peer_connected(id: int)
signal peer_disconnected(id: int)
signal connection_succeeded
signal connection_failed
signal connection_failed_reason(reason: String)
signal server_disconnected
signal players_updated
signal discovered_hosts_updated(hosts: Dictionary)

const DISCOVERY_PORT: int = 7778
const DISCOVERY_PREFIX: String = "NECROMANT_BATTLE_HOST|"
const CONNECT_TIMEOUT_SEC: float = 8.0

var peer: ENetMultiplayerPeer
var is_host: bool = false
var local_name: String = "Некромант"
var host_port_active: int = 7777
var players: Dictionary = {} # peer_id -> { "name": String }

# Автопоиск по UDP (Wi-Fi / Wi-Fi Direct / LAN / Bluetooth PAN)
var _broadcast_udp: PacketPeerUDP = null
var _listen_udp: PacketPeerUDP = null
var _discovery_listening: bool = false
var _broadcast_timer: float = 0.0
var _cleanup_timer: float = 0.0
var discovered_hosts: Dictionary = {} # ip -> { "ip", "port", "name", "last_seen" }

# Таймаут подключения клиента
var _is_connecting: bool = false
var _connect_elapsed: float = 0.0

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func _process(delta: float) -> void:
	# 1. Контроль таймаута подключения клиента (вместо долгого ожидания ENet 30+ сек)
	if _is_connecting:
		_connect_elapsed += delta
		if _connect_elapsed >= CONNECT_TIMEOUT_SEC:
			_is_connecting = false
			disconnect_game()
			var msg = "Таймаут (8с): сервер не отвечает. Возможна блокировка Брандмауэром Windows на Хосте или изоляция клиентов (AP Isolation) на телефоне."
			print("[NetworkManager] ", msg)
			connection_failed_reason.emit(msg)
			connection_failed.emit()
			return

	# 2. Вещание маяка Хоста по всем локальным подсетям
	if is_host and players.size() < 2:
		_broadcast_timer += delta
		if _broadcast_timer >= 1.0:
			_broadcast_timer = 0.0
			_send_discovery_broadcast()

	# 3. Прослушивание маяков в Лобби (если не Хост)
	if _discovery_listening and _listen_udp != null:
		while _listen_udp.get_available_packet_count() > 0:
			var pkt = _listen_udp.get_packet()
			var sender_ip = _listen_udp.get_packet_ip()
			var text = pkt.get_string_from_utf8()
			if text.begins_with(DISCOVERY_PREFIX):
				var parts = text.split("|", false)
				if parts.size() >= 3:
					var h_name = parts[1]
					var h_port = int(parts[2])
					var is_new = not discovered_hosts.has(sender_ip)
					discovered_hosts[sender_ip] = {
						"ip": sender_ip,
						"name": h_name,
						"port": h_port,
						"last_seen": Time.get_ticks_msec()
					}
					if is_new:
						discovered_hosts_updated.emit(discovered_hosts.duplicate(true))

		_cleanup_timer += delta
		if _cleanup_timer >= 1.5:
			_cleanup_timer = 0.0
			var now = Time.get_ticks_msec()
			var removed = false
			for ip_key in discovered_hosts.keys():
				if now - discovered_hosts[ip_key].last_seen > 4500:
					discovered_hosts.erase(ip_key)
					removed = true
			if removed:
				discovered_hosts_updated.emit(discovered_hosts.duplicate(true))

func host_game(port: int, player_name: String) -> Error:
	disconnect_game()
	stop_discovery_listen()
	local_name = player_name
	host_port_active = port
	peer = ENetMultiplayerPeer.new()
	peer.set_bind_ip("0.0.0.0")
	var error = peer.create_server(port, 2)
	if error != OK:
		print("[NetworkManager] Ошибка создания сервера: ", error)
		return error
	multiplayer.multiplayer_peer = peer
	is_host = true
	players[1] = { "name": local_name }
	players_updated.emit()
	_start_broadcast()
	print("[NetworkManager] Сервер запущен на 0.0.0.0:", port)
	return OK

func join_game(address: String, port: int, player_name: String) -> Error:
	disconnect_game()
	local_name = player_name
	peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(address, port)
	if error != OK:
		print("[NetworkManager] Ошибка подключения к ", address, ":", port, " err=", error)
		return error
	multiplayer.multiplayer_peer = peer
	is_host = false
	_is_connecting = true
	_connect_elapsed = 0.0
	print("[NetworkManager] Подключение к ", address, ":", port, "...")
	return OK

func disconnect_game() -> void:
	_is_connecting = false
	_connect_elapsed = 0.0
	_stop_broadcast()
	if peer:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players.clear()
	is_host = false

func start_discovery_listen() -> void:
	if _discovery_listening:
		return
	discovered_hosts.clear()
	_listen_udp = PacketPeerUDP.new()
	var err = _listen_udp.bind(DISCOVERY_PORT, "0.0.0.0")
	if err != OK:
		print("[NetworkManager] Автопоиск: порт ", DISCOVERY_PORT, " уже занят (код ", err, ").")
		_listen_udp.close()
		_listen_udp = null
		_discovery_listening = false
		return
	_discovery_listening = true
	discovered_hosts_updated.emit({})

func stop_discovery_listen() -> void:
	_discovery_listening = false
	if _listen_udp:
		_listen_udp.close()
		_listen_udp = null
	discovered_hosts.clear()

func _start_broadcast() -> void:
	_stop_broadcast()
	_broadcast_udp = PacketPeerUDP.new()
	_broadcast_udp.set_broadcast_enabled(true)
	_broadcast_timer = 1.0 # Отправить сразу на следующем кадре

func _stop_broadcast() -> void:
	if _broadcast_udp:
		_broadcast_udp.close()
		_broadcast_udp = null

func _send_discovery_broadcast() -> void:
	if _broadcast_udp == null:
		return
	var safe_name = local_name.replace("|", " ").strip_edges()
	if safe_name.is_empty():
		safe_name = "Некромант"
	var msg = ("%s%s|%d" % [DISCOVERY_PREFIX, safe_name, host_port_active]).to_utf8_buffer()

	var targets: Array[String] = ["255.255.255.255", "192.168.137.255", "169.254.255.255"]
	for ip in get_all_local_ips(true):
		var parts = ip.split(".")
		if parts.size() == 4:
			var bcast = "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not targets.has(bcast):
				targets.append(bcast)

	for target in targets:
		_broadcast_udp.set_dest_address(target, DISCOVERY_PORT)
		_broadcast_udp.put_packet(msg)

func _on_peer_connected(id: int) -> void:
	print("[NetworkManager] Подключился пир: ", id)
	rpc_id(id, "register_player", local_name)
	peer_connected.emit(id)

func _on_peer_disconnected(id: int) -> void:
	print("[NetworkManager] Пир отключился: ", id)
	players.erase(id)
	players_updated.emit()
	peer_disconnected.emit(id)

func _on_connected_to_server() -> void:
	_is_connecting = false
	_connect_elapsed = 0.0
	stop_discovery_listen()
	print("[NetworkManager] Успешно подключились к серверу!")
	var my_id = multiplayer.get_unique_id()
	players[my_id] = { "name": local_name }
	rpc_id(1, "register_player", local_name)
	connection_succeeded.emit()

func _on_connection_failed() -> void:
	_is_connecting = false
	_connect_elapsed = 0.0
	print("[NetworkManager] Не удалось подключиться к серверу.")
	disconnect_game()
	connection_failed_reason.emit("Не удалось подключиться к серверу. Проверьте IP, Брандмауэр на Хосте или сеть.")
	connection_failed.emit()

func _on_server_disconnected() -> void:
	_is_connecting = false
	print("[NetworkManager] Сервер разорвал соединение.")
	disconnect_game()
	server_disconnected.emit()

@rpc("any_peer", "call_local", "reliable")
func register_player(player_name: String) -> void:
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
	players[sender_id] = { "name": player_name }
	print("[NetworkManager] Игрок зарегистрирован: id=", sender_id, " name=", player_name)
	players_updated.emit()
	
	if is_host:
		for pid in multiplayer.get_peers():
			rpc_id(pid, "sync_player_list", players)

@rpc("authority", "call_local", "reliable")
func sync_player_list(synced_players: Dictionary) -> void:
	players = synced_players
	players_updated.emit()

func _is_rfc1918_172(ip: String) -> bool:
	if not ip.begins_with("172."):
		return false
	var parts = ip.split(".")
	if parts.size() != 4:
		return false
	var second = int(parts[1])
	return second >= 16 and second <= 31

func get_all_local_ips(include_apipa: bool = false) -> Array[String]:
	var result: Array[String] = []
	for ip in IP.get_local_addresses():
		if not ip.contains("."):
			continue
		if ip == "127.0.0.1":
			continue
		if ip.begins_with("169.254."):
			if include_apipa and not result.has(ip):
				result.append(ip)
			continue
		if ip.begins_with("192.168.") or ip.begins_with("10.") or _is_rfc1918_172(ip):
			if not result.has(ip):
				result.append(ip)
	return result

func get_local_ip() -> String:
	var ips = get_all_local_ips(false)
	# Если стандартных сетей нет, пробуем Link-Local (Bluetooth PAN / Прямой кабель LAN 169.254.x.x)
	if ips.is_empty():
		var apipa = get_all_local_ips(true)
		if apipa.is_empty():
			return "127.0.0.1"
		return apipa[0]
	# Приоритет 1: Хотспот Windows / Wi-Fi Direct (192.168.137.x)
	for ip in ips:
		if ip.begins_with("192.168.137."):
			return ip
	# Приоритет 2: Локальная Wi-Fi / LAN сеть (192.168.x.x, кроме VirtualBox 192.168.56.x)
	for ip in ips:
		if ip.begins_with("192.168.") and not ip.begins_with("192.168.56."):
			return ip
	# Приоритет 3: Точка доступа iPhone (172.20.10.x)
	for ip in ips:
		if ip.begins_with("172.20.10."):
			return ip
	return ips[0]
