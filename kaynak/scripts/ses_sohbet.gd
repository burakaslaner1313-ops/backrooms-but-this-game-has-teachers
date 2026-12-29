extends Node
## Yakınlık sesli sohbeti: konuşan oyuncunun sesi kendi kuklasından 3B olarak çıkar;
## uzaklaştıkça kısılır, katmanın yankısından geçer. Bağırırsan yaratık da duyar.
## Mikrofon yalnızca çok oyunculuda ve yalnızca konuşurken açılır.

const HIZ := 16000
const PAKET := 640              # 40 ms
const UZAK := 26.0

var main
var konusuyor := false          # mikrofonum açık mı
var seviye := 0.0               # kendi ses seviyem (gösterge için)
var _mik: AudioStreamPlayer
var _yakala: AudioEffectCapture
var _tampon := PackedFloat32Array()
var _faz := 0.0
var _top := 0.0
var _say := 0
var _cal := {}                  # oyuncu -> {p, pb, t}
var _gurultu_t := 0.0
var _izin := false


func acik() -> bool:
	return main.online and main.state == "play" and int(main.cfg["sesli"]) > 0


func _process(delta: float) -> void:
	for id in _cal.keys():
		if not is_instance_valid(_cal[id]["p"]):
			_cal.erase(id)
		else:
			_cal[id]["t"] = maxf(_cal[id]["t"] - delta, 0.0)
	var ist: bool = acik() and not main.chat_open and (int(main.cfg["sesli"]) == 2 or Input.is_action_pressed("konus"))
	if ist and not konusuyor:
		_ac()
	elif not ist and konusuyor:
		_kapat()
	seviye = lerpf(seviye, 0.0, minf(1.0, delta * 6.0))
	if not konusuyor or _yakala == null:
		return
	var n := _yakala.get_frames_available()
	if n > 0:
		besle(_yakala.get_buffer(n), AudioServer.get_mix_rate())
	_gurultu_t -= delta
	if seviye > 0.06 and _gurultu_t <= 0.0:
		_gurultu_t = 0.7
		main._on_player_noise(clampf(6.0 + seviye * 50.0, 6.0, 18.0))


func _ac() -> void:
	if OS.has_feature("android") and not _izin:
		_izin = true
		if not OS.request_permission("RECORD_AUDIO"):
			return
	if _mik == null:
		AudioServer.add_bus()
		var b := AudioServer.bus_count - 1
		AudioServer.set_bus_name(b, "Mikrofon")
		AudioServer.set_bus_mute(b, true)       # kendi sesini duyma
		_yakala = AudioEffectCapture.new()
		_yakala.buffer_length = 0.4
		AudioServer.add_bus_effect(b, _yakala)
		_mik = AudioStreamPlayer.new()
		_mik.stream = AudioStreamMicrophone.new()
		_mik.bus = "Mikrofon"
		add_child(_mik)
	_yakala.clear_buffer()
	_tampon.clear()
	_mik.play()
	konusuyor = true


func _kapat() -> void:
	konusuyor = false
	if _mik != null:
		_mik.stop()


## Ham mikrofon karelerini 16 kHz tek kanala indirir, dolan paketi yollar
func besle(k: PackedVector2Array, oran: float) -> void:
	var adim := HIZ / oran
	for v in k:
		_top += (v.x + v.y) * 0.5
		_say += 1
		_faz += adim
		if _faz >= 1.0:
			_faz -= 1.0
			_tampon.append(_top / _say)
			_top = 0.0
			_say = 0
	while _tampon.size() >= PAKET:
		var p := _tampon.slice(0, PAKET)
		_tampon = _tampon.slice(PAKET)
		var g := 0.0
		for x in p:
			g += x * x
		g = sqrt(g / PAKET)
		seviye = maxf(seviye, g)
		if g < 0.004:
			continue                       # sessizliği yollama
		rpc("_ses", paketle(p))


## 8 bit mu-law
static func paketle(p: PackedFloat32Array) -> PackedByteArray:
	var o := PackedByteArray()
	o.resize(p.size())
	for i in p.size():
		var x := clampf(p[i] * 1.6, -1.0, 1.0)
		o[i] = roundi((signf(x) * log(1.0 + 255.0 * absf(x)) / 5.545177 * 0.5 + 0.5) * 255.0)
	return o


static func coz(b: PackedByteArray) -> PackedVector2Array:
	var o := PackedVector2Array()
	o.resize(b.size())
	for i in b.size():
		var y := b[i] / 255.0 * 2.0 - 1.0
		var x := signf(y) * (pow(256.0, absf(y)) - 1.0) / 255.0
		if absf(x) < 0.0003:
			x = 0.0
		o[i] = Vector2(x, x)
	return o


@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _ses(b: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not acik() or b.size() > PAKET or not main.puppets.has(id):
		return
	if not _cal.has(id):
		var p := AudioStreamPlayer3D.new()
		var g := AudioStreamGenerator.new()
		g.mix_rate = HIZ
		g.buffer_length = 0.4
		p.stream = g
		p.bus = "Dunya"
		p.unit_size = 5.0
		p.max_distance = UZAK
		p.position.y = 1.6
		main.puppets[id].add_child(p)
		p.play()
		_cal[id] = {"p": p, "pb": p.get_stream_playback(), "t": 0.0}
	var c: Dictionary = _cal[id]
	var k := coz(b)
	if c["pb"].can_push_buffer(k.size()):
		c["pb"].push_buffer(k)
	c["t"] = 0.35


func konusan(id: int) -> bool:
	return _cal.has(id) and _cal[id]["t"] > 0.0
