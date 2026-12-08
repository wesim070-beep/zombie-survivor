extends Node2D
## Les pouvoirs spéciaux, débloqués et améliorés au level-up (niveau 0 = pas encore).
##  - Onde de choc : repousse et blesse les zombies autour de toi à intervalle régulier
##  - Bouclier     : bloque un coup, puis se recharge
##  - Lames        : des lames tournent autour de toi

const MAX_LEVEL := 5
const INFO := {
	"shockwave": {"name": "Onde de choc", "desc": "Repousse et blesse les zombies autour de toi."},
	"shield": {"name": "Bouclier", "desc": "Bloque un coup, puis se recharge."},
	"orbit": {"name": "Lames tournantes", "desc": "Des lames tournent autour de toi."},
}

const Shield := preload("res://scripts/fx/shield.gd")

var levels := {"shockwave": 0, "shield": 0, "orbit": 0}
const SAW := preload("res://assets/weapons/saw.png")
var shield_fx
var main

var shock_timer := 0.0
var shock_anim := 0.0
var shield_ready := false
var shield_timer := 0.0
var orbit_angle := 0.0
var orbit_hits := {}  # id du zombie -> temps avant de pouvoir le retoucher


func _ready() -> void:
	main = get_tree().get_first_node_in_group("main")
	shield_fx = Shield.new()
	get_parent().add_child.call_deferred(shield_fx)


func level_up(id: String) -> void:
	levels[id] = mini(levels[id] + 1, MAX_LEVEL)
	if id == "shield" and levels[id] == 1:
		shield_ready = true


# ---------- Réglages par niveau ----------
func shock_cooldown() -> float: return maxf(1.5, 4.5 - 0.6 * (levels.shockwave - 1))
func shock_radius() -> float: return 120.0 + 25.0 * levels.shockwave
func shock_damage() -> float: return 10.0 + 10.0 * levels.shockwave
func shield_cooldown() -> float: return maxf(4.0, 14.0 - 2.0 * levels.shield)
func orbit_count() -> int: return levels.orbit + 1
func orbit_damage() -> float: return 8.0 + 5.0 * levels.orbit
const ORBIT_RADIUS := 75.0


func try_block() -> bool:
	if levels.shield > 0 and shield_ready:
		shield_ready = false
		shield_timer = shield_cooldown()
		shield_fx.burst()
		return true
	return false


func _physics_process(delta: float) -> void:
	global_rotation = 0.0  # les pouvoirs ne tournent pas avec le joueur

	# Onde de choc
	if levels.shockwave > 0:
		shock_timer -= delta
		if shock_timer <= 0.0:
			shock_timer = shock_cooldown()
			shock_anim = 0.3
			for z in main.grid.query(global_position, shock_radius() + 30.0):
				if z.dead:
					continue
				var to_z: Vector2 = z.center() - global_position
				if (to_z * Vector2(1.0, 1.6)).length() < shock_radius():
					z.hit(shock_damage(), to_z, 600.0)
	if shock_anim > 0.0:
		shock_anim -= delta

	# Bouclier
	if shield_fx:
		shield_fx.set_active(levels.shield > 0 and shield_ready)
	if levels.shield > 0 and not shield_ready:
		shield_timer -= delta
		if shield_timer <= 0.0:
			shield_ready = true

	# Lames tournantes
	if levels.orbit > 0:
		orbit_angle += 3.0 * delta
		for id in orbit_hits.keys():
			orbit_hits[id] -= delta
			if orbit_hits[id] <= 0.0:
				orbit_hits.erase(id)
		for i in orbit_count():
			var blade_pos := global_position + _orbit_offset(orbit_angle + i * TAU / orbit_count())
			for z in main.grid.query(blade_pos, 40.0):
				if z.dead:
					continue
				var id: int = z.get_instance_id()
				if orbit_hits.has(id):
					continue
				if blade_pos.distance_to(z.center()) < z.radius + 14.0:
					orbit_hits[id] = 0.4
					z.hit(orbit_damage(), z.center() - global_position, 200.0)

	queue_redraw()


func _orbit_offset(a: float) -> Vector2:
	return Vector2(cos(a), sin(a) * 0.55) * ORBIT_RADIUS


func _draw() -> void:
	if shock_anim > 0.0:
		var t := 1.0 - shock_anim / 0.3
		draw_set_transform(Vector2(0, 20), 0.0, Vector2(1.0, 0.6))
		var rr := shock_radius() * (1.0 - pow(1.0 - t, 3.0))
		draw_circle(Vector2.ZERO, rr, Color(0.55, 0.8, 1.0, 0.12 * (1.0 - t)))
		draw_arc(Vector2.ZERO, rr, 0, TAU, 64, Color(0.75, 0.92, 1, 1.0 - t), 10.0 * (1.0 - t) + 2.0)
		draw_arc(Vector2.ZERO, rr * 0.82, 0, TAU, 64, Color(1, 1, 1, 0.5 * (1.0 - t)), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if levels.orbit > 0:
		for i in orbit_count():
			var a := orbit_angle + i * TAU / orbit_count()
			# traînée
			for k in range(1, 5):
				var pa := _orbit_offset(a - 0.09 * k)
				draw_circle(pa, 12.0 - k * 2.0, Color(0.85, 0.9, 1.0, 0.18 - k * 0.035))
			var p := _orbit_offset(a)
			draw_set_transform(p, orbit_angle * 6.0, Vector2(2.0, 2.0))
			draw_texture(SAW, -SAW.get_size() / 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
