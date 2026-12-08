extends RefCounted
## Petit ressort physique, comme ceux d'Apple : on règle l'amortissement
## (1.0 = aucun rebond, 0.8 = léger rebond) et la "réponse" (rapidité, en secondes).
## On peut changer la cible à tout moment : le mouvement reste fluide.

var value := 0.0
var velocity := 0.0
var target := 0.0
var _k := 0.0
var _c := 0.0


func _init(start := 0.0, damping := 1.0, response := 0.35) -> void:
	value = start
	target = start
	_k = pow(TAU / response, 2.0)
	_c = 4.0 * PI * damping / response


func step(delta: float) -> float:
	# Petits pas de calcul fixes : le ressort reste stable même si une image rame
	delta = minf(delta, 0.1)
	var n := maxi(1, ceili(delta * 240.0))
	var dt := delta / n
	for i in n:
		var a := -_k * (value - target) - _c * velocity
		velocity += a * dt
		value += velocity * dt
	return value


func is_settled() -> bool:
	return absf(value - target) < 0.001 and absf(velocity) < 0.01
