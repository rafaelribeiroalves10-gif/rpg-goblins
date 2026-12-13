extends Node3D

# GALACTIC COMMAND 0.2
# Godot 4.x | protótipo 3D top-down para Android
# Sistemas: estações construíveis, economia, esquadrões e combate espacial simples.

var resources := {
	"Energia": 500, "Combustivel": 300, "Ferro": 250,
	"Titanio": 80, "Cristais": 20, "Creditos": 500
}
var fighters := 0
var crew := 24
var sector := 1
var mission_count := 0
var ship: Node3D
var mothership: Node3D
var camera: Camera3D
var resource_label: Label
var status_label: Label
var fleet_label: Label
var combat_label: Label
var move_vector := Vector2.ZERO
var stations := {}
var enemies: Array[Node3D] = []
var squadron: Array[Node3D] = []
var combat_active := false
var player_hp := 100.0
var world_time := 0.0

const SAVE_PATH := "user://galactic_command_save.cfg"
const FIGHTER_COST := {"Ferro": 60, "Combustivel": 25, "Creditos": 40}
const ENEMY_DPS := 12.0 # dano por segundo de cada drone colado na nave
const STATION_DATA := {
	"Reator": {"cost": {"Ferro": 70, "Creditos": 45}, "pos": Vector3(-4.6, 0.8, -2.0), "color": Color(0.15, 0.65, 0.95), "desc": "Gera energia extra."},
	"Tanques": {"cost": {"Ferro": 55, "Creditos": 35}, "pos": Vector3(4.6, 0.8, -2.0), "color": Color(0.95, 0.62, 0.18), "desc": "Aumenta a produção de combustível."},
	"Hangar": {"cost": {"Ferro": 90, "Titanio": 15}, "pos": Vector3(-4.6, 0.8, 1.8), "color": Color(0.35, 0.85, 0.65), "desc": "Amplia a capacidade de caças."},
	"Oficina": {"cost": {"Ferro": 65, "Titanio": 10}, "pos": Vector3(4.6, 0.8, 1.8), "color": Color(0.45, 0.55, 0.95), "desc": "Reduz o custo de manutenção."},
	"Alojamentos": {"cost": {"Ferro": 50, "Creditos": 30}, "pos": Vector3(-1.9, 0.8, 2.4), "color": Color(0.75, 0.45, 0.95), "desc": "Aumenta a capacidade da tripulação."},
	"Laboratorio": {"cost": {"Ferro": 80, "Cristais": 8}, "pos": Vector3(1.9, 0.8, 2.4), "color": Color(0.2, 0.8, 0.9), "desc": "Desbloqueia pesquisa futura."}
}

func _ready() -> void:
	randomize()
	_load_game()
	_build_world()
	_build_ui()
	# Recria os módulos que já tinham sido construídos no save.
	for station_name in stations.keys():
		if STATION_DATA.has(station_name):
			_spawn_station_mesh(station_name)
	var timer := Timer.new()
	timer.wait_time = 5.0
	timer.timeout.connect(_production_tick)
	add_child(timer)
	timer.start()
	_refresh_ui()

func _process(delta: float) -> void:
	world_time += delta
	var dir := move_vector
	# Teclado (para testar no PC): setas / WASD.
	var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if kb.length() > 0.01:
		dir = kb
	if Input.is_key_pressed(KEY_A): dir.x = -1
	if Input.is_key_pressed(KEY_D): dir.x = 1
	if Input.is_key_pressed(KEY_W): dir.y = -1
	if Input.is_key_pressed(KEY_S): dir.y = 1
	if ship and dir.length() > 0.01:
		ship.position.x += dir.x * delta * 9.0
		ship.position.z += dir.y * delta * 9.0
		ship.position.x = clampf(ship.position.x, -22.0, 22.0)
		ship.position.z = clampf(ship.position.z, -18.0, 18.0)
		ship.rotation.y = lerp_angle(ship.rotation.y, atan2(-dir.x, -dir.y), delta * 10.0)
	if camera and ship:
		camera.position = Vector3(ship.position.x, 38.0, ship.position.z)
	_update_squadron(delta)
	if combat_active:
		_update_enemy_motion(delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_fire_weapon()

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.02, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.53, 0.78)
	env.ambient_light_energy = 0.7
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.4
	add_child(sun)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100, 100)
	floor_mesh.mesh = plane
	floor_mesh.position.y = -0.35
	floor_mesh.material_override = _mat(Color(0.018, 0.035, 0.085), 0.8, 0.15)
	add_child(floor_mesh)

	_make_starfield()
	_make_mothership()
	_make_asteroids()
	_make_player_ship()

	# Câmera ortográfica olhando reto para baixo, com o "norte" (-Z) para cima na tela.
	camera = Camera3D.new()
	camera.position = Vector3(0, 38, 10)
	camera.rotation_degrees = Vector3(-90, 0, 0)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 48
	camera.far = 100
	camera.current = true
	add_child(camera)

func _make_player_ship() -> void:
	ship = Node3D.new()
	ship.name = "PlayerShuttle"
	ship.position = Vector3(0, 0.65, 10)
	add_child(ship)
	_add_box(ship, Vector3(0, 0, 0), Vector3(1.2, 0.45, 2.0), Color(0.75, 0.88, 1.0))
	_add_box(ship, Vector3(0, 0.3, -0.15), Vector3(0.65, 0.22, 0.8), Color(0.12, 0.72, 1.0), true)
	_add_box(ship, Vector3(-0.85, -0.05, 0.25), Vector3(0.9, 0.15, 0.35), Color(0.2, 0.45, 0.9))
	_add_box(ship, Vector3(0.85, -0.05, 0.25), Vector3(0.9, 0.15, 0.35), Color(0.2, 0.45, 0.9))

func _make_starfield() -> void:
	var star_mat := _mat(Color(0.35, 0.65, 1.0), 0.2, 0.0, true)
	for i in range(90):
		var star := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = randf_range(0.035, 0.11)
		mesh.height = mesh.radius * 2.0
		star.mesh = mesh
		star.position = Vector3(randf_range(-45, 45), -0.1, randf_range(-35, 35))
		star.material_override = star_mat
		add_child(star)

func _make_mothership() -> void:
	mothership = Node3D.new()
	mothership.name = "Mothership"
	mothership.position = Vector3(0, 0.15, -3)
	add_child(mothership)
	_add_box(mothership, Vector3(0, 0, 0), Vector3(14, 1.0, 8), Color(0.22, 0.31, 0.48))
	_add_box(mothership, Vector3(0, 0.58, -0.5), Vector3(5.0, 0.55, 3.0), Color(0.32, 0.45, 0.64))
	_add_box(mothership, Vector3(0, 1.0, -0.8), Vector3(2.0, 0.65, 1.8), Color(0.15, 0.75, 1.0), true)
	# As posições dos módulos são reservadas para construção pelo menu.
	_add_box(mothership, Vector3(-7.2, 0.15, 0), Vector3(2.0, 0.55, 5.0), Color(0.18, 0.25, 0.39))
	_add_box(mothership, Vector3(7.2, 0.15, 0), Vector3(2.0, 0.55, 5.0), Color(0.18, 0.25, 0.39))

func _make_asteroids() -> void:
	var rock_mat := _mat(Color(0.25, 0.31, 0.42), 1.0, 0.0)
	for i in range(14):
		var asteroid := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		var radius := randf_range(0.55, 1.35)
		mesh.radius = radius
		mesh.height = radius * 1.7
		asteroid.mesh = mesh
		asteroid.position = Vector3(randf_range(-23, 23), randf_range(0.0, 0.5), randf_range(-17, 17))
		asteroid.scale = Vector3(randf_range(0.8, 1.4), 0.8, randf_range(0.8, 1.4))
		asteroid.material_override = rock_mat
		add_child(asteroid)

func _add_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, emissive := false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = _mat(color, 0.45, 0.2, emissive)
	parent.add_child(instance)
	return instance

func _mat(color: Color, roughness := 0.6, metallic := 0.0, emissive := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if emissive:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.1
	return material

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var top := PanelContainer.new()
	top.anchor_left = 0.015
	top.anchor_right = 0.985
	top.anchor_top = 0.015
	top.anchor_bottom = 0.10
	root.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top.add_child(top_row)
	var title := Label.new()
	title.text = "  GALACTIC COMMAND  |  SETOR ALPHA"
	title.add_theme_font_size_override("font_size", 20)
	top_row.add_child(title)
	resource_label = Label.new()
	resource_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resource_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	resource_label.add_theme_font_size_override("font_size", 17)
	top_row.add_child(resource_label)

	var bottom := PanelContainer.new()
	bottom.anchor_left = 0.015
	bottom.anchor_right = 0.985
	bottom.anchor_top = 0.66
	bottom.anchor_bottom = 0.985
	root.add_child(bottom)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	bottom.add_child(columns)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	status_label = Label.new()
	status_label.text = "Missão: construa sua base, forme esquadrões e proteja a nave-mãe."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 15)
	left.add_child(status_label)
	fleet_label = Label.new()
	left.add_child(fleet_label)
	combat_label = Label.new()
	combat_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.35))
	left.add_child(combat_label)

	var action_grid := GridContainer.new()
	action_grid.columns = 4
	left.add_child(action_grid)
	_add_button(action_grid, "Minerar", _mine)
	_add_button(action_grid, "Produzir caça", _produce_fighter)
	_add_button(action_grid, "Formar esquadrão", _form_squadron)
	_add_button(action_grid, "Iniciar combate", _start_combat)
	_add_button(action_grid, "DISPARAR", _fire_weapon)
	_add_button(action_grid, "Reparar (30 Fe)", _repair)
	_add_button(action_grid, "Salvar", _save_game)

	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 300
	columns.add_child(right)
	var build_title := Label.new()
	build_title.text = "CONSTRUIR ESTAÇÕES"
	build_title.add_theme_font_size_override("font_size", 15)
	right.add_child(build_title)
	var build_grid := GridContainer.new()
	build_grid.columns = 2
	right.add_child(build_grid)
	for station_name in STATION_DATA.keys():
		var n: String = station_name
		_add_button(build_grid, n, func(): _build_station(n))

	var controls := GridContainer.new()
	controls.columns = 3
	controls.custom_minimum_size.x = 190
	columns.add_child(controls)
	_add_move_button(controls, "", Vector2.ZERO)
	_add_move_button(controls, "▲", Vector2(0, -1))
	_add_move_button(controls, "", Vector2.ZERO)
	_add_move_button(controls, "◀", Vector2(-1, 0))
	_add_move_button(controls, "▼", Vector2(0, 1))
	_add_move_button(controls, "▶", Vector2(1, 0))

func _add_button(parent: Node, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(92, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	parent.add_child(button)

func _add_move_button(parent: Node, caption: String, direction: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(58, 52)
	button.focus_mode = Control.FOCUS_NONE
	if caption == "":
		button.disabled = true
		button.modulate.a = 0.0
	button.button_down.connect(func(): move_vector = direction)
	button.button_up.connect(func(): move_vector = Vector2.ZERO)
	parent.add_child(button)

func _can_pay(cost: Dictionary) -> bool:
	for key in cost:
		if int(resources.get(key, 0)) < int(cost[key]):
			return false
	return true

func _pay(cost: Dictionary) -> void:
	for key in cost:
		resources[key] = int(resources.get(key, 0)) - int(cost[key])

func _cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key in cost:
		parts.append("%d %s" % [int(cost[key]), key])
	return ", ".join(parts)

func _build_station(station_name: String) -> void:
	if stations.has(station_name):
		status_label.text = station_name + " já foi construída."
		return
	var data: Dictionary = STATION_DATA[station_name]
	var cost: Dictionary = data["cost"]
	if not _can_pay(cost):
		status_label.text = "Recursos insuficientes para " + station_name + " (custa " + _cost_text(cost) + ")."
		return
	_pay(cost)
	stations[station_name] = true
	_spawn_station_mesh(station_name)
	status_label.text = station_name + " construída! " + str(data["desc"])
	_refresh_ui()
	_save_game()

func _spawn_station_mesh(station_name: String) -> void:
	var data: Dictionary = STATION_DATA[station_name]
	var module_pos: Vector3 = data["pos"]
	var module_color: Color = data["color"]
	_add_box(mothership, module_pos, Vector3(2.2, 0.72, 1.5), module_color, true)
	_add_box(mothership, module_pos + Vector3(0, 0.42, 0), Vector3(0.8, 0.18, 0.8), Color(0.75, 0.9, 1.0), true)

func _production_tick() -> void:
	resources["Energia"] += 8 + (12 if stations.has("Reator") else 0)
	resources["Combustivel"] += 4 + (8 if stations.has("Tanques") else 0)
	resources["Ferro"] += 6
	resources["Cristais"] += 1
	if stations.has("Alojamentos"):
		crew = mini(crew + 1, 60)
	_refresh_ui()

func _mine() -> void:
	if int(resources["Energia"]) < 10:
		status_label.text = "Energia insuficiente para minerar."
		return
	resources["Energia"] -= 10
	resources["Ferro"] += 35
	resources["Titanio"] += 5
	status_label.text = "Mineração concluída: +35 Ferro e +5 Titânio."
	_refresh_ui()
	_save_game()

func _produce_fighter() -> void:
	var capacity := 10 + (10 if stations.has("Hangar") else 0)
	if fighters >= capacity:
		status_label.text = "Hangar cheio (%d/%d). Construa o Hangar para ampliar." % [fighters, capacity]
		return
	var cost: Dictionary = FIGHTER_COST.duplicate()
	if stations.has("Oficina"):
		cost["Ferro"] = 45
	if not _can_pay(cost):
		status_label.text = "Recursos insuficientes para um caça (custa " + _cost_text(cost) + ")."
		return
	_pay(cost)
	fighters += 1
	status_label.text = "Caça construído e armazenado no hangar."
	_refresh_ui()
	_save_game()

func _form_squadron() -> void:
	if squadron.size() > 0:
		status_label.text = "Seu esquadrão já está em formação."
		return
	if fighters < 2:
		status_label.text = "Produza pelo menos 2 caças para formar um esquadrão."
		return
	var count := mini(3, fighters)
	fighters -= count
	for i in range(count):
		var escort := Node3D.new()
		escort.name = "EscortFighter"
		escort.set_meta("slot", i)
		escort.position = ship.position + _escort_offset(i)
		add_child(escort)
		_add_box(escort, Vector3.ZERO, Vector3(0.65, 0.25, 1.0), Color(0.35, 0.85, 1.0), true)
		_add_box(escort, Vector3(0, 0.12, -0.1), Vector3(0.3, 0.12, 0.35), Color(0.9, 0.95, 1.0), true)
		squadron.append(escort)
	status_label.text = "Esquadrão formado com %d caças. Acompanhará sua nave." % count
	_refresh_ui()
	_save_game()

func _escort_offset(i: int) -> Vector3:
	return Vector3((i - 1) * 1.8, 0.2, 2.0)

func _update_squadron(delta: float) -> void:
	for escort in squadron:
		if is_instance_valid(escort):
			var target := ship.position + _escort_offset(int(escort.get_meta("slot", 0)))
			escort.position = escort.position.lerp(target, clampf(delta * 4.0, 0.0, 1.0))
			escort.rotation.y = ship.rotation.y

func _start_combat() -> void:
	if combat_active:
		status_label.text = "Combate já está em andamento."
		return
	if player_hp <= 0:
		status_label.text = "Nave destruída! Use Reparar antes de combater."
		return
	combat_active = true
	for old_enemy in enemies:
		if is_instance_valid(old_enemy):
			old_enemy.queue_free()
	enemies.clear()
	for i in range(3 + sector):
		var enemy := Node3D.new()
		enemy.name = "HostileDrone"
		enemy.position = Vector3(randf_range(-16, 16), 0.7, randf_range(-16, -8))
		enemy.set_meta("hp", 3)
		add_child(enemy)
		_add_box(enemy, Vector3.ZERO, Vector3(1.0, 0.35, 1.5), Color(0.95, 0.25, 0.28), true)
		_add_box(enemy, Vector3(0, 0.2, -0.1), Vector3(0.45, 0.16, 0.5), Color(1.0, 0.75, 0.25), true)
		enemies.append(enemy)
	status_label.text = "Contato hostil no setor %d! Manobre e DISPARE." % sector
	_refresh_ui()

func _update_enemy_motion(delta: float) -> void:
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var direction := ship.global_position - enemy.global_position
		direction.y = 0
		if direction.length() > 2.0:
			enemy.position += direction.normalized() * delta * (1.5 + 0.3 * sector)
			enemy.rotation.y = atan2(-direction.x, -direction.z)
		if direction.length() < 2.5:
			player_hp = maxf(0.0, player_hp - ENEMY_DPS * delta)
	if enemies.is_empty():
		combat_active = false
		mission_count += 1
		var reward := 150 + 50 * (sector - 1)
		resources["Creditos"] += reward
		resources["Ferro"] += 40
		sector += 1
		status_label.text = "Setor protegido! +%d créditos e +40 ferro. Próximo: setor %d." % [reward, sector]
		_refresh_ui()
		_save_game()
		return
	combat_label.text = "Integridade da nave: %d%%  |  Alvos restantes: %d" % [int(ceil(player_hp)), enemies.size()]
	if player_hp <= 0:
		combat_active = false
		for e in enemies:
			if is_instance_valid(e):
				e.queue_free()
		enemies.clear()
		status_label.text = "Nave danificada! Combate encerrado. Use Reparar antes de tentar novamente."
		combat_label.text = "Integridade da nave: 0%"

func _repair() -> void:
	if combat_active:
		status_label.text = "Não dá para reparar no meio do combate."
		return
	if player_hp >= 100:
		status_label.text = "A nave já está intacta."
		return
	if int(resources["Ferro"]) < 30:
		status_label.text = "Precisa de 30 Ferro para reparar."
		return
	resources["Ferro"] -= 30
	player_hp = 100.0
	status_label.text = "Nave reparada: integridade 100%."
	_refresh_ui()

func _damage_enemy(target: Node3D, amount: int) -> bool:
	if not is_instance_valid(target) or not enemies.has(target):
		return false
	var hp := int(target.get_meta("hp", 1)) - amount
	target.set_meta("hp", hp)
	if hp <= 0:
		enemies.erase(target)
		target.queue_free()
		return true
	return false

func _fire_weapon() -> void:
	if not combat_active:
		status_label.text = "Inicie um combate para usar os canhões."
		return
	if enemies.is_empty():
		return
	var target: Node3D = null
	var nearest := 999.0
	for enemy in enemies:
		if is_instance_valid(enemy):
			var distance := ship.global_position.distance_to(enemy.global_position)
			if distance < nearest:
				nearest = distance
				target = enemy
	if target == null or nearest > 18.0:
		status_label.text = "Nenhum alvo ao alcance. Aproxime sua nave."
		return
	var target_pos := target.global_position
	_laser_effect(ship.global_position, target_pos)
	var killed := _damage_enemy(target, 1)
	var squad_hit := false
	if not killed:
		for escort in squadron:
			if is_instance_valid(escort):
				_laser_effect(escort.global_position, target_pos)
				squad_hit = true
		if squad_hit:
			killed = _damage_enemy(target, squadron.size())
	if killed:
		status_label.text = "Esquadrão neutralizou um alvo!" if squad_hit else "Alvo neutralizado!"
	else:
		status_label.text = "Disparo acertou o alvo. Continue atirando!"
	_refresh_ui()

func _laser_effect(from_pos: Vector3, to_pos: Vector3) -> void:
	var distance := from_pos.distance_to(to_pos)
	if distance < 0.05:
		return
	var beam := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.12, 0.12, distance)
	beam.mesh = mesh
	beam.material_override = _mat(Color(0.1, 0.85, 1.0), 0.2, 0.0, true)
	add_child(beam) # precisa estar na árvore antes de usar look_at
	beam.global_position = (from_pos + to_pos) / 2.0
	beam.look_at(to_pos, Vector3.UP)
	var tween := create_tween()
	tween.tween_interval(0.12)
	tween.tween_callback(beam.queue_free)

func _refresh_ui() -> void:
	if is_instance_valid(resource_label):
		resource_label.text = "⚡ %d   ⛽ %d   Fe %d   Ti %d   ◆ %d   ¤ %d  " % [
			resources["Energia"], resources["Combustivel"], resources["Ferro"],
			resources["Titanio"], resources["Cristais"], resources["Creditos"]
		]
	if is_instance_valid(fleet_label):
		fleet_label.text = "Hangar: %d caças | Esquadrão: %d | Tripulação: %d | Setor: %d | Estações: %d/6" % [
			fighters, squadron.size(), crew, sector, stations.size()
		]
	if is_instance_valid(combat_label) and not combat_active:
		combat_label.text = "Combate: inativo  |  Integridade: %d%%" % int(ceil(player_hp))

func _save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "resources", resources)
	cfg.set_value("game", "fighters", fighters + squadron.size())
	cfg.set_value("game", "crew", crew)
	cfg.set_value("game", "sector", sector)
	cfg.set_value("game", "mission_count", mission_count)
	cfg.set_value("game", "stations", stations)
	cfg.save(SAVE_PATH)
	if is_instance_valid(status_label) and not status_label.text.ends_with("[Salvo]"):
		status_label.text += "  [Salvo]"

func _load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		var saved: Dictionary = cfg.get_value("game", "resources", {})
		for key in saved:
			resources[key] = int(saved[key])
		fighters = int(cfg.get_value("game", "fighters", fighters))
		crew = int(cfg.get_value("game", "crew", crew))
		sector = int(cfg.get_value("game", "sector", sector))
		mission_count = int(cfg.get_value("game", "mission_count", mission_count))
		stations = cfg.get_value("game", "stations", stations)
