extends CanvasLayer
var game: Node
var player: CharacterBody3D
var progress_label: Label
var message_label: Label
var stick_base: Control
var stick_knob: Control
var active_stick=-1
var stick_origin=Vector2.ZERO
var active_look=-1
var last_look=Vector2.ZERO

func set_game(value):
    game=value
    player=game.get_player()
    _build_ui()

func _build_ui():
    var root=Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter=Control.MOUSE_FILTER_PASS
    add_child(root)
    var title=Label.new()
    title.text="جزیره‌ی رازآلود"
    title.position=Vector2(28,18)
    title.add_theme_font_size_override("font_size",28)
    title.add_theme_color_override("font_color",Color(0.88,0.96,1))
    root.add_child(title)
    progress_label=Label.new()
    progress_label.text="نشان‌ها: ۰ / ۵"
    progress_label.position=Vector2(30,58)
    progress_label.add_theme_font_size_override("font_size",21)
    progress_label.add_theme_color_override("font_color",Color(0.45,0.9,1))
    root.add_child(progress_label)
    var hint=Label.new()
    hint.text="حرکت: جوی‌استیک  |  چرخش دوربین: کشیدن سمت راست"
    hint.anchor_left=0.5
    hint.anchor_right=0.5
    hint.offset_left=-260
    hint.offset_right=260
    hint.offset_top=18
    hint.offset_bottom=52
    hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size",16)
    hint.add_theme_color_override("font_color",Color(0.86,0.91,0.95))
    root.add_child(hint)
    message_label=Label.new()
    message_label.anchor_left=0.5
    message_label.anchor_right=0.5
    message_label.anchor_top=0.72
    message_label.anchor_bottom=0.72
    message_label.offset_left=-320
    message_label.offset_right=320
    message_label.offset_top=-24
    message_label.offset_bottom=30
    message_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size",22)
    message_label.add_theme_color_override("font_color",Color(1,0.88,0.45))
    root.add_child(message_label)
    stick_base=Control.new()
    stick_base.position=Vector2(42,-205)
    stick_base.anchor_top=1
    stick_base.anchor_bottom=1
    stick_base.size=Vector2(150,150)
    stick_base.mouse_filter=Control.MOUSE_FILTER_IGNORE
    root.add_child(stick_base)
    var base=ColorRect.new()
    base.position=Vector2(5,5)
    base.size=Vector2(140,140)
    base.color=Color(0.15,0.25,0.34,0.48)
    base.mouse_filter=Control.MOUSE_FILTER_IGNORE
    stick_base.add_child(base)
    stick_knob=Control.new()
    stick_knob.position=Vector2(48,48)
    stick_knob.size=Vector2(54,54)
    stick_knob.mouse_filter=Control.MOUSE_FILTER_IGNORE
    stick_base.add_child(stick_knob)
    var knob=ColorRect.new()
    knob.size=Vector2(54,54)
    knob.color=Color(0.38,0.78,0.91,0.85)
    knob.mouse_filter=Control.MOUSE_FILTER_IGNORE
    stick_knob.add_child(knob)
    var jump=Button.new()
    jump.text="پرش"
    jump.anchor_left=1
    jump.anchor_right=1
    jump.anchor_top=1
    jump.anchor_bottom=1
    jump.offset_left=-150
    jump.offset_right=-35
    jump.offset_top=-145
    jump.offset_bottom=-35
    jump.add_theme_font_size_override("font_size",24)
    jump.pressed.connect(_jump)
    root.add_child(jump)
    root.gui_input.connect(_input_ui)

func update_progress(value: int,total: int):
    var d=["۰","۱","۲","۳","۴","۵","۶","۷","۸","۹"]
    progress_label.text="نشان‌ها: %s / %s"%[d[value],d[total]]

func show_message(s: String):
    message_label.text=s

func _jump():
    if is_instance_valid(player): player.request_jump()

func _input_ui(event):
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x<get_viewport().get_visible_rect().size.x*0.48 and event.position.y>get_viewport().get_visible_rect().size.y*0.48:
                active_stick=event.index
                stick_origin=stick_base.global_position+Vector2(75,75)
                _stick(event.position)
            elif event.position.x>get_viewport().get_visible_rect().size.x*0.48:
                active_look=event.index
                last_look=event.position
        else:
            if event.index==active_stick:
                active_stick=-1
                stick_knob.position=Vector2(48,48)
                player.set_move_input(Vector2.ZERO)
            if event.index==active_look: active_look=-1
    elif event is InputEventScreenDrag:
        if event.index==active_stick: _stick(event.position)
        elif event.index==active_look:
            player.add_look_input(event.position-last_look)
            last_look=event.position

func _stick(pos: Vector2):
    var diff=(pos-stick_origin).limit_length(55)
    stick_knob.position=Vector2(48,48)+diff
    player.set_move_input(Vector2(diff.x/55,-diff.y/55))
