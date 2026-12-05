extends RefCounted
class_name NetLink
## Peer-to-peer connection between two games, found by a room code.
## The free public PeerJS server (0.peerjs.com) only introduces the two players (signaling over a
## WebSocket); after that, game data goes straight between the browsers over a WebRTC data channel.
## Host: open(code) and wait. Guest: join(code). Then send()/poll() raw packets.

signal status_changed(text: String)

enum State { IDLE, SIGNALING, WAITING, CONNECTING, OPEN, FAILED, CLOSED }

const SERVER := "wss://0.peerjs.com:443/peerjs?key=peerjs&id=%s&token=%s"
const ID_PREFIX := "paperslayer-"
## STUN finds the direct route; TURN (free public relay) is the fallback when a router or mobile network blocks it.
const ICE := {"iceServers": [
	{"urls": ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302", "stun:stun.cloudflare.com:3478"]},
	{"urls": ["turn:openrelay.metered.ca:80", "turn:openrelay.metered.ca:443", "turn:openrelay.metered.ca:443?transport=tcp"],
		"username": "openrelayproject", "credential": "openrelayproject"},
]}
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const HEARTBEAT := 5.0
const JOIN_TIMEOUT := 15.0
const CHANNEL_ID := 1

var state := State.IDLE
var is_host := false
var code := ""
var error := ""
var status := ""               # last status text (shown when the partner is lost)
var taken := false             # open() failed because someone already holds this room code
var _id := ""
var _remote_id := ""
var _conn_id := ""
var _ws: WebSocketPeer
var _pc: WebRTCPeerConnection
var _ch: WebRTCDataChannel
var _heartbeat := 0.0
var _waited := 0.0
var _pending_candidates: Array = []
var _remote_set := false

static func random_code(length := 4) -> String:
	var s := ""
	for i in length:
		s += CODE_CHARS[randi() % CODE_CHARS.length()]
	return s

static func clean_code(text: String) -> String:
	var s := ""
	for c in text.strip_edges().to_upper():
		if CODE_CHARS.contains(c):
			s += c
	return s

## Host a room. The guest joins with the same code.
func open(room_code: String) -> void:
	is_host = true
	code = room_code
	_connect_server(ID_PREFIX + code.to_lower())

func join(room_code: String) -> void:
	is_host = false
	code = room_code
	_remote_id = ID_PREFIX + code.to_lower()
	_connect_server(ID_PREFIX + "g-" + random_code(8).to_lower())

func _connect_server(id: String) -> void:
	_id = id
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 20
	var err := _ws.connect_to_url(SERVER % [_id, random_code(10).to_lower()])
	if err != OK:
		_fail("Can't reach the room server")
		return
	_set_state(State.SIGNALING, "Contacting the room server…")

func _set_state(s: State, text: String) -> void:
	state = s
	status = text
	status_changed.emit(text)

func _fail(text: String) -> void:
	error = text
	_set_state(State.FAILED, text)
	close()
	state = State.FAILED

func is_open() -> bool:
	return state == State.OPEN

func send(bytes: PackedByteArray) -> void:
	if _ch and _ch.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		_ch.put_packet(bytes)

## Call every frame. Returns the packets that arrived since the last call.
func poll(delta: float) -> Array:
	var out := []
	if _ws:
		_poll_server(delta)
	if _pc:
		_pc.poll()
	if _ch:
		var rs := _ch.get_ready_state()
		if rs == WebRTCDataChannel.STATE_OPEN:
			if state != State.OPEN:
				_set_state(State.OPEN, "Connected")
				if _ws:        # the server is not needed any more; frees the room code
					_ws.close()
			while _ch.get_available_packet_count() > 0:
				out.append(_ch.get_packet())
		elif state == State.OPEN and rs == WebRTCDataChannel.STATE_CLOSED:
			_set_state(State.CLOSED, "Connection closed")
	if _pc and state == State.OPEN:
		var cs := _pc.get_connection_state()
		if cs == WebRTCPeerConnection.STATE_FAILED or cs == WebRTCPeerConnection.STATE_CLOSED:
			_set_state(State.CLOSED, "Connection lost")
	if state == State.CONNECTING or (state == State.SIGNALING and not is_host):
		_waited += delta
		if _waited > JOIN_TIMEOUT:
			_fail("Room not found or can't connect")
	return out

func _poll_server(delta: float) -> void:
	_ws.poll()
	var ws_state := _ws.get_ready_state()
	if ws_state == WebSocketPeer.STATE_CLOSED:
		_ws = null
		if state == State.SIGNALING or state == State.WAITING:
			_fail("Room server closed the connection")
		return
	if ws_state != WebSocketPeer.STATE_OPEN:
		return
	_heartbeat += delta
	if _heartbeat >= HEARTBEAT:
		_heartbeat = 0.0
		_ws_send({"type": "HEARTBEAT"})
	while _ws.get_available_packet_count() > 0:
		var msg = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
		if msg is Dictionary:
			_on_server_message(msg)

func _ws_send(msg: Dictionary) -> void:
	if _ws and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(msg))

func _on_server_message(msg: Dictionary) -> void:
	var payload: Dictionary = msg.get("payload", {}) if msg.get("payload") is Dictionary else {}
	match msg.get("type", ""):
		"OPEN":
			if is_host:
				_set_state(State.WAITING, "Room open")
			else:
				_start_peer()
				_conn_id = "dc_" + random_code(10).to_lower()
				_set_state(State.CONNECTING, "Joining room…")
				_pc.create_offer()
		"ID-TAKEN":
			taken = true
			_fail("That room code is busy, try again")
		"ERROR", "INVALID-KEY":
			_fail("Room server error: %s" % str(payload.get("msg", "")))
		"EXPIRE":
			_fail("Room not found")
		"OFFER":
			if not is_host or _pc != null:
				return          # one guest per room
			_remote_id = str(msg.get("src", ""))
			_conn_id = str(payload.get("connectionId", ""))
			_start_peer()
			_set_state(State.CONNECTING, "A player is joining…")
			var sdp: Dictionary = payload.get("sdp", {})
			_pc.set_remote_description("offer", str(sdp.get("sdp", "")))
			_remote_set = true
			_flush_candidates()
		"ANSWER":
			if _pc and not is_host:
				var sdp: Dictionary = payload.get("sdp", {})
				_pc.set_remote_description("answer", str(sdp.get("sdp", "")))
				_remote_set = true
				_flush_candidates()
		"CANDIDATE":
			var c: Dictionary = payload.get("candidate", {})
			_pending_candidates.append(c)
			_flush_candidates()
		"LEAVE":
			if state != State.OPEN and str(msg.get("src", "")) == _remote_id and _remote_id != "":
				_fail("The other player left")

func _flush_candidates() -> void:
	if _pc == null or not _remote_set:     # candidates only count after the other side's description
		return
	for c in _pending_candidates:
		_pc.add_ice_candidate(str(c.get("sdpMid", "0")), int(c.get("sdpMLineIndex", 0)), str(c.get("candidate", "")))
	_pending_candidates.clear()

func _start_peer() -> void:
	_pc = WebRTCPeerConnection.new()
	if _pc.initialize(ICE) != OK:
		_fail("WebRTC is not available here (use the browser version)")
		return
	_pc.session_description_created.connect(_on_session)
	_pc.ice_candidate_created.connect(_on_candidate)
	# Both sides make the same pre-agreed channel: reliable and ordered (lockstep needs every frame).
	_ch = _pc.create_data_channel("game", {"negotiated": true, "id": CHANNEL_ID})

func _on_session(type: String, sdp: String) -> void:
	_pc.set_local_description(type, sdp)
	_ws_send({"type": type.to_upper(), "dst": _remote_id, "payload": {
		"sdp": {"type": type, "sdp": sdp}, "type": "data", "connectionId": _conn_id,
		"label": "game", "reliable": true, "serialization": "binary"}})

func _on_candidate(media: String, index: int, cand: String) -> void:
	_ws_send({"type": "CANDIDATE", "dst": _remote_id, "payload": {
		"candidate": {"candidate": cand, "sdpMid": media, "sdpMLineIndex": index},
		"type": "data", "connectionId": _conn_id}})

func close() -> void:
	if _ch:
		_ch.close()
	if _pc:
		_pc.close()
	if _ws:
		_ws.close()
	_ch = null
	_pc = null
	_ws = null
	if state != State.FAILED:
		state = State.CLOSED

func is_lost() -> bool:
	return state == State.CLOSED or state == State.FAILED
