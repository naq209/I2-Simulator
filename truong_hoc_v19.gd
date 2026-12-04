extends Node3D
# >>> BẢN 19: cận chiến, không bao cát <<<
# Mô hình low-poly trường THPT Tây Hồ - Godot 4
# Gắn script này vào một Node3D trống rồi nhấn F6.
# Điều khiển: W A S D đi, Q/E xuống/lên, Shift chạy nhanh,
# giữ chuột phải để xoay; phím 1/2/3 đổi góc nhìn; G xuất file .glb
# Đơn vị: mét. Cổng ở gốc toạ độ, đi vào trường là hướng -Z.

const TRANG := Color(0.92, 0.92, 0.89)
const XAM := Color(0.45, 0.46, 0.47)
const TOI := Color(0.16, 0.18, 0.2)
const KINH := Color(0.22, 0.38, 0.45)
const GACH := Color(0.58, 0.36, 0.27)
const DA := Color(0.82, 0.74, 0.57)
const XANH := Color(0.2, 0.4, 0.16)
const CO := Color(0.28, 0.5, 0.2)
const SAN := Color(0.72, 0.66, 0.54)
const DUONG := Color(0.2, 0.2, 0.22)
const DO := Color(0.8, 0.08, 0.06)
const CHU_XANH := Color(0.08, 0.08, 0.3)
const INOX := Color(0.68, 0.7, 0.72)

var _mats := {}
var _cam: Camera3D
var _yaw := 0.0
var _pitch := 0.0
var _rng := RandomNumberGenerator.new()
var _di := Vector3.ZERO  # bay lên / xuống
var _lop: CanvasLayer
var _num: Panel
var _can := Vector2.ZERO  # cần điều khiển
var _tam_can := Vector2.ZERO
var _ban_kinh := 100.0
var _ngon_di := -1  # ngón tay đang giữ cần
var _bay := false  # false = đi bộ, true = bay
var _vy := 0.0  # vận tốc rơi / nhảy
var _tam_nhay := Vector2.ZERO
const CAO_MAT := 1.7

# ===== VỊ TRÍ CÔNG TRÌNH (x: trái/phải, z: càng âm càng xa cổng) =====
const VI_TRI_TOA_A := Vector3(-29, 0, -20)
const VI_TRI_TOA_B := Vector3(-29, 0, -47)
const VI_TRI_TOA_C := Vector3(-29, 0, -74)
const VI_TRI_HIEU_BO := Vector3(23, 0, -60.8)
const VI_TRI_THE_CHAT := Vector3(-6, 0, -114)
const VI_TRI_SAN_BONG := Vector3(-48, 0, -114)
const VI_TRI_BONG_RO := Vector3(26, 0, -13)  # cạnh toà hiệu bộ, giáp hàng rào cổng
const VI_TRI_LAN_XE := Vector3(35, 0, -61)  # sau lưng toà hiệu bộ
const XANH_BIEN := Color(0.45, 0.73, 0.86)
const SAN_RO := Color(0.36, 0.52, 0.66)
var san_bong_ro: Node3D
var lan_xe: Node3D
const VI_TRI_NHAN_VAT := Vector3(4.3, 0, -3.8)  # trong sân, gần bốt bảo vệ
const DA_NGUOI := Color(0.88, 0.66, 0.55)
var nhan_vat: Node3D
const DIEM_DI_BO := Vector3(-3.0, 0, -3.8)  # nhân vật đi từ VI_TRI_NHAN_VAT tới đây
const TOC_DO_NHAN_VAT := 1.1
var _chan: Array[Node3D] = []  # khớp hông trái, phải
var _tay: Array[Node3D] = []  # khớp vai: [0] tay phải, [1] tay trái của nhân vật
var _va_cham_nv := -1

# ===== CẬN CHIẾN (nhân vật miễn nhiễm, tự cất tay khi đứng gần) =====
var _can_chien := false
var _nam_dam: Array[Node3D] = []  # [0] tay phải, [1] tay trái
var _luot_dam := 0  # tay sẽ đấm ở lần bấm tiếp theo
var _tay_dang_dam := -1
var _gio_dam := 0.0
var _tam_dam := Vector2.ZERO
var _ve_nut_dam: Array[Control] = []
const GIAY_DAM := 0.25
var _dich_den := DIEM_DI_BO
var _cho := 2.0  # thời gian đứng nghỉ
var _nhip := 0.0
var _khuyu: Array[Node3D] = []  # khớp khuỷu tay
var _dang_gan := false
var _gio_chao := 0.0  # thời gian từ lúc bắt đầu chào
const SO_LAN_CHAO := 6
const GIAY_MOI_LAN := 0.7  # một lần = đưa lên rồi đưa xuống
const GIAY_NGHI := 0.7  # nghỉ giữa 3 lần đầu và 3 lần sau

# Tên từng công trình, ví dụ ẩn toà A: toa_a.visible = false
var cong_truong: Node3D
var hang_rao: Node3D
var toa_a: Node3D
var toa_b: Node3D
var toa_c: Node3D
var cau_ab: Node3D
var cau_bc: Node3D
var toa_hieu_bo: Node3D
var nha_the_chat: Node3D
var san_bong: Node3D
var cay_xanh: Node3D
var _cha: Node3D  # nhóm đang được dựng
const BAN_KINH_NGUOI := 0.35
const BUOC_CAO := 0.35  # bậc thấp hơn mức này thì tự bước lên
var _mat_gach: StandardMaterial3D
var _hop_ran: Array[AABB] = []  # vật cản hình hộp
var _tru_ran: Array[Vector4] = []  # vật cản tròn: x, z, bán kính, chiều cao


func _ready() -> void:
	_cha = self
	_rng.seed = 7
	_moi_truong()
	_mat_dat()
	# ===== CÁC CÔNG TRÌNH (muốn đổi vị trí thì sửa VI_TRI ở đầu file) =====
	cong_truong = _nhom("CongTruong")
	_cong_truong()
	_tuong_bien_hieu()
	hang_rao = _nhom("HangRao")
	_hang_rao()
	toa_a = _nhom("ToaA")  # giảng dạy, dưới cùng (gần cổng)
	_toa_giang_day(VI_TRI_TOA_A)
	toa_b = _nhom("ToaB")  # giảng dạy, ở giữa
	_toa_giang_day(VI_TRI_TOA_B)
	toa_c = _nhom("ToaC")  # giảng dạy, trên cùng
	_toa_giang_day(VI_TRI_TOA_C)
	cau_ab = _nhom("CauNoiAB")
	_cau_noi(_giua_hai_toa(VI_TRI_TOA_A, VI_TRI_TOA_B))
	cau_bc = _nhom("CauNoiBC")
	_cau_noi(_giua_hai_toa(VI_TRI_TOA_B, VI_TRI_TOA_C))
	toa_hieu_bo = _nhom("ToaHieuBo")  # bên phải
	_toa_hieu_bo(VI_TRI_HIEU_BO)
	nha_the_chat = _nhom("NhaTheChat")  # phía trên
	_nha_the_chat(VI_TRI_THE_CHAT)
	san_bong = _nhom("SanBong")
	_san_bong(VI_TRI_SAN_BONG)
	san_bong_ro = _nhom("SanBongRo")
	_san_bong_ro(VI_TRI_BONG_RO)
	lan_xe = _nhom("LanXe")
	_lan_xe(VI_TRI_LAN_XE)
	nhan_vat = _nhom("NhanVat")
	var so_hop := _hop_ran.size()
	_nhan_vat(Vector3.ZERO)  # dựng quanh gốc nhóm để di chuyển được cả người
	_hop_ran.resize(so_hop)  # bỏ va chạm cố định của các mảnh thân người
	nhan_vat.position = VI_TRI_NHAN_VAT
	_va_cham_nv = _tru_ran.size()
	_tru_ran.append(Vector4(VI_TRI_NHAN_VAT.x, VI_TRI_NHAN_VAT.z, 0.3, 1.78))

	cay_xanh = _nhom("CayXanh")
	_cay_xanh()
	_cam = Camera3D.new()
	_cam.far = 800.0
	add_child(_cam)
	_dung_hai_tay()
	var man_hinh := get_viewport().get_visible_rect().size
	if man_hinh.y > man_hinh.x:  # điện thoại cầm dọc
		_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_goc_nhin(1)
	_tao_nut()
	get_viewport().size_changed.connect(_tao_nut)


# ---------- Nút cảm ứng cho điện thoại ----------

func _tao_nut() -> void:
	if _lop != null:
		_lop.queue_free()
	_di = Vector3.ZERO
	_can = Vector2.ZERO
	_ngon_di = -1
	_lop = CanvasLayer.new()
	_lop.layer = 10
	add_child(_lop)
	var man_hinh := get_viewport().get_visible_rect().size
	var co := minf(man_hinh.x, man_hinh.y) / 6.0
	# Ba nút đổi góc nhìn
	var ten := ["Cổng", "Trên cao", "Trong sân"]
	for i in 3:
		var n := _nut(_lop, ten[i], Vector2(co * 0.2 + i * co * 1.7, co * 0.2), Vector2(co * 1.6, co * 0.7), co)
		n.pressed.connect(_goc_nhin.bind(i + 1))
	# Cần điều khiển góc dưới trái
	_ban_kinh = co
	_tam_can = Vector2(co * 1.4, man_hinh.y - co * 1.4)
	_tron(_tam_can, co, Color(1, 1, 1, 0.25))
	_num = _tron(_tam_can, co * 0.45, Color(1, 1, 1, 0.7))
	# Nút bay lên / hạ xuống góc dưới phải
	var cao := {"Lên": 1.0, "Xuống": -1.0}
	var hang := 0
	for k in cao:
		var n := _nut(_lop, k, Vector2(man_hinh.x - co * 1.6, man_hinh.y - co * 2.0 + hang * co * 0.9), Vector2(co * 1.4, co * 0.8), co)
		n.button_down.connect(_bat_bay.bind(cao[k]))
		n.button_up.connect(func(): _di = Vector3.ZERO)
		hang += 1

	# Nút đi bộ trở lại sau khi bay
	var di_bo := _nut(_lop, "Đi bộ", Vector2(co * 0.2, co * 1.0), Vector2(co * 1.6, co * 0.7), co)
	di_bo.pressed.connect(func(): _bay = false)
	var xem := _nut(_lop, "Nhân vật", Vector2(co * 1.9, co * 1.0), Vector2(co * 1.6, co * 0.7), co)
	xem.pressed.connect(_goc_nhin.bind(4))
	var chu_cc := "Cất tay" if _can_chien else "Sử dụng cận chiến"
	var cc := _nut(_lop, chu_cc, Vector2(co * 3.6, co * 1.0), Vector2(co * 2.35, co * 0.7), co * 0.8)
	cc.pressed.connect(_doi_can_chien.bind(cc))
	_tam_dam = Vector2(man_hinh.x - co * 2.6, man_hinh.y - co * 2.7)
	_ve_nut_dam = [_tron(_tam_dam, co * 0.7, Color(0.95, 0.55, 0.05, 0.85)), _nhan("ĐẤM", _tam_dam, co * 0.3)]
	for o in _ve_nut_dam:
		o.visible = _can_chien
	# Nút nhảy (tròn, bấm được khi ngón khác đang giữ cần)
	_tam_nhay = Vector2(man_hinh.x - co * 2.6, man_hinh.y - co * 1.1)
	_tron(_tam_nhay, co * 0.7, Color(0.9, 0.2, 0.15, 0.8))
	_nhan("NHẢY", _tam_nhay, co * 0.3)
	_nhan("BẢN 19", Vector2(man_hinh.x / 2.0, co * 0.4), co * 0.3)


func _bat_bay(chieu: float) -> void:
	_bay = true
	_di = Vector3(0, chieu, 0)


func _nhan(chu: String, tam: Vector2, co_chu: float) -> Label:
	var l := Label.new()
	l.text = chu
	l.add_theme_font_size_override("font_size", int(co_chu))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(co_chu * 6.0, co_chu * 2.0)
	l.position = tam - l.size / 2.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lop.add_child(l)
	return l


func _nhay() -> void:
	if not _bay and _vy == 0.0:  # đang đứng trên mặt đất hoặc đồ vật
		_vy = 7.0


func _tron(tam: Vector2, r: float, mau: Color) -> Panel:
	var kieu := StyleBoxFlat.new()
	kieu.bg_color = mau
	kieu.set_corner_radius_all(int(r))
	var o := Panel.new()
	o.add_theme_stylebox_override("panel", kieu)
	o.position = tam - Vector2(r, r)
	o.size = Vector2(r, r) * 2.0
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lop.add_child(o)
	return o


func _keo_can(vi_tri: Vector2) -> void:
	_can = ((vi_tri - _tam_can) / _ban_kinh).limit_length(1.0)
	_num.position = _tam_can + _can * _ban_kinh - _num.size / 2.0


func _nut(lop: CanvasLayer, chu: String, vi_tri: Vector2, kich_co: Vector2, co: float) -> Button:
	var n := Button.new()
	n.text = chu
	n.position = vi_tri
	n.size = kich_co
	n.focus_mode = Control.FOCUS_NONE
	n.add_theme_font_size_override("font_size", int(co * 0.3))
	lop.add_child(n)
	return n


# ---------- Hàm dựng hình cơ bản ----------

func _nhom(ten: String) -> Node3D:
	var n := Node3D.new()
	n.name = ten
	add_child(n)
	_cha = n
	return n


func _giua_hai_toa(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(a.x + 12.0, 0, (a.z + b.z) / 2.0)


func _mat(mau: Color) -> StandardMaterial3D:
	if not _mats.has(mau):
		var m := StandardMaterial3D.new()
		m.albedo_color = mau
		m.roughness = 0.85
		if mau == KINH:
			m.roughness = 0.15
			m.metallic = 0.5
		_mats[mau] = m
	return _mats[mau]


func _them(mesh: Mesh, vi_tri: Vector3, mau: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = _mat(mau)
	n.position = vi_tri
	_cha.add_child(n)
	return n


func _hop(vi_tri: Vector3, kich_thuoc: Vector3, mau: Color) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = kich_thuoc
	if vi_tri.y + kich_thuoc.y / 2.0 > BUOC_CAO:  # mặt sân, vạch kẻ thì bỏ qua
		_hop_ran.append(AABB(vi_tri - kich_thuoc / 2.0, kich_thuoc))
	return _them(b, vi_tri, mau)


func _tru(vi_tri: Vector3, r: float, cao: float, mau: Color, canh := 32) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = cao
	c.radial_segments = canh
	return _them(c, vi_tri, mau)


func _elip(vi_tri: Vector3, rx: float, rz: float, cao: float, mau: Color) -> MeshInstance3D:
	var n := _tru(vi_tri, 1.0, cao, mau, 64)
	n.scale = Vector3(rx, 1, rz)
	return n


func _thanh(a: Vector3, b: Vector3, r: float, mau: Color) -> void:
	var n := _tru((a + b) * 0.5, r, a.distance_to(b), mau, 12)
	n.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))


func _chu(noi_dung: String, vi_tri: Vector3, cao: float, mau: Color, quay_y := 0.0) -> void:
	var l := Label3D.new()
	l.text = noi_dung
	l.font_size = 96
	l.pixel_size = cao / 96.0
	l.modulate = mau
	l.outline_size = 0
	l.double_sided = false
	l.position = vi_tri
	l.rotation.y = quay_y
	_cha.add_child(l)


# Chữ uốn theo mép mái elip. phia = 1: mặt ngoài, -1: mặt trong sân
func _chu_cong(noi_dung: String, tam: Vector3, rx: float, rz: float, cao: float, mau: Color, phia: float) -> void:
	var font := ThemeDB.fallback_font
	var px := cao / 96.0
	var rong := font.get_string_size(noi_dung, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x * px
	var chay := -rong / 2.0
	for i in noi_dung.length():
		var ky_tu := noi_dung.substr(i, 1)
		var w := font.get_string_size(ky_tu, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x * px
		var x := (chay + w / 2.0) * phia
		var z := phia * rz * sqrt(maxf(0.0, 1.0 - pow(x / rx, 2)))
		var phap := Vector3(x / (rx * rx), 0, z / (rz * rz)).normalized()
		if ky_tu != " ":
			_chu(ky_tu, tam + Vector3(x, 0, z) + phap * 0.06, cao, mau, atan2(phap.x, phap.z))
		chay += w


# ---------- Môi trường và mặt đất ----------

func _moi_truong() -> void:
	var troi := ProceduralSkyMaterial.new()
	troi.sky_top_color = Color(0.25, 0.5, 0.85)
	troi.sky_horizon_color = Color(0.72, 0.82, 0.92)
	var sky := Sky.new()
	sky.sky_material = troi
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var nang := DirectionalLight3D.new()
	nang.rotation_degrees = Vector3(-50, 35, 0)
	nang.shadow_enabled = true
	nang.directional_shadow_max_distance = 250.0
	add_child(nang)


func _mat_dat() -> void:
	_hop(Vector3(-10, -0.6, -55), Vector3(220, 1, 220), Color(0.3, 0.38, 0.22))
	_hop(Vector3(-12, -0.06, -66), Vector3(104, 0.1, 146), XAM)
	# Đường trước cổng và vạch kẻ
	_hop(Vector3(-10, 0.0, 14), Vector3(180, 0.1, 10), DUONG)
	for i in range(-30, 25):
		_hop(Vector3(i * 4.0, 0.07, 14), Vector3(2, 0.02, 0.2), TRANG)
	# Sân lát trước cổng
	_hop(Vector3(0, 0.02, 1), Vector3(24, 0.05, 16), SAN)
	# Sân giữa với các dải cỏ so le
	_hop(Vector3(3, 0.02, -54), Vector3(25, 0.05, 90), SAN)
	for i in 14:
		var x := -4.0 if i % 2 == 0 else 7.0
		_hop(Vector3(x, 0.07, -14.0 - i * 6.0), Vector3(9, 0.05, 2.2), CO)
		_hop(Vector3(-x + 3.0, 0.07, -17.0 - i * 6.0), Vector3(7, 0.05, 1.2), TRANG)


# ---------- Cổng trường ----------

func _cong_truong() -> void:
	# Mái elip
	_elip(Vector3(0, 5.7, 0), 9.8, 3.5, 1.0, TRANG)
	_elip(Vector3(0, 6.25, 0), 9.35, 3.15, 0.1, XAM)
	_chu_cong("TIÊN HỌC LỄ - HẬU HỌC VĂN", Vector3(0, 5.7, 0), 9.8, 3.5, 0.65, DO, -1.0)
	# Hai cột chữ V
	_thanh(Vector3(-5.3, 0, 0), Vector3(-6.9, 5.3, 0.6), 0.24, TRANG)
	_thanh(Vector3(-5.06, 0, 0), Vector3(-3.7, 5.3, -0.4), 0.24, TRANG)
	# Bồn cây và rào tròn quanh chân cột
	_tru(Vector3(-5.18, 0.25, 0), 1.5, 0.5, TRANG)
	_tru(Vector3(-5.18, 0.75, 0), 1.0, 0.7, XANH, 12)
	for i in 24:
		var g: float = TAU * i / 24.0
		_tru(Vector3(-5.18 + cos(g) * 1.35, 1.1, sin(g) * 1.35), 0.04, 1.3, INOX, 6)
	# Cột trắng ngăn cổng to (bên trái) với cổng nhỏ (sát bốt)
	# Cổng to rộng 6.32 m, cổng nhỏ 1.58 m (tỉ lệ 4 : 1)
	_hop(Vector3(3.05, 2.6, 0), Vector3(0.8, 5.2, 2.4), TRANG)
	# Bốt bảo vệ ốp gạch
	_tru(Vector3(7.13, 2.6, 0), 2.1, 5.2, GACH)
	_tru(Vector3(7.13, 1.9, 0), 2.14, 1.7, TOI)
	_tru(Vector3(7.13, 1.0, 0), 2.3, 0.15, TRANG)
	_tru(Vector3(7.13, 2.8, 0), 2.3, 0.15, TRANG)
	_tru(Vector3(7.13, 6.5, 0), 1.9, 0.7, GACH)
	_tru_ran.append(Vector4(7.13, 0, 2.3, 5.2))  # va chạm bốt
	_tru_ran.append(Vector4(-5.18, 0, 1.5, 1.8))  # va chạm bồn cây
	# Bảng LED
	_hop(Vector3(-0.46, 4.65, 2.4), Vector3(8.2, 1.15, 0.25), TOI)
	_chu("TRƯỜNG THPT TÂY HỒ", Vector3(-0.46, 4.92, 2.54), 0.42, Color.WHITE)
	_chu("KẾT NỐI TRI THỨC - VỮNG BƯỚC TƯƠNG LAI", Vector3(-0.46, 4.4, 2.54), 0.4, Color(1, 0.15, 0.1))
	# Cờ đỏ trên mái
	for i in 10:
		var g: float = TAU * i / 10.0 + 0.3
		var p := Vector3(cos(g) * 8.3, 6.2, sin(g) * 2.7)
		_thanh(p, p + Vector3(0, 2.0, 0), 0.04, INOX)
		_hop(p + Vector3(0.28, 1.55, 0), Vector3(0.5, 0.8, 0.04), DO)
	# Cổng xếp inox (đang mở, thu về phía cột trắng)
	for i in 8:
		_hop(Vector3(0.86 + i * 0.22, 0.85, -0.2), Vector3(0.07, 1.6, 0.7), INOX)
	_hop(Vector3(2.52, 0.95, -0.2), Vector3(0.25, 1.9, 0.85), INOX)


func _tuong_bien_hieu() -> void:
	var x := -13.5
	var z := 1.5
	_hop(Vector3(x, 1.7, z), Vector3(9, 3.4, 0.6), DA)
	var vom := _tru(Vector3(x, 3.4, z), 1.0, 1.0, DA, 48)
	vom.rotation_degrees.x = 90
	vom.scale = Vector3(4.5, 0.6, 0.7)
	var mt := z + 0.33
	# Khung viền
	_hop(Vector3(x, 3.4, mt), Vector3(8.2, 0.07, 0.04), CHU_XANH)
	for d in [-4.1, 4.1]:
		_hop(Vector3(x + d, 2.0, mt), Vector3(0.07, 2.8, 0.04), CHU_XANH)
	# Logo đơn giản và chữ
	_hop(Vector3(x - 2.9, 2.95, mt), Vector3(0.75, 0.75, 0.05), CHU_XANH)
	_chu("TH", Vector3(x - 2.9, 2.95, mt + 0.05), 0.4, Color.WHITE)
	_chu("SỞ GIÁO DỤC VÀ ĐÀO TẠO HÀ NỘI", Vector3(x + 0.8, 2.95, mt + 0.02), 0.32, CHU_XANH)
	_chu("TRƯỜNG TRUNG HỌC PHỔ THÔNG TÂY HỒ", Vector3(x, 2.15, mt + 0.02), 0.38, CHU_XANH)
	_chu("TRƯỜNG ĐẠT CHUẨN QUỐC GIA", Vector3(x, 1.55, mt + 0.02), 0.32, CHU_XANH)
	# Bồn cây trước tường
	_hop(Vector3(x, 0.25, z + 1.1), Vector3(9.4, 0.5, 1.4), TRANG)
	for i in 18:
		_cau(Vector3(x - 4.2 + i * 0.5, 0.75, z + 1.0), _rng.randf_range(0.38, 0.55), XANH)
	# Pano kỷ niệm phía trong sân
	_hop(Vector3(-11.5, 1.8, -1.2), Vector3(6.5, 3.0, 0.15), Color(0.65, 0.82, 0.95))
	_chu("Hướng tới Kỷ niệm 25 năm", Vector3(-11.5, 2.5, -1.29), 0.4, CHU_XANH, PI)
	_chu("THÀNH LẬP TRƯỜNG\nTHPT TÂY HỒ", Vector3(-11.5, 1.5, -1.29), 0.45, CHU_XANH, PI)


func _hang_rao() -> void:
	# Mặt trước (chừa lối cổng)
	_doan_rao(Vector3(-64, 0, 0), Vector3(-6.5, 0, 0))
	_doan_rao(Vector3(9.2, 0, 0), Vector3(39, 0, 0))
	# Bên trái, bên phải và phía sau
	_doan_rao(Vector3(-64, 0, 0), Vector3(-64, 0, -137))
	_doan_rao(Vector3(39, 0, 0), Vector3(39, 0, -137))
	_doan_rao(Vector3(-64, 0, -137), Vector3(39, 0, -137))


func _doan_rao(a: Vector3, b: Vector3) -> void:
	var dai := a.distance_to(b)
	var giua := (a + b) / 2.0
	var doc_x := absf(b.x - a.x) > absf(b.z - a.z)
	var chan := Vector3(dai, 0.6, 0.35) if doc_x else Vector3(0.35, 0.6, dai)
	var tay := Vector3(dai, 0.08, 0.08) if doc_x else Vector3(0.08, 0.08, dai)
	_hop(giua + Vector3(0, 0.3, 0), chan, TRANG)
	_hop(giua + Vector3(0, 1.9, 0), tay, XAM)
	_hop_ran.append(AABB(giua - Vector3(chan.x / 2.0, 0, chan.z / 2.0), Vector3(chan.x, 2.0, chan.z)))
	# Vẽ gộp các song sắt để điện thoại chạy nhẹ
	var song := BoxMesh.new()
	song.size = Vector3(0.07, 1.5, 0.07)
	var nhieu := MultiMesh.new()
	nhieu.transform_format = MultiMesh.TRANSFORM_3D
	nhieu.mesh = song
	var so := int(ceilf(dai / 0.4)) + 1
	nhieu.instance_count = so
	for i in so:
		var vi_tri := a.lerp(b, float(i) / float(so - 1)) + Vector3(0, 1.35, 0)
		nhieu.set_instance_transform(i, Transform3D(Basis.IDENTITY, vi_tri))
	var n := MultiMeshInstance3D.new()
	n.multimesh = nhieu
	n.material_override = _mat(XAM)
	_cha.add_child(n)


# ---------- Các toà nhà ----------

func _mai(tam: Vector3, rong: float, sau: float, doc_theo_x: bool) -> void:
	_hop(tam, Vector3(rong, 0.7, sau), TRANG)
	# Dãy khe tối trên mái
	for i in 9:
		if doc_theo_x:
			_hop(tam + Vector3(rong * 0.2 + i * 0.8, 0.37, 0), Vector3(0.35, 0.06, sau * 0.55), TOI)
		else:
			_hop(tam + Vector3(0, 0.37, sau * 0.2 + i * 1.3), Vector3(rong * 0.55, 0.06, 0.55), TOI)


# Toà giảng dạy A, B, C: 4 tầng phòng học + tầng thượng, dài theo trục X
func _toa_giang_day(p: Vector3) -> void:
	var dai := 40.0
	var rong := 10.0
	var cao := 13.6  # 4 tầng, mỗi tầng 3,4 m
	_hop(p + Vector3(0, cao / 2, 0), Vector3(dai, cao, rong), TRANG)
	for tang in 4:
		var y: float = 1.8 + tang * 3.4
		# Mặt trước: dải kính
		_hop(p + Vector3(0, y, rong / 2 + 0.02), Vector3(dai - 3, 2.0, 0.05), KINH)
		# Mặt sau: hành lang và lan can
		_hop(p + Vector3(0, y - 0.1, -rong / 2 - 0.02), Vector3(dai - 3, 2.4, 0.05), TOI)
		_hop(p + Vector3(0, y - 1.7, -rong / 2 - 0.9), Vector3(dai, 0.2, 1.8), TRANG)
		_hop(p + Vector3(0, y - 0.9, -rong / 2 - 1.75), Vector3(dai, 0.9, 0.12), TRANG)
	# Lam chắn nắng dọc
	for i in 38:
		_hop(p + Vector3(-18.5 + i, 6.9, rong / 2 + 0.35), Vector3(0.14, 12.4, 0.6), TRANG)
	# Đầu hồi ốp gạch
	_hop(p + Vector3(-dai / 2 - 0.3, cao / 2, 0), Vector3(0.6, cao, rong * 0.6), GACH)
	_hop(p + Vector3(dai / 2 + 0.3, cao / 2, -2.5), Vector3(0.6, cao, 3), GACH)
	# Tầng thượng lát gạch vuông đỏ nhạt, có tường chắn xung quanh
	var san := _hop(p + Vector3(0, cao + 0.05, 0), Vector3(dai, 0.1, rong), TRANG)
	san.material_override = _gach_vuong()
	for d in [-1.0, 1.0]:
		_hop(p + Vector3(0, cao + 0.55, d * (rong / 2 - 0.1)), Vector3(dai, 1.1, 0.2), TRANG)
		_hop(p + Vector3(d * (dai / 2 - 0.1), cao + 0.55, 0), Vector3(0.2, 1.1, rong), TRANG)


func _gach_vuong() -> StandardMaterial3D:
	if _mat_gach != null:
		return _mat_gach
	var anh := Image.create(64, 64, false, Image.FORMAT_RGB8)
	anh.fill(Color(0.62, 0.45, 0.4))  # mạch gạch
	anh.fill_rect(Rect2i(2, 2, 60, 60), Color(0.84, 0.52, 0.45))
	anh.generate_mipmaps()
	_mat_gach = StandardMaterial3D.new()
	_mat_gach.albedo_texture = ImageTexture.create_from_image(anh)
	_mat_gach.uv1_triplanar = true
	_mat_gach.uv1_world_triplanar = true
	_mat_gach.uv1_scale = Vector3(1.5, 1.5, 1.5)  # viên gạch khoảng 67 cm
	_mat_gach.roughness = 0.9
	return _mat_gach


# Cầu nối giữa hai dãy, ở tầng 2 và tầng 3
func _cau_noi(p: Vector3) -> void:
	for san_y in [3.45, 6.85]:
		_hop(p + Vector3(0, san_y, 0), Vector3(3.2, 0.3, 17), TRANG)
		for d in [-1.5, 1.5]:
			_hop(p + Vector3(d, san_y + 0.65, 0), Vector3(0.12, 1.0, 17), TRANG)


# Toà hiệu bộ bên phải, dài theo trục Z
func _toa_hieu_bo(p: Vector3) -> void:
	var rong := 13.0
	var dai := 62.4  # 80% của 78 m
	_hop(p + Vector3(0, 10.5, 0), Vector3(rong, 21, dai), TRANG)
	for tang in 6:
		var y: float = 2.0 + tang * 3.4
		for d in [-1.0, 1.0]:
			_hop(p + Vector3(d * (rong / 2 + 0.02), y, 0), Vector3(0.05, 2.2, dai - 4), KINH)
	for i in 30:
		for d in [-1.0, 1.0]:
			_hop(p + Vector3(d * (rong / 2 + 0.2), 10.5, -29 + i * 2.0), Vector3(0.35, 20.5, 0.18), TRANG)
	# Khối kính ở đầu nhà, nhìn thấy từ cổng
	var z := dai / 2 + 2.0
	_hop(p + Vector3(-1.5, 9.5, z), Vector3(10, 19, 4), KINH)
	for i in 7:
		_hop(p + Vector3(-6.5 + i * 1.667, 9.5, z + 2.03), Vector3(0.1, 19, 0.08), TRANG)
	for i in 7:
		_hop(p + Vector3(-1.5, 0.2 + i * 3.15, z + 2.03), Vector3(10.1, 0.2, 0.08), TRANG)
	_hop(p + Vector3(5.2, 10.5, z - 0.5), Vector3(3.4, 21, 3), GACH)
	_mai(p + Vector3(0, 22.4, 0), rong + 2.0, dai + 7.0, false)
	for d in [-6.0, 6.0]:
		for i in 10:
			_hop(p + Vector3(d, 21.5, -29.25 + i * 6.5), Vector3(0.35, 1.2, 0.35), TRANG)
	_tru(p + Vector3(0, 22.8, -2), 3.0, 0.15, TRANG)
	_tru(p + Vector3(0, 22.9, -2), 2.3, 0.15, TOI)


func _nha_the_chat(p: Vector3) -> void:
	_hop(p + Vector3(0, 6.5, 0), Vector3(30, 13, 20), TRANG)
	_hop(p + Vector3(0, 6.0, 10.05), Vector3(24, 10, 0.1), KINH)
	for i in 13:
		_hop(p + Vector3(-12 + i * 2.0, 6.0, 10.4), Vector3(0.4, 11, 0.6), TRANG)
	for d in [-15.3, 15.3]:
		_hop(p + Vector3(d, 6.5, 0), Vector3(0.6, 13, 14), GACH)
	_hop(p + Vector3(0, 14.0, 0), Vector3(33, 2, 23), TRANG)
	_tru(p + Vector3(0, 15.1, 0), 5.0, 0.15, XAM)
	_tru(p + Vector3(0, 15.2, 0), 4.2, 0.15, TRANG)


func _san_bong(p: Vector3) -> void:
	# Đường chạy xanh nước biển nhạt, 2 vạch trắng chia đều thành 3 làn
	_hop(p + Vector3(0, 0.03, 0), Vector3(30, 0.05, 40), XANH_BIEN)
	for cach in [1.0, 2.0]:
		var nx: float = 12.0 + cach
		var nz: float = 17.0 + cach
		for d in [-1.0, 1.0]:
			_hop(p + Vector3(0, 0.07, d * nz), Vector3(nx * 2.0 + 0.12, 0.02, 0.12), TRANG)
			_hop(p + Vector3(d * nx, 0.07, 0), Vector3(0.12, 0.02, nz * 2.0), TRANG)
	_hop(p + Vector3(0, 0.08, 0), Vector3(24, 0.05, 34), CO)
	for d in [-16.0, 0.0, 16.0]:
		_hop(p + Vector3(0, 0.12, d), Vector3(22, 0.02, 0.2), TRANG)
	for d in [-11.0, 11.0]:
		_hop(p + Vector3(d, 0.12, 0), Vector3(0.2, 0.02, 32), TRANG)
	for d in [-16.0, 16.0]:
		for x in [-3.0, 3.0]:
			_thanh(p + Vector3(x, 0, d), p + Vector3(x, 2.4, d), 0.1, TRANG)
		_thanh(p + Vector3(-3, 2.4, d), p + Vector3(3, 2.4, d), 0.1, TRANG)


# ---------- Sân bóng rổ ----------

func _vong(vi_tri: Vector3, r: float, day: float, mau: Color) -> MeshInstance3D:
	var v := TorusMesh.new()
	v.inner_radius = r - day
	v.outer_radius = r
	return _them(v, vi_tri, mau)


func _san_bong_ro(p: Vector3) -> void:
	var dai := 20.0
	var rong := 14.0
	_hop(p + Vector3(0, 0.025, 0), Vector3(dai + 2, 0.05, rong + 2), SAN_RO)
	# Đường biên và vạch giữa sân
	for d in [-1.0, 1.0]:
		_hop(p + Vector3(0, 0.055, d * rong / 2), Vector3(dai, 0.02, 0.12), TRANG)
		_hop(p + Vector3(d * dai / 2, 0.055, 0), Vector3(0.12, 0.02, rong), TRANG)
	_hop(p + Vector3(0, 0.055, 0), Vector3(0.12, 0.02, rong), TRANG)
	var giua := _vong(p + Vector3(0, 0.055, 0), 1.8, 0.12, TRANG)
	giua.scale.y = 0.1
	for d in [-1.0, 1.0]:
		var cuoi: float = d * dai / 2
		# Khu vực ném phạt
		for e in [-1.0, 1.0]:
			_hop(p + Vector3(cuoi - d * 2.9, 0.055, e * 2.45), Vector3(5.8, 0.02, 0.12), TRANG)
		_hop(p + Vector3(cuoi - d * 5.8, 0.055, 0), Vector3(0.12, 0.02, 4.9), TRANG)
		var nem := _vong(p + Vector3(cuoi - d * 5.8, 0.056, 0), 1.8, 0.12, TRANG)
		nem.scale.y = 0.1
		# Cột rổ, bảng rổ và vành rổ
		var cot := p + Vector3(cuoi + d * 0.5, 0, 0)
		_tru(cot + Vector3(0, 1.7, 0), 0.12, 3.4, XAM, 10)
		_tru_ran.append(Vector4(cot.x, cot.z, 0.15, 3.4))
		_thanh(cot + Vector3(0, 3.3, 0), p + Vector3(cuoi - d * 0.8, 3.4, 0), 0.07, XAM)
		var bang := p + Vector3(cuoi - d * 0.85, 3.45, 0)
		_hop(bang, Vector3(0.08, 1.05, 1.8), TRANG)
		for e in [-0.3, 0.3]:  # ô vuông đỏ trên bảng
			_hop(bang + Vector3(-d * 0.05, -0.15, e), Vector3(0.02, 0.45, 0.05), DO)
		for e in [-0.37, 0.08]:
			_hop(bang + Vector3(-d * 0.05, e, 0), Vector3(0.02, 0.05, 0.65), DO)
		var vanh := bang + Vector3(-d * 0.35, -0.4, 0)
		_vong(vanh, 0.26, 0.04, Color(0.95, 0.4, 0.05))
		# Lưới
		for i in 8:
			var g: float = TAU * i / 8.0
			_thanh(vanh + Vector3(cos(g) * 0.23, 0, sin(g) * 0.23), vanh + Vector3(cos(g) * 0.14, -0.4, sin(g) * 0.14), 0.01, TRANG)


# ---------- Lán để xe ----------

func _lan_xe(p: Vector3) -> void:
	var dai := 60.0
	_hop(p + Vector3(0, 0.02, 0), Vector3(7, 0.05, dai), XAM.darkened(0.2))
	# Mái tôn và cột đỡ
	_hop(p + Vector3(0, 2.9, 0), Vector3(7.2, 0.12, dai), Color(0.35, 0.5, 0.45))
	for i in 11:
		var z: float = -dai / 2 + i * 6.0
		for x in [-3.3, 3.3]:
			var chan := p + Vector3(x, 0, z)
			_tru(chan + Vector3(0, 1.45, 0), 0.08, 2.9, XAM, 8)
			_tru_ran.append(Vector4(chan.x, chan.z, 0.1, 2.9))
	# Hàng xe máy
	var mau_xe := [DO, TOI, TRANG, CHU_XANH]
	for i in 48:
		var xe := p + Vector3(0.8, 0, -dai / 2 + 1.5 + i * 1.2)
		for x in [-0.65, 0.65]:
			var banh := _tru(xe + Vector3(x, 0.3, 0), 0.3, 0.12, TOI, 12)
			banh.rotation_degrees.x = 90
		_hop(xe + Vector3(0, 0.58, 0), Vector3(1.25, 0.35, 0.34), mau_xe[i % 4])
		_hop(xe + Vector3(0.2, 0.82, 0), Vector3(0.65, 0.12, 0.26), TOI)
		_thanh(xe + Vector3(-0.6, 0.5, 0), xe + Vector3(-0.45, 1.05, 0), 0.05, XAM)


# ---------- Nhân vật ----------

func _bau(vi_tri: Vector3, ban_kinh: Vector3, mau: Color) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 24
	s.rings = 12
	var n := _them(s, vi_tri, mau)
	n.scale = ban_kinh
	return n


# Quả cầu low-poly dùng cho bụi cây và tán cây
func _cau(vi_tri: Vector3, ban_kinh: float, mau: Color) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 12
	s.rings = 8
	var n := _them(s, vi_tri, mau)
	n.scale = Vector3.ONE * ban_kinh
	return n


# Dựng cây xanh dọc sân và hàng rào, tránh khu vực các toà nhà
func _cay_xanh() -> void:
	var cac_vi_tri: Array[Vector3] = []
	# Hai hàng cây dọc hai cạnh sân trường
	for z in [-12.0, -28.0, -44.0, -60.0, -76.0, -92.0, -108.0, -124.0]:
		cac_vi_tri.append(Vector3(-57.0, 0.0, z))
		cac_vi_tri.append(Vector3(33.0, 0.0, z))
	# Cây ở khu sân trước, không chắn lối cổng
	for x in [-20.0, -29.0, 18.0, 27.0]:
		cac_vi_tri.append(Vector3(x, 0.0, -8.0))
	# Dải cây phía sau khu sân
	for x in [-52.0, -40.0, -28.0, 4.0, 16.0, 28.0]:
		cac_vi_tri.append(Vector3(x, 0.0, -130.0))
	for p in cac_vi_tri:
		# Thân cây
		_tru(p + Vector3(0, 1.35, 0), 0.18, 2.7, GACH, 8)
		_tru_ran.append(Vector4(p.x, p.z, 0.22, 2.7))
		# Tán cây gồm ba khối cầu để tạo hình tự nhiên, ít đa giác
		_bau(p + Vector3(0, 3.15, 0), Vector3(1.05, 1.15, 1.05), CO)
		_bau(p + Vector3(-0.55, 3.0, 0.12), Vector3(0.72, 0.78, 0.72), XANH)
		_bau(p + Vector3(0.52, 3.25, -0.08), Vector3(0.78, 0.86, 0.78), XANH)
	_cha = self


# Các góc camera: 1 cổng, 2 toàn cảnh từ trên cao, 3 sân giữa, 4 nhân vật
func _goc_nhin(goc: int) -> void:
	if _cam == null:
		return
	var vi_tri := Vector3(0, 7.0, 17.0)
	var muc_tieu := Vector3(0, 2.0, -25.0)
	match goc:
		1:
			vi_tri = Vector3(0, 7.0, 18.0)
			muc_tieu = Vector3(0, 2.0, -24.0)
		2:
			vi_tri = Vector3(-12.0, 105.0, -65.0)
			muc_tieu = Vector3(-12.0, 0.0, -65.0)
		3:
			vi_tri = Vector3(2.0, 13.0, -12.0)
			muc_tieu = Vector3(0.0, 1.5, -48.0)
		4:
			vi_tri = VI_TRI_NHAN_VAT + Vector3(0.0, 3.8, 7.0)
			muc_tieu = VI_TRI_NHAN_VAT + Vector3(0.0, 1.3, 0.0)
	_cam.position = vi_tri
	_cam.look_at(muc_tieu, Vector3.UP)
	_yaw = _cam.rotation.y
	_pitch = _cam.rotation.x


# Đứng quay mặt ra cổng (+Z), cao khoảng 1,75 m
func _nhan_vat(p: Vector3) -> void:
	var vest := Color(0.05, 0.06, 0.1)
	var ca_vat := Color(0.35, 0.05, 0.09)
	var toc := Color(0.13, 0.11, 0.1)
	# Chân và giày (mỗi chân xoay quanh khớp hông)
	var than := _cha
	for x in [-0.11, 0.11]:
		var hong := _khop(than, p + Vector3(x, 0.9, 0))
		_chan.append(hong)
		_tru(Vector3(0, -0.43, 0), 0.085, 0.86, vest, 12)
		_hop(Vector3(0, -0.855, 0.05), Vector3(0.13, 0.09, 0.28), TOI)
	_cha = than
	# Thân, vai, áo sơ mi và cà vạt
	_hop(p + Vector3(0, 1.17, 0), Vector3(0.44, 0.58, 0.24), vest)
	_bau(p + Vector3(0, 1.43, 0), Vector3(0.28, 0.08, 0.13), vest)
	_thanh(p + Vector3(-0.07, 1.47, 0.128), p + Vector3(0, 1.22, 0.128), 0.025, TRANG)
	_thanh(p + Vector3(0.07, 1.47, 0.128), p + Vector3(0, 1.22, 0.128), 0.025, TRANG)
	_hop(p + Vector3(0, 1.39, 0.122), Vector3(0.09, 0.17, 0.01), TRANG)
	_hop(p + Vector3(0, 1.43, 0.134), Vector3(0.05, 0.045, 0.015), CHU_XANH)
	_hop(p + Vector3(0, 1.25, 0.134), Vector3(0.055, 0.32, 0.012), ca_vat)
	# Tay gồm 2 đoạn: khớp vai và khớp khuỷu
	for x in [-1.0, 1.0]:
		var vai := _khop(than, p + Vector3(x * 0.29, 1.42, 0))
		_tay.append(vai)
		_thanh(Vector3.ZERO, Vector3(0, -0.29, 0), 0.062, vest)
		var khuyu := _khop(vai, Vector3(0, -0.29, 0))
		_khuyu.append(khuyu)
		_bau(Vector3.ZERO, Vector3(0.062, 0.062, 0.062), vest)
		_thanh(Vector3.ZERO, Vector3(0, -0.27, 0), 0.052, vest)
		_bau(Vector3(0, -0.31, 0), Vector3(0.05, 0.052, 0.05), DA_NGUOI)  # nắm tay
	_cha = than
	# Cổ, đầu, tai
	_tru(p + Vector3(0, 1.5, 0), 0.06, 0.1, DA_NGUOI, 16)
	var dau := p + Vector3(0, 1.64, 0)
	var r := Vector3(0.115, 0.145, 0.118)
	_bau(dau, r, DA_NGUOI)
	for x in [-1.0, 1.0]:
		_bau(dau + Vector3(x * 0.117, -0.01, 0), Vector3(0.018, 0.036, 0.025), DA_NGUOI)
		# Tóc hai bên mỏng
		_bau(dau + Vector3(x * 0.094, 0.045, -0.025), Vector3(0.028, 0.055, 0.08), toc)
	# Tóc phía sau gáy
	_bau(dau + Vector3(0, 0.015, -0.065), Vector3(0.1, 0.085, 0.062), toc)
	# Đỉnh đầu hói: chỉ còn vài sợi tóc thưa
	for i in 5:
		var x: float = -0.04 + i * 0.02
		var truoc := dau + Vector3(x, 0.136, 0.03)
		var giua := dau + Vector3(x + 0.008, 0.148, -0.01)
		var sau := dau + Vector3(x + 0.012, 0.132, -0.055)
		_thanh(truoc, giua, 0.0013, toc)
		_thanh(giua, sau, 0.0013, toc)
	_khuon_mat(dau, r)


func _khop(cha: Node3D, vi_tri: Vector3) -> Node3D:
	var k := Node3D.new()
	k.position = vi_tri
	cha.add_child(k)
	_cha = k  # các mảnh dựng sau đây gắn vào khớp này
	return k


func _cap_nhat_nhan_vat(dt: float) -> void:
	var toi_ban := _cam.position - nhan_vat.position
	var cach := Vector2(toi_ban.x, toi_ban.z).length()
	# Lại gần dưới 3,5 m thì chào; phải đi xa quá 4,5 m mới chào lại lần nữa
	var gan := cach < (4.5 if _dang_gan else 3.5) and _cam.position.y < 4.0
	if gan and not _dang_gan:
		_gio_chao = -0.5  # chờ nửa giây cho quay người xong
	_dang_gan = gan
	_gio_chao += dt
	var dang_di := false
	var huong := Vector3.ZERO
	if gan:  # quay sang người chơi
		huong = toi_ban
	elif _cho > 0.0:
		_cho -= dt
	else:
		huong = _dich_den - nhan_vat.position
		huong.y = 0.0
		if huong.length() < 0.1:  # tới nơi: nghỉ rồi đi ngược lại
			_dich_den = VI_TRI_NHAN_VAT if _dich_den == DIEM_DI_BO else DIEM_DI_BO
			_cho = 2.0
		else:
			nhan_vat.position += huong.normalized() * minf(TOC_DO_NHAN_VAT * dt, huong.length())
			dang_di = true
	if Vector2(huong.x, huong.z).length() > 0.1:
		nhan_vat.rotation.y = lerp_angle(nhan_vat.rotation.y, atan2(huong.x, huong.z), minf(dt * 6.0, 1.0))
	# Vung chân tay khi đi
	if dang_di:
		_nhip += dt * 5.5
	var vung := sin(_nhip) * 0.45 if dang_di else 0.0
	_chan[0].rotation.x = vung
	_chan[1].rotation.x = -vung
	# Tay: chào 6 lần khi bạn lại gần, còn lại thì vung theo bước đi
	var nua := SO_LAN_CHAO / 2.0 * GIAY_MOI_LAN  # thời gian của 3 lần
	var tong := nua * 2.0 + GIAY_NGHI
	var dang_chao := gan and _gio_chao < tong + 0.3
	var nang := 0.0  # 0 = tay ở thấp, 1 = tay ngang mặt
	var t := _gio_chao
	if t >= nua and t < nua + GIAY_NGHI:
		t = 0.0  # đang nghỉ: giữ tay ở thấp
	elif t >= nua + GIAY_NGHI:
		t -= nua + GIAY_NGHI
	if dang_chao and t > 0.0 and _gio_chao < tong:
		nang = (1.0 - cos(t / GIAY_MOI_LAN * TAU)) / 2.0
	var muot := minf(dt * (25.0 if dang_chao else 14.0), 1.0)
	for i in 2:
		var ben := -1.0 if i == 0 else 1.0
		var q_vai := Quaternion(Vector3.RIGHT, -vung * 0.8 if i == 0 else vung * 0.8)
		var q_khuyu := Quaternion.IDENTITY
		if dang_chao:
			var vai := Vector3(ben * 0.29, 1.42, 0)
			var khuyu := Vector3(ben * 0.27, 1.16, 0.13).lerp(Vector3(ben * 0.30, 1.30, 0.24), nang)
			var nam_tay := Vector3(ben * 0.23, 1.19, 0.40).lerp(Vector3(ben * 0.22, 1.63, 0.30), nang)  # hai tay song song, không chạm nhau
			q_vai = Quaternion(Vector3.DOWN, (khuyu - vai).normalized())
			q_khuyu = Quaternion(Vector3.DOWN, q_vai.inverse() * (nam_tay - khuyu).normalized())
		_tay[i].quaternion = _tay[i].quaternion.slerp(q_vai, muot)
		_khuyu[i].quaternion = _khuyu[i].quaternion.slerp(q_khuyu, muot)
	_tru_ran[_va_cham_nv] = Vector4(nhan_vat.position.x, nhan_vat.position.z, 0.3, 1.78)


# Dán ảnh khuôn mặt lên mặt trước của đầu, mép mờ dần cho liền da
func _khuon_mat(dau: Vector3, r: Vector3) -> void:
	var anh := Image.new()
	if anh.load_jpg_from_buffer(Marshalls.base64_to_raw(ANH_MAT)) != OK:
		return
	anh.convert(Image.FORMAT_RGBA8)
	var w := anh.get_width()
	var h := anh.get_height()
	for y in h:
		for x in w:
			var xa := Vector2((x + 0.5) / w * 2.0 - 1.0, (y + 0.5) / h * 2.0 - 1.0).length()
			var mau := anh.get_pixel(x, y)
			mau.a = clampf((1.0 - xa) / 0.2, 0.0, 1.0)
			anh.set_pixel(x, y, mau)
	var vl := StandardMaterial3D.new()
	vl.albedo_texture = ImageTexture.create_from_image(anh)
	vl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vl.cull_mode = BaseMaterial3D.CULL_DISABLED
	vl.roughness = 0.85
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var chia := 16
	var thu_tu := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]
	for j in chia:
		for i in chia:
			for o in thu_tu:
				var u: float = float(i + o.x) / chia
				var v: float = float(j + o.y) / chia
				var x: float = (u - 0.5) * 2.0 * r.x * 0.94
				var y: float = (0.5 - v) * 2.0 * r.y * 0.93
				var z: float = r.z * sqrt(maxf(0.0, 1.0 - pow(x / r.x, 2) - pow(y / r.y, 2)))
				st.set_uv(Vector2(u, v))
				st.set_normal(Vector3(x / (r.x * r.x), y / (r.y * r.y), z / (r.z * r.z)).normalized())
				st.add_vertex(Vector3(x, y, z + 0.004))
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = vl
	n.position = dau
	_cha.add_child(n)


# ---------- Cận chiến ----------

func _dung_hai_tay() -> void:
	_nam_dam.clear()
	for ben in [1.0, -1.0]:  # phải trước, trái sau
		var tay := _khop(_cam, Vector3(ben * 0.27, -0.27, -0.55))
		_thanh(Vector3(ben * 0.14, -0.22, 0.42), Vector3(ben * 0.04, -0.05, 0.13), 0.07, TRANG)  # tay áo
		_thanh(Vector3(ben * 0.04, -0.05, 0.13), Vector3.ZERO, 0.048, DA_NGUOI)
		_bau(Vector3(0, 0, -0.035), Vector3(0.07, 0.065, 0.08), DA_NGUOI)  # nắm đấm
		for i in 4:
			_bau(Vector3((i - 1.5) * 0.033, 0.03, -0.095), Vector3(0.019, 0.026, 0.024), DA_NGUOI)
		_bau(Vector3(-ben * 0.062, -0.012, -0.055), Vector3(0.022, 0.026, 0.045), DA_NGUOI)  # ngón cái
		tay.visible = false
		_nam_dam.append(tay)
	_cha = self


func _doi_can_chien(nut: Button) -> void:
	_can_chien = not _can_chien
	nut.text = "Cất tay" if _can_chien else "Sử dụng cận chiến"
	_tay_dang_dam = -1
	_luot_dam = 0


# Cận chiến đang bật và không đứng gần nhân vật
func _duoc_dung_tay() -> bool:
	var d := _cam.position - nhan_vat.position
	return _can_chien and Vector2(d.x, d.z).length() > 4.5


func _dam() -> void:
	if not _duoc_dung_tay() or _tay_dang_dam != -1:
		return
	_tay_dang_dam = _luot_dam  # lần 1 tay phải, lần 2 tay trái, ...
	_luot_dam = 1 - _luot_dam
	_gio_dam = 0.0


func _cap_nhat_can_chien(dt: float) -> void:
	var hien := _duoc_dung_tay()
	for tay in _nam_dam:
		tay.visible = hien
	for o in _ve_nut_dam:
		o.visible = hien
	if _tay_dang_dam != -1:
		_gio_dam += dt
		var tien := sin(clampf(_gio_dam / GIAY_DAM, 0.0, 1.0) * PI)
		var ben := 1.0 if _tay_dang_dam == 0 else -1.0
		_nam_dam[_tay_dang_dam].position = Vector3(ben * 0.27, -0.27, -0.55).lerp(Vector3(ben * 0.05, -0.1, -1.0), tien)
		if _gio_dam >= GIAY_DAM:
			_tay_dang_dam = -1


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _can_chien and e.position.distance_to(_tam_dam) < _ban_kinh * 0.8:
			_dam()
		elif e.pressed and e.position.distance_to(_tam_nhay) < _ban_kinh * 0.8:
			_nhay()
		elif e.pressed and _ngon_di == -1 and e.position.distance_to(_tam_can) < _ban_kinh * 1.5:
			_ngon_di = e.index
			_keo_can(e.position)
		elif not e.pressed and e.index == _ngon_di:
			_ngon_di = -1
			_keo_can(_tam_can)
	elif e is InputEventScreenDrag and e.index == _ngon_di:
		_keo_can(e.position)
	elif (e is InputEventScreenDrag and e.position.x >= get_viewport().get_visible_rect().size.x * 0.5) or (e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		_yaw -= e.relative.x * 0.004
		_pitch = clamp(_pitch - e.relative.y * 0.004, -1.5, 1.5)
		_cam.rotation = Vector3(_pitch, _yaw, 0)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_SPACE:
			_nhay()
		elif e.keycode == KEY_F:
			_dam()
		elif e.keycode == KEY_1:
			_goc_nhin(1)
		elif e.keycode == KEY_2:
			_goc_nhin(2)
		elif e.keycode == KEY_3:
			_goc_nhin(3)
		elif e.keycode == KEY_G:
			_xuat_glb()


func _process(delta: float) -> void:
	_cap_nhat_can_chien(minf(delta, 0.05))
	_cap_nhat_nhan_vat(minf(delta, 0.05))
	var h := Vector3(_can.x, 0, _can.y)
	if Input.is_physical_key_pressed(KEY_W): h.z -= 1
	if Input.is_physical_key_pressed(KEY_S): h.z += 1
	if Input.is_physical_key_pressed(KEY_A): h.x -= 1
	if Input.is_physical_key_pressed(KEY_D): h.x += 1
	if Input.is_physical_key_pressed(KEY_E): h.y += 1
	if Input.is_physical_key_pressed(KEY_Q): h.y -= 1
	var toc_do := 40.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 8.0
	# Đi ngang mặt đất theo hướng đang nhìn
	var buoc := Basis(Vector3.UP, _yaw) * h.limit_length(1.0)
	buoc.y = 0.0
	var dt := minf(delta, 0.05)
	# Va chạm luôn bật; thử từng trục để trượt dọc theo tường
	_di_ngang(Vector3(buoc.x * toc_do * dt, 0, 0))
	_di_ngang(Vector3(0, 0, buoc.z * toc_do * dt))
	if Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_Q):
		_bay = true
	if _bay:
		_vy = 0.0
		_bay_doc((_di.y + h.y) * toc_do * dt)
	else:
		var chan_cu := _cam.position.y - CAO_MAT
		var nen := _do_cao_nen(_cam.position, chan_cu)
		_vy -= 18.0 * dt
		var chan_moi := chan_cu + _vy * dt
		if chan_moi <= nen:
			chan_moi = nen
			_vy = 0.0
		_cam.position.y = chan_moi + CAO_MAT


# ---------- Va chạm ----------

# Bay lên / xuống: không xuyên qua mái hay trần
func _bay_doc(doi: float) -> void:
	var chan := _cam.position.y - CAO_MAT
	if doi < 0.0:
		chan = maxf(chan + doi, _do_cao_nen(_cam.position, chan))
	elif doi > 0.0:
		for v in _hop_ran:
			var hop: AABB = v
			var day := hop.position.y
			if day >= chan + 1.7 and day < chan + doi + 1.8 and _cham_hop(hop, _cam.position):
				return
		chan += doi
	_cam.position.y = chan + CAO_MAT


func _di_ngang(doi: Vector3) -> void:
	var moi := _cam.position + doi
	var chan := _cam.position.y - CAO_MAT
	for v in _hop_ran:
		var hop: AABB = v
		if hop.end.y <= chan + BUOC_CAO or hop.position.y >= chan + 1.8:
			continue
		# Chỉ chặn khi đi VÀO vật, để không bị kẹt nếu đã ở trong
		if _cham_hop(hop, moi) and not _cham_hop(hop, _cam.position):
			return
	for t in _tru_ran:
		var tru: Vector4 = t
		if tru.w <= chan + BUOC_CAO:
			continue
		if _cham_tru(tru, moi) and not _cham_tru(tru, _cam.position):
			return
	_cam.position = moi


func _cham_hop(hop: AABB, p: Vector3) -> bool:
	var r := BAN_KINH_NGUOI
	return p.x > hop.position.x - r and p.x < hop.end.x + r and p.z > hop.position.z - r and p.z < hop.end.z + r


func _cham_tru(tru: Vector4, p: Vector3) -> bool:
	return Vector2(p.x - tru.x, p.z - tru.y).length() < tru.z + BAN_KINH_NGUOI


# Mặt cao nhất đang đỡ dưới chân
func _do_cao_nen(p: Vector3, chan: float) -> float:
	var nen := 0.0
	for v in _hop_ran:
		var hop: AABB = v
		if hop.end.y <= chan + BUOC_CAO and hop.end.y > nen and _cham_hop(hop, p):
			nen = hop.end.y
	for t in _tru_ran:
		var tru: Vector4 = t
		if tru.w <= chan + BUOC_CAO and tru.w > nen and _cham_tru(tru, p):
			nen = tru.w
	return nen


func _xuat_glb() -> void:
	var tai_lieu := GLTFDocument.new()
	var trang_thai := GLTFState.new()
	var loi := tai_lieu.append_from_scene(self, trang_thai)
	if loi == OK:
		loi = tai_lieu.write_to_filesystem(trang_thai, "user://truong_hoc.glb")
	if loi == OK:
		print("Đã xuất: ", ProjectSettings.globalize_path("user://truong_hoc.glb"))
	else:
		print("Xuất lỗi, mã: ", loi)


# Ảnh khuôn mặt (JPEG mã hoá base64). Chép nguyên cả dòng này.
const ANH_MAT := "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"
