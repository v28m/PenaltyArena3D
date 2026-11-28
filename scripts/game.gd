
extends Node3D

const TEAM_NAMES: Array[String] = [
	"العراق 🇮🇶",
	"البرازيل 🇧🇷",
	"الأرجنتين 🇦🇷",
	"فرنسا 🇫🇷",
	"ريال مدريد",
	"برشلونة",
	"مانشستر سيتي",
	"ليفربول"
]

var home_team: String = "العراق 🇮🇶"
var away_team: String = "البرازيل 🇧🇷"

var home_score: int = 0
var away_score: int = 0
var round_number: int = 1
var is_shooting: bool = false

var shot_start: Vector2 = Vector2.ZERO
var shot_end: Vector2 = Vector2.ZERO
var shot_target: Vector3 = Vector3.ZERO
var shot_was_goal: bool = false

var ball: MeshInstance3D
var keeper: Node3D
var shooter: Node3D

var score_label: Label
var status_label: Label
var team_select: OptionButton
var opponent_select: OptionButton
var next_button: Button
var overlay: PanelContainer

var keeper_tween: Tween
var ball_tween: Tween


func _ready() -> void:
	_build_world()
	_build_players()
	_build_ui()
	_update_hud()


func _build_world() -> void:
	var env: WorldEnvironment = WorldEnvironment.new()
	var environment: Environment = Environment.new()

	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.68, 0.82)
	environment.ambient_light_energy = 0.7

	env.environment = environment
	add_child(env)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)

	var field: MeshInstance3D = _make_box(
		"Pitch",
		Vector3(34, 0.25, 48),
		Vector3(0, -0.2, -8),
		Color(0.06, 0.38, 0.17)
	)
	add_child(field)

	for z: int in range(-28, 14, 8):
		var stripe: MeshInstance3D = _make_box(
			"GrassStripe",
			Vector3(34, 0.012, 4),
			Vector3(0, -0.065, z),
			Color(0.08, 0.44, 0.20)
		)
		add_child(stripe)

	var goal_mat: StandardMaterial3D = _material(Color(0.92, 0.96, 1.0))

	_add_box(Vector3(0, 3, -29), Vector3(12, 0.22, 0.22), goal_mat)
	_add_box(Vector3(-6, 1.5, -29), Vector3(0.22, 3, 0.22), goal_mat)
	_add_box(Vector3(6, 1.5, -29), Vector3(0.22, 3, 0.22), goal_mat)

	for x: int in range(-5, 6, 2):
		_add_box(
			Vector3(x, 1.5, -31.08),
			Vector3(0.035, 3, 0.035),
			goal_mat
		)

	for y: int in range(4):
		_add_box(
			Vector3(0, y, -31.08),
			Vector3(12, 0.035, 0.035),
			goal_mat
		)

	for side: int in [-1, 1]:
		var stand: MeshInstance3D = _make_box(
			"Stand",
			Vector3(8, 5, 34),
			Vector3(side * 18, 2, -8),
			Color(0.10, 0.16, 0.25)
		)
		add_child(stand)

		for row: int in range(6):
			for col: int in range(16):
				var crowd: MeshInstance3D = MeshInstance3D.new()
				var sphere: SphereMesh = SphereMesh.new()

				sphere.radius = 0.12
				sphere.height = 0.24

				crowd.mesh = sphere
				crowd.position = Vector3(
					side * 18 + (col - 7.5) * 0.42,
					4.8 + (row % 2) * 0.18,
					-23 + row * 1.1
				)

				var colors: Array[Color] = [
					Color("#e6d3aa"),
					Color("#d9534f"),
					Color("#e8e8e8"),
					Color("#4b9dd6")
				]

				crowd.material_override = _material(
					colors[(row + col) % colors.size()]
				)

				add_child(crowd)

	var camera: Camera3D = Camera3D.new()
	camera.position = Vector3(0, 8.5, 9.5)
	camera.rotation_degrees = Vector3(-14, 0, 0)
	camera.current = true
	camera.fov = 48
	add_child(camera)


func _build_players() -> void:
	shooter = _make_player(
		Color("#e8e8ef"),
		Vector3(0, 0, -7)
	)
	add_child(shooter)

	keeper = _make_player(
		Color("#f2bd28"),
		Vector3(0, 0, -26.3)
	)
	add_child(keeper)

	var ball_mesh: SphereMesh = SphereMesh.new()
	ball_mesh.radius = 0.32
	ball_mesh.height = 0.64

	ball = MeshInstance3D.new()
	ball.name = "Ball"
	ball.mesh = ball_mesh
	ball.material_override = _material(Color.WHITE)
	ball.position = Vector3(0, 0.34, -9.5)

	add_child(ball)


func _make_player(color: Color, pos: Vector3) -> Node3D:
	var player: Node3D = Node3D.new()
	player.position = pos

	var body: MeshInstance3D = MeshInstance3D.new()
	var body_mesh: CapsuleMesh = CapsuleMesh.new()

	body_mesh.radius = 0.42
	body_mesh.height = 1.55

	body.mesh = body_mesh
	body.position.y = 1.0
	body.material_override = _material(color)

	player.add_child(body)

	var head: MeshInstance3D = MeshInstance3D.new()
	var head_mesh: SphereMesh = SphereMesh.new()

	head_mesh.radius = 0.28
	head_mesh.height = 0.56

	head.mesh = head_mesh
	head.position.y = 2.02
	head.material_override = _material(Color("#d7a27c"))

	player.add_child(head)

	for side: int in [-1, 1]:
		var leg: MeshInstance3D = MeshInstance3D.new()
		var leg_mesh: CylinderMesh = CylinderMesh.new()

		leg_mesh.top_radius = 0.13
		leg_mesh.bottom_radius = 0.16
		leg_mesh.height = 0.75

		leg.mesh = leg_mesh
		leg.position = Vector3(side * 0.22, 0.38, 0)
		leg.material_override = _material(Color("#182333"))

		player.add_child(leg)

	return player


func _build_ui() -> void:
	var canvas: CanvasLayer = CanvasLayer.new()
	add_child(canvas)

	var hud: PanelContainer = PanelContainer.new()
	hud.position = Vector2(18, 16)
	hud.custom_minimum_size = Vector2(340, 58)
	canvas.add_child(hud)

	var hud_box: HBoxContainer = HBoxContainer.new()
	hud.add_child(hud_box)

	score_label = Label.new()
	score_label.add_theme_font_size_override("font_size", 25)
	hud_box.add_child(score_label)

	status_label = Label.new()
	status_label.text = "  |  اسحب للتسديد"
	status_label.add_theme_font_size_override("font_size", 18)
	hud_box.add_child(status_label)

	overlay = PanelContainer.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	overlay.position = Vector2(-220, -190)
	overlay.custom_minimum_size = Vector2(440, 380)
	canvas.add_child(overlay)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay.add_child(vbox)

	var title: Label = Label.new()
	title.text = "PENALTY ARENA 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	vbox.add_child(title)

	var intro: Label = Label.new()
	intro.text = "اختر فريقك وخصمك ثم ابدأ ركلات الترجيح"
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(intro)

	team_select = OptionButton.new()

	for team: String in TEAM_NAMES:
		team_select.add_item(team)

	vbox.add_child(team_select)

	opponent_select = OptionButton.new()

	for team: String in TEAM_NAMES:
		opponent_select.add_item(team)

	opponent_select.select(1)
	vbox.add_child(opponent_select)

	var start_button: Button = Button.new()
	start_button.text = "ابدأ المباراة"
	start_button.pressed.connect(_start_match)
	vbox.add_child(start_button)

	next_button = Button.new()
	next_button.text = "الركلة التالية"
	next_button.visible = false
	next_button.pressed.connect(_next_round)
	vbox.add_child(next_button)


func _start_match() -> void:
	home_team = team_select.get_item_text(team_select.selected)
	away_team = opponent_select.get_item_text(opponent_select.selected)

	home_score = 0
	away_score = 0
	round_number = 1
	is_shooting = false

	ball.position = Vector3(0, 0.34, -9.5)
	keeper.position = Vector3(0, 0, -26.3)

	overlay.visible = false
	next_button.visible = false

	_update_hud()
	status_label.text = "  |  اسحب باتجاه المرمى"


func _update_hud() -> void:
	score_label.text = "%s  %d - %d  %s   |   %d/5" % [
		home_team,
		home_score,
		away_score,
		away_team,
		round_number
	]


func _input(event: InputEvent) -> void:
	if overlay.visible or is_shooting:
		return

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event

		if touch.pressed:
			shot_start = touch.position
		else:
			shot_end = touch.position
			_take_shot(shot_start, shot_end)

	elif event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event

		if mouse.button_index == MOUSE_BUTTON_LEFT:
			if mouse.pressed:
				shot_start = mouse.position
			else:
				shot_end = mouse.position
				_take_shot(shot_start, shot_end)


func _take_shot(from: Vector2, to: Vector2) -> void:
	var delta: Vector2 = to - from

	if delta.length() < 25.0:
		return

	is_shooting = true

	var horizontal: float = clampf(delta.x / 300.0, -1.0, 1.0)
	var lift: float = clampf(absf(delta.y) / 240.0, 0.15, 1.0)

	var target_x: float = horizontal * 5.0

	shot_target = Vector3(
		target_x,
		2.0 + lift * 1.1,
		-29.2
	)

	var keeper_guess: float = randf_range(-5.2, 5.2)
	var saved: bool = absf(target_x - keeper_guess) < 1.0

	shot_was_goal = not saved and absf(target_x) < 5.6

	keeper.position.x = keeper_guess

	if keeper_tween != null and keeper_tween.is_running():
		keeper_tween.kill()

	keeper_tween = create_tween()

	keeper_tween.tween_property(
		keeper,
		"position:x",
		clampf(target_x, -5.2, 5.2),
		0.32
	).set_trans(Tween.TRANS_BACK)

	if ball_tween != null and ball_tween.is_running():
		ball_tween.kill()

	ball_tween = create_tween()

	ball_tween.tween_property(
		ball,
		"position",
		shot_target,
		0.62
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	ball_tween.tween_callback(_finish_shot)


func _finish_shot() -> void:
	if shot_was_goal:
		home_score += 1
		status_label.text = "  |  ⚽ هدف!"
	else:
		status_label.text = "  |  🧤 تصدى الحارس!"

	_update_hud()
	next_button.visible = true


func _next_round() -> void:
	next_button.visible = false
	round_number += 1

	if round_number > 5:
		status_label.text = "  |  انتهت المباراة"
		_show_final_result()
		return

	ball.position = Vector3(0, 0.34, -9.5)
	keeper.position = Vector3(0, 0, -26.3)

	is_shooting = false
	_update_hud()


func _show_final_result() -> void:
	overlay.visible = true

	for child: Node in overlay.get_children():
		child.queue_free()

	var box: VBoxContainer = VBoxContainer.new()
	overlay.add_child(box)

	var result: Label = Label.new()

	result.text = "النتيجة النهائية\n%s %d - %d %s" % [
		home_team,
		home_score,
		away_score,
		away_team
	]

	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_theme_font_size_override("font_size", 26)
	box.add_child(result)

	var again: Button = Button.new()
	again.text = "العب من جديد"
	again.pressed.connect(_restart_game)
	box.add_child(again)


func _restart_game() -> void:
	get_tree().reload_current_scene()


func _make_box(
	label: String,
	box_size: Vector3,
	pos: Vector3,
	color: Color
) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = label

	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = box_size

	node.mesh = mesh
	node.position = pos
	node.material_override = _material(color)

	return node


func _add_box(
	pos: Vector3,
	box_size: Vector3,
	mat: Material
) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()

	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = box_size

	node.mesh = mesh
	node.position = pos
	node.material_override = mat

	add_child(node)


func _material(color: Color) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()

	mat.albedo_color = color
	mat.roughness = 0.82

	return mat
