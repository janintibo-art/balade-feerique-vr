extends Node3D
# Photos libres du decor : -- monde s:decalage:hauteur:cap:tangage ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Monde.mobile = OS.get_environment("MOBILE") == "1"
	var m := Monde.new(); add_child(m); m.charger(a[0])
	var cam := Camera3D.new(); cam.fov = 80; cam.far = 4000; cam.near = 0.05; add_child(cam); cam.current = true
	for k in range(1, a.size()):
		var q := a[k].split_floats(":")
		var s: float = q[0]
		cam.position = Vector3(m.R.cx(s) + q[1], m.R.eau_y(s) + q[2], -s)
		cam.rotation = Vector3(deg_to_rad(q[4]), atan2(-m.R.dcx(s), 1.0) + deg_to_rad(q[3]), 0)
		for i in 25: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://captures/%s_%d.png" % [a[0], k])
		print(a[k], " fps ", Engine.get_frames_per_second(), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
