extends VBoxContainer

const Loc = preload("res://locales.gd")

const Quality = preload("res://ore_quality.gd")
const Catalog = preload("res://catalog.gd")
const LIFETIME = 2.7
var entries = []

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(975,131)
	custom_minimum_size.x = 282
	add_theme_constant_override("separation",6)

func push(kind,first,q=0,tag=0):
	var entry
	for previous in entries:
		if previous.kind==kind and previous.grade==q:
			entry = previous
			entries.erase(previous)
			break
	if not entry:
		entry = make_entry(kind,first)
		entry.grade = q
		entry.grams = 0
		entry.value = 0
		if entries.size()==3: remove_entry(entries.pop_back())
	entries.push_front(entry)
	move_child(entry.box,0)
	entry.count += 1
	var game = get_parent().game
	if game.assay.FEED.has(kind):
		entry.grams += game.assay.sample(game.deposits.world_seed,kind,q,game.assay.source(tag)).x
		entry.value += Quality.assessed(kind,q,tag)
	entry.life = LIFETIME
	entry.box.modulate.a = 1
	refresh_entry(entry)

func refresh_entry(entry):
	var kind = entry.kind
	var tier = Catalog.TIERS[kind]
	entry.name.text = Catalog.NAMES[kind]+"  +%d" % entry.count
	var hud = get_parent()
	var grams = entry.grams
	if grams>0:
		var value = hud.game.quality.market(kind,entry.value)
		entry.note.text = Quality.label(entry.grade)+"  ·  %d g  ·  "%(grams)+hud.money(value)
		entry.note.add_theme_color_override("font_color",Color(Quality.COLORS[entry.grade]))
		return
	if entry.grade>0 or kind in Quality.MINERALS:
		entry.note.text = Quality.label(entry.grade)+"   ×"+str(Quality.FACTORS[entry.grade])+Loc.t("   ·   개당 %d원") % Quality.value(kind,entry.grade)
		entry.note.add_theme_color_override("font_color",Color(Quality.COLORS[entry.grade]))
		return
	entry.note.text = (Loc.t("첫 발견   ·   ") if entry.first else "")+Catalog.LABELS[tier]+Loc.t("   ·   개당 %d원") % Catalog.VALUES[kind]

func make_entry(kind,first):
	var card = Panel.new()
	card.custom_minimum_size = Vector2(282,58)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame = StyleBoxFlat.new()
	frame.bg_color = Color("112c36ed")
	frame.set_corner_radius_all(12)
	frame.border_width_left = 4
	var tier = Catalog.TIERS[kind]
	frame.border_color = Color(Catalog.TINTS[tier])
	card.add_theme_stylebox_override("panel",frame)
	add_child(card)
	var icon = preload("res://loot_icon.gd").new()
	card.add_child(icon)
	icon.set_kind(kind)
	var heading = line(card,Vector2(58,3),18,Color.WHITE)
	var note = line(card,Vector2(58,30),15,frame.border_color)
	return {"name":heading,"note":note,"first":first,"box":card,"count":0,"kind":kind,"life":LIFETIME}

func line(card,pos,px,color):
	var label = Label.new()
	card.add_child(label)
	label.position = pos
	label.size.x = 216
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",color)
	return label

func remove_entry(entry):
	remove_child(entry.box)
	entry.box.queue_free()

func tick(dt):
	for i in range(entries.size()-1,-1,-1):
		var entry = entries[i]
		entry.life -= dt
		entry.box.modulate.a = smoothstep(0,0.36,entry.life)
		if entry.life<=0:
			entries.remove_at(i)
			remove_entry(entry)
