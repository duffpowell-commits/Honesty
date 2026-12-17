extends SceneTree

func _initialize() -> void:
    boot.call_deferred()

func boot() -> void:
    var path := str(ProjectSettings.get_setting("application/run/main_scene", ""))
    if path.is_empty() or change_scene_to_file(path) != OK:
        push_error("Cannot load main scene " + path)
        quit(1)
        return
    await scene_changed
    await process_frame
    if not is_instance_valid(current_scene) or not current_scene.is_node_ready():
        push_error("Main scene did not reach ready")
        quit(1)
        return
    print("ALL PASS main scene booted: ", current_scene.scene_file_path)
    quit(0)
