extends Node3D
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const HUD_SCRIPT = preload("res://scripts/hud.gd")
var player: CharacterBody3D
var hud: CanvasLayer
var collected := 0
var total_crystals := 5
var finished := false

func _ready():
    _environment()
    _island()
    _ruins()
    _collectibles()
    _portal()
    _make_player()
    _make_hud()
    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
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
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.62,0.72,0.82)
    e.ambient_light_energy = 0.65
    e.fog_enabled = true
    e.fog_light_color = Color(0.55,0.68,0.72)
    e.fog_density = 0.0018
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
    hud.update_progress(collected,total_crystals)
    if collected==total_crystals:
        hud.show_message("همه نشان‌ها پیدا شدند؛ به دروازه باستانی برو!")

func _on_portal(body: Node3D):
    if body!=player or finished: return
    if collected>=total_crystals:
        finished=true
        hud.show_message("ماجراجویی کامل شد! جزیره را نجات دادی.")
    else:
        hud.show_message("برای فعال‌کردن دروازه، هر ۵ نشان آبی را پیدا کن.")

func get_player():
    return player
