class_name StatusBars
extends Control
## Barra de vida (coração) + barra de munição (arma), com a arte futurista do jogo.
## Só desenha: quem usa chama set_health / set_ammo / set_reload.

const HEALTH_TEX: Texture2D = preload("res://assets/ui/hud/hud_health.png")
const AMMO_TEX: Texture2D = preload("res://assets/ui/hud/hud_ammo.png")
const ICON_FRACTION := 0.185                 # quanto da barra de vida é o ícone do coração (sempre visível)
const SLOT := Rect2(0.355, 0.36, 0.57, 0.41) # área interna da barra de munição (fração da imagem)

@export var health_width: float = 560.0
@export var ammo_width: float = 380.0

var _hp: int = 1
var _hp_max: int = 1
var _ammo: int = 0
var _capacity: int = 1
var _reload: float = -1.0                    # -1 = não está recarregando; 0..1 = progresso


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hh := health_width * HEALTH_TEX.get_height() / HEALTH_TEX.get_width()
	var ah := ammo_width * AMMO_TEX.get_height() / AMMO_TEX.get_width()
	custom_minimum_size = Vector2(health_width, hh + 10.0 + ah)
	size = custom_minimum_size


func set_health(current: int, maximum: int) -> void:
	_hp = current
	_hp_max = maxi(maximum, 1)
	queue_redraw()


func set_ammo(current: int, capacity: int) -> void:
	_ammo = current
	_capacity = maxi(capacity, 1)
	queue_redraw()


## progress: 0..1 enquanto recarrega; use -1 para "não está recarregando".
func set_reload(progress: float) -> void:
	if not is_equal_approx(progress, _reload):
		_reload = progress
		queue_redraw()


func _draw() -> void:
	var hs := health_width / HEALTH_TEX.get_width()
	var hsize := HEALTH_TEX.get_size() * hs
	draw_texture_rect(HEALTH_TEX, Rect2(Vector2.ZERO, hsize), false, Color(0.3, 0.22, 0.22, 0.9))
	var visible := ICON_FRACTION + (1.0 - ICON_FRACTION) * clampf(float(_hp) / float(_hp_max), 0.0, 1.0)
	draw_texture_rect_region(HEALTH_TEX, Rect2(Vector2.ZERO, Vector2(hsize.x * visible, hsize.y)),
			Rect2(Vector2.ZERO, Vector2(HEALTH_TEX.get_width() * visible, HEALTH_TEX.get_height())))

	var asize := Vector2(ammo_width, ammo_width * AMMO_TEX.get_height() / AMMO_TEX.get_width())
	var origin := Vector2(0.0, hsize.y + 10.0)
	draw_texture_rect(AMMO_TEX, Rect2(origin, asize), false)
	var slot := Rect2(origin + asize * SLOT.position, asize * SLOT.size)
	var filled := _ammo
	if _reload >= 0.0:
		filled = int(round(_reload * _capacity))      # a barra "enche" durante a recarga
	var gap := 4.0
	var seg := (slot.size.x - gap * (_capacity - 1)) / _capacity
	for i in _capacity:
		var r := Rect2(slot.position + Vector2(i * (seg + gap), 0.0), Vector2(seg, slot.size.y))
		if i < filled:
			var c := Color(1.0, 0.62, 0.18) if _reload < 0.0 else Color(0.6, 0.85, 1.0)
			draw_rect(r, c)
			draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.35)), Color(1, 1, 1, 0.25))
		else:
			draw_rect(r, Color(0.16, 0.12, 0.12, 0.9))
