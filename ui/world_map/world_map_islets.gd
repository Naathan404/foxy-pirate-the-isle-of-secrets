@tool
class_name WorldMapIslets
extends RefCounted
## Retained layers behind the world map canvas. Islands are expensive to build (many polygons
## and props) but never change shape, so each is painted once into its own canvas item and then
## only moved, scaled and faded. Routes and piers go into an underlay repainted every frame.

var _host: Control
var _underlay: Painted
var _routes: Array[Callable] = []
var _islets: Dictionary[String, Painted] = {}
var _shown: Dictionary[String, bool] = {}


func _init(host: Control) -> void:
	_host = host
	_underlay = _add_painted()
	_underlay.painter = _paint_routes


func begin_frame() -> void:
	_routes.clear()
	_shown.clear()


## `painter` draws this frame's routes into the item it is given, underneath every island.
func add_routes(painter: Callable) -> void:
	_routes.append(painter)


## Shows the island `key` placed by `transform`. `painter` runs only when `signature` changes.
func show_islet(
	key: String, signature: String, transform: Transform2D, alpha: float, painter: Callable
) -> void:
	var islet: Painted = _islets.get(key)
	if islet == null:
		islet = _add_painted()
		_islets[key] = islet
	if islet.signature != signature:
		islet.signature = signature
		islet.painter = painter
		islet.queue_redraw()
	islet.transform = transform
	islet.modulate.a = alpha
	islet.visible = true
	_shown[key] = true


func end_frame() -> void:
	for key: String in _islets:
		if not _shown.has(key):
			_islets[key].visible = false
	_underlay.queue_redraw()


func _add_painted() -> Painted:
	var item := Painted.new()
	item.show_behind_parent = true
	_host.add_child(item, false, Node.INTERNAL_MODE_BACK)
	return item


func _paint_routes(item: CanvasItem) -> void:
	for route: Callable in _routes:
		route.call(item)


class Painted:
	extends Node2D

	var painter: Callable
	var signature: String = ""

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)
