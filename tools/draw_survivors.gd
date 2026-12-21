extends SceneTree
# Original cut-paper figures. Run with Godot --headless --script tools/draw_survivors.gd.
func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/people"))
	var variants := {
		"elder_aldric":["784027","ae6537","edb784","ddd4ba","M11 37 Q3 20 16 16 Q16 7 33 9 Q48 6 54 21 L52 36 L46 23 Q34 28 21 21 L17 36Z"],
		"elder_sela":["315856","418881","ad6849","cac4bc","M11 40 Q3 21 20 14 Q15 3 30 3 Q45 0 43 12 Q61 18 51 40 L45 26 Q35 27 27 19 Q23 27 15 30Z"],
		"elder_omar":["533c56","8d5362","c58959","99938d","M11 38 Q6 11 25 14 Q42 6 52 19 L53 38 L46 30 L42 20 Q33 26 22 22 L17 38Z"],
		"ranger":["bc7140","db995e","e0aa78","452c28","M14 39 Q0 24 17 15 Q16 4 34 9 Q53 4 57 23 L53 34 L46 24 Q28 30 21 22Z"],
		"medic":["3e8080","82b9a7","af6949","2b2130","M10 41 Q1 29 11 18 Q14 8 26 9 Q39 1 47 15 Q64 20 54 41 L48 32 L43 23 Q28 36 16 28Z"],
		"scout":["c89b39","f4cb63","f5bd86","72412b","M12 40 Q4 28 14 16 L12 9 L23 12 Q41 1 51 15 L57 12 L53 23 L52 35 L44 24 L33 31 L33 24 L20 31Z"],
		"officer":["314662","537899","c78d66","362832","M11 35 L12 21 L6 16 Q32 -2 58 16 L51 25 L53 36 L46 26 L18 26Z"],
		"infected":["6d534c","9e7553","91a373","424431","M12 38 L9 23 L19 23 L15 13 L30 16 L36 7 L42 15 L50 13 L53 32 L43 26 L37 30 L24 24Z"],
		"walker":["465850","667360","a6a571","433630","M12 36 Q5 11 28 12 L23 21 L37 17 L36 10 L49 18 L55 34 L41 25 L34 30 L24 26 L17 29Z"]
	}
	for key in variants:
		var c: Array = variants[key]
		var infected: bool = key in ["infected","walker"]
		var svg := """<svg xmlns="http://www.w3.org/2000/svg" width="96" height="120" viewBox="0 0 64 80">
		<ellipse cx="32" cy="73" rx="26" ry="6" fill="#170f1b" opacity=".35"/>
		<g stroke="#221920" stroke-width="2.6" stroke-linejoin="round">
		<path d="M14 49 Q32 36 51 49 L54 68 Q50 76 33 73 Q13 76 10 67Z" fill="#%s"/>
		<path d="M16 48 Q32 38 48 48 L44 67 Q32 72 19 67Z" fill="#%s"/>
		<path d="M17 49 L42 70 L47 65 L23 45Z" fill="#593c32" stroke-width="1.4"/>
		<path d="M12 32 Q11 12 32 12 Q53 12 52 33 L51 40 Q47 52 32 52 Q14 51 12 39Z" fill="#%s"/>
		<path fill="#%s" d="%s"/>""" % c
		if key.begins_with("elder_"):
			svg+='<path fill="#efbc55" stroke-width="1.6" d="M29 57L33 53L37 57L33 62Z"/><path stroke-width="2" d="M20 32L27 33M40 33L47 32"/>'
		if key=="elder_aldric":
			svg+='<path fill="#ded4bd" d="M13 36L22 43L32 41L43 44L51 36L49 51L36 60L23 56L15 49Z"/><path stroke-width="1.6" d="M29 47H37"/>'
		if key=="elder_sela":
			svg+='<circle fill="#ffcb57" cx="12" cy="42" r="3"/><circle fill="#ffcb57" cx="52" cy="42" r="3"/><path stroke-width="2" d="M29 44Q33 47 37 44"/>'
		if key=="elder_omar":
			svg+='<g stroke-width="1.6" fill="none"><circle cx="24" cy="37" r="7"/><circle cx="44" cy="37" r="7"/><path d="M31 36H37"/></g><path fill="#b5b1a6" stroke-width="1.5" d="M22 48Q34 37 45 48L32 46Z"/>'
		if key=="officer":
			svg+='''<path fill="#263549" d="M11 22 Q35 17 54 23 Q58 32 34 29 L12 26Z"/><path fill="#f6ce66" stroke-width="1" d="M29 13 L36 13 L35 18 L32 20 L29 18Z"/>'''
		if key=="medic":
			svg+='''<path fill="#e7dec8" d="M10 23 Q32 15 53 22 L52 29 Q33 23 11 30Z"/><path stroke="#bd503a" d="M33 18V26 M29 22H37"/>'''
		if infected:
			svg+='''<path stroke="#532e26" d="M17 34L27 38 M44 30L49 34 M27 46L38 44 M36 44L37 49"/><path fill="#828c60" d="M4 58Q-1 48 8 47L16 51L15 62Z M50 51Q62 41 62 54L56 63L49 61Z"/>'''
		var eye := "fbd76b" if infected else "251b21"
		svg+='''<g fill="#%s" stroke-width="1"><ellipse cx="25" cy="37" rx="2.2" ry="3.3"/><ellipse cx="43" cy="37" rx="2.2" ry="3.3"/></g></g></svg>''' % eye
		var img := Image.new()
		var result := img.load_svg_from_string(svg)
		assert(result==OK)
		result = img.save_png("res://assets/people/"+key+".png")
		assert(result==OK)
	quit()
