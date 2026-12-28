extends SceneTree
# Ecrit docs/licences.txt, telecharge avec le jeu : les licences des logiciels libres qu'il contient, donnees par Godot lui-meme.
# A refaire quand Godot ou le plugin OpenXR change de version, depuis la racine du projet :
# godot --headless --xr-mode off --path . --quit-after 3 --script .github/scripts/licences.gd -- <version du plugin> <son fichier LICENSE>
# (le plugin : https://github.com/GodotVR/godot_openxr_vendors)

const TRAIT := "\n\n" + "================================================================================" + "\n"


func _init() -> void:
	var a := OS.get_cmdline_user_args(); var plugin := FileAccess.get_file_as_string(a[1]).strip_edges() if a.size() == 2 else ""
	if plugin == "": printerr("ECHEC : donnez la version du plugin, puis le chemin de son fichier LICENSE"); quit(1); return
	var v := Engine.get_version_info(); var godot := "Godot Engine %d.%d.%d" % [v.major, v.minor, v.patch]; var textes := Engine.get_license_info()
	var t := "BALADE FÉERIQUE VR : LICENCES DES LOGICIELS LIBRES UTILISÉS\n\n"
	t += "Ce fichier donne la licence des logiciels libres contenus dans le jeu à télécharger.\nIl ne donne aucune licence au jeu lui-même.\nLes textes des licences sont en anglais, leur langue officielle.\n\n"
	t += "  1. %s, le moteur du jeu (.exe et .apk) : licence MIT\n  2. godot_openxr_vendors %s, pour les casques Quest (.apk) : licence MIT\n" % [godot, a[0]]
	t += "  3. Autres bibliothèques de la version Quest (.apk) : licence Apache 2.0\n  4. Logiciels libres contenus dans Godot Engine\n  5. Textes des licences citées"
	t += TRAIT + "1. %s\n   https://godotengine.org\n\n" % godot.to_upper() + Engine.get_license_text().strip_edges()
	t += TRAIT + "2. GODOT_OPENXR_VENDORS %s\n   https://github.com/GodotVR/godot_openxr_vendors\n\n" % a[0] + plugin
	t += TRAIT + "3. AUTRES BIBLIOTHÈQUES DE LA VERSION QUEST\n\nToutes sont sous licence Apache 2.0, dont le texte est au chapitre 5.\n\n"
	t += "OpenXR Loader\n  Copyright (c) The Khronos Group Inc.\n\nAndroidX (fragment, core-splashscreen, documentfile) et ses dépendances\n  Copyright (c) The Android Open Source Project\n\n"
	t += "Bibliothèques Kotlin\n  Copyright (c) JetBrains s.r.o. and Kotlin Programming Language contributors"
	t += TRAIT + "4. LOGICIELS LIBRES CONTENUS DANS GODOT ENGINE\n\nListe fournie par Godot Engine. Certains ne servent qu'à son éditeur ou à d'autres appareils.\n« Expat » est un autre nom de la licence MIT."
	for c in Engine.get_copyright_info():
		t += "\n\n" + String(c.name)
		for p in c.parts:
			for qui in p.copyright: t += "\n  Copyright (c) " + String(qui)
			t += "\n  Licence : " + String(p.license)
			for mot in String(p.license).replace(" and ", "|").replace(" or ", "|").split("|"): if not textes.has(mot): printerr("ECHEC : texte de licence absent : ", mot)
	t += TRAIT + "5. TEXTES DES LICENCES CITÉES"
	for nom in textes: t += "\n\n--- %s ---\n\n" % nom + String(textes[nom]).strip_edges(false, true)
	var f := FileAccess.open("res://docs/licences.txt", FileAccess.WRITE); f.store_string(t + "\n"); f.close()
	print("docs/licences.txt : %d caracteres, %s, %d composants, %d licences" % [t.length(), godot, Engine.get_copyright_info().size(), textes.size()]); quit()
