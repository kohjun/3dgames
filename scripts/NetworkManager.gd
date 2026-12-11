extends Node

## Manages Solo 1st-person role-switching test mode and 2-3 player ENet co-op.
## Roles: 0 = HEAD (상단·머리), 1 = ARMS (중앙·몸통), 2 = LEGS (하단·다리)

enum Role {
	HEAD = 0,
	ARMS = 1,
	LEGS = 2,
}

const DEFAULT_PORT: int = 7777
const MAX_PLAYERS: int = 3

const ROLE_NAMES := {
	Role.HEAD: "상단 · 머리 (눈 · 외형 단서 · 직원 앞 표정 고치기)",
	Role.ARMS: "중앙 · 몸통 (단추 틈 시야 · 촉감 단서 · 양팔 집기/놓기)",
	Role.LEGS: "하단 · 다리 (완전 암흑 · 구역/높이 단서 · 바닥 진동 이동)",
}

const ROLE_SHORT := {
	Role.HEAD: "머리",
	Role.ARMS: "몸통",
	Role.LEGS: "다리",
}

signal peers_changed
signal status_changed(message: String)
signal game_started

var is_solo: bool = true
## In solo mode, Tab toggles whether WASD walking also works while previewing Head/Torso.
var solo_strict_controls: bool = false
var local_role: int = Role.HEAD
var peer_roles: Dictionary = {} # peer_id: int -> role: int
var peer_names: Dictionary = {} # peer_id: int -> String


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func start_solo(start_role: int = Role.HEAD) -> void:
	leave_session()
	is_solo = true
	solo_strict_controls = false
	local_role = clampi(start_role, 0, 2)
	peer_roles = {1: local_role}
	peer_names = {1: "솔로 외계인"}
	status_changed.emit("1인칭 솔로 테스트 시작! (1:머리 / 2:몸통 / 3:다리 전환)")
	game_started.emit()


func host_game(port: int = DEFAULT_PORT, player_name: String = "호스트 외계인") -> Error:
	leave_session()
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		status_changed.emit("호스트 생성 실패 (포트 %d 사용 중)" % port)
		return err
	multiplayer.multiplayer_peer = peer
	is_solo = false
	solo_strict_controls = true
	local_role = Role.HEAD
	peer_roles = {1: Role.HEAD}
	peer_names = {1: player_name}
	status_changed.emit("방 생성 완료! (포트 %d · 2~3인 접속 대기 중)" % port)
	peers_changed.emit()
	return OK


func join_game(address: String = "127.0.0.1", port: int = DEFAULT_PORT, player_name: String = "외계인") -> Error:
	leave_session()
	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address.strip_edges(), port)
	if err != OK:
		status_changed.emit("서버 연결 실패 (%s:%d)" % [address, port])
		return err
	multiplayer.multiplayer_peer = peer
	is_solo = false
	solo_strict_controls = true
	peer_names[0] = player_name
	status_changed.emit("%s:%d 에 연결 중..." % [address, port])
	return OK


func leave_session() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	peer_roles.clear()
	peer_names.clear()
	is_solo = true
	solo_strict_controls = false
	peers_changed.emit()


func is_host_or_solo() -> bool:
	return is_solo or (multiplayer.multiplayer_peer != null and multiplayer.is_server())


func can_control_role(role: int) -> bool:
	if is_solo:
		if not solo_strict_controls and role == Role.LEGS:
			return true
		return local_role == role
	if multiplayer.multiplayer_peer == null:
		return false
	var my_id: int = multiplayer.get_unique_id()
	if int(peer_roles.get(my_id, -1)) == role:
		return true
	if multiplayer.is_server() and not _is_role_assigned(role):
		return true
	return false


func is_viewing_role(role: int) -> bool:
	return local_role == role


func _is_role_assigned(role: int) -> bool:
	for pid in peer_roles.keys():
		if int(peer_roles[pid]) == role:
			return true
	return false


func _pick_free_role() -> int:
	for candidate in [Role.ARMS, Role.LEGS, Role.HEAD]:
		if not _is_role_assigned(candidate):
			return candidate
	return Role.LEGS


func request_role(desired_role: int) -> void:
	if is_solo:
		local_role = clampi(desired_role, 0, 2)
		peers_changed.emit()
		return
	if multiplayer.multiplayer_peer != null:
		_rpc_request_role.rpc_id(1, desired_role)


func start_multiplayer_match() -> void:
	if is_solo:
		game_started.emit()
		return
	if multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_start_match.rpc()


@rpc("any_peer", "call_local", "reliable")
func _rpc_register_name(pname: String) -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	peer_names[sender] = pname
	if not peer_roles.has(sender):
		peer_roles[sender] = _pick_free_role()
	_rpc_sync_roster.rpc(peer_roles, peer_names)


@rpc("any_peer", "call_local", "reliable")
func _rpc_request_role(desired_role: int) -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if desired_role < 0 or desired_role > 2:
		return
	var current_role: int = int(peer_roles.get(sender, Role.LEGS))
	for pid in peer_roles.keys():
		if pid != sender and int(peer_roles[pid]) == desired_role:
			peer_roles[pid] = current_role
			break
	peer_roles[sender] = desired_role
	_rpc_sync_roster.rpc(peer_roles, peer_names)


@rpc("authority", "call_local", "reliable")
func _rpc_sync_roster(roles: Dictionary, names: Dictionary) -> void:
	peer_roles = roles.duplicate()
	peer_names = names.duplicate()
	var my_id: int = multiplayer.get_unique_id()
	if peer_roles.has(my_id):
		local_role = int(peer_roles[my_id])
	peers_changed.emit()


@rpc("authority", "call_local", "reliable")
func _rpc_start_match() -> void:
	game_started.emit()


func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		peer_roles[id] = _pick_free_role()
		peer_names[id] = "외계인 #%d" % id
		_rpc_sync_roster.rpc(peer_roles, peer_names)
		status_changed.emit("동료 외계인 접속! (현재 %d/%d명)" % [peer_roles.size(), MAX_PLAYERS])


func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server():
		peer_roles.erase(id)
		peer_names.erase(id)
		_rpc_sync_roster.rpc(peer_roles, peer_names)
		status_changed.emit("동료 외계인 연결 종료 (현재 %d명)" % peer_roles.size())


func _on_connected_to_server() -> void:
	var pname: String = str(peer_names.get(0, "외계인"))
	status_changed.emit("서버 접속 성공! 역할을 고르고 시작을 기다리세요.")
	_rpc_register_name.rpc_id(1, pname)


func _on_connection_failed() -> void:
	status_changed.emit("서버 연결 실패. IP와 포트를 확인하세요.")
	leave_session()


func _on_server_disconnected() -> void:
	status_changed.emit("호스트와의 연결이 끊어졌습니다.")
	leave_session()
