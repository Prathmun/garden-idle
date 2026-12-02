# The field: draws the whole garden each frame through the renderer.
extends Node2D

var pen: Pen

func _ready() -> void:
	pen = Pen.new(self)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	pen.xf = Transform2D.IDENTITY
	pen.alpha = 1.0
	Renderer.render(pen)
	draw_set_transform_matrix(Transform2D.IDENTITY)
