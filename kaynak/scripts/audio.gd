extends Node
## Ortam sesleri gerçek zamanlı sentezlenir (vızıltı, adım, drone, kalp, sting, işeme).
## Osuruk, yorgun nefes ve "ohh" sesleri kayıttan çalınır: oyun klasöründeki
## "sesler" klasörüne osuruk/nefes/oh adlı .ogg/.wav/.mp3 koyarsan onlar kullanılır.

const RATE := 22050.0

var drone_vol := 0.0
var heart_rate := 0.0
var hum_vol := 0.022

var _player: AudioStreamPlayer
var _pb: AudioStreamGeneratorPlayback
var _step_env := 0.0
var _step_ph := 0.0
var _step_f := 80.0
var _step_pow := 0.6
var _scuff_env := 0.0
var _scuff_lp := 0.0
var _scuff_lp2 := 0.0
var _step_left := false
var quake_vol := 0.0
var _scr_t := -1.0
var _scr_ph := 0.0
var _sting_env := 0.0
var _sting_t := 0.0
var efekt := 1.0
var breath_level := 0.0     # 0..1 yorgunluk nefesi

# Fısıltı / kağıt hışırtısı
var _wh_t := -1.0
var _wh_len := 1.8
var _wh_lp := 0.0
var _wh_bp := 0.0
var _pp_t := -1.0

# Final ezgisi (yumuşak piyano benzeri, yankılı)
var _mel_on := false
var _mel_ev: Array = []
var _mel_idx := 0
var _mel_clock := 0.0
var _mel_end := 0.0
var _mel_next := 0
var _vf := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _vph := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _vt := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _va := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _echo := PackedFloat32Array()
var _echo_i := 0
var _breath_cur := 0.0
var _fart_streams: Array = []
var _fart_players: Array = []
var _fart_next := 0
var _breath_player: AudioStreamPlayer
var _oh_player: AudioStreamPlayer


const YANKI := {1: [.35, .7, .10], 2: [.85, .35, .28], 3: [.6, .2, .28], 4: [.35, .8, .09], 5: [.4, .9, .1], 6: [.92, .1, .4], 7: [.95, .4, .32], 8: [.6, .4, .2], 9: [.8, .9, .3], 10: [.7, .6, .24]}
var _yanki: AudioEffectReverb
var _bogu: AudioEffectLowPassFilter


## Dünya sesleri ayrı kanaldan geçer: her katmanın kendi yankısı, dolabın içinde boğuk ses
func _kanal_kur() -> void:
	if AudioServer.get_bus_index("Dunya") < 0:
		AudioServer.add_bus()
		var n := AudioServer.bus_count - 1
		AudioServer.set_bus_name(n, "Dunya")
		AudioServer.set_bus_send(n, "Master")
		AudioServer.add_bus_effect(n, AudioEffectReverb.new())
		AudioServer.add_bus_effect(n, AudioEffectLowPassFilter.new())
	var i := AudioServer.get_bus_index("Dunya")
	_yanki = AudioServer.get_bus_effect(i, 0)
	_bogu = AudioServer.get_bus_effect(i, 1)
	_bogu.cutoff_hz = 20000.0


func mekan(tema: int) -> void:
	var y: Array = YANKI.get(tema, YANKI[1])
	_yanki.room_size = y[0]
	_yanki.damping = y[1]
	_yanki.wet = y[2]
	_yanki.dry = 1.0
	_yanki.hipass = 0.15


func bogukluk(on: bool, delta: float) -> void:
	_bogu.cutoff_hz = move_toward(_bogu.cutoff_hz, 900.0 if on else 20000.0, delta * 60000.0)


func dongu_al(ad: String) -> AudioStream:
	var k := "_d_" + ad
	if not _ornekler.has(k):
		_ornekler[k] = _load_pcm("res://sounds/%s.pcm" % ad, true)
	return _ornekler[k]


func _ready() -> void:
	_kanal_kur()
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.12
	_player.stream = gen
	add_child(_player)
	_player.play()
	_pb = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	_setup_samples()


## Kayıtlı sesleri yükle: önce kullanıcının "sesler" klasörü, yoksa oyunun kendi sesleri.
func _setup_samples() -> void:
	var user_dir := ""
	if OS.has_feature("editor"):
		user_dir = ProjectSettings.globalize_path("res://").path_join("sesler")
	else:
		user_dir = (OS.get_user_data_dir() if OS.has_feature("mobile") else OS.get_executable_path().get_base_dir()).path_join("sesler")
	DirAccess.make_dir_recursive_absolute(user_dir)

	var uf := _load_user(user_dir, "osuruk")
	if uf != null:
		_fart_streams.append(uf)
	else:
		for n in ["fart1", "fart2", "fart3", "gaz1", "gaz2", "gaz3", "gaz4"]:
			var st := _load_pcm("res://sounds/%s.pcm" % n, false)
			if st != null:
				_fart_streams.append(st)
	for k in 3:
		var p := AudioStreamPlayer.new()
		p.volume_db = -2.0
		add_child(p)
		_fart_players.append(p)

	_breath_player = AudioStreamPlayer.new()
	var ub := _load_user(user_dir, "nefes")
	if ub != null:
		_set_loop(ub)
		_breath_player.stream = ub
	else:
		_breath_player.stream = _load_pcm("res://sounds/breath.pcm", true)
	_breath_player.volume_db = -80.0
	add_child(_breath_player)

	_oh_player = AudioStreamPlayer.new()
	var uo := _load_user(user_dir, "oh")
	_oh_player.stream = uo if uo != null else _load_pcm("res://sounds/oh.pcm", false)
	add_child(_oh_player)


func _load_pcm(path: String, loop: bool) -> AudioStreamWAV:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = 32000
	st.stereo = false
	st.data = bytes
	if loop:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = bytes.size() / 2
	return st


func _load_user(dir: String, base: String) -> AudioStream:
	for ext in ["ogg", "wav", "mp3"]:
		var path := dir.path_join(base + "." + ext)
		if not FileAccess.file_exists(path):
			continue
		if ext == "ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		elif ext == "wav":
			return AudioStreamWAV.load_from_file(path)
		else:
			var mp := AudioStreamMP3.new()
			mp.data = FileAccess.get_file_as_bytes(path)
			return mp
	return null


func _set_loop(st) -> void:
	if st is AudioStreamOggVorbis:
		st.loop = true
	elif st is AudioStreamMP3:
		st.loop = true
	elif st is AudioStreamWAV:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		var ch := 2 if st.stereo else 1
		var bps := 2 if st.format == AudioStreamWAV.FORMAT_16_BITS else 1
		st.loop_end = st.data.size() / (ch * bps)


## İşedikten sonra "ohh"
func oh() -> void:
	if _oh_player != null and _oh_player.stream != null:
		_oh_player.pitch_scale = randf_range(0.95, 1.05)
		_oh_player.play()


## Uzaktan gelen fısıltı benzeri ses
func whisper() -> void:
	_wh_t = 0.0
	_wh_len = randf_range(1.4, 2.2)


## Kağıt hışırtısı (günlük sayfası alınca)
func paper() -> void:
	_pp_t = 0.0


## Jenerik ezgisi: La minör, yavaş ve hüzünlü.
func play_melody() -> void:
	var beat := 0.78
	# [vuruş, midi nota, şiddet]
	var notes := [
		[0, 45, 0.7], [0, 57, 0.8], [1, 60, 0.7], [2, 64, 0.75], [3, 69, 0.8],
		[4, 43, 0.7], [4, 67, 0.8], [5, 64, 0.7], [6, 62, 0.7], [7, 64, 0.75],
		[8, 41, 0.7], [8, 65, 0.8], [9, 64, 0.7], [10, 62, 0.7], [11, 60, 0.75],
		[12, 40, 0.7], [12, 59, 0.8], [13, 60, 0.7], [14, 59, 0.7], [15, 56, 0.7],
		[16, 45, 0.7], [16, 57, 0.8], [17.5, 64, 0.75], [19, 69, 0.85],
		[20, 41, 0.7], [20, 65, 0.8], [21, 69, 0.75], [22, 72, 0.85], [23, 71, 0.75],
		[24, 48, 0.7], [24, 72, 0.85], [25, 67, 0.75], [26, 64, 0.75], [27, 60, 0.7],
		[28, 40, 0.7], [28, 64, 0.8], [29, 62, 0.7], [30, 59, 0.7], [31.5, 57, 0.85], [31.5, 45, 0.6],
		[34, 57, 0.5], [34, 60, 0.45], [34, 64, 0.45], [34, 45, 0.5],
	]
	_mel_ev.clear()
	for n in notes:
		var f := 440.0 * pow(2.0, (float(n[1]) - 69.0) / 12.0)
		_mel_ev.append([float(n[0]) * beat, f, float(n[2])])
	_mel_idx = 0
	_mel_clock = 0.0
	_mel_end = 34.0 * beat + 6.0
	_mel_next = 0
	for v in 5:
		_vf[v] = 0.0
	if _echo.size() == 0:
		_echo.resize(int(RATE * 0.33))
	_echo.fill(0.0)
	_mel_on = true


func stop_melody() -> void:
	_mel_on = false
	for v in 5:
		_vf[v] = 0.0


func reset() -> void:
	drone_vol = 0.0
	heart_rate = 0.0
	hum_vol = 0.022
	breath_level = 0.0
	_wh_t = -1.0
	radyo(0.0)


func fart(gain: float = 0.35) -> void:
	if _fart_streams.is_empty() or _fart_players.is_empty():
		return
	var p: AudioStreamPlayer = _fart_players[_fart_next % _fart_players.size()]
	_fart_next += 1
	p.stream = _fart_streams[randi() % _fart_streams.size()]
	p.pitch_scale = randf_range(0.85, 1.15)
	p.volume_db = linear_to_db(clampf(gain / 0.4 * efekt, 0.01, 1.4))
	p.play()


## Ayak sesi: alçak "tok" topuk vuruşu + halı/zemin sürtünmesi. Koşarken daha sert.
func step(power: float = 0.6) -> void:
	if _ornek("adim_" + zemin + "0") != null:
		cal("adim_%s%d" % [zemin, randi() % 3], linear_to_db(clampf(power, 0.15, 1.2)) - 5.0, randf_range(0.92, 1.08))
		return
	_step_pow = clampf(power, 0.2, 1.2)
	_step_env = 1.0
	_scuff_env = 1.0
	_step_ph = 0.0
	_step_left = not _step_left
	_step_f = randf_range(70.0, 90.0) * (1.08 if _step_left else 0.94)


## Jumpscare çığlığı
func scream() -> void:
	cal("ciglik", 2.0)


var zemin := "hali"
var _ornekler := {}
var _havuz: Array = []
var _hi := 0
var _radyo_p: AudioStreamPlayer
var _ugultu_p: AudioStreamPlayer


func _ornek(ad: String) -> AudioStreamWAV:
	if not _ornekler.has(ad):
		_ornekler[ad] = _load_pcm("res://sounds/%s.pcm" % ad, ad in ["radyo", "ugultu"])
	return _ornekler[ad]


## Kayıtlı efekt (konumsuz)
func cal(ad: String, db: float = 0.0, perde: float = 1.0) -> void:
	var s := _ornek(ad)
	if s == null:
		return
	if _havuz.is_empty():
		for i in 10:
			var p := AudioStreamPlayer.new()
			p.bus = "Dunya"
			add_child(p)
			_havuz.append(p)
	var pl: AudioStreamPlayer = _havuz[_hi % _havuz.size()]
	_hi += 1
	pl.stream = s
	pl.volume_db = db + linear_to_db(maxf(efekt, 0.001))
	pl.pitch_scale = perde
	pl.play()


## Kayıtlı efekt (dünyada bir noktadan)
func cal3d(ad: String, pos: Vector3, ebeveyn: Node, db: float = 0.0, perde: float = 1.0) -> void:
	var s := _ornek(ad)
	if s == null or ebeveyn == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = "Dunya"
	p.stream = s
	p.volume_db = db + linear_to_db(maxf(efekt, 0.001))
	p.pitch_scale = perde * randf_range(0.96, 1.04)
	p.unit_size = 5.0
	p.max_distance = 45.0
	p.attenuation_filter_cutoff_hz = 7000.0
	ebeveyn.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()


func radyo(v: float) -> void:
	if _radyo_p == null:
		_radyo_p = AudioStreamPlayer.new()
		_radyo_p.stream = _ornek("radyo")
		add_child(_radyo_p)
	if v > 0.01 and not _radyo_p.playing:
		_radyo_p.play()
	elif v <= 0.01 and _radyo_p.playing:
		_radyo_p.stop()
	_radyo_p.volume_db = linear_to_db(maxf(v, 0.001)) - 6.0


func ugultu(v: float) -> void:
	if _ugultu_p == null:
		_ugultu_p = AudioStreamPlayer.new()
		_ugultu_p.stream = _ornek("ugultu")
		add_child(_ugultu_p)
		_ugultu_p.play()
	_ugultu_p.volume_db = linear_to_db(maxf(v, 0.0001))


func sting() -> void:
	_sting_env = 1.0
	_sting_t = 0.0


var _dongu := {}
var _kalp_t := 0.0
var kovala := 0.0            # >0: kovalamaca müziği (saniye, sürekli tazelenir)


## Vızıltı, alçak uğultu ve gürleme hazır kayıttan döner; burada yalnızca ses düzeyi yürür
func _ortam(delta: float) -> void:
	kovala = maxf(kovala - delta, 0.0)
	for d in [["vizilti", hum_vol * 1.6, 0.4], ["ugultu_alcak", drone_vol * 1.2, 0.5], ["gurleme", quake_vol * 0.9, 1.5], ["kovalama", 0.55 if kovala > 0.0 else 0.0, 0.9 if kovala > 0.0 else 0.22]]:
		if not _dongu.has(d[0]):
			var p := AudioStreamPlayer.new()
			p.stream = _load_pcm("res://sounds/%s.pcm" % d[0], true)
			add_child(p)
			_dongu[d[0]] = [p, 0.0]
		var o: Array = _dongu[d[0]]
		o[1] = move_toward(o[1], d[1], delta * d[2])
		var pl: AudioStreamPlayer = o[0]
		if o[1] > 0.001:
			if not pl.playing:
				pl.play(randf() * 2.0)
			pl.volume_db = linear_to_db(o[1])
		elif pl.playing:
			pl.stop()
	if heart_rate > 0.0:
		_kalp_t += delta
		if _kalp_t > 1.0 / heart_rate:
			_kalp_t = 0.0
			cal("kalp", -4.0)


func _process(delta: float) -> void:
	# Yorgunluk nefesi (yumuşak geçişli)
	if _breath_player != null and _breath_player.stream != null:
		_breath_cur = move_toward(_breath_cur, breath_level, delta * 0.8)
		if _breath_cur > 0.01:
			if not _breath_player.playing:
				_breath_player.play()
			_breath_player.volume_db = linear_to_db(_breath_cur * 0.9)
			_breath_player.pitch_scale = 0.95 + _breath_cur * 0.12
		elif _breath_player.playing:
			_breath_player.stop()
	_ortam(delta)
	# anlık sentez yalnızca bir şey çalarken çalışır
	if _pb == null or not (_mel_on or _step_env > 0.001 or _scuff_env > 0.001 or _scr_t >= 0.0 or _sting_env > 0.001 or _wh_t >= 0.0 or _pp_t >= 0.0):
		return
	var n := _pb.get_frames_available()
	if n <= 0:
		return
	var buf := PackedVector2Array()
	buf.resize(n)
	var inv := 1.0 / RATE
	for i in n:
		var s := 0.0
		# Adim
		if _step_env > 0.001:
			_step_ph += TAU * _step_f * inv
			s += sin(_step_ph) * _step_env * 0.42 * _step_pow
			_step_env *= 0.9965
		if _scuff_env > 0.001:
			var sn := randf() - 0.5
			_scuff_lp += (sn - _scuff_lp) * 0.35
			_scuff_lp2 += (_scuff_lp - _scuff_lp2) * 0.35
			s += (_scuff_lp - _scuff_lp2) * _scuff_env * 0.55 * _step_pow
			_scuff_env *= 0.9982
		# Çığlık
		if _scr_t >= 0.0:
			_scr_t += inv
			if _scr_t > 0.9:
				_scr_t = -1.0
			else:
				var f := 900.0 - _scr_t * 500.0 + sin(_scr_t * 60.0) * 60.0
				_scr_ph = fmod(_scr_ph + TAU * f * inv, TAU)
				var saw := (_scr_ph / PI) - 1.0
				var env := minf(_scr_t * 40.0, 1.0) * (1.0 - _scr_t / 0.9)
				s += (saw * 0.55 + (randf() - 0.5) * 0.6) * env * 0.5
		# Sting
		if _sting_env > 0.001:
			_sting_t += inv
			s += (sin(_sting_t * TAU * 740.0) + sin(_sting_t * TAU * 783.0) + 0.5 * sin(_sting_t * TAU * 1110.0)) * _sting_env * 0.16
			_sting_env *= 0.99985
		# Fısıltı
		if _wh_t >= 0.0:
			_wh_t += inv
			if _wh_t > _wh_len:
				_wh_t = -1.0
			else:
				var syl := 0.5 + 0.5 * sin(_wh_t * TAU * 4.3 + sin(_wh_t * 7.0))
				var wenv := sin(PI * _wh_t / _wh_len)
				var wn := randf() - 0.5
				_wh_lp = _wh_lp * 0.7 + wn * 0.3
				_wh_bp = _wh_bp * 0.82 + (wn - _wh_lp) * 0.18
				s += _wh_bp * syl * syl * wenv * 0.9
		# Kağıt hışırtısı
		if _pp_t >= 0.0:
			_pp_t += inv
			if _pp_t > 0.35:
				_pp_t = -1.0
			else:
				var crinkle := 1.0 if randf() < 0.25 else 0.3
				s += (randf() - 0.5) * crinkle * (1.0 - _pp_t / 0.35) * 0.35
		# Final ezgisi
		if _mel_on:
			_mel_clock += inv
			while _mel_idx < _mel_ev.size() and _mel_clock >= float(_mel_ev[_mel_idx][0]):
				var vi := _mel_next % 5
				_vf[vi] = float(_mel_ev[_mel_idx][1])
				_va[vi] = float(_mel_ev[_mel_idx][2])
				_vph[vi] = 0.0
				_vt[vi] = 0.0
				_mel_next += 1
				_mel_idx += 1
			var m := 0.0
			for v in 5:
				if _vf[v] > 0.0:
					_vt[v] += inv
					_vph[v] = fmod(_vph[v] + TAU * _vf[v] * inv, TAU)
					var venv := minf(_vt[v] * 150.0, 1.0) * exp(-_vt[v] * 1.3)
					m += (sin(_vph[v]) * 0.62 + sin(_vph[v] * 2.0) * 0.2 + sin(_vph[v] * 3.0) * 0.07) * venv * _va[v]
					if _vt[v] > 6.0:
						_vf[v] = 0.0
			var ec := _echo[_echo_i]
			var dry := m * 0.2
			s += dry + ec * 0.5
			_echo[_echo_i] = dry + ec * 0.45
			_echo_i = (_echo_i + 1) % _echo.size()
			if _mel_idx >= _mel_ev.size() and _mel_clock > _mel_end:
				_mel_on = false
		s = clampf(s, -1.0, 1.0)
		buf[i] = Vector2(s, s)
	_pb.push_buffer(buf)
