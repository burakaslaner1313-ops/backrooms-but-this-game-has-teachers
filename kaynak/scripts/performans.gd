extends Node
## Otomatik çözünürlük: ekran kartının kare süresini ölçer, akıcılık bozulursa 3B çözünürlüğü
## kademe kademe düşürür, rahatlayınca geri açar. Yazılar ve menüler hep tam çözünürlükte kalır.

const EN_AZ := 0.5
const TAVAN_H := [720.0, 1080.0, 1440.0, 1800.0]     # kaliteye göre 3B görüntünün en çok satır sayısı
const TAVAN_K := [0.62, 0.8, 1.0, 1.0]

var acik := true
var kalite := 2
var olcek := 1.0
var _t := 0.0
var _top := 0.0
var _n := 0
var _bekle := 2.0
var _iyi := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_viewport().size_changed.connect(func() -> void: _uygula(minf(olcek, _tavan())))


func _tavan() -> float:
	var h := maxf(float(get_window().size.y), 1.0)
	return clampf(minf(TAVAN_K[kalite], TAVAN_H[kalite] / h), 0.35, 1.0)


func ayarla(q: int, oto: bool) -> void:
	q = clampi(q, 0, 3)
	var degisti := q != kalite or oto != acik
	kalite = q
	acik = oto
	if degisti or olcek > _tavan() or not oto:
		_uygula(_tavan())
	else:
		_uygula(olcek)


func _uygula(o: float) -> void:
	olcek = o
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if o < 0.99 and RenderingServer.get_current_rendering_method() == "forward_plus" else Viewport.SCALING_3D_MODE_BILINEAR
	if absf(vp.scaling_3d_scale - o) > 0.005:
		vp.scaling_3d_scale = o
	_bekle = 1.5
	_t = 0.0
	_top = 0.0
	_n = 0


func _process(delta: float) -> void:
	if not acik or get_tree().paused:
		return
	if _bekle > 0.0:
		_bekle -= delta
		return
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if ms <= 0.0:
		return
	_t += delta
	_top += ms
	_n += 1
	if _t < 0.8 or _n < 4:
		return
	var ort := _top / _n
	_t = 0.0
	_top = 0.0
	_n = 0
	var hedef := 10.0 if DisplayServer.screen_get_refresh_rate() > 100.0 and kalite < 3 else 14.5
	if ort > hedef and olcek > EN_AZ:
		_iyi = 0
		# piksel sayısı süreyle orantılı: doğrudan gereken ölçeğe yaklaş
		_uygula(maxf(snappedf(olcek * clampf(sqrt(hedef * 0.9 / ort), 0.7, 0.95), 0.05), EN_AZ))
	elif ort < hedef * 0.62 and olcek < _tavan() - 0.01:
		_iyi += 1
		if _iyi >= 4:          # birkaç saniye boyunca rahat olmalı ki gidip gelmesin
			_iyi = 0
			_uygula(minf(olcek + 0.1, _tavan()))
	else:
		_iyi = 0
