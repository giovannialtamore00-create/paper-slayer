extends RefCounted
## Stand-in for NetLink in tests: plays the other player. Answers every input frame we send with
## its own frame for the same tick (no input unless set). hold = keep answers back (partner slow).

var inbox: Array = []
var held: Array = []
var hold := false
var lost := false
var next_cmds: Array = []       # commands sent with the next answer
var state := 0
var error := ""

func is_open() -> bool:
	return not lost

func is_lost() -> bool:
	return lost

func close() -> void:
	pass

func send(bytes: PackedByteArray) -> void:
	var m = bytes_to_var(bytes)
	if m[0] != &"F":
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
