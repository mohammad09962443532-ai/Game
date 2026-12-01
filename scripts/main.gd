extends Node3D
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const HUD_SCRIPT = preload("res://scripts/hud.gd")
var player: CharacterBody3D
var hud: CanvasLayer
var collected := 0
var total_crystals := 5
var finished := false
var save_path := "user://habib_adventure_save.cfg"

func _ready():
    _environment()
    _island()
    _scenic_details()
    _ruins()
    _load_progress()
    _collectibles()
    _portal()
    _make_player()
    _make_hud()
    hud.update_progress(collected, total_crystals)
    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.45
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    sun.shadow_enabled = true
    sun.shadow_bias = 0.035
    add_child(sun)

func _environment():
    var w = WorldEnvironment.new()
    var e = Environment.new()
    e.background_mode = Environment.BG_SKY
    var sky = Sky.new()
    var sm = ProceduralSkyMaterial.new()
    sm.sky_top_color = Color(0.08,0.20,0.34)
    sm.sky_horizon_color = Color(0.62,0.72,0.78)
    sm.ground_bottom_color = Color(0.04,0.07,0.08)
    sm.ground_horizon_color = Color(0.35,0.43,0.39)
    sky.sky_material = sm
    e.sky = sky
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    e.tonemap_exposure = 1.08
    e.glow_enabled = true
    e.glow_intensity = 0.55
    e.glow_bloom = 0.08
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.62,0.72,0.82)
    e.ambient_light_energy = 0.65
    e.fog_enabled = true
    e.fog_light_color = Color(0.55,0.68,0.72)
    e.fog_density = 0.0012
    e.volumetric_fog_enabled = false
    w.environment = e
    add_child(w)

func _mat(c: Color, r=0.9, m=0.0):
    var a = StandardMaterial3D.new()
    a.albedo_color = c
    a.roughness = r
    a.metallic = m
    return a

func _box(n, p: Vector3, s: Vector3, material: Material, solid=true):
    var parent = StaticBody3D.new() if solid else Node3D.new()
    parent.name = n
    parent.position = p
    add_child(parent)
    var mesh = BoxMesh.new()
    mesh.size = s
    var mi = MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = material
    parent.add_child(mi)
    if solid:
        var cs = CollisionShape3D.new()
        var bs = BoxShape3D.new()
        bs.size = s
        cs.shape = bs
        parent.add_child(cs)
    return parent

func _island():
    # Flat walkable surface keeps the character grounded; the sphere is only the island's visible underside.
    var ground = StaticBody3D.new()
    ground.name = "IslandGround"
    add_child(ground)
    var floor_mesh = BoxMesh.new()
    floor_mesh.size = Vector3(42, 0.5, 42)
    var floor_visual = MeshInstance3D.new()
    floor_visual.mesh = floor_mesh
    floor_visual.position.y = -0.3
    floor_visual.material_override = _mat(Color(0.18,0.34,0.22))
    ground.add_child(floor_visual)
    var floor_collision = CollisionShape3D.new()
    var floor_shape = BoxShape3D.new()
    floor_shape.size = Vector3(42,0.5,42)
    floor_collision.shape = floor_shape
    floor_collision.position.y = -0.3
    ground.add_child(floor_collision)
    var mesh = SphereMesh.new()
    mesh.radius = 25.0
    mesh.height = 8.0
    mesh.radial_segments = 48
    mesh.rings = 16
    var island = MeshInstance3D.new()
    island.mesh = mesh
    island.position = Vector3(0,-5.0,0)
    island.scale = Vector3(1,0.34,1)
    island.material_override = _mat(Color(0.12,0.24,0.17))
    add_child(island)
    _box("CentralPath",Vector3(0,0.02,0),Vector3(5,0.12,29),_mat(Color(0.42,0.38,0.29)))
    _box("CrossPath",Vector3(0,0.03,-7),Vector3(23,0.13,4),_mat(Color(0.42,0.38,0.29)))
    for i in range(28):
        var a = TAU * float(i)/28.0
        var radius = 17.0 + float(i%3)*1.2
        _tree(Vector3(cos(a)*radius,0,sin(a)*radius),i)

func _scenic_details():
    # Layered ground patches, boulders, grass and warm path lights add depth without external assets.
    var grass_a = _mat(Color(0.20, 0.39, 0.22), 1.0)
    var grass_b = _mat(Color(0.28, 0.46, 0.25), 1.0)
    var stone_a = _mat(Color(0.34, 0.38, 0.37), 0.95)
    var stone_b = _mat(Color(0.49, 0.50, 0.44), 0.88)
    for i in range(54):
        var angle = float(i) * 2.39996
        var radius = 4.5 + float((i * 17) % 145) / 10.0
        var x = cos(angle) * radius
        var z = sin(angle) * radius
        if abs(x) < 3.2 or (abs(z + 7.0) < 2.8 and abs(x) < 11.5):
            continue
        var tuft = Node3D.new()
        tuft.position = Vector3(x, 0.0, z)
        add_child(tuft)
        for blade in range(3):
            var grass = MeshInstance3D.new()
            var blade_mesh = BoxMesh.new()
            blade_mesh.size = Vector3(0.07, 0.42 + float((i + blade) % 4) * 0.09, 0.055)
            grass.mesh = blade_mesh
            grass.material_override = grass_a if (i + blade) % 2 == 0 else grass_b
            grass.position = Vector3(float(blade - 1) * 0.12, blade_mesh.size.y * 0.5, 0.0)
            grass.rotation.z = deg_to_rad(float((i * 13 + blade * 31) % 34) - 17.0)
            tuft.add_child(grass)
    for i in range(20):
        var angle = float(i) * 2.4
        var radius = 7.0 + float((i * 11) % 95) / 10.0
        var rock = MeshInstance3D.new()
        var rock_mesh = SphereMesh.new()
        rock_mesh.radius = 0.55 + float(i % 4) * 0.16
        rock.mesh = rock_mesh
        rock.material_override = stone_a if i % 2 == 0 else stone_b
        rock.position = Vector3(cos(angle) * radius, 0.15, sin(angle) * radius)
        rock.scale = Vector3(1.3, 0.62, 0.9)
        rock.rotation.y = angle
        add_child(rock)
    for z in [6.0, -10.0]:
        _path_lantern(Vector3(-3.4, 0.0, z))
        _path_lantern(Vector3(3.4, 0.0, z))

func _path_lantern(p: Vector3):
    var dark = _mat(Color(0.16, 0.19, 0.20), 0.55, 0.35)
    var glow = _mat(Color(1.0, 0.66, 0.24), 0.25, 0.1)
    glow.emission_enabled = true
    glow.emission = Color(1.0, 0.36, 0.08)
    glow.emission_energy_multiplier = 1.25
    _box("LanternPost", p + Vector3(0, 0.72, 0), Vector3(0.16, 1.44, 0.16), dark, false)
    _box("LanternGlow", p + Vector3(0, 1.48, 0), Vector3(0.42, 0.42, 0.42), glow, false)
    var light = OmniLight3D.new()
    light.position = p + Vector3(0, 1.55, 0)
    light.light_color = Color(1.0, 0.58, 0.27)
    light.light_energy = 0.65
    light.omni_range = 5.5
    add_child(light)

func _tree(p: Vector3, i: int):
    var trunk = MeshInstance3D.new()
    var cyl = CylinderMesh.new()
    cyl.top_radius=0.18
    cyl.bottom_radius=0.28
    cyl.height=2.2
    trunk.mesh=cyl
    trunk.material_override=_mat(Color(0.24,0.15,0.09))
    trunk.position=p+Vector3(0,1.1,0)
    add_child(trunk)
    var crown=MeshInstance3D.new()
    var sphere=SphereMesh.new()
    sphere.radius=1.25
    crown.mesh=sphere
    crown.material_override=_mat(Color(0.08+float(i%3)*0.02,0.27,0.17))
    crown.position=p+Vector3(0,2.7,0)
    crown.scale=Vector3(1,1.25,1)
    add_child(crown)

func _ruins():
    var stone=_mat(Color(0.47,0.49,0.45))
    var dark=_mat(Color(0.24,0.29,0.29),0.6)
    _box("GateLeft",Vector3(-3,2.1,-12.5),Vector3(1.1,4.2,1),stone)
    _box("GateRight",Vector3(3,2.1,-12.5),Vector3(1.1,4.2,1),stone)
    _box("GateTop",Vector3(0,4.1,-12.5),Vector3(7,0.9,1.2),stone)
    _box("GateRune",Vector3(0,4.15,-13.18),Vector3(2,0.16,0.12),_mat(Color(0.1,0.78,0.94),0.25,0.5),false)
    for j in range(4):
        var x=-8.0+float(j)*5.3
        _box("Pillar_%d"%j,Vector3(x,1.5,-5),Vector3(0.8,3,0.8),stone)
        _box("PillarCap_%d"%j,Vector3(x,3.1,-5),Vector3(1.2,0.35,1.2),dark)

func _collectibles():
    var spots=[Vector3(-7,1,5),Vector3(7,1,4),Vector3(-8,1,-6),Vector3(8,1,-9),Vector3(0,1,-16)]
    for i in range(spots.size()):
        if i < collected:
            continue
        var a=Area3D.new()
        a.name="Crystal_%d"%i
        a.position=spots[i]
        var mi=MeshInstance3D.new()
        var prism=PrismMesh.new()
        prism.size=Vector3(0.85,1.35,0.85)
        mi.mesh=prism
        var mat=_mat(Color(0.1,0.82,1),0.18,0.45)
        mat.emission_enabled=true
        mat.emission=Color(0.02,0.38,0.65)
        mat.emission_energy_multiplier=1.6
        mi.material_override=mat
        a.add_child(mi)
        var cs=CollisionShape3D.new()
        var sh=SphereShape3D.new()
        sh.radius=1.15
        cs.shape=sh
        a.add_child(cs)
        a.body_entered.connect(_on_crystal.bind(a))
        add_child(a)

func _portal():
    var a=Area3D.new()
    a.name="AncientPortal"
    a.position=Vector3(0,1.7,-19)
    var mi=MeshInstance3D.new()
    var torus=TorusMesh.new()
    torus.inner_radius=1.1
    torus.outer_radius=1.35
    mi.mesh=torus
    var mat=_mat(Color(0.16,0.65,0.95),0.2,0.5)
    mat.emission_enabled=true
    mat.emission=Color(0.05,0.35,0.95)
    mat.emission_energy_multiplier=2
    mi.material_override=mat
    mi.rotation_degrees.x=90
    a.add_child(mi)
    var cs=CollisionShape3D.new()
    var sh=CylinderShape3D.new()
    sh.radius=2
    sh.height=3.2
    cs.shape=sh
    a.add_child(cs)
    a.body_entered.connect(_on_portal)
    add_child(a)

func _make_player():
    player=CharacterBody3D.new()
    player.name="Player"
    player.position=Vector3(0,1.2,10)
    player.set_script(PLAYER_SCRIPT)
    add_child(player)

func _make_hud():
    hud=CanvasLayer.new()
    hud.set_script(HUD_SCRIPT)
    add_child(hud)
    hud.set_game(self)

func _on_crystal(body: Node3D, crystal: Area3D):
    if body!=player or not is_instance_valid(crystal): return
    crystal.queue_free()
    collected+=1
    _save_progress()
    hud.update_progress(collected,total_crystals)
    if collected==total_crystals:
        hud.show_message("همه نشان‌ها پیدا شدند؛ به دروازه باستانی برو!")

func _on_portal(body: Node3D):
    if body!=player or finished: return
    if collected>=total_crystals:
        finished=true
        _save_progress()
        hud.show_message("ماجراجویی کامل شد! جزیره را نجات دادی.")
    else:
        hud.show_message("برای فعال‌کردن دروازه، هر ۵ نشان آبی را پیدا کن.")

func _load_progress():
    var cfg = ConfigFile.new()
    var err = cfg.load(save_path)
    if err == OK:
        # Missing keys are treated as an older save and safely default to zero.
        collected = clampi(int(cfg.get_value("progress", "collected", 0)), 0, total_crystals)
        finished = bool(cfg.get_value("progress", "finished", false))
    if is_instance_valid(hud):
        hud.update_progress(collected, total_crystals)
        if collected == total_crystals:
            hud.show_message("پیشرفت قبلی بازی بازیابی شد؛ به دروازه برو!")

func _save_progress():
    var cfg = ConfigFile.new()
    cfg.set_value("progress", "collected", collected)
    cfg.set_value("progress", "finished", finished)
    cfg.set_value("progress", "save_version", 1)
    var err = cfg.save(save_path)
    if err != OK:
        push_warning("Could not save game progress: %s" % err)

func get_player():
    return player
