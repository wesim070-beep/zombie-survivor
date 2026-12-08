extends CharacterBody2D
## Le joueur, vu en 3/4 : il se déplace en ZQSD et se tourne (4 directions)
## vers la souris. Son arme vise la souris.

signal hp_changed(hp: float, max_hp: float)
signal died

const OOC_DELAY := 3.0  # secondes sans prendre de coup avant que la vie remonte

var speed := 230.0
var max_hp := 100.0
var invincibility_time := 0.5

# Stats modifiées par le perso choisi et les level-up
var dmg_mult := 1.0
var rate_mult := 1.0
var range_mult := 1.0
var melee_mult := 1.0
var gun_mult := 1.0
var gun_range_mult := 1.0
var regen := 0.0             # regen permanente (cartes)
var ooc_regen_mult := 1.0    # vitesse de la regen hors combat
var magnet_radius := 90.0
var armor := 0.0             # part des dégâts bloqués (objets)
var lifesteal := 0.0         # PV rendus par zombie tué (objets)
var coin_mult := 1.0         # multiplicateur de pièces (objets)
var god := false             # invincible (mode admin)
var touch = null             # contrôles tactiles (sur téléphone)
var hat: Sprite2D = null

var hp := 100.0
var invincible := 0.0
var dead := false
var since_hit := 99.0
var aim := Vector2.DOWN
var mouse_dir := Vector2.RIGHT  # on vise toujours la souris
var anim_t := 0.0
var shake := 0.0

@onready var weapon = $Weapon
@onready var powers = $Powers
@onready var sprite: Sprite2D = $Sprite
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	hp = max_hp
	queue_redraw()


## Applique le personnage choisi (voir characters_data.gd)
func setup(c: Dictionary) -> void:
	max_hp = c.hp
	hp = max_hp
	speed = c.speed
	melee_mult = c.melee_mult
	gun_mult = c.gun_mult
	gun_range_mult = c.gun_range
	magnet_radius = c.magnet
	ooc_regen_mult = c.ooc_regen
	sprite.texture = load(c.sheet)
	weapon.equip(c.weapon)
	hp_changed.emit(hp, max_hp)


## Applique les bonus des objets équipés (chaussures, vêtement, chapeau)
func apply_items(items: Array) -> void:
	for it in items:
		var st: Dictionary = it.stats
		speed *= st.get("speed", 1.0)
		max_hp += st.get("hp", 0.0)
		dmg_mult *= st.get("dmg", 1.0)
		rate_mult *= st.get("rate", 1.0)
		range_mult *= st.get("range", 1.0)
		magnet_radius *= st.get("magnet", 1.0)
		ooc_regen_mult *= st.get("ooc", 1.0)
		regen += st.get("regen", 0.0)
		armor = minf(armor + st.get("armor", 0.0), 0.6)
		coin_mult *= st.get("coins", 1.0)
		lifesteal += st.get("lifesteal", 0.0)
		if it.slot == "hat":
			# Le chapeau se dessine par-dessus la tête, image par image
			hat = Sprite2D.new()
			hat.texture = load("res://assets/items/%s_sheet.png" % it.id)
			hat.hframes = 4
			hat.vframes = 4
			hat.scale = sprite.scale
			hat.offset = sprite.offset
			sprite.add_child(hat)
			hat.scale = Vector2.ONE
	max_hp = maxf(max_hp, 10.0)
	hp = max_hp
	hp_changed.emit(hp, max_hp)


func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1
	if touch and touch.move_vec != Vector2.ZERO:
		dir = touch.move_vec        # joystick : vitesse progressive
	velocity = dir.limit_length(1.0).normalized() * speed * minf(dir.length(), 1.0) if touch else dir.normalized() * speed
	move_and_slide()

	# Visée : toujours vers la souris. L'arme cherche juste un zombie DANS cette direction.
	if touch:
		if touch.aim_vec != Vector2.ZERO:
			mouse_dir = touch.aim_vec      # pouce droit
		elif dir != Vector2.ZERO:
			mouse_dir = dir.normalized()   # sinon on vise là où on marche
	else:
		var to_mouse: Vector2 = get_global_mouse_position() - weapon.global_position
		if to_mouse.length() > 4.0:
			mouse_dir = to_mouse.normalized()
	aim = mouse_dir
	weapon.find_target()
	weapon.rotation = aim.angle()
	weapon.z_index = -1 if aim.y < -0.35 else 0  # arme derrière le dos quand on vise en haut

	# Direction du sprite : 0 bas, 1 gauche, 2 droite, 3 haut
	var row := 0
	if absf(aim.x) > absf(aim.y) * 1.1:
		row = 2 if aim.x > 0 else 1
	else:
		row = 0 if aim.y > 0 else 3
	var col := 1
	if velocity.length() > 1.0:
		anim_t += delta * 9.0 * velocity.length() / 230.0
		col = int(anim_t) % 4
	else:
		anim_t = 0.0
	sprite.frame = row * 4 + col
	if hat:
		hat.frame = sprite.frame

	# Vie : regen des cartes + regen hors combat (après 3 s sans coup)
	since_hit += delta
	var heal_rate := regen
	if since_hit > OOC_DELAY:
		heal_rate += (3.0 + max_hp * 0.03) * ooc_regen_mult * minf((since_hit - OOC_DELAY) / 2.0, 1.0)
	if heal_rate > 0.0 and hp < max_hp:
		heal(heal_rate * delta)

	if invincible > 0.0:
		invincible -= delta
		var blink := int(invincible * 20) % 2 == 0
		sprite.modulate = Color(1, 0.35, 0.35) if blink else Color.WHITE
	else:
		sprite.modulate = Color.WHITE

	if shake > 0.0:
		shake = move_toward(shake, 0.0, 45.0 * delta)
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	else:
		camera.offset = Vector2.ZERO


func is_regenerating() -> bool:
	return since_hit > OOC_DELAY and hp < max_hp


func take_damage(amount: float) -> void:
	if invincible > 0.0 or dead or god:
		return
	since_hit = 0.0
	if powers.try_block():
		invincible = invincibility_time
		return
	hp = maxf(hp - amount * (1.0 - armor), 0.0)
	invincible = invincibility_time
	shake = 9.0
	hp_changed.emit(hp, max_hp)
	if hp <= 0.0:
		dead = true
		died.emit()


func heal(amount: float) -> void:
	hp = minf(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


func _draw() -> void:
	# Ombre au sol
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.32))
