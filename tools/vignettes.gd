extends Node3D
# Fabrique les images des cartes du menu
const VUES := {"kayak": [368.0, 1.0, 1.6, 0.0, 9.0], "canoe": [52.0, -1.0, 1.5, -8.0, 9.0], "rafting": [985.0, 0.0, 7.0, 0.0, -2.0], "canyoning": [299.0, 0.0, 3.0, 0.0, -9.0],
	"kayak_x": [1222.0, 0.0, 2.4, -15.0, 9.0], "canoe_x": [20.0, 0.5, 1.6, -8.0, 9.0], "rafting_x": [1232.0, 0.0, 3.2, -2.0, 7.0], "canyoning_x": [172.0, 0.0, 1.5, -12.0, 9.0]}
func _ready() -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(1568, 1952); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_8X; vp.own_world_3d = true; add_child(vp)
	for cle in VUES:
		if OS.get_cmdline_user_args().size() > 0 and not cle in OS.get_cmdline_user_args(): continue
		var m := Monde.new(); vp.add_child(m); m.charger(cle)
		var cam := Camera3D.new(); cam.fov = 72; cam.far = 4000; vp.add_child(cam); cam.current = true
		var q: Array = VUES[cle]; var s: float = q[0]; cam.position = Vector3(m.R.cx(s) + q[1], m.R.eau_y(s) + q[2], -s); cam.rotation = Vector3(deg_to_rad(q[4]), atan2(-m.R.dcx(s), 1.0) + deg_to_rad(q[3]), 0)
		for i in 50:
			await get_tree().process_frame
			m.lointain.global_position = Vector3(cam.position.x, cam.position.y - 2.0, cam.position.z)
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(784, 976, Image.INTERPOLATE_LANCZOS); im.save_jpg(ProjectSettings.globalize_path("res://assets/vignettes/%s.jpg" % cle), 0.92)
		m.queue_free(); cam.queue_free(); await get_tree().process_frame
	get_tree().quit()
