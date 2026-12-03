extends Node

func _ready() -> void:
	print("--- BENCHMARK SET_CELL ---")
	var layer := TileMapLayer.new()
	add_child(layer)
	var t0 := Time.get_ticks_msec()
	for x in range(476):
		for y in range(476):
			layer.set_cell(Vector2i(x, y), 0, Vector2i(1, 1))
	var t1 := Time.get_ticks_msec()
	print("Time to fill 476x476: ", t1 - t0, " ms")
	quit_test()

func quit_test() -> void:
	get_tree().quit()
