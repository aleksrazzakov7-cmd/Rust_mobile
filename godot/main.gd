extends Node3D

const WORLD_SIZE := 110.0
var camera: Camera3D
var weapon_root: Node3D
var weapon_home := Vector3(0.34, -0.30, -0.62)
var recoil := 0.0
var weapon_time := 0.0
var reload_timer := 0.0
var reloading := false
var ammo := 30
var reserve := 120
var health := 100
var inventory_open := false
var yaw := 0.0
var pitch := 0.0
var move_vec := Vector2.ZERO
var joy_origin := Vector2.ZERO
var joy_active := false
var look_active := false
var last_touch := Vector2.ZERO
var hud: CanvasLayer
var ammo_label: Label
var status_label: Label
var inventory_panel: Panel
var fire_button: Button
var reload_button: Button
var bag_button: Button
var jump_button: Button
var joystick: Control
var joystick_knob: ColorRect

func _ready() -> void:
    _build_world()
    _build_player()
    _build_hud()
    Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _mat(color: Color, roughness := 1.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, scale := Vector3.ONE) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.mesh = mesh
    n.material_override = material
    n.position = pos
    n.scale = scale
    parent.add_child(n)
    return n

func _box(parent: Node3D, size: Vector3, material: Material, pos: Vector3) -> MeshInstance3D:
    var m := BoxMesh.new()
    m.size = size
    return _mesh(parent, m, material, pos)

func _build_world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.30, 0.37, 0.39)
    sky_mat.sky_horizon_color = Color(0.58, 0.57, 0.49)
    sky_mat.ground_bottom_color = Color(0.12, 0.14, 0.11)
    sky_mat.ground_horizon_color = Color(0.35, 0.36, 0.29)
    sky_mat.sun_angle_max = 18.0
    sky.sky_material = sky_mat
    e.sky = sky
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.48, 0.49, 0.43)
    e.ambient_light_energy = 0.75
    e.fog_enabled = true
    e.fog_light_color = Color(0.48, 0.49, 0.43)
    e.fog_density = 0.006
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = e
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)

    var ground := StaticBody3D.new()
    ground.name = "Terrain"
    var terrain_mesh := PlaneMesh.new()
    terrain_mesh.size = Vector2(WORLD_SIZE, WORLD_SIZE)
    var terrain_noise := FastNoiseLite.new()
    terrain_noise.seed = 91742
    terrain_noise.frequency = 0.035
    terrain_noise.fractal_octaves = 4
    var terrain_texture := NoiseTexture2D.new()
    terrain_texture.noise = terrain_noise
    terrain_texture.width = 512
    terrain_texture.height = 512
    terrain_texture.seamless = true
    var terrain_material := StandardMaterial3D.new()
    terrain_material.albedo_color = Color(0.62, 0.67, 0.48)
    terrain_material.albedo_texture = terrain_texture
    terrain_material.roughness = 1.0
    terrain_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    _mesh(ground, terrain_mesh, terrain_material, Vector3.ZERO)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(WORLD_SIZE, 0.5, WORLD_SIZE)
    collision.shape = shape
    collision.position.y = -0.28
    ground.add_child(collision)
    add_child(ground)

    var rng := RandomNumberGenerator.new()
    rng.seed = 91742
    for i in range(85):
        var x := rng.randf_range(-48, 48)
        var z := rng.randf_range(-48, 48)
        if Vector2(x, z).length() < 7.0:
            continue
        if i % 3 == 0:
            _make_rock(Vector3(x, 0, z), rng.randf_range(0.65, 1.8), rng)
        else:
            _make_tree(Vector3(x, 0, z), rng.randf_range(0.75, 1.35), rng)
    for i in range(18):
        var x := rng.randf_range(-38, 38)
        var z := rng.randf_range(-38, 38)
        if Vector2(x, z).length() > 12:
            _make_grass_patch(Vector3(x, 0, z), rng)

func _make_rock(pos: Vector3, size: float, rng: RandomNumberGenerator) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    var mesh := SphereMesh.new()
    mesh.radial_segments = 8
    mesh.rings = 5
    mesh.radius = size
    mesh.height = size * 1.35
    var rock := _mesh(body, mesh, _mat(Color(0.42 + rng.randf()*0.12, 0.40 + rng.randf()*0.1, 0.34)), Vector3(0, size*0.55, 0), Vector3(1.2, 0.72, 1.0))
    rock.rotation.y = rng.randf_range(0, TAU)
    var cs := CollisionShape3D.new()
    var sh := SphereShape3D.new()
    sh.radius = size
    cs.shape = sh
    cs.position.y = size * 0.55
    body.add_child(cs)
    add_child(body)

func _make_tree(pos: Vector3, size: float, rng: RandomNumberGenerator) -> void:
    var tree := StaticBody3D.new()
    tree.position = pos
    var trunk := CylinderMesh.new()
    trunk.top_radius = 0.20 * size
    trunk.bottom_radius = 0.34 * size
    trunk.height = 2.8 * size
    _mesh(tree, trunk, _mat(Color(0.25, 0.15, 0.09)), Vector3(0, 1.4*size, 0))
    for j in range(3):
        var crown := CylinderMesh.new()
        crown.top_radius = 0.02 * size
        crown.bottom_radius = (1.05 - j * 0.18) * size
        crown.height = (2.15 - j * 0.18) * size
        crown.radial_segments = 7
        var crown_node := _mesh(tree, crown, _mat([Color(0.10,0.17,0.11), Color(0.13,0.22,0.13), Color(0.17,0.27,0.15)][j]), Vector3(0, (2.25 + j * 0.62) * size, 0))
        crown_node.rotation.y = rng.randf_range(0.0, TAU)
    var cs := CollisionShape3D.new()
    var sh := CylinderShape3D.new()
    sh.radius = 0.34 * size
    sh.height = 2.8 * size
    cs.shape = sh
    cs.position.y = 1.4 * size
    tree.add_child(cs)
    add_child(tree)

func _make_grass_patch(pos: Vector3, rng: RandomNumberGenerator) -> void:
    for i in range(22):
        var blade := BoxMesh.new()
        blade.size = Vector3(0.035, rng.randf_range(0.18, 0.48), 0.035)
        var p := pos + Vector3(rng.randf_range(-1.8,1.8), blade.size.y*0.5, rng.randf_range(-1.8,1.8))
        var b := _mesh(self, blade, _mat(Color(0.30,0.39+rng.randf()*0.12,0.16)), p)
        b.rotation.z = rng.randf_range(-0.35, 0.35)

func _build_player() -> void:
    var player := CharacterBody3D.new()
    player.name = "Player"
    add_child(player)
    camera = Camera3D.new()
    camera.position = Vector3(0, 1.65, 0)
    camera.current = true
    camera.fov = 78
    player.add_child(camera)
    var col := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.34
    capsule.height = 1.7
    col.shape = capsule
    col.position.y = 0.85
    player.add_child(col)
    player.set_meta("is_player", true)
    _build_weapon()

func _build_weapon() -> void:
    weapon_root = Node3D.new()
    weapon_root.position = weapon_home
    camera.add_child(weapon_root)
    var dark := _mat(Color(0.075,0.085,0.078), 0.62)
    var metal := _mat(Color(0.19,0.21,0.19), 0.42)
    var wood := _mat(Color(0.20,0.13,0.075), 0.9)
    _box(weapon_root, Vector3(0.13,0.15,0.48), dark, Vector3(0,-0.02,-0.10))
    _box(weapon_root, Vector3(0.075,0.075,0.62), metal, Vector3(0,0.035,-0.53))
    _box(weapon_root, Vector3(0.10,0.13,0.25), wood, Vector3(0,-0.035,0.20))
    _box(weapon_root, Vector3(0.085,0.27,0.13), dark, Vector3(0,-0.20,-0.12))
    _box(weapon_root, Vector3(0.07,0.16,0.12), dark, Vector3(0,-0.13,-0.68))
    _box(weapon_root, Vector3(0.045,0.045,0.17), metal, Vector3(0,0.11,-0.22))
    var hand := _box(weapon_root, Vector3(0.14,0.19,0.24), _mat(Color(0.72,0.48,0.31)), Vector3(0.16,-0.22,0.12))
    hand.rotation.z = -0.45
    var fingers := _box(weapon_root, Vector3(0.12,0.10,0.20), _mat(Color(0.66,0.42,0.27)), Vector3(0.14,-0.30,-0.02))
    fingers.rotation.z = -0.2

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(root)

    var title := Label.new()
    title.text = "RUST MOBILE  ·  3D PROTOTYPE"
    title.position = Vector2(22, 16)
    title.add_theme_font_size_override("font_size", 19)
    title.add_theme_color_override("font_color", Color.WHITE)
    root.add_child(title)

    status_label = Label.new()
    status_label.position = Vector2(22, 48)
    status_label.text = "HP 100   FOOD 100   WATER 100"
    status_label.add_theme_font_size_override("font_size", 15)
    status_label.add_theme_color_override("font_color", Color(0.72,0.92,0.69))
    root.add_child(status_label)

    ammo_label = Label.new()
    ammo_label.anchor_left = 1
    ammo_label.anchor_right = 1
    ammo_label.offset_left = -220
    ammo_label.offset_right = -20
    ammo_label.offset_top = 18
    ammo_label.offset_bottom = 48
    ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    ammo_label.text = "30 / 120"
    ammo_label.add_theme_font_size_override("font_size", 21)
    ammo_label.add_theme_color_override("font_color", Color.WHITE)
    root.add_child(ammo_label)

    var cross := Label.new()
    cross.text = "+"
    cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    cross.position = Vector2(-8,-18)
    cross.add_theme_font_size_override("font_size", 28)
    cross.add_theme_color_override("font_color", Color.WHITE)
    root.add_child(cross)

    joystick = Control.new()
    joystick.position = Vector2(28, -210)
    joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    joystick.size = Vector2(150,150)
    root.add_child(joystick)
    var ring := ColorRect.new()
    ring.color = Color(0.05,0.07,0.06,0.35)
    ring.size = Vector2(126,126)
    ring.position = Vector2(10,10)
    joystick.add_child(ring)
    joystick_knob = ColorRect.new()
    joystick_knob.color = Color(0.75,0.78,0.72,0.65)
    joystick_knob.size = Vector2(48,48)
    joystick_knob.position = Vector2(49,49)
    joystick.add_child(joystick_knob)

    fire_button = _make_button(root, "FIRE", Vector2(-112,-190), Vector2(92,92), Color(0.58,0.20,0.15))
    reload_button = _make_button(root, "R", Vector2(-218,-104), Vector2(70,70), Color(0.22,0.30,0.27))
    bag_button = _make_button(root, "BAG", Vector2(-300,-104), Vector2(70,70), Color(0.22,0.27,0.32))
    fire_button.pressed.connect(_shoot)
    reload_button.pressed.connect(_reload)
    bag_button.pressed.connect(_toggle_inventory)
    jump_button = _make_button(root, "JUMP", Vector2(-210,-205), Vector2(82,68), Color(0.20,0.31,0.25))
    jump_button.pressed.connect(_jump)

    var hotbar := HBoxContainer.new()
    hotbar.anchor_left = 0.5
    hotbar.anchor_right = 0.5
    hotbar.anchor_top = 1
    hotbar.anchor_bottom = 1
    hotbar.position = Vector2(-220,-82)
    hotbar.size = Vector2(440,62)
    hotbar.add_theme_constant_override("separation", 5)
    root.add_child(hotbar)
    for i in range(6):
        var slot := Panel.new()
        slot.custom_minimum_size = Vector2(67,58)
        slot.add_theme_stylebox_override("panel", _panel_style(Color(0.06,0.07,0.06,0.72), Color(0.70,0.72,0.65,0.55)))
        var label := Label.new()
        label.text = ["AK","PICK","AXE","WOOD","STONE","BAND"][i]
        label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        label.add_theme_font_size_override("font_size", 12)
        slot.add_child(label)
        hotbar.add_child(slot)

    inventory_panel = Panel.new()
    inventory_panel.set_anchors_preset(Control.PRESET_CENTER)
    inventory_panel.position = Vector2(-390,-250)
    inventory_panel.size = Vector2(780,500)
    inventory_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.08,0.09,0.085,0.96), Color(0.65,0.66,0.60,0.8)))
    root.add_child(inventory_panel)
    var inv_title := Label.new()
    inv_title.text = "INVENTORY"
    inv_title.position = Vector2(22,15)
    inv_title.add_theme_font_size_override("font_size",25)
    inventory_panel.add_child(inv_title)
    var grid := GridContainer.new()
    grid.columns = 6
    grid.position = Vector2(22,60)
    grid.add_theme_constant_override("h_separation",5)
    grid.add_theme_constant_override("v_separation",5)
    inventory_panel.add_child(grid)
    for i in range(24):
        var cell := Panel.new()
        cell.custom_minimum_size = Vector2(112,88)
        cell.add_theme_stylebox_override("panel",_panel_style(Color(0.18,0.19,0.17,0.95),Color(0.28,0.29,0.27)))
        if i < 4:
            var item := Label.new()
            item.text = ["RIFLE","AMMO","WOOD","STONE"][i]
            item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
            item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
            cell.add_child(item)
        grid.add_child(cell)
    inventory_panel.visible = false

func _panel_style(bg: Color, border: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(1)
    s.set_corner_radius_all(2)
    return s

func _make_button(parent: Control, text_value: String, offset: Vector2, size_value: Vector2, color_value: Color) -> Button:
    var b := Button.new()
    b.text = text_value
    b.anchor_left = 1
    b.anchor_right = 1
    b.anchor_top = 1
    b.anchor_bottom = 1
    b.offset_left = offset.x
    b.offset_right = offset.x + size_value.x
    b.offset_top = offset.y
    b.offset_bottom = offset.y + size_value.y
    b.add_theme_font_size_override("font_size", 18)
    var style := StyleBoxFlat.new()
    style.bg_color = color_value
    style.set_corner_radius_all(46)
    b.add_theme_stylebox_override("normal", style)
    b.add_theme_stylebox_override("hover", style)
    b.add_theme_stylebox_override("pressed", style)
    parent.add_child(b)
    return b

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not inventory_open:
        yaw -= event.relative.x * 0.0025
        pitch = clamp(pitch - event.relative.y * 0.0025, -1.25, 1.25)
        var player := get_node_or_null("Player") as CharacterBody3D
        if player:
            player.rotation.y = yaw
        camera.rotation.x = pitch
    elif event is InputEventScreenTouch:
        if event.pressed:
            last_touch = event.position
            look_active = event.position.x > get_viewport().get_visible_rect().size.x * 0.38
            if not look_active:
                joy_active = true
                joy_origin = event.position
        else:
            joy_active = false
            move_vec = Vector2.ZERO
            joystick_knob.position = Vector2(49,49)
    elif event is InputEventScreenDrag and not inventory_open:
        if event.position.x < get_viewport().get_visible_rect().size.x * 0.38:
            var drag_delta: Vector2 = event.position - joy_origin
            move_vec = drag_delta.limit_length(55.0) / 55.0
            joystick_knob.position = Vector2(49,49) + move_vec * 28.0
        else:
            yaw -= event.relative.x * 0.004
            pitch = clamp(pitch - event.relative.y * 0.004, -1.25, 1.25)
            var player := get_node_or_null("Player") as CharacterBody3D
        if player:
            player.rotation.y = yaw
            camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
    var player := get_node_or_null("Player") as CharacterBody3D
    if player:
        var direction := Vector3(move_vec.x, 0, move_vec.y)
        direction = (player.global_transform.basis * direction).normalized()
        player.velocity.x = direction.x * 4.5
        player.velocity.z = direction.z * 4.5
        player.velocity.y -= 22.0 * delta
        player.move_and_slide()
    weapon_time += delta
    recoil = move_toward(recoil, 0.0, delta * 5.5)
    if reloading:
        reload_timer -= delta
        if weapon_root:
            var reload_progress := 1.0 - clamp(reload_timer / 0.9, 0.0, 1.0)
            weapon_root.rotation.x = -sin(reload_progress * PI) * 0.75
            weapon_root.position = weapon_home + Vector3(0, -sin(reload_progress * PI) * 0.20, 0.04)
        if reload_timer <= 0.0:
            var needed := 30 - ammo
            var amount: int = mini(needed, reserve)
            ammo += amount
            reserve -= amount
            reloading = false
            status_label.text = "RELOADED"
    elif weapon_root:
        var moving := move_vec.length()
        var bob := sin(weapon_time * 9.0) * 0.012 * moving
        weapon_root.position = weapon_home + Vector3(bob, recoil * 0.045 + abs(bob), recoil * 0.11)
        weapon_root.rotation.x = -recoil * 0.10
        weapon_root.rotation.z = -move_vec.x * 0.025
    if ammo_label:
        ammo_label.text = "%d / %d" % [ammo, reserve]

func _shoot() -> void:
    if ammo <= 0:
        status_label.text = "NO AMMO — RELOAD"
        return
    ammo -= 1
    recoil = 1.0
    status_label.text = "HP %d   FOOD 100   WATER 100" % health
    var flash := OmniLight3D.new()
    flash.light_color = Color(1.0,0.68,0.28)
    flash.light_energy = 2.0
    flash.omni_range = 2.5
    flash.position = Vector3(0,0,-0.92)
    weapon_root.add_child(flash)
    get_tree().create_timer(0.055).timeout.connect(func(): if is_instance_valid(flash): flash.queue_free())

func _reload() -> void:
    if reloading or ammo >= 30 or reserve <= 0:
        return
    reloading = true
    reload_timer = 0.9
    status_label.text = "RELOADING..."

func _jump() -> void:
    var player := get_node_or_null("Player") as CharacterBody3D
    if player and player.is_on_floor():
        player.velocity.y = 6.2

func _toggle_inventory() -> void:
    inventory_open = not inventory_open
    inventory_panel.visible = inventory_open
