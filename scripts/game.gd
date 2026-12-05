extends Node3D

const SAVE_PATH := "user://pocketverse_save.cfg"
const GEM_COUNT := 24
const ARENA_SIZE := 22.0

var coins := 0
var gems_collected := 0
var move_speed := 7.0
var speed_level := 1
var income_level := 1
var gem_value := 1
var move_axis := Vector2.ZERO
var player: CharacterBody3D
var camera: Camera3D
var hud_coins: Label
var hud_level: Label
var toast: Label
var shop_button: Button
var control_states := {"left": false, "right": false, "forward": false, "back": false}
var save_timer := 0.0

func _ready() -> void:
    _load_game()
    _build_world()
    _build_player()
    _build_hud()
    _refresh_hud()

func _process(delta: float) -> void:
    if is_instance_valid(player):
        var direction := Vector3.ZERO
        direction.x = float(control_states["right"]) - float(control_states["left"])
        direction.z = float(control_states["back"]) - float(control_states["forward"])
        if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1.0
        if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1.0
        if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): direction.z -= 1.0
        if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.z += 1.0
        direction = direction.normalized()
        player.velocity.x = direction.x * move_speed
        player.velocity.z = direction.z * move_speed
        if not player.is_on_floor():
            player.velocity.y -= 22.0 * delta
        else:
            player.velocity.y = 0.0
        player.move_and_slide()
        player.global_position.x = clampf(player.global_position.x, -ARENA_SIZE, ARENA_SIZE)
        player.global_position.z = clampf(player.global_position.z, -ARENA_SIZE, ARENA_SIZE)
        camera.global_position = camera.global_position.lerp(player.global_position + Vector3(0, 10, 13), delta * 5.0)
        camera.look_at(player.global_position + Vector3(0, 1, 0), Vector3.UP)
    save_timer += delta
    if save_timer >= 12.0:
        _save_game()
        save_timer = 0.0

func _build_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.sky.sky_material = ProceduralSkyMaterial.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.55, 0.68, 0.9)
    environment.ambient_light_energy = 0.8
    env.environment = environment
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52, -28, 0)
    sun.light_energy = 1.3
    sun.shadow_enabled = true
    add_child(sun)

    var floor_body := StaticBody3D.new()
    floor_body.name = "ArenaFloor"
    var floor_mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(52, 52)
    floor_mesh.mesh = plane
    floor_mesh.material_override = _mat(Color("#4bba83"))
    floor_body.add_child(floor_mesh)
    var floor_shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(52, 0.4, 52)
    floor_shape.shape = box
    floor_shape.position.y = -0.2
    floor_body.add_child(floor_shape)
    add_child(floor_body)

    _make_block(Vector3(0, 0.55, -25), Vector3(52, 1.1, 1), Color("#328b70"))
    _make_block(Vector3(0, 0.55, 25), Vector3(52, 1.1, 1), Color("#328b70"))
    _make_block(Vector3(-25, 0.55, 0), Vector3(1, 1.1, 52), Color("#328b70"))
    _make_block(Vector3(25, 0.55, 0), Vector3(1, 1.1, 52), Color("#328b70"))

    for i in range(8):
        var angle := TAU * float(i) / 8.0
        var x := cos(angle) * 17.0
        var z := sin(angle) * 17.0
        _make_tree(Vector3(x, 0, z))

    _make_block(Vector3(0, 0.18, 0), Vector3(5, 0.35, 5), Color("#e9b65c"))
    _make_block(Vector3(0, 1.1, -2.2), Vector3(3.2, 2.2, 0.35), Color("#f1d28a"))
    _make_block(Vector3(-1.45, 0.7, -2.2), Vector3(0.3, 1.4, 0.35), Color("#d99c4e"))
    _make_block(Vector3(1.45, 0.7, -2.2), Vector3(0.3, 1.4, 0.35), Color("#d99c4e"))

    for i in range(GEM_COUNT):
        var a := float(i) * 2.399
        var radius := 5.5 + float(i % 4) * 3.0
        _spawn_gem(Vector3(cos(a) * radius, 0.9, sin(a) * radius))

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 1.1, 5)
    var body_mesh := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.48
    capsule.height = 1.7
    body_mesh.mesh = capsule
    body_mesh.material_override = _mat(Color("#477bff"))
    player.add_child(body_mesh)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.48
    shape.height = 1.7
    collision.shape = shape
    player.add_child(collision)
    add_child(player)

    camera = Camera3D.new()
    camera.position = player.position + Vector3(0, 10, 13)
    camera.current = true
    camera.fov = 58
    add_child(camera)
    camera.look_at(player.position, Vector3.UP)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(16, 14)
    panel.custom_minimum_size = Vector2(210, 76)
    panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.12, 0.2, 0.88)))
    layer.add_child(panel)
    var stats := VBoxContainer.new()
    panel.add_child(stats)
    hud_coins = Label.new()
    hud_coins.add_theme_font_size_override("font_size", 22)
    stats.add_child(hud_coins)
    hud_level = Label.new()
    hud_level.add_theme_font_size_override("font_size", 14)
    stats.add_child(hud_level)

    var title := Label.new()
    title.text = "POCKETVERSE"
    title.position = Vector2(0, 98)
    title.size = Vector2(250, 32)
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color("#fff2c5"))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layer.add_child(title)

    toast = Label.new()
    toast.text = "Collect the glowing gems!"
    toast.position = Vector2(0, 136)
    toast.size = Vector2(270, 30)
    toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast.add_theme_font_size_override("font_size", 15)
    toast.add_theme_color_override("font_color", Color.WHITE)
    layer.add_child(toast)

    var controls := HBoxContainer.new()
    controls.position = Vector2(18, -118)
    controls.anchor_top = 1.0
    controls.anchor_bottom = 1.0
    controls.add_theme_constant_override("separation", 8)
    layer.add_child(controls)
    var left_col := VBoxContainer.new()
    left_col.add_theme_constant_override("separation", 6)
    controls.add_child(left_col)
    _add_control_button(left_col, "▲", "forward")
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 6)
    left_col.add_child(row)
    _add_control_button(row, "◀", "left")
    _add_control_button(row, "▼", "back")
    _add_control_button(row, "▶", "right")

    shop_button = Button.new()
    shop_button.text = "UPGRADE  •  25"
    shop_button.position = Vector2(-190, -76)
    shop_button.anchor_left = 1.0
    shop_button.anchor_right = 1.0
    shop_button.anchor_top = 1.0
    shop_button.anchor_bottom = 1.0
    shop_button.custom_minimum_size = Vector2(172, 54)
    shop_button.add_theme_font_size_override("font_size", 16)
    shop_button.pressed.connect(_buy_upgrade)
    layer.add_child(shop_button)

    var save_label := Label.new()
    save_label.text = "AUTO-SAVING"
    save_label.position = Vector2(-130, 14)
    save_label.anchor_left = 1.0
    save_label.anchor_right = 1.0
    save_label.add_theme_font_size_override("font_size", 11)
    save_label.add_theme_color_override("font_color", Color("#d8f5e4"))
    layer.add_child(save_label)

func _add_control_button(parent: Control, caption: String, key: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(56, 52)
    button.add_theme_font_size_override("font_size", 22)
    button.button_down.connect(func(): control_states[key] = true)
    button.button_up.connect(func(): control_states[key] = false)
    parent.add_child(button)

func _spawn_gem(at: Vector3) -> void:
    var gem := Area3D.new()
    gem.position = at
    gem.set_meta("base_y", at.y)
    var mesh_instance := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.38
    mesh.height = 0.76
    mesh_instance.mesh = mesh
    mesh_instance.material_override = _mat(Color("#39e6ff"), 0.35)
    gem.add_child(mesh_instance)
    var glow := OmniLight3D.new()
    glow.light_color = Color("#39e6ff")
    glow.light_energy = 0.7
    glow.omni_range = 3.5
    gem.add_child(glow)
    var area_shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 1.15
    area_shape.shape = sphere
    gem.add_child(area_shape)
    gem.body_entered.connect(func(body: Node3D): _collect_gem(gem, body))
    add_child(gem)

func _collect_gem(gem: Area3D, body: Node3D) -> void:
    if body != player or not is_instance_valid(gem):
        return
    coins += gem_value
    gems_collected += 1
    gem.queue_free()
    _refresh_hud()
    toast.text = "+%d coins!  Gems: %d" % [gem_value, gems_collected]
    if gems_collected % 5 == 0:
        toast.text = "Nice! %d gems collected!" % gems_collected
    _save_game()

func _buy_upgrade() -> void:
    var cost := 25 * speed_level
    if coins < cost:
        toast.text = "Need %d more coins for an upgrade" % (cost - coins)
        return
    coins -= cost
    speed_level += 1
    move_speed += 1.4
    gem_value += 1
    toast.text = "Upgrade purchased! Gems are worth %d now" % gem_value
    _refresh_hud()
    _save_game()

func _refresh_hud() -> void:
    if is_instance_valid(hud_coins):
        hud_coins.text = "💎  %d coins" % coins
        hud_level.text = "Speed Lv. %d   •   Gem value x%d" % [speed_level, gem_value]
    if is_instance_valid(shop_button):
        shop_button.text = "UPGRADE  •  %d" % (25 * speed_level)

func _make_block(at: Vector3, dimensions: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.position = at
    var mesh_instance := MeshInstance3D.new()
    var box_mesh := BoxMesh.new()
    box_mesh.size = dimensions
    mesh_instance.mesh = box_mesh
    mesh_instance.material_override = _mat(color)
    body.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var box_shape := BoxShape3D.new()
    box_shape.size = dimensions
    collision.shape = box_shape
    body.add_child(collision)
    add_child(body)

func _make_tree(at: Vector3) -> void:
    _make_block(at + Vector3(0, 1.0, 0), Vector3(0.55, 2.0, 0.55), Color("#805b42"))
    var crown := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.25
    sphere.height = 2.5
    crown.mesh = sphere
    crown.position = at + Vector3(0, 2.5, 0)
    crown.material_override = _mat(Color("#21865d"))
    add_child(crown)

func _mat(color: Color, emission: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    if emission > 0.0:
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = emission
    return material

func _panel_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = 14
    style.corner_radius_top_right = 14
    style.corner_radius_bottom_left = 14
    style.corner_radius_bottom_right = 14
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    return style

func _save_game() -> void:
    var config := ConfigFile.new()
    config.set_value("progress", "coins", coins)
    config.set_value("progress", "gems_collected", gems_collected)
    config.set_value("progress", "speed_level", speed_level)
    config.set_value("progress", "gem_value", gem_value)
    config.save(SAVE_PATH)

func _load_game() -> void:
    var config := ConfigFile.new()
    if config.load(SAVE_PATH) == OK:
        coins = int(config.get_value("progress", "coins", 0))
        gems_collected = int(config.get_value("progress", "gems_collected", 0))
        speed_level = int(config.get_value("progress", "speed_level", 1))
        gem_value = int(config.get_value("progress", "gem_value", 1))
        move_speed = 7.0 + float(speed_level - 1) * 1.4
