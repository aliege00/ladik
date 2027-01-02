class_name PansiyonConfig
extends RefCounted

## Pansiyon: bütün ölçüler (1 birim = 1 m) ve yerleşim tek bu dosyada.
## Yerel koordinat: giriş (0, 0, 0); +z girişten ileri, +x girişte sağ, +y yukarı.

# --- Dünya yerleşimi ---
# Akpınar Fen Lisesi yerleşkesi: OSM binalarıyla çakışmayan yer; y = arazi + 0.85 m.
const WORLD_POSITION := Vector3(-45.9, 0.85, 43.0)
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
const FOUNDATION_DEPTH := 4.7
const DOOR_W := 1.0
const DOOR_H := 2.2
const DOUBLE_DOOR_W := 1.8
const ENTRANCE_W := 1.8
const ENTRANCE_H := 2.4
const WINDOW_W := 1.6
const WINDOW_SILL := 0.95
const WINDOW_H := 1.5
const CORRIDOR_W := 3.6
const WAINSCOT_H := 0.93
const RAIL_HEIGHT := 1.05

# --- Bina tabanı (dış yüzler) ---
const X_WEST := -9.35
const X_EAST := 9.35
const X_W_IN := -9.05
const X_E_IN := 9.05
const Z_SOUTH := 0.0
const Z_S_IN := 0.30
const Z_NORTH := 86.15
const Z_N_IN := 85.85

# Dış duvar katmanları (dış kabuk + iç kaplama)
const EXT_W_OUT0 := -9.35
const EXT_W_OUT1 := -9.20
const EXT_W_IN0 := -9.20
const EXT_W_IN1 := -9.05
const EXT_E_IN0 := 9.05
const EXT_E_IN1 := 9.20
const EXT_E_OUT0 := 9.20
const EXT_E_OUT1 := 9.35
const EXT_S_OUT0 := 0.0
const EXT_S_OUT1 := 0.15
const EXT_S_IN0 := 0.15
const EXT_S_IN1 := 0.30
const EXT_N_IN0 := 85.85
const EXT_N_IN1 := 86.00
const EXT_N_OUT0 := 86.00
const EXT_N_OUT1 := 86.15

# Koridor 3.6 m; batı/doğu odaları 7 x 7 m (iç ölçü)
const CORRIDOR_X0 := -1.8
const CORRIDOR_X1 := 1.8
const WEST_ROOM_X0 := -9.05
const WEST_ROOM_X1 := -2.05
const EAST_ROOM_X0 := 2.05
const EAST_ROOM_X1 := 9.05

# --- Güney uçtaki ek blok: giriş holü (zemin), banyo + tuvalet (üst katlar) ---
const ANNEX_Z0 := -3.9
const ANNEX_Z1 := 0.0
const ANNEX_X0 := -5.0
const ANNEX_X1 := 5.0
const ANNEX_X_IN0 := -4.7
const ANNEX_X_IN1 := 4.7
const ANNEX_Z_IN0 := -3.6
const ANNEX_DOOR_Z := -1.65
const ANNEX_ENTRANCE_X0 := -0.9
const ANNEX_ENTRANCE_X1 := 0.9
const ANNEX_SIGN_BATH := "BANYO"
const ANNEX_SIGN_WC := "TUVALET"
# Ek blok dış duvar katmanları
const ANNEX_W_OUT0 := -5.0
const ANNEX_W_OUT1 := -4.85
const ANNEX_W_IN0 := -4.85
const ANNEX_W_IN1 := -4.7
const ANNEX_E_IN0 := 4.7
const ANNEX_E_IN1 := 4.85
const ANNEX_E_OUT0 := 4.85
const ANNEX_E_OUT1 := 5.0
const ANNEX_S_OUT0 := -3.9
const ANNEX_S_OUT1 := -3.75
const ANNEX_S_IN0 := -3.75
const ANNEX_S_IN1 := -3.6
# Ek blok pencereleri
const ANNEX_WIN_S_LEFT_X := -3.3
const ANNEX_WIN_S_RIGHT_X := 3.2
const ANNEX_WIN_RIGHT_W := 1.6
const ANNEX_UPPER_CORRIDOR_WIN_X := 0.0
const ANNEX_SIDE_WIN_Z := -1.8

# --- Dış giriş basamakları (ek bloğun güneyi, araziye iner) ---
const EXT_STEPS := 8
const EXT_STEP_RISE := 0.16
const EXT_STEP_RUN := 0.30
const EXT_STEP_W := 2.4

# --- Oda dizilimi: 6 oda (güney) + merdiven bölgesi + 5 oda (kuzey) ---
const BAY_W := 7.0
const BAY_PITCH := 7.25
const SOUTH_BAYS := 6
const NORTH_BAYS := 5
const SOUTH_DORM_COUNT := 6
const NORTH_ROOM_Z0 := 49.85
const ZONE_SOUTH_END := 29.0
const ZONE_MID_END := 50.2
const ZONE_HIDE_DIST := 95.0

# --- Zemin kat: batı kanadındaki 6 oda (7 x 7 m) ---
const GROUND_LEFT_ROOMS := [
	{"id": "teachers", "name": "Öğretmen alanı", "z0": 0.30, "z1": 7.30, "door_z": 3.80,
		"window_z": 3.80, "window_w": 1.6, "sill": 0.95, "window_h": 1.5},
	{"id": "infirmary", "name": "Revir", "z0": 7.55, "z1": 14.55, "door_z": 11.05,
		"window_z": 11.05, "window_w": 1.6, "sill": 0.95, "window_h": 1.5},
	{"id": "computer", "name": "Bilgisayar odası", "z0": 14.80, "z1": 21.80, "door_z": 18.30,
		"window_z": 18.30, "window_w": 1.6, "sill": 0.95, "window_h": 1.5},
	{"id": "vice_principal", "name": "Müdür yardımcısı odası", "z0": 22.05, "z1": 29.05,
		"door_z": 25.55, "window_z": 25.55, "window_w": 1.6, "sill": 0.95, "window_h": 1.5},
	{"id": "wc", "name": "Tuvalet", "z0": 29.30, "z1": 36.30, "door_z": 32.80,
		"window_z": 32.80, "window_w": 1.0, "sill": 1.4, "window_h": 0.9},
	{"id": "storage", "name": "Depo", "z0": 36.55, "z1": 43.55, "door_z": 40.05,
		"window_z": 40.05, "window_w": 1.0, "sill": 1.4, "window_h": 0.9},
]
const LAVABO_Z0 := 5.4
const LAVABO_Z1 := 8.8
const LAVABO_CABINETS := 6
const LAVABO_BASINS := 5
const LAVABO_SIGN := "LAVABO"
const ENTRANCE_SKY_CEILING_Z1 := 8.8
# Zemin kat doğu holü: koridora açılan geniş kemerler
const EAST_HALL_OPEN_Z := [11.05, 32.80]
const EAST_HALL_OPEN_W := 2.4

# --- Merdiven: her katta 2 kol (10 basamak) + yarım sahanlık ---
const STAIR_ZONE_Z0 := 43.80
const STAIR_FLIGHT_Z0 := 45.00
const STAIR_FLIGHT_Z1 := 48.00
const STAIR_ZONE_Z1 := 49.60
const STAIR_STEPS := 10
const STAIR_RISE := 0.16
const STAIR_RUN := 0.30
const STAIR_HALF := 1.6
const STAIR_A_X0 := -9.05
const STAIR_A_X1 := -7.45
const STAIR_B_X0 := -7.45
const STAIR_B_X1 := -5.85
const STAIR_X1 := -5.85
const STAIR_OPEN_Z0 := 43.95
const STAIR_OPEN_Z1 := 45.55
const STAIR_START_Z := 45.00
const STAIR_SIGN_CLOSED := "BODRUM (KAPALI)"

# --- Bodrum merdiveni (kilitli demir kapı) ---
const BASEMENT_X0 := -4.75
const BASEMENT_X1 := -3.05
const BASEMENT_Z0 := 47.20
const BASEMENT_FLIGHT_Z1 := 48.40
const BASEMENT_LAND_Z1 := 49.60
const BASEMENT_STEPS := 4
const BASEMENT_FLOOR := -0.64
const BASEMENT_DOOR_X0 := -4.40
const BASEMENT_DOOR_X1 := -3.40
const BASEMENT_DOOR_H := 2.0

# --- Yemekhane (kuzey blok, zemin kat) ---
const DINING_WALL_Z0 := 49.60
const DINING_Z0 := 49.85
const DINING_Z1 := 85.85
const DINING_X0 := -9.05
const DINING_X1 := 9.05
const DINING_DOOR_X0 := -0.9
const DINING_DOOR_X1 := 0.9
const DINING_DOOR_H := 2.4
const DINING_TABLE_COL_X := [-6.4, -2.1, 2.1, 6.4]
const DINING_TABLE_ROW_Z0 := 61.5
const DINING_TABLE_ROW_STEP := 3.9
const DINING_TABLE_ROWS := 6
const DINING_TABLE_SIZE := Vector3(0.8, 0.75, 2.0)
const DINING_CHAIRS_PER_SIDE := 4
const DINING_CHAIR_OFFSETS_Z := [-0.75, -0.25, 0.25, 0.75]
const DINING_CHAIR_SIZE := Vector3(0.42, 0.45, 0.42)
const DINING_LONG_TABLE_X := -7.0
const DINING_LONG_TABLE_Z := [52.5, 56.2]
const DINING_LONG_TABLE_SIZE := Vector3(0.9, 0.8, 3.0)
const BREAD_RACK_X := -8.75
const BREAD_RACK_Z := [52.6, 56.3]
const BREAD_RACK_SIZE := Vector3(0.5, 1.8, 2.4)
const KITCHEN_DOOR_Z0 := 64.6
const KITCHEN_DOOR_Z1 := 66.6
const KITCHEN_DOOR_H := 2.2
const KITCHEN_SIGN := "MUTFAK (OTOMATİK KAPI)"
const DINING_STAIR_SIGN := "YEMEKHANE"
const DINING_WEST_WINDOW_Z := [53.4, 56.9, 60.4, 63.9, 67.4, 70.9, 74.4, 77.9, 81.9]
const DINING_EAST_WINDOW_Z := [52.8, 56.3, 59.8, 63.0, 68.5, 72.0, 75.5, 79.0, 82.5]
const DINING_NORTH_WINDOW_X := [-5.5, 0.0, 5.5]
const DINING_WINDOW_W := 1.8
const DINING_WINDOW_SILL := 1.0
const DINING_WINDOW_H := 1.6

# --- Yatakhane / etüt / mescit (1. ve 2. kat) ---
const DORM_PARTITION := 0.25
const DORM_BEDS := 6
const CABINETS_PER_DORM := 8
const DORM_BED_SIZE := Vector3(2.0, 0.5, 0.9)
const DORM_CABINET_SIZE := Vector3(0.5, 1.8, 0.45)
const DORM_CUBICLE_SIZE := Vector3(1.1, 2.0, 1.1)
const DORM_WALL_ORANGE := false
const ETUT_HALL_COUNT := 7
const ETUT_MESCIT_COUNT := 1
const STUDY_PLACES_PER_HALL := 16
const ETUT_GRID := 4
const ETUT_SIGN_PREFIX := "ETÜT SALONU-"
const MESCIT_SIGN := "MESCİT"
const EAST_HALL_WINDOW_Z := [3.80, 11.05, 18.30, 25.55, 32.80, 40.05]
const STAIR_EAST_WINDOW_Z := 46.70
const STAIR_WINDOW_Z := 47.30

# --- Doğuş ve soba (1. kat, güney sıradaki 1. yatakhane) ---
const SPAWN_LEVEL := 1
const SPAWN_DORM_INDEX := 0
const SPAWN_LOCAL := Vector3(-4.6, 0.02, 3.8)
const SPAWN_YAW_DEG := 90.0
const STOVE_LOCAL := Vector3(-6.0, 0.02, 3.8)


static func south_bay_z0(i: int) -> float:
	return Z_S_IN + i * BAY_PITCH


static func north_bay_z0(i: int) -> float:
	return NORTH_ROOM_Z0 + i * BAY_PITCH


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
	return x >= X_WEST and x <= X_EAST
