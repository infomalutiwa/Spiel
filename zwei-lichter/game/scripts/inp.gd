class_name Inp
# one input state for keyboard, mouse, gamepad and touch
var move := Vector2.ZERO; var _d := {}; var _h := {}; var tmove := Vector2.ZERO; var td := {}; var lat := {}  # taps shorter than one frame
const K := {"dash": [KEY_SHIFT, KEY_CTRL], "jump": [KEY_SPACE], "skill": [KEY_Q], "ult": [KEY_R], "band": [KEY_F], "use": [KEY_E], "potion": [KEY_X], "sprint": [KEY_ALT, KEY_CAPSLOCK], "down": [KEY_C], "map": [KEY_M], "bag": [KEY_TAB, KEY_I], "build": [KEY_B], "emote": [KEY_T], "esc": [KEY_ESCAPE], "attack": [KEY_J]}
const J := {"attack": JOY_BUTTON_X, "jump": JOY_BUTTON_A, "dash": JOY_BUTTON_B, "use": JOY_BUTTON_Y, "band": JOY_BUTTON_LEFT_SHOULDER, "skill": JOY_BUTTON_RIGHT_SHOULDER, "sprint": JOY_BUTTON_LEFT_STICK, "bag": JOY_BUTTON_START, "map": JOY_BUTTON_BACK, "potion": JOY_BUTTON_DPAD_UP, "emote": JOY_BUTTON_DPAD_DOWN}
static func setup() -> void:
	for a in K:
		InputMap.add_action(a); for k in K[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		if J.has(a): var j := InputEventJoypadButton.new(); j.button_index = J[a]; InputMap.action_add_event(a, j)
	var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_LEFT; InputMap.action_add_event("attack", m); var m2 := InputEventMouseButton.new(); m2.button_index = MOUSE_BUTTON_RIGHT; InputMap.action_add_event("dash", m2)
	var t := InputEventJoypadMotion.new(); t.axis = JOY_AXIS_TRIGGER_RIGHT; t.axis_value = 1; InputMap.action_add_event("ult", t)
func poll(mouse_ok: bool) -> void:
	var v := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)); if j.length() > .2: v += j
	move = (v + tmove).limit_length(1); _h.clear()
	for a in K:
		var on = Input.is_action_pressed(a) and (mouse_ok or a not in ["attack", "dash"] or not (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))) or td.get(a, false) or lat.has(a) or (Input.is_action_just_pressed(a) and mouse_ok)
		if on and not _d.get(a, false): _h[a] = true
		_d[a] = on
	lat.clear()
func hit(a: String) -> bool: return _h.has(a)
func down(a: String) -> bool: return _d.get(a, false)
func press(a: String) -> void: _h[a] = true
