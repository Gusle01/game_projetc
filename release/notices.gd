extends SceneTree

func _initialize():
	var file = FileAccess.open("res://../Godot-notices.txt",FileAccess.WRITE)
	file.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		file.store_line(component.name)
		for part in component.parts:
			for author in part.copyright: file.store_line(author)
			file.store_line(part.license)
	var licenses = Engine.get_license_info()
	for name in licenses:
		file.store_line(name)
		file.store_line(licenses[name])
	file.close()
	print("NOTICES PASS")
	quit()
