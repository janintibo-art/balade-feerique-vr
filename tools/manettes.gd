extends SceneTree
# Ajoute au plan des manettes les casques PC que Godot ne declare plus par defaut (Index, Vive, Windows Mixed Reality...).
# Chaque commande : un chemin pour les deux mains, ou [gauche, droite] ; "" = pas de commande de ce cote.
const COMMUN := {"default_pose": "input/aim/pose", "aim_pose": "input/aim/pose", "grip_pose": "input/grip/pose", "haptic": "output/haptic"}
const STICK := {"primary": "input/thumbstick", "primary_click": "input/thumbstick/click"}
const LETTRES := {"ax_button": ["input/x/click", "input/a/click"], "by_button": ["input/y/click", "input/b/click"]}
const VALEURS := {"trigger": "input/trigger/value", "trigger_click": "input/trigger/value", "grip": "input/squeeze/value", "grip_click": "input/squeeze/value"}
const CLICS := {"trigger": "input/trigger/value", "trigger_click": "input/trigger/value", "grip": "input/squeeze/click", "grip_click": "input/squeeze/click"}
const MENU := {"menu_button": "input/menu/click"}
const MENU_G := {"menu_button": ["input/menu/click", ""]}
var PROFILS := {
	"/interaction_profiles/khr/simple_controller": [COMMUN, MENU, {"trigger": "input/select/click", "trigger_click": "input/select/click"}],
	# le pave tactile de la Vive sert a avancer : son clic ne recentre donc pas la vue
	"/interaction_profiles/htc/vive_controller": [COMMUN, MENU, CLICS, {"primary": "input/trackpad"}],
	"/interaction_profiles/microsoft/motion_controller": [COMMUN, MENU, CLICS, STICK],
	"/interaction_profiles/samsung/odyssey_controller": [COMMUN, MENU, CLICS, STICK],
	"/interaction_profiles/valve/index_controller": [COMMUN, VALEURS, STICK, {"ax_button": "input/a/click", "by_button": "input/b/click"}],
	"/interaction_profiles/hp/mixed_reality_controller": [COMMUN, MENU, VALEURS, STICK, LETTRES],
	"/interaction_profiles/htc/vive_cosmos_controller": [COMMUN, MENU_G, CLICS, STICK, LETTRES],
	"/interaction_profiles/htc/vive_focus3_controller": [COMMUN, MENU_G, CLICS, STICK, LETTRES],
}

func _init() -> void:
	var carte: OpenXRActionMap = load("res://openxr_action_map.tres"); var jeu: OpenXRActionSet = carte.action_sets[0]; var actions := {}
	for a: OpenXRAction in jeu.actions: actions[a.resource_name] = a
	for chemin: String in PROFILS:
		var deja: OpenXRInteractionProfile = carte.find_interaction_profile(chemin)
		if deja: carte.remove_interaction_profile(deja)
		var p := OpenXRInteractionProfile.new(); p.interaction_profile_path = chemin; var liens := []
		for groupe: Dictionary in PROFILS[chemin]:
			for nom: String in groupe:
				if not actions.has(nom): push_error("action inconnue : " + nom); quit(1); return
				var c: Variant = groupe[nom]; var cotes: Array = c if c is Array else [c, c]
				for k in 2:
					if cotes[k] == "": continue
					var l := OpenXRIPBinding.new(); l.action = actions[nom]; l.binding_path = ["/user/hand/left/", "/user/hand/right/"][k] + str(cotes[k]); liens.append(l)
		p.bindings = liens; carte.add_interaction_profile(p)
	print("enregistrement : ", ResourceSaver.save(carte, "res://openxr_action_map.tres"))
	var relu: OpenXRActionMap = ResourceLoader.load("res://openxr_action_map.tres", "", ResourceLoader.CACHE_MODE_IGNORE)
	for p: OpenXRInteractionProfile in relu.interaction_profiles: print("  %s : %d commandes" % [p.interaction_profile_path, p.get_binding_count()])
	quit()
