extends RefCounted
## Stand-in for NetLink in tests: plays the other player. Answers every input frame we send with
## its own frame for the same tick (no input unless set). hold = keep answers back (partner slow).
## Reconnect tests: made by Net.link_factory; `how` = "open" / "join" (what Net asked), connected = the
## other side is there, taken = the room code is held by someone else, sent = every non-frame message.

signal status_changed(text: String)

var inbox: Array = []
var held: Array = []
var hold := false
var lost := false
var connected := true
var taken := false
var how := ""
var sent: Array = []
var next_cmds: Array = []       # commands sent with the next answer
var state := 0
var error := ""
var status := ""

func open(_code: String) -> void:
	how = "open"

func join(_code: String) -> void:
	how = "join"

func is_open() -> bool:
	return connected and not lost

func is_lost() -> bool:
	return lost

func close() -> void:
	pass

func send(bytes: PackedByteArray) -> void:
	var m = bytes_to_var(bytes)
	if m[0] != &"F":
		sent.append(m)
		return
	var reply := var_to_bytes([&"F", m[1], 0, 0, 0, next_cmds.duplicate()])
	next_cmds.clear()
	if hold:
		held.append(reply)
	else:
		inbox.append(reply)

func release() -> void:
	inbox.append_array(held)
	held.clear()

func push(msg: Array) -> void:
	inbox.append(var_to_bytes(msg))

func poll(_delta: float) -> Array:
	var out := inbox
	inbox = []
	return out
