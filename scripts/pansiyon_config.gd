class_name PansiyonConfig
extends RefCounted

## Pansiyon: bütün ölçüler (1 birim = 1 m) ve yerleşim tek bu dosyada.
## Yerel koordinat: giriş (0, 0, 0); +z girişten ileri, +x girişte sağ, +y yukarı.
## "Sol/sağ" yürüyen kişiye göredir (girişten içeri yürüyen kişiye).

# --- Dünya yerleşimi ---
# Boş alan: Gaziler Cd. batısı, OSM binalarıyla çakışmayan yer.
const WORLD_POSITION := Vector3(-48.9, 0.15, 34.0)
const WORLD_ROTATION_Y_DEG := 180.0

# --- Kat ve duvar ölçüleri ---
const STOREY_COUNT := 3
const FLOOR_HEIGHT := 3.2
const SLAB := 0.25
const CLEAR_HEIGHT := 2.95
const WALL_EXT := 0.30
const WALL_INT := 0.25
const EXT_OUTER := 0.15
const EXT_INNER := 0.15
const FOUNDATION_DEPTH := 2.6
const DOOR_W := 1.0
const DOOR_H := 2.2
const DOUBLE_DOOR_W := 1.8
const ENTRANCE_W := 1.8
const ENTRANCE_H := 2.4
const WINDOW_W := 1.6
const WINDOW_SILL := 0.95
const WINDOW_H := 1.5
const CORRIDOR_W := 2.8
const WAINSCOT_H := 0.93
const RAIL_HEIGHT := 1.05

# --- Bina tabanı (dış yüzler) ---
const X_WEST := -8.7
const X_EAST_SOUTH := 2.3
const X_EAST_NORTH := 7.4
const Z_SOUTH := 0.0
const Z_NORTH := 68.0
const Z_NOTCH := 34.5

# --- Güney uçtaki ek blok: giriş holü (zemin kat), banyo + tuvalet (üst katlar) ---
# Sağ koridorun (merdivenden inince güneye giden koridor) sonu.
const ANNEX_Z0 := -3.6
const ANNEX_Z1 := 0.0
const ANNEX_X0 := -3.5
const ANNEX_X1 := 5.6
const ANNEX_X_IN0 := -3.2
const ANNEX_X_IN1 := 5.3
const ANNEX_Z_IN0 := -3.3
const ANNEX_DOOR_Z := -1.65          # banyo / tuvalet kapı merkezi
const ANNEX_ENTRANCE_X0 := -0.3      # yeni dış giriş kapısı (güney ek duvarı)
const ANNEX_ENTRANCE_X1 := 1.5
const ANNEX_SIGN_BATH := "BANYO"
const ANNEX_SIGN_WC := "TUVALET"
# İç yüzler
const X_W_IN := -8.4
const X_E_N_IN := 7.1
const X_E_S_IN := 2.0
const Z_S_IN := 0.3
const Z_N_IN := 67.7
# Koridor ve batı kanadı
const CORRIDOR_X0 := -0.8
const CORRIDOR_X1 := 2.0
const WEST_ROOM_X1 := -1.05
const ETUT_X0 := 2.25
# Dış duvar katmanları (dış kabuk + iç kaplama)
const EXT_W_OUT0 := -8.7
const EXT_W_OUT1 := -8.55
const EXT_W_IN0 := -8.55
const EXT_W_IN1 := -8.4
const EXT_ES_OUT0 := 2.15
const EXT_ES_OUT1 := 2.3
const EXT_ES_IN0 := 2.0
const EXT_ES_IN1 := 2.15
const EXT_EN_OUT0 := 7.25
const EXT_EN_OUT1 := 7.4
const EXT_EN_IN0 := 7.1
const EXT_EN_IN1 := 7.25
const EXT_NOTCH_OUT0 := 34.5
const EXT_NOTCH_OUT1 := 34.65
const EXT_NOTCH_IN0 := 34.65
const EXT_NOTCH_IN1 := 34.8
const EXT_S_OUT0 := 0.0
const EXT_S_OUT1 := 0.15
const EXT_S_IN0 := 0.15
const EXT_S_IN1 := 0.3
const EXT_N_OUT0 := 67.85
const EXT_N_OUT1 := 68.0
const EXT_N_IN0 := 67.7
const EXT_N_IN1 := 67.85

# --- Zemin kat: soldaki odalar (batı kanadı, x: -8.4 .. -1.05) ---
# z0..z1 oda içi; arada WALL_INT kalınlığında bölme duvar var.
const GROUND_LEFT_ROOMS := [
	{"id": "teachers", "name": "Öğretmen alanı", "z0": 0.30, "z1": 6.30, "door_z": 3.30,
		"window_z": 3.30, "window_w": 1.6, "sill": 0.95, "window_h": 1.5},
	{"id": "infirmary", "name": "Revir", "z0": 6.55, "z1": 10.75, "door_z": 10.05,
		"window_z": 8.65, "window_w": 1.6, "sill": 0.95, "window_h": 1.5},
	{"id": "computer", "name": "Bilgisayar odası", "z0": 11.00, "z1": 15.75, "door_z": 13.30,
		"window_z": 13.40, "window_w": 1.6, "sill": 0.95, "window_h": 1.5},
	{"id": "vice_principal", "name": "Müdür yardımcısı odası", "z0": 16.00, "z1": 20.35,
		"door_z": 18.00, "window_z": 18.20, "window_w": 1.6, "sill": 0.95, "window_h": 1.5},
	{"id": "wc", "name": "Tuvalet", "z0": 20.60, "z1": 23.55, "door_z": 21.90,
		"window_z": 22.10, "window_w": 1.0, "sill": 1.4, "window_h": 0.9},
	{"id": "storage", "name": "Depo", "z0": 23.80, "z1": 27.00, "door_z": 25.20,
		"window_z": 25.40, "window_w": 1.0, "sill": 1.4, "window_h": 0.9},
]
const GROUND_SOUTH_WINDOW_X := -4.5          # öğretmen alanı güney pencere merkezi
const LAVABO_Z0 := 6.55
const LAVABO_Z1 := 9.25
const LAVABO_CABINETS := 6
const LAVABO_BASINS := 5
const LAVABO_SIGN := "LAVABO"
const ENTRANCE_SKY_CEILING_Z1 := 9.25

# --- Merdiven (batı kanadı, sol tarafta) ---
const STAIR_Z0 := 27.25
const STAIR_Z1 := 37.75
const STAIR_DOOR_Z := 27.7                 # zemin kattan merdiven kapısı (z0)
const STAIR_OPEN_Z0 := 35.0                # üst katlarda koridora açıklık
const STAIR_OPEN_Z1 := 37.2
const STAIR_STEPS := 18
const STAIR_FLIGHT_Z0 := 28.85
const STAIR_FLIGHT_Z1 := 33.89
const STAIR_UP_X0 := -5.9
const STAIR_UP_X1 := -4.0
const STAIR_BASEMENT_X0 := -8.4
const STAIR_BASEMENT_X1 := -6.4
const STAIR_RAIL_X := -6.15
const STAIR_GATE_H := 1.2
const STAIR_WINDOW_Z0 := 35.5
const STAIR_WINDOW_Z1 := 36.8
const STAIR_SIGN_CLOSED := "BODRUM (KAPALI)"

# --- Yemekhane (kuzey blok, zemin kat) ---
const DINING_WALL_Z0 := 37.75
const DINING_Z0 := 38.0
const DINING_Z1 := 67.7
const DINING_X0 := -8.4
const DINING_X1 := 7.1
const DINING_DOOR_X0 := -0.6
const DINING_DOOR_X1 := 1.8
const DINING_DOOR_H := 2.4
const DINING_TABLE_COL_X := [-5.6, -2.1, 1.35, 4.8]
const DINING_TABLE_ROW_Z0 := 49.0
const DINING_TABLE_ROW_STEP := 3.3
const DINING_TABLE_ROWS := 6
const DINING_TABLE_SIZE := Vector3(0.8, 0.75, 2.0)     # x, y, z
const DINING_CHAIRS_PER_SIDE := 4
const DINING_CHAIR_OFFSETS_Z := [-0.75, -0.25, 0.25, 0.75]
const DINING_CHAIR_SIZE := Vector3(0.42, 0.45, 0.42)
const DINING_LONG_TABLE_X := -6.6
const DINING_LONG_TABLE_Z := [40.5, 44.2]
const DINING_LONG_TABLE_SIZE := Vector3(0.9, 0.8, 3.0)
const BREAD_RACK_X := -8.1                 # batı duvarına dayalı (x -8.4..-7.8)
const BREAD_RACK_Z := [40.6, 44.3]
const BREAD_RACK_SIZE := Vector3(0.5, 1.8, 2.4)
const KITCHEN_DOOR_Z0 := 53.0
const KITCHEN_DOOR_Z1 := 55.0
const KITCHEN_DOOR_H := 2.2
const KITCHEN_SIGN := "MUTFAK (OTOMATİK KAPI)"
const DINING_STAIR_SIGN := "YEMEKHANE"
const DINING_WEST_WINDOW_Z := [39.8, 43.0, 46.6, 50.2, 53.8, 57.4, 61.0, 64.6]
const DINING_EAST_WINDOW_Z := [39.5, 42.5, 45.5, 48.5, 51.0, 57.0, 60.0, 63.0, 65.5]
const DINING_NORTH_WINDOW_X := [-4.5, 0.6, 4.5]
const DINING_WINDOW_W := 1.8
const DINING_WINDOW_SILL := 1.0
const DINING_WINDOW_H := 1.6

# --- Yatak katları (1. ve 2. kat aynı kodla üretilir) ---
const DORM_PARTITION := 0.25
const SOUTH_DORM_COUNT := 7
const SOUTH_DORM_Z0 := 0.3
const SOUTH_DORM_W := 3.6
const SOUTH_DORM_BEDS := [4, 6, 6, 6, 6, 6, 6]
const NORTH_DORM_COUNT := 7
const NORTH_DORM_Z0 := 38.0
const NORTH_DORM_W := 4.02857
const NORTH_DORM_BEDS := [6, 6, 6, 6, 6, 6, 4]
const CABINETS_PER_DORM := 8
const DORM_BED_SIZE := Vector3(2.0, 0.5, 0.9)          # x uzunluk, y, z genişlik
const DORM_CABINET_SIZE := Vector3(0.5, 1.8, 0.45)     # x derinlik, y, z genişlik
const DORM_CUBICLE_SIZE := Vector3(1.1, 2.0, 1.1)
const DORM_WALL_ORANGE := false                        # true: turuncu duvar; false: beyaz/bej

# --- Etüt bölümü (1. ve 2. katta, koridorun doğu tarafı) ---
const ETUT_Z0 := 34.8
const ETUT_ROOM_W := 3.89375
const ETUT_HALL_COUNT := 7
const ETUT_MESCIT_COUNT := 1
const STUDY_PLACES_PER_HALL := 16
const ETUT_GRID := 4                                   # 4 x 4 çalışma yeri
const ETUT_SIGN_PREFIX := "ETÜT SALONU-"
const MESCIT_SIGN := "MESCİT"
const ETUT_FLOOR_SWITCH_Z := 34.0                      # bu z'den kuzeyde gri karo / krem duvar
const CORRIDOR_WINDOW_Z := [2.2, 5.6, 9.0, 12.4, 15.8, 19.2, 22.6, 26.0, 29.4, 32.8]
const GROUND_CORRIDOR_WINDOW_Z := [2.3, 11.5, 15.0, 18.5, 22.0, 25.5, 29.0, 32.5]

# --- Doğuş ve soba (1. kat, güney sıradaki 1. yatakhane) ---
const SPAWN_LEVEL := 1
const SPAWN_DORM_INDEX := 0
const SPAWN_LOCAL := Vector3(-2.8, 0.02, 2.2)          # kata göre y eklenir
const SPAWN_YAW_DEG := 90.0                             # batıya (pencere/yataklara) bakar
const STOVE_LOCAL := Vector3(-3.3, 0.02, 2.85)

# --- Görünürlük / performans ---
const ZONE_SOUTH_END := 27.25
const ZONE_MID_END := 38.0
const ZONE_HIDE_DIST := 42.0


## Yerel noktayı dünya noktasına çevirir.
static func to_world(local: Vector3) -> Vector3:
	var b := Basis.from_euler(Vector3(0.0, deg_to_rad(WORLD_ROTATION_Y_DEG), 0.0))
	return WORLD_POSITION + b * local


## Yerel bakış açısını (yaw, derece) dünya yaw'ına çevirir.
static func world_yaw(local_yaw_deg: float) -> float:
	return deg_to_rad(local_yaw_deg + WORLD_ROTATION_Y_DEG)


static func is_in_footprint(x: float, z: float) -> bool:
	if z >= ANNEX_Z0 and z < Z_SOUTH:
		return x >= ANNEX_X0 and x <= ANNEX_X1
	if z < Z_SOUTH or z > Z_NORTH:
		return false
	if z <= Z_NOTCH:
		return x >= X_WEST and x <= X_EAST_SOUTH
	return x >= X_WEST and x <= X_EAST_NORTH
