extends Node
## Start scene of the export preset "Web tests": runs run_tests.gd in the browser, where the
## option -s does not exist.


func _ready() -> void:
	get_tree().set_script(preload("res://tests/run_tests.gd"))
	get_tree().call("_initialize")
