class_name Aud extends Node
# sound effects and music that follows the situation
var lp := Vector3.ZERO; var pool: Array = []; var pi_ := 0; var last := {}; var mus: Array = []; var cur := ""; var st := {}
func _ready() -> void:
	for i in 14: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for i in 2: var p := AudioStreamPlayer.new(); p.volume_db = -80; add_child(p); mus.append(p)
func _s(n: String) -> AudioStream:
	if not st.has(n): var f := "res://assets/audio/%s.ogg" % n; st[n] = load(f) if ResourceLoader.exists(f) else null
	return st[n]
func play(n: String, p := Vector3.INF, pitch := 1.0) -> void:
	var now := Time.get_ticks_msec(); if now - last.get(n, -999) < 45: return
	last[n] = now; var s := _s(n); if not s: return
	var v: float = Game.I.sv.opt.vol * {"step": .22, "swing": .35, "coin": .3, "hit": .55, "shot": .4, "land": .4, "click": .4, "alert": .3, "bow": .45}.get(n, .7)
	if p != Vector3.INF:
		var d := p.distance_to(lp); if d > 45: return
		v *= clampf(1.25 - d / 38.0, .05, 1)
	if v < .01: return
	var a: AudioStreamPlayer = pool[pi_]; pi_ = (pi_ + 1) % pool.size(); a.stream = s; a.pitch_scale = pitch; a.volume_db = linear_to_db(v); a.play()
func mood(b: int, fight: bool, boss: bool) -> void:
	var t = "m_boss" if boss else "m_fight" if fight else "m_home" if b < 0 else ["m_day", "m_cold", "m_dark", "m_home", "m_day", "m_day", "m_dark", "m_day", "m_cold", "m_dark"][b]
	if t == cur: return
	cur = t; mus.reverse(); var s := _s(t); if s is AudioStreamOggVorbis: s.loop = true
	mus[0].stream = s; mus[0].volume_db = -50; mus[0].play()
func _process(dt: float) -> void:
	for i in 2: var g: float = db_to_linear(mus[i].volume_db); g = move_toward(g, Game.I.sv.opt.mus * .55 if i == 0 else 0.0, dt * .4); mus[i].volume_db = linear_to_db(maxf(g, .0001)); if i == 1 and g < .001 and mus[i].playing: mus[i].stop()
