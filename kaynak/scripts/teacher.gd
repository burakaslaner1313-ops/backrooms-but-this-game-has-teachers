extends RefCounted
## Öğretmen canavarlar: insan formunda 3D gövde + her birine özgü, özgün (uydurma) yüz.
## 0 Kimya, 1 Biyoloji, 2 PTU, 3 Beden, 4 İngilizce
## Model yüzü -Z yönüne bakar (Godot'nun "ileri" yönü).

const LESSON_OF := ["kimya", "biyoloji", "ptu", "beden", "ingilizce"]
const NAMES := ["Kimya Öğretmeni", "Biyoloji Öğretmeni", "PTU Öğretmeni", "Beden Öğretmeni", "İngilizce Öğretmeni"]
const COUNT := 5


static func kind_of_lesson(lesson: String) -> int:
	return maxi(LESSON_OF.find(lesson), 0)


const FX := preload("res://scripts/fx.gd")
const BOY := [1.86, 1.82, 2.25, 1.95, 1.8]
static var _model := {}


## Hoca modeli (blender/ogretmenler.py). Yüzü -Z'ye bakar.
static func model(kind: int) -> Node3D:
	kind = posmod(kind, COUNT)
	if not _model.has(kind) or not is_instance_valid(_model[kind]):
		_model[kind] = FX.load_model("res://yok", "ogretmen%d" % kind, BOY[kind])
	var m := (_model[kind] as Node3D).duplicate() as Node3D
	m.visible = true
	return m


static func build(kind: int) -> Dictionary:
	var kok := Node3D.new()
	kok.add_child(model(kind))
	return {"root": kok, "head": null, "arms": [], "legs": []}
