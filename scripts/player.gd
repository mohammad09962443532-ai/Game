extends CharacterBody3D
const SPEED=6.2
const JUMP_VELOCITY=5.5
const SENS=0.006
var gravity: float=ProjectSettings.get_setting("physics/3d/default_gravity")
var move_input=Vector2.ZERO
var look_delta=Vector2.ZERO
var yaw=0.0
var pitch=-0.18
var camera_pivot: Node3D

func _ready():
    _build()
    if not OS.has_feature("mobile"):
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _build():
    var body=MeshInstance3D.new()
    var capsule=CapsuleMesh.new()
    capsule.radius=0.42
    capsule.height=1.8
    body.mesh=capsule
    var bm=StandardMaterial3D.new()
    bm.albedo_color=Color(0.12,0.28,0.42)
    bm.metallic=0.18
    body.material_override=bm
    body.position.y=0.9
    add_child(body)
    var head=MeshInstance3D.new()
    var hm=SphereMesh.new()
    hm.radius=0.29
    head.mesh=hm
    var hmat=StandardMaterial3D.new()
    hmat.albedo_color=Color(0.72,0.57,0.42)
    head.material_override=hmat
    head.position=Vector3(0,1.92,0)
    add_child(head)
    var collision=CollisionShape3D.new()
    var shape=CapsuleShape3D.new()
    shape.radius=0.42
    shape.height=1.8
    collision.shape=shape
    collision.position.y=0.9
    add_child(collision)
    camera_pivot=Node3D.new()
    camera_pivot.position=Vector3(0,1.5,0)
    add_child(camera_pivot)
    var spring=SpringArm3D.new()
    spring.spring_length=5.2
    spring.margin=0.2
    camera_pivot.add_child(spring)
    var cam=Camera3D.new()
    cam.current=true
    cam.fov=72
    spring.add_child(cam)

func set_move_input(v: Vector2):
    move_input=v.limit_length(1.0)

func add_look_input(v: Vector2):
    look_delta+=v

func request_jump():
    if is_on_floor(): velocity.y=JUMP_VELOCITY

func _unhandled_input(event):
    if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        add_look_input(event.relative)
    elif event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _physics_process(delta):
    if not is_on_floor(): velocity.y-=gravity*delta
    if Input.is_action_just_pressed("jump"): request_jump()
    var keys=Input.get_vector("move_left","move_right","move_forward","move_back")
    var v=move_input if move_input.length()>0.05 else keys
    yaw-=look_delta.x*SENS
    pitch=clamp(pitch-look_delta.y*SENS,-0.72,0.25)
    look_delta=Vector2.ZERO
    camera_pivot.rotation=Vector3(pitch,yaw,0)
    var forward=Vector3(sin(yaw),0,cos(yaw))
    var right=Vector3(forward.z,0,-forward.x)
    var direction=(right*v.x+forward*v.y).normalized()
    if direction.length()>0.05:
        velocity.x=direction.x*SPEED
        velocity.z=direction.z*SPEED
        rotation.y=lerp_angle(rotation.y,atan2(direction.x,direction.z),delta*9.0)
    else:
        velocity.x=move_toward(velocity.x,0,SPEED*5*delta)
        velocity.z=move_toward(velocity.z,0,SPEED*5*delta)
    move_and_slide()
