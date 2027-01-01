extends Node3D

const UPDATE_RELEASE_API = "https://api.github.com/repos/andresok130211-blip/Prezident1/releases/tags/android-latest"

const DAY_TITLES = [
    "",
    "ДЕНЬ 1 — А КАК Я СЮДА ПОПАЛ?",
    "ДЕНЬ 2 — ТРЕШОВЫЙ КРИЗИС",
    "ДЕНЬ 3 — ВСЁ ИЛИ НИЧЕГО",
    "ДЕНЬ 4 — НАРОДНЫЙ ЗАПРОС",
    "ДЕНЬ 5 — ИНОПЛАНЕТЯНЕ И ПРОЧЕЕ",
    "ДЕНЬ 6 — ВЕЛИКИЙ ВЕНИК",
    "ДЕНЬ 7 — ФИНАЛ И ГЕНА"
]

var rng = RandomNumberGenerator.new()
var day = 1
var started = false
var has_save = false
var save_error_notified = false
var material_cache: Dictionary = {}
var npc_scene_cache: Dictionary = {}
var game_over = false
var won = false

var papers = 0
var phone_checked = false
var broom_count = 0
var edicts = 0
var day2_progress = 0
var day4_progress = 0
var day5_progress = 0
var day6_progress = 0
var boss_hp = 3
var gena_dodges = 0
var lawyer_defeated = false
var final_choice_pending = false
var gena_fight_started = false
var conference_good = 0
var trezh = 0
var people = 55
var army = 50
var caps = 12
var gingerbread = 8
var folders = 3
var paper_balls = 3
var alien_is_minister = false
var clubs_united = false
var message = "Нажми «Начать» и постарайся не уронить страну."

var room
var event_props
var game_ui
var intro_panel
var stats_label
var story_label
var actions_grid
var people_bar: ProgressBar
var army_bar: ProgressBar
var trezh_bar: ProgressBar
var people_meter_label: Label
var army_meter_label: Label
var trezh_meter_label: Label
var chronicle: Array[String] = []
var update_request: HTTPRequest
var update_check_in_progress = false

func _ready():
    rng.randomize()
    Engine.max_fps = 60
    _load_saved_game()
    _build_world()
    _build_ui()
    _setup_update_checker()

func _build_world():
    var env_node = WorldEnvironment.new()
    var env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#1e2e42")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#c5d2e5")
    env.ambient_light_energy = 0.58
    env.ambient_light_sky_contribution = 0.0
    env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.0
    env.adjustment_enabled = true
    env.adjustment_brightness = 1.025
    env.adjustment_contrast = 1.08
    env.adjustment_saturation = 1.12
    env_node.environment = env
    add_child(env_node)

    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -24.0, 0.0)
    sun.light_color = Color("#ffe8cf")
    sun.light_energy = 1.18
    sun.shadow_enabled = true
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    sun.directional_shadow_max_distance = 16.0
    sun.directional_shadow_fade_start = 0.82
    sun.shadow_bias = 0.06
    sun.shadow_normal_bias = 1.4
    add_child(sun)

    var room_fill = OmniLight3D.new()
    room_fill.name = "SoftOfficeFill"
    room_fill.position = Vector3(0.0, 3.35, 1.0)
    room_fill.light_color = Color("#c8ddff")
    room_fill.light_energy = 0.32
    room_fill.omni_range = 7.0
    room_fill.shadow_enabled = false
    add_child(room_fill)

    var camera = Camera3D.new()
    camera.position = Vector3(0.0, 3.25, 8.8)
    camera.fov = 54.0
    camera.current = true
    add_child(camera)
    camera.look_at(Vector3(0.0, 1.55, -0.35), Vector3.UP)

    room = Node3D.new()
    room.name = "ProceduralOffice"
    add_child(room)
    event_props = Node3D.new()
    event_props.name = "EventProps"
    room.add_child(event_props)

    _make_box(room, "Floor", Vector3(0, -0.2, 0), Vector3(10, 0.35, 9), Color("#6d7077"))
    _make_box(room, "BackWallLeft", Vector3(-3.65, 2.35, -4.25), Vector3(2.7, 5.0, 0.22), Color("#29435a"))
    _make_box(room, "BackWallRight", Vector3(3.65, 2.35, -4.25), Vector3(2.7, 5.0, 0.22), Color("#29435a"))
    _make_box(room, "LeftWall", Vector3(-5.0, 2.2, 0), Vector3(0.22, 4.8, 8.5), Color("#344b60"))
    _make_box(room, "RightWall", Vector3(5.0, 2.2, 0), Vector3(0.22, 4.8, 8.5), Color("#344b60"))
    _make_box(room, "WindowTop", Vector3(0, 4.0, -4.18), Vector3(4.65, 0.14, 0.22), Color("#d1d5dd"))
    _make_box(room, "WindowBottom", Vector3(0, 1.12, -4.18), Vector3(4.65, 0.14, 0.22), Color("#d1d5dd"))
    _make_box(room, "WindowMiddle", Vector3(0, 2.55, -4.12), Vector3(0.12, 2.85, 0.22), Color("#d1d5dd"))
    _make_box(room, "WindowSideLeft", Vector3(-2.26, 2.55, -4.12), Vector3(0.1, 2.85, 0.22), Color("#d1d5dd"))
    _make_box(room, "WindowSideRight", Vector3(2.26, 2.55, -4.12), Vector3(0.1, 2.85, 0.22), Color("#d1d5dd"))
    _make_box(room, "WindowCrossbar", Vector3(0, 3.35, -4.105), Vector3(4.55, 0.07, 0.12), Color("#aab8c2"))
    _make_city_view()
    _make_office_finish()
    _make_office_detail_pass()

    _make_box(room, "CeilingLightBase", Vector3(0, 4.55, -0.3), Vector3(1.65, 0.08, 0.55), Color("#d7cba9"))
    var ceiling_glow = _make_box(room, "CeilingLightGlow", Vector3(0, 4.48, -0.3), Vector3(1.38, 0.025, 0.35), Color("#ffe8a8"))
    ceiling_glow.material_override = _make_material(Color("#ffe8a8"), 0.35, 0.0, 0.8)
    _make_box(room, "OfficeRug", Vector3(0, -0.005, -1.85), Vector3(5.4, 0.035, 3.0), Color("#314b61"))
    _make_box(room, "OfficeRugBorder", Vector3(0, 0.016, -1.85), Vector3(5.08, 0.012, 2.68), Color("#c59c59"))
    _make_box(room, "BookcaseBack", Vector3(4.15, 1.65, 0.15), Vector3(0.95, 3.3, 0.22), Color("#62452f"))
    for shelf_y in [0.55, 1.35, 2.15, 2.95]:
        _make_box(room, "BookcaseShelf", Vector3(4.15, shelf_y, 0.32), Vector3(0.92, 0.09, 0.58), Color("#9a7047"))
    var book_colors = [Color("#bd6256"), Color("#d4b36a"), Color("#608d86"), Color("#6e7fa7")]
    for row_index in range(3):
        for book_index in range(4):
            var book_x = 3.83 + float(book_index) * 0.2
            var book_y = 0.9 + float(row_index) * 0.8
            _make_box(room, "Book_%d_%d" % [row_index, book_index], Vector3(book_x, book_y, 0.28), Vector3(0.14, 0.48, 0.28), book_colors[(row_index + book_index) % book_colors.size()])
    _make_box(room, "PresidentDeskTop", Vector3(0, 1.05, 0.4), Vector3(3.9, 0.2, 1.35), Color("#70482f"))
    for x in [-1.65, 1.65]:
        for z in [-0.08, 0.88]:
            _make_box(room, "DeskLeg", Vector3(x, 0.48, z), Vector3(0.16, 1.0, 0.16), Color("#4b3327"))
    _make_box(room, "DeskFront", Vector3(0, 0.73, 1.03), Vector3(3.85, 0.58, 0.12), Color("#805538"))
    _make_box(room, "DeskDrawerLeft", Vector3(-1.05, 0.79, 1.105), Vector3(1.0, 0.22, 0.045), Color("#986844"))
    _make_box(room, "DeskDrawerRight", Vector3(1.05, 0.79, 1.105), Vector3(1.0, 0.22, 0.045), Color("#986844"))
    _make_box(room, "DeskDrawerHandleLeft", Vector3(-1.05, 0.79, 1.135), Vector3(0.24, 0.035, 0.035), Color("#d3b16c"))
    _make_box(room, "DeskDrawerHandleRight", Vector3(1.05, 0.79, 1.135), Vector3(0.24, 0.035, 0.035), Color("#d3b16c"))
    _make_box(room, "KeyboardBase", Vector3(0.0, 1.165, 0.64), Vector3(0.78, 0.045, 0.26), Color("#343e4a"))
    var key_positions: Array = []
    for key_row in range(3):
        for key_col in range(11):
            key_positions.append(Vector3(-0.34 + float(key_col) * 0.068, 1.193, 0.55 + float(key_row) * 0.075))
    _make_multi_box(room, "KeyboardKeys", Vector3(0.045, 0.012, 0.035), key_positions, Color("#aeb9c4"))
    _make_box(room, "Mouse", Vector3(0.57, 1.18, 0.64), Vector3(0.12, 0.055, 0.17), Color("#c6d1d8"))
    _make_box(room, "MouseButton", Vector3(0.57, 1.211, 0.59), Vector3(0.025, 0.008, 0.06), Color("#546777"))
    _make_box(room, "MonitorBody", Vector3(0.15, 1.58, -0.12), Vector3(1.05, 0.68, 0.12), Color("#242c37"))
    var monitor_screen = _make_box(room, "MonitorScreen", Vector3(0.15, 1.59, -0.045), Vector3(0.91, 0.51, 0.025), Color("#6ad5bc"))
    monitor_screen.material_override = _make_material(Color("#6ad5bc"), 0.24, 0.0, 1.25)
    _make_box(room, "MonitorStand", Vector3(0.15, 1.2, -0.1), Vector3(0.15, 0.18, 0.12), Color("#454e59"))
    _make_box(room, "MonitorBezelAccent", Vector3(0.15, 1.94, -0.047), Vector3(0.98, 0.035, 0.028), Color("#586879"))
    _make_box(room, "PaperStack", Vector3(-1.05, 1.18, 0.1), Vector3(0.75, 0.055, 0.55), Color("#f2e9d5"))
    _make_box(room, "FolderRed", Vector3(1.15, 1.18, 0.28), Vector3(0.72, 0.07, 0.52), Color("#cf5650"))
    _make_box(room, "DeskPhone", Vector3(-1.55, 1.22, -0.15), Vector3(0.42, 0.13, 0.3), Color("#282f38"))
    var phone_screen = _make_box(room, "PhoneScreen", Vector3(-1.55, 1.3, -0.12), Vector3(0.25, 0.025, 0.12), Color("#8ce8ce"))
    phone_screen.material_override = _make_material(Color("#8ce8ce"), 0.25, 0.0, 0.9)
    _make_box(room, "PhoneKeypad", Vector3(-1.55, 1.225, -0.12), Vector3(0.18, 0.012, 0.12), Color("#596674"))
    _make_cylinder(room, "CoffeeMug", Vector3(1.65, 1.23, -0.08), 0.13, 0.22, Color("#eee5d3"), 12)
    _make_cylinder(room, "CoffeeSurface", Vector3(1.65, 1.345, -0.08), 0.105, 0.015, Color("#4b3023"), 12)
    _make_box(room, "MugHandle", Vector3(1.79, 1.24, -0.08), Vector3(0.08, 0.12, 0.08), Color("#eee5d3"))
    var nameplate = Label3D.new()
    nameplate.name = "PresidentNameplate"
    nameplate.text = "ВАЛЕРА  •  И.О. ПРЕЗИДЕНТА"
    nameplate.font_size = 40
    nameplate.pixel_size = 0.003
    nameplate.modulate = Color("#f4d58d")
    nameplate.position = Vector3(0.0, 0.86, 1.105)
    room.add_child(nameplate)

    _make_box(room, "Cabinet", Vector3(-4.15, 1.1, -1.25), Vector3(1.05, 2.2, 0.75), Color("#79523c"))
    for y in [0.55, 1.05, 1.55]:
        _make_box(room, "CabinetShelf", Vector3(-4.15, y, -0.83), Vector3(0.96, 0.06, 0.08), Color("#c19a69"))
    var flag_pole = _make_box(room, "FlagPole", Vector3(4.12, 1.55, -2.8), Vector3(0.07, 3.1, 0.07), Color("#c4c7cc"))
    flag_pole.material_override = _make_material(Color("#c4c7cc"), 0.28, 0.62)
    _make_box(room, "Flag", Vector3(3.78, 2.52, -2.8), Vector3(0.72, 0.48, 0.06), Color("#e3b14a"))
    _make_box(room, "FlagStripe", Vector3(3.78, 2.52, -2.75), Vector3(0.72, 0.12, 0.025), Color("#4b9a77"))

    _make_cylinder(room, "PlantPot", Vector3(-4.1, 0.35, 2.65), 0.37, 0.45, Color("#b46a43"), 10)
    _make_sphere(room, "PlantLeavesA", Vector3(-4.1, 1.0, 2.65), 0.48, Color("#4b9b69"))
    _make_sphere(room, "PlantLeavesB", Vector3(-3.8, 1.05, 2.7), 0.32, Color("#65b879"))
    _make_sphere(room, "PlantLeavesC", Vector3(-4.35, 1.18, 2.7), 0.3, Color("#378c5c"))

    _make_character(room, Vector3(-2.55, 0.0, -0.85), Color("#4e7895"), Color("#d5ad87"), false)
    _make_character(room, Vector3(2.7, 0.0, -1.05), Color("#7a6e9c"), Color("#d6ad8e"), false)
    _make_office_props()

func _make_office_props():
    # A compact visitor sofa and side table make the office feel inhabited.
    _make_box(room, "VisitorSofaBase", Vector3(-3.55, 0.36, 1.05), Vector3(1.55, 0.28, 0.72), Color("#334f66"))
    _make_box(room, "VisitorSofaBack", Vector3(-3.55, 0.83, 0.72), Vector3(1.55, 0.76, 0.18), Color("#405f78"))
    _make_box(room, "VisitorSofaArmLeft", Vector3(-4.32, 0.58, 1.03), Vector3(0.18, 0.52, 0.72), Color("#294256"))
    _make_box(room, "VisitorSofaArmRight", Vector3(-2.78, 0.58, 1.03), Vector3(0.18, 0.52, 0.72), Color("#294256"))
    for cushion_x in [-3.95, -3.55, -3.15]:
        _make_box(room, "VisitorSofaCushion", Vector3(cushion_x, 0.56, 0.98), Vector3(0.34, 0.12, 0.48), Color("#67869a"))
    for leg_x in [-4.18, -2.92]:
        _make_box(room, "VisitorSofaLeg", Vector3(leg_x, 0.12, 1.12), Vector3(0.08, 0.24, 0.08), Color("#5b4536"))

    _make_cylinder(room, "SideTableTop", Vector3(-2.5, 0.56, 1.05), 0.42, 0.09, Color("#8b6547"), 12)
    _make_cylinder(room, "SideTableStem", Vector3(-2.5, 0.31, 1.05), 0.07, 0.42, Color("#594433"), 8)
    _make_cylinder(room, "SideTableFoot", Vector3(-2.5, 0.09, 1.05), 0.28, 0.08, Color("#594433"), 10)
    _make_cylinder(room, "SideTablePlantPot", Vector3(-2.5, 0.68, 1.05), 0.12, 0.18, Color("#b46a43"), 8)
    _make_sphere(room, "SideTablePlant", Vector3(-2.5, 0.85, 1.05), 0.2, Color("#5b9a68"))

    # A small desk lamp adds a warm highlight without adding another real-time light.
    _make_cylinder(room, "DeskLampBase", Vector3(-1.82, 1.18, 0.38), 0.16, 0.055, Color("#bd985c"), 12)
    _make_box(room, "DeskLampStem", Vector3(-1.82, 1.42, 0.38), Vector3(0.055, 0.46, 0.055), Color("#b9955d"))
    _make_cylinder(room, "DeskLampShade", Vector3(-1.82, 1.66, 0.38), 0.22, 0.18, Color("#d7bb82"), 12)
    var lamp_face = _make_box(room, "DeskLampFace", Vector3(-1.82, 1.56, 0.38), Vector3(0.25, 0.025, 0.25), Color("#ffe1a4"))
    lamp_face.material_override = _make_material(Color("#ffe1a4"), 0.45, 0.0, 0.5)

    # Small award on the bookcase.
    _make_box(room, "ShelfAwardBase", Vector3(4.14, 0.72, 0.34), Vector3(0.28, 0.09, 0.22), Color("#9b7548"))
    _make_cylinder(room, "ShelfAwardStem", Vector3(4.14, 0.91, 0.34), 0.045, 0.3, Color("#d3b56d"), 8)
    _make_sphere(room, "ShelfAwardTop", Vector3(4.14, 1.08, 0.34), 0.12, Color("#e1bd69"))

func _clear_event_props():
    if not is_instance_valid(event_props):
        return
    for child in event_props.get_children():
        event_props.remove_child(child)
        child.queue_free()

func _make_city_view():
    _make_box(room, "DistantSkyBackdrop", Vector3(0.0, 2.75, -5.78), Vector3(13.0, 5.0, 0.16), Color("#658eae"))
    _make_box(room, "DistantHorizon", Vector3(0.0, 0.28, -5.65), Vector3(13.0, 0.55, 0.2), Color("#718d82"))
    var colors = [Color("#d69b63"), Color("#89a4ad"), Color("#c9b67c"), Color("#7e9b83")]
    var window_multimesh = MultiMesh.new()
    window_multimesh.transform_format = MultiMesh.TRANSFORM_3D
    var window_mesh = BoxMesh.new()
    window_mesh.size = Vector3(0.22, 0.24, 0.035)
    window_multimesh.mesh = window_mesh
    window_multimesh.instance_count = 42

    var roof_multimesh = MultiMesh.new()
    roof_multimesh.transform_format = MultiMesh.TRANSFORM_3D
    var roof_mesh = BoxMesh.new()
    roof_mesh.size = Vector3(1.28, 0.08, 0.34)
    roof_multimesh.mesh = roof_mesh
    roof_multimesh.instance_count = 7
    var balcony_decks: Array = []
    var balcony_rails: Array = []
    var roof_antennas: Array = []

    var window_index = 0
    for i in range(7):
        var x = -5.4 + float(i) * 1.8
        var h = 1.4 + float((i * 7) % 4) * 0.42
        _make_box(room, "CityBlock" + str(i), Vector3(x, 0.45 + h * 0.5, -5.1), Vector3(1.2, h, 0.28), colors[i % colors.size()])
        for row_index in range(3):
            for column_index in range(2):
                var window_x = x - 0.28 + float(column_index) * 0.55
                var window_y = 0.45 + (float(row_index) + 0.5) * (h / 3.0)
                window_multimesh.set_instance_transform(window_index, Transform3D(Basis(), Vector3(window_x, window_y, -4.91)))
                window_index += 1
        roof_multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(x, 0.49 + h, -5.1)))
        var balcony_y = 0.45 + h * 0.52
        balcony_decks.append(Vector3(x, balcony_y, -4.79))
        balcony_rails.append(Vector3(x, balcony_y + 0.13, -4.68))
        roof_antennas.append(Vector3(x + 0.28, 0.68 + h, -5.1))

    _make_multi_box(room, "CityBalconyDecks", Vector3(0.96, 0.055, 0.22), balcony_decks, Color("#68747a"))
    _make_multi_box(room, "CityBalconyRails", Vector3(0.84, 0.055, 0.045), balcony_rails, Color("#d0c2a1"))
    _make_multi_box(room, "CityRoofAntennas", Vector3(0.035, 0.34, 0.035), roof_antennas, Color("#59616b"))

    var windows = MultiMeshInstance3D.new()
    windows.name = "CityWindows"
    windows.multimesh = window_multimesh
    windows.material_override = _make_material(Color("#f5d88b"), 0.38, 0.0, 0.34)
    room.add_child(windows)

    var roofs = MultiMeshInstance3D.new()
    roofs.name = "CityRoofCaps"
    roofs.multimesh = roof_multimesh
    roofs.material_override = _make_material(Color("#6b5960"))
    room.add_child(roofs)

    _make_box(room, "SidewalkFront", Vector3(0, 0.16, -5.05), Vector3(12.5, 0.18, 0.28), Color("#b7b4a6"))
    _make_box(room, "Street", Vector3(0, 0.05, -5.35), Vector3(12.5, 0.1, 0.45), Color("#525b63"))
    _make_box(room, "StreetFarCurb", Vector3(0, 0.13, -5.62), Vector3(12.5, 0.14, 0.16), Color("#c5c0ad"))
    var facade_trim_positions: Array = []
    var ac_positions: Array = []
    for building_index in range(7):
        var building_x = -5.4 + float(building_index) * 1.8
        var building_h = 1.4 + float((building_index * 7) % 4) * 0.42
        facade_trim_positions.append(Vector3(building_x, 0.48 + building_h * 0.5, -4.925))
        ac_positions.append(Vector3(building_x + 0.34, 0.78 + building_h * 0.34, -4.89))
    _make_multi_box(room, "CityFacadeCenterStrips", Vector3(0.035, 1.7, 0.025), facade_trim_positions, Color("#e0d4b8"))
    _make_multi_box(room, "CityAirConditioners", Vector3(0.22, 0.16, 0.12), ac_positions, Color("#d2d5d2"))
    for lane_x in [-4.2, -1.4, 1.4, 4.2]:
        _make_box(room, "StreetMarking", Vector3(lane_x, 0.108, -5.35), Vector3(0.9, 0.015, 0.045), Color("#e5d9b7"))

    for lamp_x in [-5.25, 5.25]:
        _make_cylinder(room, "StreetLampPole", Vector3(lamp_x, 1.18, -4.82), 0.045, 2.25, Color("#43515c"), 7)
        _make_box(room, "StreetLampArm", Vector3(lamp_x + (0.22 if lamp_x < 0.0 else -0.22), 2.22, -4.82), Vector3(0.5, 0.055, 0.07), Color("#43515c"))
        var lamp = _make_box(room, "StreetLampHead", Vector3(lamp_x + (0.42 if lamp_x < 0.0 else -0.42), 2.18, -4.82), Vector3(0.24, 0.08, 0.12), Color("#ffe0a0"))
        lamp.material_override = _make_material(Color("#ffe0a0"), 0.3, 0.0, 0.75)

    # Trees on the distant sidewalk add scale to the miniature town.
    for tree_x in [-2.7, 2.7]:
        _make_cylinder(room, "CityTreeTrunk", Vector3(tree_x, 0.53, -4.83), 0.075, 0.92, Color("#70513a"), 7)
        _make_sphere(room, "CityTreeCrown", Vector3(tree_x, 1.18, -4.83), 0.48, Color("#56845f"))
        _make_sphere(room, "CityTreeCrownHighlight", Vector3(tree_x - 0.18, 1.32, -4.79), 0.28, Color("#77a66e"))

    # Traffic light is a recognizable city detail, kept static and low-poly.
    _make_box(room, "CityTrafficLightPole", Vector3(3.45, 0.92, -4.76), Vector3(0.055, 1.8, 0.055), Color("#43515c"))
    _make_box(room, "CityTrafficLightBody", Vector3(3.45, 1.72, -4.76), Vector3(0.19, 0.52, 0.12), Color("#343d46"))
    var traffic_lens_y = [1.88, 1.73, 1.58]
    var traffic_lens_colors = [Color("#df6259"), Color("#e5bd62"), Color("#70b77c")]
    for lens_index in range(3):
        _make_sphere(room, "CityTrafficLightLens", Vector3(3.45, traffic_lens_y[lens_index], -4.685), 0.045, traffic_lens_colors[lens_index])

    var facade_window_sides: Array = []
    var facade_window_caps: Array = []
    var facade_window_crossbars: Array = []
    var facade_window_sills: Array = []
    var balcony_posts: Array = []
    var roofline_lips: Array = []
    var lower_facade_plinths: Array = []
    for building_index in range(7):
        var building_x = -5.4 + float(building_index) * 1.8
        var building_h = 1.4 + float((building_index * 7) % 4) * 0.42
        for row_index in range(3):
            for column_index in range(2):
                var window_x = building_x - 0.28 + float(column_index) * 0.55
                var window_y = 0.45 + (float(row_index) + 0.5) * (building_h / 3.0)
                for side_offset in [-0.145, 0.145]:
                    facade_window_sides.append(Vector3(window_x + side_offset, window_y, -4.875))
                for cap_offset in [-0.15, 0.15]:
                    facade_window_caps.append(Vector3(window_x, window_y + cap_offset, -4.875))
                facade_window_crossbars.append(Vector3(window_x, window_y, -4.87))
                facade_window_sills.append(Vector3(window_x, window_y - 0.17, -4.855))
        var balcony_y = 0.45 + building_h * 0.52
        for post_offset in [-0.36, 0.0, 0.36]:
            balcony_posts.append(Vector3(building_x + post_offset, balcony_y + 0.13, -4.65))
        roofline_lips.append(Vector3(building_x, 0.45 + building_h - 0.09, -4.925))
        lower_facade_plinths.append(Vector3(building_x, 0.51, -4.925))

    _make_multi_box(room, "FacadeWindowSideFrames", Vector3(0.025, 0.31, 0.035), facade_window_sides, Color("#e3d5ba"))
    _make_multi_box(room, "FacadeWindowTopBottomFrames", Vector3(0.31, 0.025, 0.035), facade_window_caps, Color("#e3d5ba"))
    _make_multi_box(room, "FacadeWindowCrossbars", Vector3(0.27, 0.018, 0.04), facade_window_crossbars, Color("#8b9ba0"))
    _make_multi_box(room, "FacadeWindowSills", Vector3(0.35, 0.045, 0.085), facade_window_sills, Color("#a8a69a"))
    _make_multi_box(room, "BalconyVerticalRails", Vector3(0.035, 0.27, 0.045), balcony_posts, Color("#d0c2a1"))
    _make_multi_box(room, "FacadeRooflineLips", Vector3(1.26, 0.055, 0.075), roofline_lips, Color("#d1b98f"))
    _make_multi_box(room, "FacadeLowerPlinths", Vector3(1.22, 0.09, 0.055), lower_facade_plinths, Color("#6c7780"))

    # Rooftop service equipment and facade drainage add a more believable urban silhouette.
    var rooftop_hvac_positions: Array = []
    var rooftop_vent_positions: Array = []
    var rooftop_vent_caps: Array = []
    var facade_downspout_positions: Array = []
    var downspout_bracket_positions: Array = []
    for building_index in range(7):
        var building_x = -5.4 + float(building_index) * 1.8
        var building_h = 1.4 + float((building_index * 7) % 4) * 0.42
        var roof_y = 0.49 + building_h
        rooftop_hvac_positions.append(Vector3(building_x - 0.30, roof_y + 0.13, -5.1))
        rooftop_vent_positions.append(Vector3(building_x + 0.39, roof_y + 0.17, -5.1))
        rooftop_vent_caps.append(Vector3(building_x + 0.39, roof_y + 0.34, -5.1))
        facade_downspout_positions.append(Vector3(building_x - 0.54, 0.45 + building_h * 0.5, -4.91))
        downspout_bracket_positions.append(Vector3(building_x - 0.54, 0.65, -4.88))
        downspout_bracket_positions.append(Vector3(building_x - 0.54, 0.45 + building_h - 0.15, -4.88))

    _make_multi_box(room, "CityRoofVentilationUnits", Vector3(0.34, 0.22, 0.25), rooftop_hvac_positions, Color("#7c8588"))
    _make_multi_box(room, "CityRoofVentStacks", Vector3(0.075, 0.28, 0.075), rooftop_vent_positions, Color("#59636a"))
    _make_multi_box(room, "CityRoofVentHoods", Vector3(0.15, 0.045, 0.14), rooftop_vent_caps, Color("#9ba2a2"))
    _make_multi_box(room, "CityFacadeDownspouts", Vector3(0.045, 1.0, 0.055), facade_downspout_positions, Color("#59636a"))
    _make_multi_box(room, "CityDownspoutClips", Vector3(0.10, 0.035, 0.065), downspout_bracket_positions, Color("#b1a58e"))

    # Sidewalk joints and a compact zebra crossing are static geometry.
    var sidewalk_joint_positions: Array = []
    for joint_index in range(15):
        sidewalk_joint_positions.append(Vector3(-5.6 + float(joint_index) * 0.8, 0.253, -5.05))
    _make_multi_box(room, "SidewalkJointLines", Vector3(0.012, 0.008, 0.24), sidewalk_joint_positions, Color("#96958d"))
    var crosswalk_positions: Array = []
    for stripe_index in range(5):
        crosswalk_positions.append(Vector3(-0.36 + float(stripe_index) * 0.18, 0.112, -5.35))
    _make_multi_box(room, "StreetCrosswalk", Vector3(0.075, 0.018, 0.34), crosswalk_positions, Color("#eee9dc"))

func _make_multi_box(parent: Node3D, node_name: String, box_size: Vector3, positions: Array, color: Color) -> MultiMeshInstance3D:
    var multi = MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    var mesh = BoxMesh.new()
    mesh.size = box_size
    multi.mesh = mesh
    multi.instance_count = positions.size()
    for index in range(positions.size()):
        var point: Vector3 = positions[index]
        multi.set_instance_transform(index, Transform3D(Basis(), point))
    var instance = MultiMeshInstance3D.new()
    instance.name = node_name
    instance.multimesh = multi
    instance.material_override = _make_material(color)
    parent.add_child(instance)
    return instance

func _make_office_finish():
    var floor_x_lines: Array = []
    var floor_z_lines: Array = []
    for index in range(9):
        floor_x_lines.append(Vector3(-4.35 + float(index) * 1.08, -0.016, 0.0))
        floor_z_lines.append(Vector3(0.0, -0.016, -3.7 + float(index) * 0.92))
    _make_multi_box(room, "FloorInlayX", Vector3(0.012, 0.012, 7.5), floor_x_lines, Color("#8c8d8c"))
    _make_multi_box(room, "FloorInlayZ", Vector3(8.7, 0.012, 0.012), floor_z_lines, Color("#8c8d8c"))

    var back_trim: Array = []
    for trim_x in [-4.7, -4.0, -3.3, 3.3, 4.0, 4.7]:
        back_trim.append(Vector3(trim_x, 1.9, -4.105))
    _make_multi_box(room, "BackWallTrim", Vector3(0.035, 2.1, 0.055), back_trim, Color("#526a7c"))
    _make_box(room, "BackWallBaseboard", Vector3(0.0, 0.16, -4.09), Vector3(9.25, 0.22, 0.08), Color("#1d3448"))
    _make_box(room, "LeftWallBaseboard", Vector3(-4.86, 0.16, 0.0), Vector3(0.08, 0.22, 8.1), Color("#1d3448"))
    _make_box(room, "RightWallBaseboard", Vector3(4.86, 0.16, 0.0), Vector3(0.08, 0.22, 8.1), Color("#1d3448"))
    _make_box(room, "BackWallCrown", Vector3(0.0, 4.55, -4.08), Vector3(9.25, 0.12, 0.12), Color("#6c7c88"))
    _make_box(room, "BackWallPanelLower", Vector3(0.0, 0.72, -4.105), Vector3(9.2, 0.95, 0.045), Color("#243c50"))
    _make_box(room, "BackWallPanelRail", Vector3(0.0, 1.24, -4.06), Vector3(9.2, 0.055, 0.065), Color("#b18b57"))
    var wall_panel_positions: Array = []
    for panel_x in [-4.25, -2.85, -1.45, 0.0, 1.45, 2.85, 4.25]:
        wall_panel_positions.append(Vector3(panel_x, 0.72, -4.065))
    _make_multi_box(room, "BackWallPanelDividers", Vector3(0.045, 0.92, 0.04), wall_panel_positions, Color("#536d7d"))
    _make_box(room, "CeilingBeamLeft", Vector3(-4.15, 4.48, 0.0), Vector3(0.14, 0.12, 8.0), Color("#526a7b"))
    _make_box(room, "CeilingBeamRight", Vector3(4.15, 4.48, 0.0), Vector3(0.14, 0.12, 8.0), Color("#526a7b"))

    _make_box(room, "CertificateFrame", Vector3(-3.55, 2.9, -4.08), Vector3(1.2, 0.9, 0.11), Color("#9d774a"))
    _make_box(room, "CertificatePaper", Vector3(-3.55, 2.9, -4.012), Vector3(1.02, 0.72, 0.025), Color("#e7dfc8"))
    _make_box(room, "CertificateSeal", Vector3(-3.55, 2.72, -3.988), Vector3(0.18, 0.18, 0.035), Color("#b74f47"))
    _make_box(room, "CertificateHeader", Vector3(-3.55, 3.13, -3.988), Vector3(0.66, 0.045, 0.035), Color("#9d774a"))

    var rug_marks: Array = []
    for mark_x in [-1.9, -1.25, -0.6, 0.0, 0.6, 1.25, 1.9]:
        rug_marks.append(Vector3(mark_x, 0.019, -1.85))
    _make_multi_box(room, "RugPattern", Vector3(0.035, 0.012, 2.35), rug_marks, Color("#526d80"))

func _make_office_detail_pass():
    # A compact wall clock gives the office a readable focal detail without another light.
    var clock_rim = _make_cylinder(room, "OfficeWallClockRim", Vector3(2.65, 3.05, -4.10), 0.38, 0.075, Color("#a9824e"), 20)
    clock_rim.rotation_degrees.x = 90.0
    var clock_face = _make_cylinder(room, "OfficeWallClockFace", Vector3(2.65, 3.05, -4.05), 0.32, 0.018, Color("#e8e0ca"), 20)
    clock_face.rotation_degrees.x = 90.0
    var clock_hand_hour = _make_box(room, "OfficeClockHourHand", Vector3(2.61, 3.09, -4.03), Vector3(0.035, 0.17, 0.018), Color("#34404a"))
    clock_hand_hour.rotation_degrees.z = -38.0
    var clock_hand_minute = _make_box(room, "OfficeClockMinuteHand", Vector3(2.68, 3.105, -4.027), Vector3(0.025, 0.23, 0.018), Color("#34404a"))
    clock_hand_minute.rotation_degrees.z = 28.0
    _make_sphere(room, "OfficeClockCenterPin", Vector3(2.65, 3.05, -4.01), 0.045, Color("#b34d43"))
    var clock_marks: Array = [
        Vector3(2.65, 3.31, -4.02),
        Vector3(2.91, 3.05, -4.02),
        Vector3(2.65, 2.79, -4.02),
        Vector3(2.39, 3.05, -4.02)
    ]
    _make_multi_box(room, "OfficeClockCardinalMarks", Vector3(0.025, 0.07, 0.012), clock_marks, Color("#8f774f"))

func _make_material(color: Color, roughness: float = 0.93, metallic: float = 0.0, emission_energy: float = 0.0) -> StandardMaterial3D:
    var key = color.to_html(false) + "_" + str(roughness) + "_" + str(metallic) + "_" + str(emission_energy)
    if material_cache.has(key):
        return material_cache[key]
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    mat.metallic = metallic
    mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
    mat.clearcoat_enabled = metallic > 0.25
    mat.clearcoat = 0.22 if metallic > 0.25 else 0.0
    if emission_energy > 0.0:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = emission_energy
    material_cache[key] = mat
    return mat

func _make_box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var item = MeshInstance3D.new()
    item.name = node_name
    var mesh = BoxMesh.new()
    mesh.size = size
    item.mesh = mesh
    item.material_override = _make_material(color)
    item.position = pos
    parent.add_child(item)
    return item

func _make_sphere(parent: Node3D, node_name: String, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
    var item = MeshInstance3D.new()
    item.name = node_name
    var mesh = SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh.radial_segments = 10
    mesh.rings = 6
    item.mesh = mesh
    item.material_override = _make_material(color)
    item.position = pos
    parent.add_child(item)
    return item

func _make_cylinder(parent: Node3D, node_name: String, pos: Vector3, radius: float, height: float, color: Color, segments: int = 10) -> MeshInstance3D:
    var item = MeshInstance3D.new()
    item.name = node_name
    var mesh = CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius * 0.9
    mesh.height = height
    mesh.radial_segments = segments
    item.mesh = mesh
    item.material_override = _make_material(color)
    item.position = pos
    parent.add_child(item)
    return item

func _make_character(parent: Node3D, pos: Vector3, coat: Color, skin: Color, with_hat: bool) -> Node3D:
    var person = Node3D.new()
    person.position = pos
    parent.add_child(person)
    var body = MeshInstance3D.new()
    var capsule = CapsuleMesh.new()
    capsule.radius = 0.34
    capsule.height = 1.35
    capsule.radial_segments = 8
    body.mesh = capsule
    body.material_override = _make_material(coat)
    body.position = Vector3(0, 0.86, 0)
    person.add_child(body)
    _make_sphere(person, "Head", Vector3(0, 1.72, 0), 0.31, skin)
    _make_box(person, "Hair", Vector3(0, 1.97, 0), Vector3(0.48, 0.14, 0.43), Color("#4a3b32"))
    _make_sphere(person, "EarLeft", Vector3(-0.29, 1.72, 0.0), 0.075, skin)
    _make_sphere(person, "EarRight", Vector3(0.29, 1.72, 0.0), 0.075, skin)
    for eye_x in [-0.11, 0.11]:
        _make_sphere(person, "EyeWhite", Vector3(eye_x, 1.77, 0.258), 0.055, Color("#f5eee1"))
        _make_sphere(person, "EyePupil", Vector3(eye_x, 1.77, 0.305), 0.026, Color("#28313c"))
        _make_box(person, "Eyebrow", Vector3(eye_x, 1.86, 0.265), Vector3(0.105, 0.025, 0.035), Color("#49372e"))
    _make_sphere(person, "Nose", Vector3(0, 1.67, 0.3), 0.052, skin)
    _make_box(person, "Mouth", Vector3(0, 1.565, 0.275), Vector3(0.13, 0.025, 0.035), Color("#8c514d"))
    _make_box(person, "ShirtFront", Vector3(0, 1.08, 0.342), Vector3(0.25, 0.52, 0.035), Color("#e9e2d4"))
    var lapel_left = _make_box(person, "JacketLapelLeft", Vector3(-0.13, 1.18, 0.365), Vector3(0.105, 0.34, 0.035), Color("#d2d9de"))
    lapel_left.rotation_degrees.z = 22.0
    var lapel_right = _make_box(person, "JacketLapelRight", Vector3(0.13, 1.18, 0.365), Vector3(0.105, 0.34, 0.035), Color("#d2d9de"))
    lapel_right.rotation_degrees.z = -22.0
    _make_box(person, "Tie", Vector3(0, 1.0, 0.39), Vector3(0.13, 0.42, 0.045), Color("#c44e49"))
    _make_sphere(person, "TieKnot", Vector3(0, 1.2, 0.405), 0.075, Color("#d7b36e"))
    for button_y in [0.95, 0.82, 0.69]:
        _make_sphere(person, "JacketButton", Vector3(0, button_y, 0.38), 0.026, Color("#d8bd7a"))
    _make_box(person, "ChestPocket", Vector3(-0.22, 1.16, 0.365), Vector3(0.16, 0.18, 0.035), coat.darkened(0.12))
    _make_box(person, "PocketSquare", Vector3(-0.22, 1.22, 0.39), Vector3(0.09, 0.065, 0.025), Color("#e9d9ac"))
    _make_box(person, "Belt", Vector3(0, 0.48, 0.27), Vector3(0.48, 0.075, 0.06), Color("#242d38"))
    _make_box(person, "BeltBuckle", Vector3(0, 0.48, 0.31), Vector3(0.09, 0.085, 0.025), Color("#d6b66e"))
    var arm_left = _make_box(person, "ArmLeft", Vector3(-0.43, 0.95, 0.02), Vector3(0.18, 0.72, 0.2), coat)
    var arm_right = _make_box(person, "ArmRight", Vector3(0.43, 0.95, 0.02), Vector3(0.18, 0.72, 0.2), coat)
    _make_box(person, "SleeveCuffLeft", Vector3(-0.43, 0.61, 0.02), Vector3(0.19, 0.08, 0.21), coat.lightened(0.12))
    _make_box(person, "SleeveCuffRight", Vector3(0.43, 0.61, 0.02), Vector3(0.19, 0.08, 0.21), coat.lightened(0.12))
    _make_sphere(person, "HandLeft", Vector3(-0.43, 0.55, 0.04), 0.09, skin)
    _make_sphere(person, "HandRight", Vector3(0.43, 0.55, 0.04), 0.09, skin)
    _make_box(person, "LegLeft", Vector3(-0.17, 0.22, 0.02), Vector3(0.18, 0.45, 0.22), Color("#343b4b"))
    _make_box(person, "LegRight", Vector3(0.17, 0.22, 0.02), Vector3(0.18, 0.45, 0.22), Color("#343b4b"))
    _make_box(person, "ShoeLeft", Vector3(-0.17, 0.075, 0.105), Vector3(0.24, 0.13, 0.38), Color("#252a31"))
    _make_box(person, "ShoeRight", Vector3(0.17, 0.075, 0.105), Vector3(0.24, 0.13, 0.38), Color("#252a31"))
    _make_box(person, "ShoeSoleLeft", Vector3(-0.17, 0.025, 0.105), Vector3(0.245, 0.025, 0.39), Color("#b6a58b"))
    _make_box(person, "ShoeSoleRight", Vector3(0.17, 0.025, 0.105), Vector3(0.245, 0.025, 0.39), Color("#b6a58b"))
    _make_box(person, "CoatBadge", Vector3(0.22, 1.32, 0.37), Vector3(0.09, 0.12, 0.035), Color("#d6b66e"))
    if with_hat:
        _make_cylinder(person, "Hat", Vector3(0, 2.08, 0), 0.37, 0.18, Color("#c5a35a"))
        _make_box(person, "HatBand", Vector3(0, 2.08, 0.185), Vector3(0.55, 0.055, 0.035), Color("#76523b"))
    return person

func _build_ui():
    var canvas = CanvasLayer.new()
    add_child(canvas)
    var root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.add_child(root)

    intro_panel = PanelContainer.new()
    intro_panel.anchor_left = 0.06
    intro_panel.anchor_top = 0.12
    intro_panel.anchor_right = 0.94
    intro_panel.anchor_bottom = 0.88
    intro_panel.add_theme_stylebox_override("panel", _panel_style(Color("#17293a"), 0.97))
    root.add_child(intro_panel)
    var intro = VBoxContainer.new()
    intro.alignment = BoxContainer.ALIGNMENT_CENTER
    intro.add_theme_constant_override("separation", 13)
    intro_panel.add_child(intro)

    var title = Label.new()
    title.text = "ДИВАННЫЙ ПРЕЗИДЕНТ"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 34)
    title.add_theme_color_override("font_color", Color("#ffd36e"))
    intro.add_child(title)

    var subtitle = Label.new()
    subtitle.text = "7 ДНЕЙ ПИЗДЕЦА\nВалера, 42 года, безработный. Вчера проиграл в карты соседу Гене из Тюмени.\nТеперь у Валеры неделя на посту президента Задрищенской Народной Республики.\n\n100 пропущенных от министров. Записка от Гены. На столе — банка рассола."
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    subtitle.add_theme_font_size_override("font_size", 19)
    subtitle.add_theme_color_override("font_color", Color("#f2f4f7"))
    intro.add_child(subtitle)

    var start_button = _new_button("НАЧАТЬ ЭТОТ ЦИРК", Color("#d49b42"))
    start_button.custom_minimum_size = Vector2(0, 62)
    if has_save:
        start_button.text = "ПРОДОЛЖИТЬ ИГРУ"
        start_button.pressed.connect(_continue_game)
        intro.add_child(start_button)
        var new_button = _new_button("НАЧАТЬ ЗАНОВО", Color("#8ba6b7"))
        new_button.custom_minimum_size = Vector2(0, 54)
        new_button.pressed.connect(_confirm_new_game)
        intro.add_child(new_button)
    else:
        start_button.pressed.connect(_start_game)
        intro.add_child(start_button)

    var credits_button = _new_button("ИСТОЧНИКИ NPC-МОДЕЛЕЙ", Color("#667f97"))
    credits_button.custom_minimum_size = Vector2(0, 42)
    credits_button.pressed.connect(_show_asset_credits)
    intro.add_child(credits_button)

    var update_button = _new_button("ПРОВЕРИТЬ ОБНОВЛЕНИЯ", Color("#75a9d1"))
    update_button.custom_minimum_size = Vector2(0, 46)
    update_button.pressed.connect(_check_for_updates)
    intro.add_child(update_button)

    game_ui = Control.new()
    game_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(game_ui)
    game_ui.hide()

    var header = PanelContainer.new()
    header.anchor_left = 0.025
    header.anchor_top = 0.02
    header.anchor_right = 0.975
    header.anchor_bottom = 0.145
    header.add_theme_stylebox_override("panel", _panel_style(Color("#182d40"), 0.94))
    game_ui.add_child(header)
    var header_content = VBoxContainer.new()
    header_content.add_theme_constant_override("separation", 1)
    header.add_child(header_content)

    stats_label = Label.new()
    stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stats_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    stats_label.custom_minimum_size = Vector2(0, 22)
    stats_label.add_theme_font_size_override("font_size", 15)
    stats_label.add_theme_color_override("font_color", Color("#f6f1df"))
    header_content.add_child(stats_label)

    var meter_row = HBoxContainer.new()
    meter_row.add_theme_constant_override("h_separation", 10)
    header_content.add_child(meter_row)
    people_bar = _add_meter(meter_row, "НАРОД", Color("#75c5a7"))
    army_bar = _add_meter(meter_row, "АРМИЯ", Color("#8eacd0"))
    trezh_bar = _add_meter(meter_row, "ТРЕШ", Color("#dc806f"))

    var info_panel = PanelContainer.new()
    info_panel.anchor_left = 0.045
    info_panel.anchor_top = 0.17
    info_panel.anchor_right = 0.955
    info_panel.anchor_bottom = 0.47
    info_panel.add_theme_stylebox_override("panel", _panel_style(Color("#122437"), 0.94))
    game_ui.add_child(info_panel)
    story_label = Label.new()
    story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    story_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    story_label.add_theme_font_size_override("font_size", 18)
    story_label.add_theme_color_override("font_color", Color("#ffffff"))
    info_panel.add_child(story_label)

    var action_panel = PanelContainer.new()
    action_panel.anchor_left = 0.025
    action_panel.anchor_top = 0.50
    action_panel.anchor_right = 0.975
    action_panel.anchor_bottom = 0.985
    action_panel.add_theme_stylebox_override("panel", _panel_style(Color("#17293a"), 0.97))
    game_ui.add_child(action_panel)
    actions_grid = GridContainer.new()
    actions_grid.columns = 2
    actions_grid.add_theme_constant_override("h_separation", 8)
    actions_grid.add_theme_constant_override("v_separation", 5)
    action_panel.add_child(actions_grid)
    _refresh_ui()

func _add_meter(parent: HBoxContainer, title_text: String, fill_color: Color) -> ProgressBar:
    var column = VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_theme_constant_override("separation", 1)
    parent.add_child(column)

    var title_label = Label.new()
    title_label.text = title_text
    if title_text == "НАРОД":
        people_meter_label = title_label
    elif title_text == "АРМИЯ":
        army_meter_label = title_label
    elif title_text == "ТРЕШ":
        trezh_meter_label = title_label
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", 10)
    title_label.add_theme_color_override("font_color", Color("#dce5ed"))
    column.add_child(title_label)

    var bar = ProgressBar.new()
    bar.min_value = 0.0
    bar.max_value = 100.0
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(100, 10)
    bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bar.add_theme_stylebox_override("background", _panel_style(Color("#26394a"), 1.0))
    var fill_style = StyleBoxFlat.new()
    fill_style.bg_color = fill_color
    fill_style.corner_radius_top_left = 5
    fill_style.corner_radius_top_right = 5
    fill_style.corner_radius_bottom_left = 5
    fill_style.corner_radius_bottom_right = 5
    bar.add_theme_stylebox_override("fill", fill_style)
    column.add_child(bar)
    return bar

func _show_asset_credits():
    var dialog = AcceptDialog.new()
    dialog.title = "ИСТОЧНИКИ NPC-МОДЕЛЕЙ"
    dialog.dialog_text = "В текущей версии репозитория файлы GLB этих наборов ещё не включены. Пока игра использует процедурных персонажей-заглушки.\n\nПланируемые источники:\n\n20 NPC Characters Pack - Lowpoly\nАвтор: ANTISEMITIC\nSketchfab: https://sketchfab.com/3d-models/20-npc-characters-pack-lowpoly-be953ba983844586895ef8caf303e3f4\nЛицензия: Creative Commons Attribution 4.0 (CC BY 4.0)\n\nCitizen NPC Pack 1 Character Lowpoly Mobile\nАвтор: 00amza\nSketchfab: https://sketchfab.com/3d-models/citizen-npc-pack-1-character-lowpoly-mobile-711ee48bcf80426bbf98ad01e1b9da1c\nЛицензия: Creative Commons Attribution 4.0 (CC BY 4.0)\n\nЛицензия: https://creativecommons.org/licenses/by/4.0/."
    dialog.confirmed.connect(dialog.queue_free)
    dialog.close_requested.connect(dialog.queue_free)
    add_child(dialog)
    dialog.popup_centered(Vector2i(720, 430))

func _current_build_number() -> int:
    if not FileAccess.file_exists("res://build_info.json"):
        return 0
    var file = FileAccess.open("res://build_info.json", FileAccess.READ)
    if file == null:
        return 0
    var data = JSON.parse_string(file.get_as_text())
    if data is Dictionary:
        return int(data.get("build_number", 0))
    return 0

func _setup_update_checker():
    update_request = HTTPRequest.new()
    update_request.timeout = 20.0
    update_request.use_threads = true
    update_request.request_completed.connect(_on_update_check_completed)
    add_child(update_request)

func _check_for_updates():
    if update_check_in_progress:
        _show_notice("ПРОВЕРКА УЖЕ ИДЁТ", "Подожди немного — игра уже проверяет GitHub.")
        return
    if not is_instance_valid(update_request):
        _show_notice("ОБНОВЛЕНИЯ НЕДОСТУПНЫ", "Не удалось запустить проверку обновлений. Перезапусти игру и попробуй ещё раз.")
        return
    update_check_in_progress = true
    var headers = PackedStringArray([
        "Accept: application/vnd.github+json",
        "User-Agent: Divanny-President-Android"
    ])
    var error = update_request.request(UPDATE_RELEASE_API, headers, HTTPClient.METHOD_GET)
    if error != OK:
        update_check_in_progress = false
        _show_notice("НЕТ СОЕДИНЕНИЯ", "Не удалось связаться с GitHub. Проверь подключение к интернету.")

func _on_update_check_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray):
    update_check_in_progress = false
    if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
        _show_notice("ПРОВЕРКА НЕ УДАЛАСЬ", "GitHub пока не ответил. Проверь интернет и попробуй ещё раз позже.")
        return
    var parsed = JSON.parse_string(body.get_string_from_utf8())
    if not (parsed is Dictionary):
        _show_notice("ОШИБКА ОБНОВЛЕНИЯ", "Сервер вернул непонятный ответ. Попробуй позже.")
        return
    var release_name = str(parsed.get("name", ""))
    var remote_build = -1
    var marker = "Android build "
    if release_name.begins_with(marker):
        remote_build = int(release_name.trim_prefix(marker))
    if remote_build <= 0:
        _show_notice("ОБНОВЛЕНИЕ НЕ НАЙДЕНО", "На GitHub пока нет опубликованной сборки. Попробуй позже.")
        return
    var current_build = _current_build_number()
    if current_build > 0 and remote_build <= current_build:
        _show_notice("У ТЕБЯ ПОСЛЕДНЯЯ ВЕРСИЯ", "Установлена сборка %d. Новых обновлений пока нет." % current_build)
        return
    var release_url = str(parsed.get("html_url", ""))
    if release_url.is_empty():
        _show_notice("ОШИБКА ОБНОВЛЕНИЯ", "Страница загрузки не найдена.")
        return
    var dialog = ConfirmationDialog.new()
    dialog.title = "ДОСТУПНО ОБНОВЛЕНИЕ"
    dialog.dialog_text = "Найдена сборка %d (сейчас установлена %d). Открыть страницу загрузки APK? Выбери там ARMv7 (32-bit) или ARM64 (64-bit). После загрузки Android попросит подтвердить установку." % [remote_build, current_build]
    dialog.ok_button_text = "ОТКРЫТЬ ЗАГРУЗКУ"
    dialog.cancel_button_text = "ПОЗЖЕ"
    dialog.confirmed.connect(func(): OS.shell_open(release_url))
    dialog.close_requested.connect(dialog.queue_free)
    add_child(dialog)
    dialog.popup_centered(Vector2i(650, 280))

func _show_notice(title_text: String, body_text: String):
    var dialog = AcceptDialog.new()
    dialog.title = title_text
    dialog.dialog_text = body_text
    dialog.confirmed.connect(dialog.queue_free)
    dialog.close_requested.connect(dialog.queue_free)
    add_child(dialog)
    dialog.popup_centered(Vector2i(560, 220))

func _show_chronicle():
    var dialog = AcceptDialog.new()
    dialog.title = "ХРОНИКА ПРЕЗИДЕНТСТВА"
    if chronicle.is_empty():
        dialog.dialog_text = "Пока записей нет. Сделай первый выбор — и он попадёт в историю страны."
    else:
        dialog.dialog_text = chronicle.duplicate().join("\n\n")
    dialog.confirmed.connect(dialog.queue_free)
    dialog.close_requested.connect(dialog.queue_free)
    add_child(dialog)
    dialog.popup_centered(Vector2i(760, 470))

func _spawn_npc_pack(parent: Node3D, resource_path: String, group_name: String, spawn_position: Vector3, yaw_degrees: float = 0.0) -> bool:
    if not ResourceLoader.exists(resource_path):
        return false

    var packed_scene = npc_scene_cache.get(resource_path) as PackedScene
    if packed_scene == null:
        packed_scene = load(resource_path) as PackedScene
        if packed_scene == null:
            push_warning("Не удалось загрузить набор NPC: " + resource_path)
            return false
        npc_scene_cache[resource_path] = packed_scene

    var crowd = packed_scene.instantiate()
    if not (crowd is Node3D):
        crowd.queue_free()
        push_warning("Набор NPC не является 3D-сценой: " + resource_path)
        return false

    var crowd_root = crowd as Node3D
    crowd_root.name = group_name
    crowd_root.position = spawn_position
    crowd_root.rotation_degrees.y = yaw_degrees
    parent.add_child(crowd_root)
    return true

func _panel_style(color: Color, alpha: float) -> StyleBoxFlat:
    var style = StyleBoxFlat.new()
    style.bg_color = Color(color.r, color.g, color.b, alpha)
    style.corner_radius_top_left = 16
    style.corner_radius_top_right = 16
    style.corner_radius_bottom_left = 16
    style.corner_radius_bottom_right = 16
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    return style

func _new_button(label_text: String, color: Color) -> Button:
    var button = Button.new()
    button.text = label_text
    button.custom_minimum_size = Vector2(0, 52)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", 17)
    button.add_theme_color_override("font_color", Color("#18202a"))
    button.add_theme_stylebox_override("normal", _panel_style(color, 1.0))
    button.add_theme_stylebox_override("hover", _panel_style(color.lightened(0.12), 1.0))
    button.add_theme_stylebox_override("pressed", _panel_style(color.darkened(0.16), 1.0))
    return button

func _start_game():
    _reset_campaign()
    _continue_game()

func _continue_game():
    started = true
    intro_panel.hide()
    game_ui.show()
    _clear_event_props()
    match day:
        2:
            _make_crisis_props()
        3:
            _make_lawyer_props()
        4:
            _make_referendum_props()
        5:
            _make_alien_props()
        6:
            _make_club_props()
        7:
            _make_gena_props()
    if message.is_empty():
        message = "Сохранение загружено. Аркадий уже приготовил новую папку."
    _refresh_ui()
    _save_game()

func _confirm_new_game():
    var dialog = ConfirmationDialog.new()
    dialog.title = "НАЧАТЬ НОВУЮ КАМПАНИЮ?"
    dialog.dialog_text = "Текущее сохранение будет заменено. Продолжить?"
    dialog.ok_button_text = "НАЧАТЬ ЗАНОВО"
    dialog.cancel_button_text = "ОСТАВИТЬ СОХРАНЕНИЕ"
    dialog.confirmed.connect(_new_game)
    dialog.close_requested.connect(dialog.queue_free)
    add_child(dialog)
    dialog.popup_centered(Vector2i(560, 220))

func _new_game():
    var config = ConfigFile.new()
    config.set_value("campaign", "saved", false)
    config.save("user://campaign.cfg")
    get_tree().reload_current_scene()

func _reset_campaign():
    day = 1
    game_over = false
    won = false
    papers = 0
    phone_checked = false
    broom_count = 0
    edicts = 0
    day2_progress = 0
    day4_progress = 0
    day5_progress = 0
    day6_progress = 0
    boss_hp = 3
    gena_dodges = 0
    lawyer_defeated = false
    final_choice_pending = false
    gena_fight_started = false
    conference_good = rng.randi_range(0, 2)
    trezh = 0
    people = 55
    army = 50
    caps = 12
    gingerbread = 8
    folders = 3
    paper_balls = 3
    alien_is_minister = false
    clubs_united = false
    has_save = false
    chronicle.clear()

func _save_game():
    if not started:
        return
    var state = {
        "day": day,
        "game_over": game_over,
        "won": won,
        "papers": papers,
        "phone_checked": phone_checked,
        "broom_count": broom_count,
        "edicts": edicts,
        "day2_progress": day2_progress,
        "day4_progress": day4_progress,
        "day5_progress": day5_progress,
        "day6_progress": day6_progress,
        "boss_hp": boss_hp,
        "gena_dodges": gena_dodges,
        "lawyer_defeated": lawyer_defeated,
        "final_choice_pending": final_choice_pending,
        "gena_fight_started": gena_fight_started,
        "conference_good": conference_good,
        "trezh": trezh,
        "people": people,
        "army": army,
        "caps": caps,
        "gingerbread": gingerbread,
        "folders": folders,
        "paper_balls": paper_balls,
        "alien_is_minister": alien_is_minister,
        "clubs_united": clubs_united,
        "message": message,
        "chronicle": chronicle
    }
    var config = ConfigFile.new()
    for key in state:
        config.set_value("campaign", key, state[key])
    config.set_value("campaign", "saved", true)
    var error = config.save("user://campaign.cfg")
    if error == OK:
        has_save = true
        save_error_notified = false
    elif not save_error_notified:
        message += "\nАвтосохранение не удалось. Проверь свободное место на устройстве."
        save_error_notified = true

func _load_saved_game():
    var config = ConfigFile.new()
    if config.load("user://campaign.cfg") != OK:
        return
    if not bool(config.get_value("campaign", "saved", false)):
        return
    day = clampi(int(config.get_value("campaign", "day", 1)), 1, 7)
    game_over = bool(config.get_value("campaign", "game_over", false))
    won = bool(config.get_value("campaign", "won", false))
    papers = int(config.get_value("campaign", "papers", 0))
    phone_checked = bool(config.get_value("campaign", "phone_checked", false))
    broom_count = int(config.get_value("campaign", "broom_count", 0))
    edicts = int(config.get_value("campaign", "edicts", 0))
    day2_progress = int(config.get_value("campaign", "day2_progress", 0))
    day4_progress = int(config.get_value("campaign", "day4_progress", 0))
    day5_progress = int(config.get_value("campaign", "day5_progress", 0))
    day6_progress = int(config.get_value("campaign", "day6_progress", 0))
    boss_hp = int(config.get_value("campaign", "boss_hp", 3))
    gena_dodges = int(config.get_value("campaign", "gena_dodges", 0))
    lawyer_defeated = bool(config.get_value("campaign", "lawyer_defeated", false))
    final_choice_pending = bool(config.get_value("campaign", "final_choice_pending", false))
    gena_fight_started = bool(config.get_value("campaign", "gena_fight_started", false))
    conference_good = int(config.get_value("campaign", "conference_good", 0))
    trezh = int(config.get_value("campaign", "trezh", 0))
    people = int(config.get_value("campaign", "people", 55))
    army = int(config.get_value("campaign", "army", 50))
    caps = int(config.get_value("campaign", "caps", 12))
    gingerbread = int(config.get_value("campaign", "gingerbread", 8))
    folders = int(config.get_value("campaign", "folders", 3))
    paper_balls = int(config.get_value("campaign", "paper_balls", 3))
    alien_is_minister = bool(config.get_value("campaign", "alien_is_minister", false))
    clubs_united = bool(config.get_value("campaign", "clubs_united", false))
    message = str(config.get_value("campaign", "message", "Сохранение загружено."))
    chronicle.clear()
    var saved_chronicle = config.get_value("campaign", "chronicle", [])
    if saved_chronicle is Array:
        for entry in saved_chronicle:
            if entry is String:
                chronicle.append(entry)
    has_save = true

func _record_chronicle_entry(entry_text: String, entry_day: int = -1):
    var clean_text = entry_text.strip_edges()
    if clean_text.is_empty():
        return
    var day_number = day if entry_day < 0 else entry_day
    var entry = "ДЕНЬ %d · %s" % [day_number, clean_text]
    if chronicle.size() > 0 and chronicle[0] == entry:
        return
    chronicle.push_front(entry)
    while chronicle.size() > 16:
        chronicle.pop_back()

func _inventory_text() -> String:
    return "Инвентарь: веник x%d · папки x%d · бумажные шарики x%d · печати · банка рассола" % [broom_count, folders, paper_balls]

func _objective_text() -> String:
    if day == 1:
        if not phone_checked:
            return "ЦЕЛЬ: проверь телефон — там 100 пропущенных."
        if papers < 3:
            return "ЦЕЛЬ: собери 3 документа со стола."
        if broom_count <= 0:
            return "ЦЕЛЬ: найди первый веник. Совет Аркадия: уволь всех."
        return "ЦЕЛЬ: кабинет почти готов. Проверь оставшиеся дела дня."
    if day == 2:
        return "ЦЕЛЬ: выполни любые 3 дела кризиса. Используй пресс-конференцию, кухню и задания фермеров."
    if day == 3:
        if lawyer_defeated:
            return "ЦЕЛЬ: выбери финал дня — тревога или новый указ."
        return "ЦЕЛЬ: останови Главного Юриста. Папки и мемы тоже считаются аргументами."
    if day == 4:
        return "ЦЕЛЬ: выполни 2 дела референдума. Костюм необязателен, но народ любит герб."
    if day == 5:
        return "ЦЕЛЬ: реши 2 вопроса с НЛО. Фикус — дипломатический объект."
    if day == 6:
        return "ЦЕЛЬ: выполни 3 дела и помири Клуб Веника с Клубом Чемоданчика."
    if not gena_fight_started:
        return "ЦЕЛЬ: встреть Гену. Веник может закончить спор без папочной дуэли."
    return "ЦЕЛЬ: уклоняйся от папок, затем отвечай или договорись с Геной."

func _can_use_action(action_id: String) -> bool:
    match action_id:
        "phone":
            return not phone_checked
        "papers":
            return papers < 3
        "fire":
            return broom_count <= 0
        "give_broom":
            return broom_count > 0
        "target_game":
            return paper_balls > 0
        "folder":
            return folders > 0
        "costume_tax":
            return caps > 0
        "gena_folder":
            return gena_dodges > 0
    return true

func _refresh_ui():
    if not is_instance_valid(stats_label):
        return
    stats_label.text = "ДЕНЬ %d/7  •  КРЫШЕЧКИ: %d  •  ПРЯНИКИ: %d" % [day, caps, gingerbread]
    if is_instance_valid(people_bar):
        people_bar.value = clampi(people, 0, 100)
    if is_instance_valid(army_bar):
        army_bar.value = clampi(army, 0, 100)
    if is_instance_valid(trezh_bar):
        trezh_bar.value = clampi(trezh, 0, 100)
    if is_instance_valid(people_meter_label):
        people_meter_label.text = "НАРОД %d" % clampi(people, 0, 100)
    if is_instance_valid(army_meter_label):
        army_meter_label.text = "АРМИЯ %d" % clampi(army, 0, 100)
    if is_instance_valid(trezh_meter_label):
        trezh_meter_label.text = "ТРЕШ %d" % clampi(trezh, 0, 100)
    var progress_text = ""
    if day == 1:
        progress_text = "Документы: %d/3 · Телефон: %s · Веник: %d" % [papers, ("проверен" if phone_checked else "звонит"), broom_count]
    elif day == 2:
        progress_text = "Успешных дел: %d/3 · Бумажных шариков: %d" % [day2_progress, paper_balls]
    elif day == 3:
        progress_text = "Главный Юрист: %d папок до капитуляции" % boss_hp
    elif day == 4:
        progress_text = "Дела референдума: %d/2" % day4_progress
    elif day == 5:
        progress_text = "Дела с НЛО: %d/2" % day5_progress
    elif day == 6:
        progress_text = "Дела двух фан-клубов: %d/3" % day6_progress
    else:
        progress_text = "Гена: %d папок долга осталось · Уклонения: %d" % [boss_hp, gena_dodges]
    story_label.text = "%s\n%s\n%s\n%s\n%s" % [DAY_TITLES[day], _objective_text(), progress_text, _inventory_text(), message]

    for child in actions_grid.get_children():
        actions_grid.remove_child(child)
        child.queue_free()

    if game_over:
        _add_action_button("НОВАЯ ИГРА", "new_game", Color("#d49b42"))
        _add_action_button("ХРОНИКА", "chronicle", Color("#8ba6b7"))
        return

    match day:
        1:
            _add_action_button("ПРОВЕРИТЬ ТЕЛЕФОН", "phone", Color("#74c4b0"))
            _add_action_button("СОБРАТЬ БУМАГИ", "papers", Color("#e6d29a"))
            _add_action_button("УВОЛИТЬ ВСЕХ", "fire", Color("#e58b72"))
            _add_action_button("УКАЗ «ПОХУЙ»", "edict", Color("#d49b42"))
            _add_action_button("КНОПКА «ТРЕВОГА»", "alarm", Color("#dc6666"))
        2:
            _add_action_button("ВЕНИК ФЕРМЕРАМ", "give_broom", Color("#74c4b0"))
            _add_action_button("БУМАЖНЫЕ ШАРИКИ ПО МИШЕНИ", "target_game", Color("#e6d29a"))
            _add_action_button("СТЕЛС ЗА КОФЕ", "coffee", Color("#b7a0d6"))
            _add_action_button("ОТВЕТ: «АГА»", "answer_0", Color("#74c4b0"))
            _add_action_button("ОТВЕТ: «САМИ ВЫ ДУРАКИ»", "answer_1", Color("#e58b72"))
            _add_action_button("ОТВЕТ: «ИДИТЕ В БАНЮ»", "answer_2", Color("#d49b42"))
            _add_action_button("ШАХМАТЫ С КУРИЦАМИ", "chess", Color("#a9c3d7"))
        3:
            if not lawyer_defeated:
                _add_action_button("КИНУТЬ ПАПКУ НА СТОЛ", "folder", Color("#e6d29a"))
                _add_action_button("«ВЫ УВОЛЕНЫ!»", "fire_lawyer", Color("#e58b72"))
                _add_action_button("ОТВЕТИТЬ МЕМОМ", "mem_lawyer", Color("#d49b42"))
            else:
                _add_action_button("ТРЕВОГА: +100 ТРЕШ-РЕЙТИНГА", "alarm_final", Color("#dc6666"))
                _add_action_button("УКАЗ «ПОХУЙ — ГОСУДАРСТВЕННАЯ ПОЛИТИКА»", "edict_final", Color("#d49b42"))
        4:
            _add_action_button("НАДЕТЬ КОСТЮМ С ГЕРБОМ", "costume", Color("#74c4b0"))
            _add_action_button("ЗАНАВЕСКА-КОРОНА", "curtain", Color("#b7a0d6"))
            _add_action_button("ЧЕМОДАНЧИК-ШЛЯПА", "briefcase_hat", Color("#e6d29a"))
            _add_action_button("ОТВЕТИТЬ ГЕНЕ", "call_gena", Color("#d49b42"))
            _add_action_button("ЗАПЛАТИТЬ НАЛОГ НА КОСТЮМ", "costume_tax", Color("#e58b72"))
        5:
            _add_action_button("СПРЯТАТЬСЯ ЗА ФИКУСОМ", "hide_plant", Color("#74c4b0"))
            _add_action_button("ДАТЬ ИНОПЛАНЕТЯНИНУ УБЕЖИЩЕ", "alien_asylum", Color("#b7a0d6"))
            _add_action_button("СДЕЛАТЬ ЕГО ГРАЖДАНИНОМ", "alien_citizen", Color("#e6d29a"))
            _add_action_button("ПОКАЗАТЬ СЧЁТ МИНИСТРА", "show_bill", Color("#d49b42"))
            _add_action_button("ТРЕВОГА", "alarm", Color("#dc6666"))
        6:
            _add_action_button("БЛАГОСЛОВИТЬ НАЛОГ НА ВОЗДУХ", "bless_tax", Color("#d49b42"))
            _add_action_button("ОБЪЯВИТЬ ПЕРЕМИРИЕ КЛУБОВ", "club_truce", Color("#74c4b0"))
            _add_action_button("ОБЪЕДИНИТЬ СИМВОЛЫ", "unite_clubs", Color("#b7a0d6"))
            _add_action_button("ШЕСТВИЕ ФАН-КЛУБА", "broom_march", Color("#e6d29a"))
        7:
            if not gena_fight_started:
                _add_action_button("ВСТРЕТИТЬ ГЕНУ С ВЕНИКОМ", "gena_broom", Color("#74c4b0"))
                _add_action_button("СПРЯТАТЬСЯ В ШКАФУ", "hide_closet", Color("#b7a0d6"))
                _add_action_button("СКАЗАТЬ: «Я ПЕРЕИЗОБРЁЛ СТРАНУ»", "reinvent", Color("#d49b42"))
                _add_action_button("УВОЛИТЬ ВСЕХ ЕЩЁ РАЗ", "fire_again", Color("#e58b72"))
            else:
                _add_action_button("УКЛОНИТЬСЯ ВЛЕВО", "dodge", Color("#74c4b0"))
                _add_action_button("УКЛОНИТЬСЯ ВПРАВО", "dodge", Color("#74c4b0"))
                _add_action_button("ОТВЕТИТЬ ПАПКОЙ", "gena_folder", Color("#e6d29a"))
                _add_action_button("СКАЗАТЬ: «БЫЛО ВЕСЕЛО»", "honest", Color("#d49b42"))
    _add_action_button("ХРОНИКА", "chronicle", Color("#8ba6b7"))
    _add_action_button("ПРОВЕРИТЬ ОБНОВЛЕНИЯ", "updates", Color("#75a9d1"))

func _add_action_button(label_text: String, action_id: String, color: Color):
    var button = _new_button(label_text, color)
    button.disabled = not _can_use_action(action_id)
    button.pressed.connect(_on_action.bind(action_id))
    actions_grid.add_child(button)

func _on_action(action_id: String):
    if action_id == "updates":
        _check_for_updates()
        return
    if action_id == "chronicle":
        _show_chronicle()
        return
    if action_id == "menu":
        get_tree().reload_current_scene()
        return
    if action_id == "new_game":
        _confirm_new_game()
        return
    if not started or game_over:
        return

    match action_id:
        "phone":
            phone_checked = true
            trezh += 3
            message = "На телефоне 100 пропущенных от министров. Аркадий: «А шо, так можно было?». Последний звонок — от министра финансов."
            _check_day_one()
            _random_event()
        "papers":
            papers = mini(papers + 1, 3)
            folders = mini(folders + 1, 6)
            message = "Ты собрал листы. Один из них — меню столовой, но на обороте обнаружился настоящий указ."
            _check_day_one()
        "fire":
            people = maxi(0, people - 13)
            trezh += 16
            broom_count = maxi(broom_count, 1)
            message = "Ты уволил всех. Страна встала, зато ачивка «Эффективный менеджер» твоя. Тебе выдали первый веник."
            _check_day_one()
        "edict":
            edicts += 1
            trezh += 7
            message = "Указ «Похуй» подписан. В министерстве тихо заплакал принтер."
            if edicts >= 3:
                message += "\nГлавный Юрист уже записался к тебе на приём."
            _random_event()
        "alarm":
            trezh = mini(100, trezh + 100)
            message = "ТРЕВОГА! Страна паникует, чайник звенит, Аркадий кричит: «ПИЗДЕЦ!» Треш-рейтинг взлетел."
            _random_event()
        "give_broom":
            if broom_count > 0:
                broom_count -= 1
                people = mini(100, people + 14)
                caps += 2
                day2_progress += 1
                message = "Ты торжественно передал фермерам веник. Они решили, что это символ урожая, и временно отменили протест."
            else:
                message = "Веника пока нет. Советник предлагает сначала уволить всех, но ты уже знаешь, чем это заканчивается."
        "target_game":
            if paper_balls > 0:
                paper_balls -= 1
                if rng.randf() < 0.68:
                    day2_progress += 1
                    army = mini(100, army + 4)
                    message = "Бумажный шарик попал в мишень на игрушечном танке. Командир-макет объявил победу и уехал на полке."
                else:
                    message = "Шарик угодил в цветочный горшок. Фикус требует публичных извинений."
            else:
                message = "Бумажные шарики закончились. Аркадий предлагает использовать старые квитанции."
        "coffee":
            if rng.randf() < 0.66:
                gingerbread += 2
                army = mini(100, army + 2)
                day2_progress += 1
                message = "Ты проскользнул на кухню и вернулся с кофе. Охрана видела всё, но решила не портить утро."
            else:
                message = "Повар заметил тебя и выдал веник. Кофе остался на кухне, зато пол теперь блестит."
                trezh += 3
        "answer_0":
            _conference_answer(0)
        "answer_1":
            _conference_answer(1)
        "answer_2":
            _conference_answer(2)
        "chess":
            if rng.randf() < 0.55:
                day2_progress += 1
                army = mini(100, army + 4)
                message = "Ты выиграл у министра обороны в шахматы с курицами и яйцами. Курица объявила себя гроссмейстером."
            else:
                people = maxi(0, people - 3)
                message = "Ты сделал ход яйцом. Министр обороны просит больше не трогать его фигуры."
        "folder":
            if folders > 0:
                folders -= 1
                boss_hp = maxi(0, boss_hp - 1)
                message = "Папка скользнула по столу и остановилась перед Юристом. Он потерял нить разговора."
                _check_lawyer()
            else:
                message = "Папки закончились. Аркадий предлагает показать Юристу папку с меню столовой, но её уже съели."
        "fire_lawyer":
            boss_hp = maxi(0, boss_hp - 2)
            message = "«Вы уволены!» — сказал ты. Юрист проверил бумагу и пошёл искать отдел кадров."
            _check_lawyer()
        "mem_lawyer":
            boss_hp = maxi(0, boss_hp - 1)
            trezh += 4
            message = "Аркадий показал Юристу старый мем. Тот засмеялся, отвлёкся и уронил папку."
            _check_lawyer()
        "alarm_final":
            trezh = mini(100, trezh + 100)
            army = maxi(0, army - 2)
            message = "Ты нажал тревогу. Народ орёт «ПИЗДЕЦ!», а ты всё ещё президент. На календаре — четвёртый день."
            _advance_day(4)
        "edict_final":
            trezh = mini(100, trezh + 10)
            boss_hp = 1
            lawyer_defeated = false
            final_choice_pending = false
            message = "Ты подписал указ. Юрист вернулся с одним помощником и ещё одной папкой. Придётся закончить разговор."
            _save_game()
            _refresh_ui()
            return
        "costume":
            people = mini(100, people + 8)
            day4_progress += 1
            message = "Ты надел парадный костюм с гербом поверх рубашки. Народ решил, что так и было задумано."
        "curtain":
            trezh += 9
            people = maxi(0, people - 2)
            day4_progress += 1
            message = "Ты накинул занавеску как корону. Толпа решила, что ты театральный король, и требует второй акт."
        "briefcase_hat":
            army = mini(100, army + 7)
            gingerbread = maxi(0, gingerbread - 1)
            day4_progress += 1
            message = "Чемоданчик с печатью стал шляпой. Армия отсалютовала, налоговая выписала квитанцию за головной убор."
        "call_gena":
            day4_progress += 1
            message = "Гена звонит из отпуска: «Валера, какой ещё референдум?» Ты отвечаешь: «Похуй, я президент». Гена долго молчит."
        "costume_tax":
            if caps > 0:
                caps -= 1
                people = mini(100, people + 2)
                day4_progress += 1
                message = "Ты заплатил налог на костюм одной крышечкой. Налоговики выдали чек на чек."
            else:
                message = "Крышечек нет. Налоговики принимают оплату улыбкой, но ты не уверен, что это выгодно."
        "hide_plant":
            if rng.randf() < 0.72:
                day5_progress += 1
                message = "Ты спрятался за фикусом. Инопланетяне приняли растение за местного дипломата."
            else:
                trezh += 5
                message = "Фикус оказался слишком маленьким. Инопланетяне попросили у тебя три пряника за парковку НЛО."
        "alien_asylum":
            alien_is_minister = true
            army = mini(100, army + 9)
            day5_progress += 1
            message = "Ты дал инопланетянину убежище. Он стал временным министром обороны и сразу потребовал отдельный стул."
        "alien_citizen":
            people = mini(100, people + 8)
            day5_progress += 1
            message = "Инопланетянин получил гражданство, веник и памятную открытку. Теперь он просит прописку возле фикуса."
        "show_bill":
            day5_progress += 1
            gingerbread = maxi(0, gingerbread - 1)
            message = "Ты показал НЛО счёт министра финансов на три миллиарда крышечек. Инопланетяне забрали счёт и оставили расписку."
        "bless_tax":
            caps += 2
            trezh += 5
            day6_progress += 1
            message = "Патриарх Веника благословил налог на воздух. Налоговики надели шарфы и стали собирать крышечки в коробку."
        "club_truce":
            people = mini(100, people + 8)
            day6_progress += 1
            message = "Ты объявил перемирие. Клуб Веника и Клуб Чемоданчика обменялись наклейками."
        "unite_clubs":
            clubs_united = true
            army = mini(100, army + 5)
            day6_progress += 1
            message = "Ты объявил веник и чемоданчик едиными символами. Фан-клубы спорят, кто будет главным, но уже вместе."
        "broom_march":
            if rng.randf() < 0.7:
                people = mini(100, people + 5)
                day6_progress += 1
                message = "Ты попал в ритм шествия фан-клуба. Толпа прошла по площади строем и не потеряла ни одного пряника."
            else:
                trezh += 5
                message = "Ты сбился с ритма. Толпа закружилась вокруг фикуса и объявила перерыв на репетицию."
        "gena_broom":
            if broom_count > 0:
                message = "Ты встретил Гену с веником. Он решил, что ты уборщик, потом узнал тебя и рассмеялся. Долг прощён!"
                _finish_game(true)
            else:
                message = "Гена приехал, а веника нет. Он предлагает объясниться. Начинается разговор."
                gena_fight_started = true
        "hide_closet":
            people = maxi(0, people - 8)
            gena_fight_started = true
            message = "Гена открыл шкаф. Там ты и министр финансов с калькулятором. Гена: «Валера, ты чё творишь?»"
        "reinvent":
            gena_fight_started = true
            message = "Ты заявил, что переизобрёл страну. Гена достал папку долга. Начинается финальный спор."
        "fire_again":
            broom_count += 1
            people = maxi(0, people - 8)
            trezh += 10
            message = "Ты уволил всех ещё раз. Теперь у тебя второй веник. Гена смотрит на него и не знает, что сказать."
        "dodge":
            gena_dodges += 1
            message = "Ты комично уклонился от летящей папки и спрятался за президентским креслом. Гена промахнулся по стопке квитанций."
        "gena_folder":
            if gena_dodges > 0:
                boss_hp = maxi(0, boss_hp - 1)
                gena_dodges -= 1
                message = "Ты отправил Гене папку с его же карточным долгом. Он остановился перечитать мелкий шрифт."
                if boss_hp <= 0:
                    _finish_game(true)
                    message = "Ты вернул Гене всю стопку расписок. Он признал ничью и простил долг. ПОЖИЗНЕННЫЙ ПРЕЗИДЕНТ!"
            else:
                people = maxi(0, people - 5)
                message = "Ты бросил папку без подготовки. Она раскрылась в полёте, и все квитанции разлетелись по кабинету."
        "honest":
            if gena_dodges >= 1 or trezh >= 50 or people >= 65:
                message = "«Гена, я всё проебал, но зато было весело». Гена вздохнул: «Ну ты и ебанутый, Валера». Долг прощён!"
                _finish_game(true)
            else:
                people = maxi(0, people - 5)
                message = "Гена пока не впечатлён. Он просит показать, что ты умеешь держать удар папками. Сначала уклонись."
    _check_failure()
    _check_day_progress()
    _record_chronicle_entry(message, day)
    _save_game()
    _refresh_ui()

func _conference_answer(answer_id: int):
    if answer_id == conference_good:
        people = mini(100, people + 8)
        day2_progress += 1
        message = "Неожиданно это был правильный ответ. Журналисты записали его как государственную мудрость."
    else:
        people = maxi(0, people - 8)
        trezh += 7
        message = "Ответ не зашёл. Журналист переспросил, Аркадий уронил бутерброд."

func _check_day_one():
    if papers >= 3 and phone_checked and broom_count > 0:
        _advance_day(2)

func _check_lawyer():
    if boss_hp <= 0:
        lawyer_defeated = true
        final_choice_pending = true
        message = "Главный Юрист отступил. На столе осталась одна папка: «А что дальше, Валера?»"

func _check_day_progress():
    if day == 2 and day2_progress >= 3:
        _advance_day(3)
    elif day == 4 and day4_progress >= 2:
        _advance_day(5)
    elif day == 5 and day5_progress >= 2:
        _advance_day(6)
    elif day == 6 and day6_progress >= 3:
        _advance_day(7)

func _advance_day(next_day: int):
    _record_chronicle_entry(message, day)
    _clear_event_props()
    day = next_day
    message = "Ночь прошла. Ты всё ещё президент. Это уже подозрительно."
    if day == 2:
        conference_good = rng.randi_range(0, 2)
        _make_crisis_props()
        message = "Фермеры собрались у ворот. Они требуют хлеба, зрелищ и объяснений по поводу налогов."
    elif day == 3:
        _make_lawyer_props()
        boss_hp = 3
        lawyer_defeated = false
        message = "Начинается парад. Главный Юрист уже идёт по коридору с папкой документов."
    elif day == 4:
        _make_referendum_props()
        message = "Ты сам объявил референдум. Вопрос дня: какой костюм лучше подходит президенту?"
    elif day == 5:
        _make_alien_props()
        message = "Над городом зависло НЛО. Инопланетяне ищут министра финансов и его долг."
    elif day == 6:
        _make_club_props()
        message = "Фан-клуб Веника требует чуда. Клуб Чемоданчика требует отдельный кабинет."
    elif day == 7:
        _make_gena_props()
        boss_hp = 3
        gena_dodges = 0
        gena_fight_started = false
        message = "Звонит Гена: «Валера, я еду. Через час буду. Что ты там натворил?»"
    _record_chronicle_entry(message, day)
    _refresh_ui()

func _make_crisis_props():
    _make_box(event_props, "ToyTankBody", Vector3(0.1, 0.6, -5.95), Vector3(1.45, 0.58, 0.85), Color("#7f9c56"))
    _make_box(event_props, "ToyTankTop", Vector3(0.05, 1.03, -5.95), Vector3(0.78, 0.28, 0.55), Color("#9ebc68"))
    _make_cylinder(event_props, "ToyTankFlag", Vector3(0.1, 1.55, -5.95), 0.035, 0.8, Color("#e7b44b"), 6)
    _make_box(event_props, "ToyTankBanner", Vector3(0.3, 1.75, -5.95), Vector3(0.45, 0.22, 0.04), Color("#e36d64"))
    var crowd_loaded = _spawn_npc_pack(event_props, "res://assets/npc/npc_crowd_6.glb", "FarmersCrowd", Vector3(0.0, 0.0, -2.65))
    if not crowd_loaded:
        _make_character(event_props, Vector3(-1.5, 0.0, -2.6), Color("#b17b4c"), Color("#d5ac88"), true)
        _make_character(event_props, Vector3(1.7, 0.0, -2.5), Color("#78a27e"), Color("#d5ac88"), false)
    _make_box(event_props, "PaperTarget", Vector3(2.8, 1.25, -5.8), Vector3(0.65, 0.65, 0.06), Color("#e6d29a"))

func _make_lawyer_props():
    _make_character(event_props, Vector3(0.0, 0.0, -1.95), Color("#2b3443"), Color("#d9b391"), true)
    _make_box(event_props, "LawyerFolder", Vector3(0.0, 1.2, -1.42), Vector3(0.55, 0.07, 0.42), Color("#bd4b43"))

func _make_referendum_props():
    _make_box(event_props, "ReferendumPoster", Vector3(0.0, 2.2, -5.7), Vector3(1.7, 1.1, 0.08), Color("#d5af5b"))
    _make_character(event_props, Vector3(-2.0, 0.0, -2.0), Color("#638eaa"), Color("#d5ad87"), true)

func _make_alien_props():
    _make_sphere(event_props, "UFOBody", Vector3(0.3, 3.2, -5.7), 0.85, Color("#a1b9c7"))
    _make_sphere(event_props, "UFODome", Vector3(0.3, 3.65, -5.7), 0.42, Color("#71d8c5"))
    _make_cylinder(event_props, "UFOLight", Vector3(0.3, 2.75, -5.7), 0.55, 0.12, Color("#e5cf70"), 12)
    _make_character(event_props, Vector3(2.0, 0.0, -2.2), Color("#5d9d8b"), Color("#9ccbb9"), false)

func _make_club_props():
    _make_box(event_props, "BroomClubSign", Vector3(-2.0, 2.0, -5.6), Vector3(1.2, 0.75, 0.08), Color("#d0a85d"))
    _make_box(event_props, "BriefcaseClubSign", Vector3(2.0, 2.0, -5.6), Vector3(1.2, 0.75, 0.08), Color("#7c9ab5"))
    _make_cylinder(event_props, "BroomHandle", Vector3(-2.0, 0.9, -2.4), 0.055, 1.4, Color("#946c42"), 6)
    _make_box(event_props, "Briefcase", Vector3(2.0, 0.65, -2.4), Vector3(0.8, 0.55, 0.3), Color("#956b49"))
    if not _spawn_npc_pack(event_props, "res://assets/npc/citizen_crowd_4.glb", "FanClubCrowd", Vector3(0.0, 0.0, -2.65)):
        _make_character(event_props, Vector3(-1.1, 0.0, -2.5), Color("#638eaa"), Color("#d5ad87"), false)
        _make_character(event_props, Vector3(1.1, 0.0, -2.5), Color("#a77b65"), Color("#d5ad87"), false)

func _make_gena_props():
    _make_character(event_props, Vector3(0.3, 0.0, -1.95), Color("#6f7e93"), Color("#d6ad8e"), true)
    _make_box(event_props, "GenaDebtFolder", Vector3(0.3, 1.15, -1.45), Vector3(0.72, 0.08, 0.48), Color("#bd4b43"))

func _random_event():
    if rng.randf() > 0.32:
        return
    var events = [
        "Аркадий: «А шо, так можно было?» — и сам себе выписал премию.",
        "В шкафу найден министр финансов. Он утверждает, что это переговорная.",
        "Курьер принёс чемоданчик с печатью. Внутри — ещё одна печать и записка «не терять».",
        "Фермеры требуют поставить памятник огромной картошке.",
        "Инопланетяне прислали открытку: «У вас тут всегда так?»",
        "Министр обороны проиграл курице в шахматы и просит реванш."
    ]
    message += "\n\nСЛУЧАЙНОЕ СОБЫТИЕ: " + events[rng.randi_range(0, events.size() - 1)]

func _check_failure():
    if people <= 0 and not game_over:
        _finish_game(false)

func _finish_game(victory: bool):
    game_over = true
    won = victory
    if victory:
        message = "ПОЖИЗНЕННЫЙ ПРЕЗИДЕНТ! Гена в шоке, инопланетянин раздаёт пряники, министр финансов всё ещё в шкафу, а два фан-клуба спорят за кабинет."
    else:
        message = "ВЫ СТАЛИ ПЕНСИОНЕРОМ. Поздравляем, вы выжили! Гена вернул долг, но забрал оба веника."
