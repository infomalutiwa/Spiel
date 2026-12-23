class_name Net extends Node
# relay connection: binary messages to the partner; rooms have a four letter code
var ws: WebSocketPeer; var role := "solo"; var code := ""; var open := false; var peer := false; var ping := 0.0
signal msg(d: Dictionary); signal state(s: String)
func url() -> String:
	if OS.has_feature("web"):
		var u = JavaScriptBridge.eval("(new URLSearchParams(location.search)).get('server') || (location.protocol=='https:'?'wss://':'ws://')+location.host+'/ws'"); return str(u)
	return "ws://127.0.0.1:8790/ws"
func start(r: String, c := "") -> void:
	stop(); role = r; code = c; ws = WebSocketPeer.new(); ws.inbound_buffer_size = 1 << 20; ws.outbound_buffer_size = 1 << 20
	if ws.connect_to_url(url()) != OK: state.emit("fail"); stop()
func stop() -> void:
	if ws: ws.close(); ws = null
	role = "solo"; open = false; peer = false; code = ""
func send(d: Dictionary) -> void: if peer and open: ws.send(var_to_bytes(d))
func _process(_dt: float) -> void:
	if not ws: return
	ws.poll(); var s := ws.get_ready_state()
	if s == WebSocketPeer.STATE_OPEN:
		if not open: open = true; ws.send_text(JSON.stringify({"t": role, "code": code}))
		while ws and ws.get_available_packet_count() > 0:
			var p := ws.get_packet()
			if ws.was_string_packet():
				var j = JSON.parse_string(p.get_string_from_utf8()); if j == null: continue
				match j.get("t", ""):
					"code": code = j.code; state.emit("code")
					"join": peer = true; state.emit("join")
					"left": peer = false; state.emit("left")
					"err": state.emit("err:" + str(j.get("m", ""))); stop()
			else: var d = bytes_to_var(p); if d is Dictionary: msg.emit(d)
	elif s == WebSocketPeer.STATE_CLOSED:
		var was := open; stop(); state.emit("closed" if was else "fail")
