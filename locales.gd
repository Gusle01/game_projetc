extends RefCounted

const TEXT = preload("res://language_text.gd").TEXT
const LANGUAGES = {"ko":"한국어", "en":"English", "ja":"日本語"}
static var language = "ko"
static var groups = {}

static func select(code):
	if not LANGUAGES.has(code) or language==code: return
	language = code
	groups.clear()

static func t(source:String) -> String:
	if language=="ko": return source
	# Preserve padding around fragments composed by the UI.
	var key = source
	if not TEXT.has(key): key = source.strip_edges()
	if not TEXT.has(key): return source
	var translated = TEXT[key][0 if language=="en" else 1]
	return translated if key==source else source.replace(key,translated)

static func group(id,source):
	if language=="ko": return source
	if not groups.has(id): groups[id] = translate_values(source)
	return groups[id]

static func translate_values(value):
	if value is String: return t(value)
	if value is Array: return value.map(translate_values)
	if value is Dictionary:
		var result = {}
		for key in value: result[key] = translate_values(value[key])
		return result
	return value

static func sign_text(label,source):
	label.add_to_group("localized_sign")
	label.set_meta("source",source)
	label.text = t(source)
