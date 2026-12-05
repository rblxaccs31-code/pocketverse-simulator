extends Node3D

const SAVE_FILE := "user://pocketverse_rp.cfg"
const WORLD_LIMIT := 230.0
const NPC_COUNT := 18

var player: CharacterBody3D
var camera: Camera3D
var camera_yaw := 0.0
var move_input := Vector2.ZERO
var joystick_vector := Vector2.ZERO
var npcs: Array[CharacterBody3D] = []
var npc_names := ["Mia", "Noah", "Ava", "Liam", "Zoe", "Ethan", "Luna", "Kai", "Sofia", "Lucas", "Isla", "Leo", "Amara", "Jay", "Nina", "Oliver", "Chloe", "Theo"]
var npc_lines := ["Hey! Welcome to the neighborhood.", "The city is beautiful today, isn't it?", "I'm just heading to the shops.", "Have you explored the waterfront yet?", "You should check out the park nearby.", "I heard the cafe has great coffee."]
var cash := 250
var player_name := "Alex"
var hud_cash: Label
var hud_location: Label
var dialogue_panel: PanelContainer
var dialogue_label: Label
var interact_button: Button
var nearby_npc: CharacterBody3D
var day_clock := 9.0
var save_clock := 0.0
var walk_time := 0.0
var city_materials: Array[StandardMaterial3D] = []

func _ready() -> void:
    _load_progress()
    _build_environment()
    _build_city()
    _load_generated_city_props()
    _build_player()
    _build_npcs()
    _build_hud()
    _update_hud()

func _process(delta: float) -> void:
    day_clock = fposmod(day_clock + delta * 0.015, 24.0)
    var daylight := clampf(sin((day_clock - 6.0) / 12.0 * PI) * 0.5 + 0.5, 0.12, 1.0)
    var sun := get_node_or_null("Sun") as DirectionalLight3D
    if sun:
        sun.light_energy = lerpf(0.18, 1.15, daylight)
        sun.rotation_degrees.x = lerpf(-8.0, -65.0, daylight)
    save_clock += delta
    if save_clock >= 20.0:
        _save_progress()
        save_clock = 0.0
    _find_nearby_npc()

func _input(event: InputEvent) -> void:
    # Drag on the right half of the landscape screen to rotate the follow camera.
    if event is InputEventScreenDrag:
        var screen_width := get_viewport().get_visible_rect().size.x
        if event.position.x > screen_width * 0.42:
            camera_yaw -= event.relative.x * 0.005

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player):
        return
    var axis := Vector2.ZERO
    axis = joystick_vector
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): axis.x -= 1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): axis.x += 1.0
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): axis.y -= 1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): axis.y += 1.0
    axis = axis.normalized()
    var forward := -camera.global_basis.z
    var right := camera.global_basis.x
    forward.y = 0.0
    right.y = 0.0
    var direction := (right.normalized() * axis.x + forward.normalized() * -axis.y).normalized()
    player.velocity.x = direction.x * 6.0
    player.velocity.z = direction.z * 6.0
    if not player.is_on_floor():
        player.velocity.y -= 24.0 * delta
    else:
        player.velocity.y = 0.0
    player.move_and_slide()
    if direction.length() > 0.1:
        player.rotation.y = lerp_angle(player.rotation.y, atan2(direction.x, direction.z), delta * 10.0)
        walk_time += delta * 9.0
        _animate_person(player, walk_time, true)
    else:
        _animate_person(player, 0.0, false)
    player.global_position.x = clampf(player.global_position.x, -WORLD_LIMIT, WORLD_LIMIT)
    player.global_position.z = clampf(player.global_position.z, -WORLD_LIMIT, WORLD_LIMIT)
    var target := player.global_position + Vector3(0, 5.0, 9.0).rotated(Vector3.UP, camera_yaw)
    camera.global_position = camera.global_position.lerp(target, delta * 5.0)
    camera.look_at(player.global_position + Vector3(0, 1.35, 0), Vector3.UP)
    _move_npcs(delta)

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color("#3978b5")
    sky_mat.sky_horizon_color = Color("#c7d9e8")
    sky_mat.ground_bottom_color = Color("#384b42")
    sky_mat.ground_horizon_color = Color("#9aab9d")
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#b9cce0")
    env.ambient_light_energy = 0.7
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.name = "Sun"
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.1
    sun.shadow_enabled = true
    add_child(sun)
    _make_box(self, Vector3(0, -0.35, 0), Vector3(500, 0.7, 500), Color("#6f986b"), true, "Ground")

func _build_city() -> void:
    # Main avenues and connected streets make a continuous walkable city grid.
    for i in range(-2, 3):
        var p := float(i) * 78.0
        _make_box(self, Vector3(p, 0.015, 0), Vector3(13, 0.12, 470), Color("#303941"), false, "NorthSouthRoad")
        _make_box(self, Vector3(0, 0.02, p), Vector3(470, 0.12, 13), Color("#303941"), false, "EastWestRoad")
        _make_box(self, Vector3(p - 8.2, 0.08, 0), Vector3(2.8, 0.22, 470), Color("#b8b6a9"), false, "Sidewalk")
        _make_box(self, Vector3(p + 8.2, 0.08, 0), Vector3(2.8, 0.22, 470), Color("#b8b6a9"), false, "Sidewalk")
        _make_box(self, Vector3(0, 0.08, p - 8.2), Vector3(470, 0.22, 2.8), Color("#b8b6a9"), false, "Sidewalk")
        _make_box(self, Vector3(0, 0.08, p + 8.2), Vector3(470, 0.22, 2.8), Color("#b8b6a9"), false, "Sidewalk")
        for lane in [-2.2, 2.2]:
            _make_box(self, Vector3(p + lane, 0.09, 0), Vector3(0.16, 0.025, 440), Color("#e9dfad"), false, "LaneLine")
            _make_box(self, Vector3(0, 0.09, p + lane), Vector3(440, 0.025, 0.16), Color("#e9dfad"), false, "LaneLine")
    var building_colors := [Color("#a9b4bc"), Color("#d2c6b5"), Color("#8b9b9c"), Color("#c1b4a3"), Color("#9da9b6"), Color("#d6d1c5")]
    for x in range(-2, 2):
        for z in range(-2, 2):
            var center := Vector3(float(x) * 78.0 + 39.0, 0, float(z) * 78.0 + 39.0)
            if absf(center.x) < 55.0 and absf(center.z) < 55.0:
                continue
            var height := 10.0 + float((abs(x * 7 + z * 11) % 5)) * 4.0
            _make_building(center, Vector3(25.0, height, 25.0), building_colors[(x * 3 + z * 5 + 20) % building_colors.size()])
    _make_park(Vector3(-39, 0, -39))
    _make_shop(Vector3(39, 0, -39), "CORNER MARKET", Color("#e7b96c"))
    _make_shop(Vector3(-39, 0, 39), "CITY CAFE", Color("#b77c64"))
    _make_shop(Vector3(39, 0, 39), "COMMUNITY CENTER", Color("#6d9cba"))
    _make_landmark(Vector3(0, 0, -115), "POCKETVERSE CITY")
    for i in range(42):
        var x := randf_range(-205, 205)
        var z := randf_range(-205, 205)
        if absf(fposmod(x + 39.0, 78.0) - 39.0) < 12.0 or absf(fposmod(z + 39.0, 78.0) - 39.0) < 12.0:
            continue
        _make_tree(Vector3(x, 0, z))

func _make_building(center: Vector3, size: Vector3, color: Color) -> void:
    _make_box(self, center + Vector3(0, size.y * 0.5, 0), size, color, true, "Building")
    var window_mat := _material(Color("#6e9db4"), 0.0, 0.22)
    var floors := int(size.y / 3.2)
    for floor_index in range(floors):
        for side in [-1, 1]:
            for w in range(3):
                var wx := center.x + float(w - 1) * 6.5
                var wz := center.z + float(side) * (size.z * 0.5 + 0.015)
                _make_box(self, Vector3(wx, 1.8 + float(floor_index) * 3.2, wz), Vector3(3.2, 1.5, 0.08), window_mat.albedo_color, false, "Window")
    _make_box(self, center + Vector3(0, size.y + 0.3, 0), Vector3(size.x + 0.6, 0.5, size.z + 0.6), color.darkened(0.25), false, "Roof")

func _make_shop(center: Vector3, label: String, color: Color) -> void:
    _make_box(self, center + Vector3(0, 3.0, 0), Vector3(19, 6, 16), Color("#ded8c9"), true, "Shop")
    _make_box(self, center + Vector3(0, 2.1, -8.1), Vector3(19, 1.1, 0.35), color, false, "Awning")
    _make_box(self, center + Vector3(0, 1.4, -8.2), Vector3(5.2, 2.7, 0.12), Color("#72a6b7"), false, "ShopWindow")
    _make_box(self, center + Vector3(0, 5.9, -8.25), Vector3(12, 0.7, 0.25), color.darkened(0.25), false, "Sign")
    var sign_label := Label3D.new()
    sign_label.text = label
    sign_label.font_size = 42
    sign_label.position = center + Vector3(0, 6.0, -8.45)
    sign_label.modulate = Color.WHITE
    sign_label.pixel_size = 0.012
    add_child(sign_label)

func _make_park(center: Vector3) -> void:
    _make_box(self, center + Vector3(0, 0.08, 0), Vector3(48, 0.2, 48), Color("#7fb477"), false, "ParkGrass")
    _make_box(self, center + Vector3(0, 0.2, 0), Vector3(4, 0.12, 44), Color("#d7c9a8"), false, "ParkPath")
    _make_box(self, center + Vector3(0, 0.21, 0), Vector3(44, 0.12, 4), Color("#d7c9a8"), false, "ParkPath")
    for x in [-17.0, 17.0]:
        for z in [-17.0, 17.0]:
            _make_tree(center + Vector3(x, 0, z))
    for x in [-10.0, 10.0]:
        var bench := _make_box(self, center + Vector3(x, 0.7, 7), Vector3(3.2, 0.25, 0.7), Color("#8a6547"), false, "Bench")
        _make_box(self, bench.position + Vector3(0, 0.65, 0.25), Vector3(3.2, 1.2, 0.2), Color("#8a6547"), false, "BenchBack")

func _make_landmark(center: Vector3, title_text: String) -> void:
    _make_box(self, center + Vector3(0, 8, 0), Vector3(34, 16, 22), Color("#8295a4"), true, "Landmark")
    _make_box(self, center + Vector3(0, 16.2, 0), Vector3(36, 0.5, 24), Color("#526b7a"), false, "LandmarkRoof")
    var sign_label := Label3D.new()
    sign_label.text = title_text
    sign_label.font_size = 64
    sign_label.position = center + Vector3(0, 13, -11.2)
    sign_label.pixel_size = 0.012
    add_child(sign_label)

func _make_tree(at: Vector3) -> void:
    _make_box(self, at + Vector3(0, 1.4, 0), Vector3(0.65, 2.8, 0.65), Color("#76543b"), false, "TreeTrunk")
    var crown := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 2.1
    sphere.height = 4.2
    crown.mesh = sphere
    crown.position = at + Vector3(0, 3.5, 0)
    crown.material_override = _material(Color("#477b54"))
    add_child(crown)

func _load_generated_city_props() -> void:
    var asset_path := "res://assets/generated/street_props.glb"
    if not ResourceLoader.exists(asset_path):
        return
    var packed := load(asset_path) as PackedScene
    if packed:
        var props := packed.instantiate() as Node3D
        if props:
            props.position = Vector3(150, 0, -150)
            add_child(props)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 1.0, 12)
    player.add_child(_make_person_model(Color("#355f9a"), Color("#d9b08c"), Color("#292a31"), true))
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.36
    capsule.height = 1.8
    collision.shape = capsule
    collision.position.y = 0.9
    player.add_child(collision)
    add_child(player)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 72
    camera.position = player.position + Vector3(0, 5, 9)
    add_child(camera)
    camera.look_at(player.position + Vector3(0, 1.2, 0), Vector3.UP)

func _build_npcs() -> void:
    for i in range(NPC_COUNT):
        var npc := CharacterBody3D.new()
        npc.name = "Citizen_" + str(i + 1)
        var outfit: Color = [Color("#8b5b48"), Color("#526f87"), Color("#687d55"), Color("#8a6d9c"), Color("#b58b50"), Color("#59636c")][i % 6]
        var skin: Color = [Color("#f0c9a6"), Color("#b77d5a"), Color("#e1b18c"), Color("#8d5b43")][i % 4]
        var hair: Color = [Color("#30251f"), Color("#8b633b"), Color("#25252a"), Color("#b7a17b")][i % 4]
        npc.add_child(_make_person_model(outfit, skin, hair, false))
        var shape := CollisionShape3D.new()
        var capsule := CapsuleShape3D.new()
        capsule.radius = 0.34
        capsule.height = 1.75
        shape.shape = capsule
        shape.position.y = 0.88
        npc.add_child(shape)
        var angle := TAU * float(i) / float(NPC_COUNT)
        var radius := 19.0 + float(i % 4) * 5.0
        npc.position = Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
        npc.set_meta("walk_target", Vector3(randf_range(-55, 55), 0, randf_range(-55, 55)))
        npc.set_meta("walk_wait", randf_range(0.5, 3.0))
        npc.set_meta("npc_name", npc_names[i % npc_names.size()])
        add_child(npc)
        npcs.append(npc)

func _make_person_model(outfit: Color, skin: Color, hair: Color, is_player: bool) -> Node3D:
    var root := Node3D.new()
    var citizen_path := "res://assets/generated/citizen.glb"
    if ResourceLoader.exists(citizen_path):
        var citizen_scene := load(citizen_path) as PackedScene
        if citizen_scene:
            var citizen_model := citizen_scene.instantiate() as Node3D
            if citizen_model:
                root.add_child(citizen_model)
                return root
    var torso := _make_capsule_piece(root, Vector3(0, 1.12, 0), 0.31, 0.72, outfit)
    torso.name = "Torso"
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.23
    head_mesh.height = 0.48
    head.mesh = head_mesh
    head.position = Vector3(0, 1.83, 0)
    head.material_override = _material(skin)
    root.add_child(head)
    var hair_mesh := MeshInstance3D.new()
    var hair_shape := SphereMesh.new()
    hair_shape.radius = 0.245
    hair_shape.height = 0.22
    hair_mesh.mesh = hair_shape
    hair_mesh.position = Vector3(0, 2.02, 0)
    hair_mesh.material_override = _material(hair)
    root.add_child(hair_mesh)
    _make_capsule_piece(root, Vector3(-0.39, 1.16, 0), 0.105, 0.68, outfit)
    _make_capsule_piece(root, Vector3(0.39, 1.16, 0), 0.105, 0.68, outfit)
    _make_capsule_piece(root, Vector3(-0.16, 0.48, 0), 0.14, 0.82, Color("#303744"))
    _make_capsule_piece(root, Vector3(0.16, 0.48, 0), 0.14, 0.82, Color("#303744"))
    _make_box(root, Vector3(-0.16, 0.08, -0.07), Vector3(0.25, 0.14, 0.42), Color("#25282d"), false, "LeftShoe")
    _make_box(root, Vector3(0.16, 0.08, -0.07), Vector3(0.25, 0.14, 0.42), Color("#25282d"), false, "RightShoe")
    if is_player:
        var marker := MeshInstance3D.new()
        var ring := TorusMesh.new()
        ring.inner_radius = 0.48
        ring.outer_radius = 0.56
        marker.mesh = ring
        marker.position.y = 0.035
        marker.material_override = _material(Color("#8bd5ff"), 0.0, 0.0)
        root.add_child(marker)
    return root

func _make_capsule_piece(parent: Node3D, at: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    mesh_instance.mesh = mesh
    mesh_instance.position = at
    mesh_instance.material_override = _material(color)
    parent.add_child(mesh_instance)
    return mesh_instance

func _animate_person(person: CharacterBody3D, phase: float, moving: bool) -> void:
    var model := person.get_child(0) as Node3D
    if not model:
        return
    var swing := sin(phase) * 0.35 if moving else 0.0
    var index := 0
    for child in model.get_children():
        if child is MeshInstance3D and child.name == "CapsuleMesh":
            if index < 4:
                child.rotation.x = swing if index % 2 == 0 else -swing
            index += 1

func _move_npcs(delta: float) -> void:
    for npc in npcs:
        if not is_instance_valid(npc):
            continue
        var wait_time := float(npc.get_meta("walk_wait"))
        if wait_time > 0.0:
            npc.set_meta("walk_wait", wait_time - delta)
            continue
        var target: Vector3 = npc.get_meta("walk_target")
        var direction := target - npc.global_position
        direction.y = 0.0
        if direction.length() < 1.5:
            npc.set_meta("walk_target", Vector3(randf_range(-65, 65), 0, randf_range(-65, 65)))
            npc.set_meta("walk_wait", randf_range(1.0, 4.0))
            continue
        direction = direction.normalized()
        npc.velocity.x = direction.x * 1.35
        npc.velocity.z = direction.z * 1.35
        if not npc.is_on_floor():
            npc.velocity.y -= 24.0 * delta
        else:
            npc.velocity.y = 0.0
        npc.move_and_slide()
        npc.rotation.y = lerp_angle(npc.rotation.y, atan2(direction.x, direction.z), delta * 4.0)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 10
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(root)

    # Compact status card: top-left, safe from the phone notch area.
    var status := PanelContainer.new()
    status.position = Vector2(22, 18)
    status.custom_minimum_size = Vector2(270, 82)
    status.add_theme_stylebox_override("panel", _panel_style())
    root.add_child(status)
    var status_stack := VBoxContainer.new()
    status_stack.add_theme_constant_override("separation", 3)
    status.add_child(status_stack)
    var title := Label.new()
    title.text = "POCKETVERSE  /  RP"
    title.add_theme_font_size_override("font_size", 17)
    title.add_theme_color_override("font_color", Color("#f5f7fa"))
    status_stack.add_child(title)
    hud_cash = Label.new()
    hud_cash.add_theme_font_size_override("font_size", 15)
    hud_cash.add_theme_color_override("font_color", Color("#a9f0c3"))
    status_stack.add_child(hud_cash)

    # District and in-game clock centered along the top edge.
    var location_card := PanelContainer.new()
    location_card.anchor_left = 0.5
    location_card.anchor_right = 0.5
    location_card.offset_left = -150
    location_card.offset_right = 150
    location_card.offset_top = 20
    location_card.offset_bottom = 64
    location_card.add_theme_stylebox_override("panel", _panel_style())
    root.add_child(location_card)
    hud_location = Label.new()
    hud_location.text = "DOWNTOWN  •  09:00"
    hud_location.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hud_location.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    hud_location.add_theme_font_size_override("font_size", 14)
    hud_location.add_theme_color_override("font_color", Color("#e6f2f8"))
    location_card.add_child(hud_location)

    var menu_button := Button.new()
    menu_button.text = "MENU  ☰"
    menu_button.anchor_left = 1.0
    menu_button.anchor_right = 1.0
    menu_button.offset_left = -132
    menu_button.offset_right = -22
    menu_button.offset_top = 20
    menu_button.offset_bottom = 66
    _style_hud_button(menu_button, 14)
    menu_button.pressed.connect(func(): get_tree().paused = not get_tree().paused)
    root.add_child(menu_button)

    # Analog thumbstick on the lower-left. Drag in any direction for smooth movement.
    var joystick_base := Panel.new()
    joystick_base.position = Vector2(28, -198)
    joystick_base.anchor_top = 1.0
    joystick_base.anchor_bottom = 1.0
    joystick_base.custom_minimum_size = Vector2(170, 170)
    joystick_base.size = Vector2(170, 170)
    joystick_base.mouse_filter = Control.MOUSE_FILTER_STOP
    var base_style := StyleBoxFlat.new()
    base_style.bg_color = Color(0.055, 0.10, 0.15, 0.72)
    base_style.border_color = Color(0.42, 0.70, 0.80, 0.82)
    base_style.set_border_width_all(2)
    base_style.set_corner_radius_all(85)
    joystick_base.add_theme_stylebox_override("panel", base_style)
    root.add_child(joystick_base)

    var joystick_knob := Panel.new()
    joystick_knob.position = Vector2(57, 57)
    joystick_knob.size = Vector2(56, 56)
    joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var knob_style := StyleBoxFlat.new()
    knob_style.bg_color = Color(0.20, 0.61, 0.73, 0.96)
    knob_style.border_color = Color("#b5eaf2")
    knob_style.set_border_width_all(2)
    knob_style.set_corner_radius_all(28)
    joystick_knob.add_theme_stylebox_override("panel", knob_style)
    joystick_base.add_child(joystick_knob)

    joystick_base.gui_input.connect(func(event: InputEvent):
        if event is InputEventScreenTouch:
            if event.pressed:
                _move_joystick(event.position, joystick_base, joystick_knob)
            else:
                _reset_joystick(joystick_knob)
        elif event is InputEventScreenDrag:
            _move_joystick(event.position, joystick_base, joystick_knob)
        elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                _move_joystick(event.position, joystick_base, joystick_knob)
            else:
                _reset_joystick(joystick_knob)
        elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
            _move_joystick(event.position, joystick_base, joystick_knob)
    )

    # Context action on the lower-right; enabled only near a citizen.
    interact_button = Button.new()
    interact_button.text = "TALK"
    interact_button.anchor_left = 1.0
    interact_button.anchor_right = 1.0
    interact_button.anchor_top = 1.0
    interact_button.anchor_bottom = 1.0
    interact_button.offset_left = -164
    interact_button.offset_right = -22
    interact_button.offset_top = -92
    interact_button.offset_bottom = -24
    _style_hud_button(interact_button, 18)
    interact_button.disabled = true
    interact_button.pressed.connect(_talk_to_npc)
    root.add_child(interact_button)

    var look_hint := Label.new()
    look_hint.text = "DRAG RIGHT SIDE TO LOOK AROUND"
    look_hint.anchor_left = 1.0
    look_hint.anchor_right = 1.0
    look_hint.anchor_top = 1.0
    look_hint.anchor_bottom = 1.0
    look_hint.offset_left = -330
    look_hint.offset_right = -22
    look_hint.offset_top = -34
    look_hint.offset_bottom = -8
    look_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    look_hint.add_theme_font_size_override("font_size", 10)
    look_hint.add_theme_color_override("font_color", Color("#e0e8ef"))
    root.add_child(look_hint)

    dialogue_panel = PanelContainer.new()
    dialogue_panel.anchor_left = 0.5
    dialogue_panel.anchor_right = 0.5
    dialogue_panel.anchor_top = 1.0
    dialogue_panel.anchor_bottom = 1.0
    dialogue_panel.offset_left = -205
    dialogue_panel.offset_right = 205
    dialogue_panel.offset_top = -142
    dialogue_panel.offset_bottom = -28
    dialogue_panel.visible = false
    dialogue_panel.add_theme_stylebox_override("panel", _panel_style())
    root.add_child(dialogue_panel)
    dialogue_label = Label.new()
    dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    dialogue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    dialogue_label.add_theme_font_size_override("font_size", 16)
    dialogue_panel.add_child(dialogue_label)

    var save_hint := Label.new()
    save_hint.text = "● AUTOSAVE ON"
    save_hint.anchor_left = 1.0
    save_hint.anchor_right = 1.0
    save_hint.offset_left = -142
    save_hint.offset_right = -22
    save_hint.offset_top = 76
    save_hint.offset_bottom = 98
    save_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    save_hint.add_theme_font_size_override("font_size", 10)
    save_hint.add_theme_color_override("font_color", Color("#c5e6d2"))
    root.add_child(save_hint)

func _style_hud_button(button: Button, font_size: int) -> void:
    button.custom_minimum_size = Vector2(62, 58)
    button.add_theme_font_size_override("font_size", font_size)
    button.add_theme_color_override("font_color", Color("#f5f8fc"))
    button.add_theme_color_override("font_hover_color", Color("#ffffff"))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.08, 0.15, 0.21, 0.94)
    normal.border_color = Color("#5a9bb4")
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(13)
    normal.content_margin_left = 10
    normal.content_margin_right = 10
    normal.content_margin_top = 7
    normal.content_margin_bottom = 7
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color(0.12, 0.25, 0.32, 0.98)
    button.add_theme_stylebox_override("hover", hover)
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color("#246b7d")
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("disabled", normal)

func _move_joystick(local_position: Vector2, base: Control, knob: Control) -> void:
    var center := base.size * 0.5
    var offset := local_position - center
    var radius := 48.0
    if offset.length() > radius:
        offset = offset.normalized() * radius
    joystick_vector = Vector2(offset.x / radius, offset.y / radius)
    knob.position = center + offset - knob.size * 0.5

func _reset_joystick(knob: Control) -> void:
    joystick_vector = Vector2.ZERO
    knob.position = Vector2(57, 57)

func _find_nearby_npc() -> void:
    nearby_npc = null
    var nearest := 999.0
    for npc in npcs:
        if not is_instance_valid(npc):
            continue
        var distance := player.global_position.distance_to(npc.global_position)
        if distance < 4.0 and distance < nearest:
            nearest = distance
            nearby_npc = npc
    if is_instance_valid(interact_button):
        interact_button.disabled = nearby_npc == null
        interact_button.text = "TALK  •  " + str(nearby_npc.get_meta("npc_name")) if nearby_npc else "TALK"

func _talk_to_npc() -> void:
    if not is_instance_valid(nearby_npc):
        return
    var npc_name := str(nearby_npc.get_meta("npc_name"))
    var line: String = str(npc_lines[randi() % npc_lines.size()])
    dialogue_label.text = npc_name + ": " + line
    dialogue_panel.visible = true
    await get_tree().create_timer(4.0).timeout
    if is_instance_valid(dialogue_panel):
        dialogue_panel.visible = false

func _update_hud() -> void:
    if is_instance_valid(hud_cash):
        hud_cash.text = player_name + "     CASH  $" + str(cash)
    if is_instance_valid(hud_location):
        var hour := int(day_clock)
        var minute := int((day_clock - float(hour)) * 60.0)
        hud_location.text = "DOWNTOWN DISTRICT  •  %02d:%02d" % [hour, minute]

func _make_box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, collision: bool, object_name: String) -> Node3D:
    var root := Node3D.new()
    root.name = object_name
    root.position = at
    if collision:
        var body := StaticBody3D.new()
        var mesh_instance := MeshInstance3D.new()
        var box_mesh := BoxMesh.new()
        box_mesh.size = dimensions
        mesh_instance.mesh = box_mesh
        mesh_instance.material_override = _material(color)
        body.add_child(mesh_instance)
        var shape := CollisionShape3D.new()
        var box_shape := BoxShape3D.new()
        box_shape.size = dimensions
        shape.shape = box_shape
        body.add_child(shape)
        root.add_child(body)
    else:
        var mesh_instance := MeshInstance3D.new()
        var box_mesh := BoxMesh.new()
        box_mesh.size = dimensions
        mesh_instance.mesh = box_mesh
        mesh_instance.material_override = _material(color)
        root.add_child(mesh_instance)
    parent.add_child(root)
    return root

func _material(color: Color, metallic: float = 0.0, roughness: float = 0.8) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = roughness
    return material

func _panel_style() -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.055, 0.085, 0.12, 0.9)
    style.corner_radius_top_left = 14
    style.corner_radius_top_right = 14
    style.corner_radius_bottom_left = 14
    style.corner_radius_bottom_right = 14
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 9
    style.content_margin_bottom = 9
    return style

func _save_progress() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("player", "name", player_name)
    cfg.set_value("player", "cash", cash)
    cfg.save(SAVE_FILE)

func _load_progress() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_FILE) == OK:
        player_name = str(cfg.get_value("player", "name", "Alex"))
        cash = int(cfg.get_value("player", "cash", 250))
