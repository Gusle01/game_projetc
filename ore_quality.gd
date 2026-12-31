extends RefCounted

const Catalog = preload("res://catalog.gd")
const Loc = preload("res://locales.gd")
const MINERALS = [0,2,3,4,5,8,9,10,11,13,14,16,19,25,33,34,35,36,37,38,41,42,43,44,45,46,50,51,52,53]
const NAMES = ["일반","고급","희귀","완벽","전설"]
const COLORS = ["d4e5e9","74f6bd","69d6ff","dba1ff","ffcd51"]
const FACTORS = [1.0,1.5,3.0,5.0,15.0]
const SIZES = [1.0,1.07,1.14,1.22,1.3]
var bag = {}
var cargo = []
# Sparse per-grade records. Low trit stores cut, quotient stores assessed %.
const Assay = preload("res://assay.gd")
var certificates = {}
var champions = {}
var exhibits = {}

func carrying(id):
	if not certificates.has(id): return false
	var cert = certificates[id]
	return cert.tag in specimens.get(Vector2i(cert.kind,cert.grade),[])

func surface(tag):
	return certificates.get(int(tag/Assay.STRIDE),{}).get("finish",0)

# Walk only the carried tags so sold exhibits never clog the work queue.
func next_unfinished(current):
	var ids = []
	for tags in specimens.values():
		for tag in tags:
			var id = int(tag/Assay.STRIDE)
			if id!=current and certificates.has(id) and surface(tag)<2: ids.append(id)
	if ids.is_empty(): return 0
	ids.sort()
	for id in ids:
		if id>current: return id
	return ids.front()

# Records survive sale. Recollecting a dropped specimen can certify it,
# but can never mint a new find or another premium.
func register(world,kind,q,tag):
	var cell = Assay.source(tag)
	if cell==null: return
	var id = Assay.serial(cell)
	if certificates.has(id):
		certificates[id].tag = maxi(certificates[id].tag,tag)
		return
	var lot = Assay.sample(world,kind,q,cell)
	var entry = {"kind":kind,"grade":q,"tag":tag,"lot":lot,"date":Time.get_date_string_from_system()}
	certificates[id] = entry
	if not champions.has(kind):
		champions[kind] = {"mass":id,"purity":id,"grade":id}
	var best_ids = champions[kind]
	var pure = certificates[best_ids.purity].lot
	if lot.y*pure.x>pure.y*lot.x: best_ids.purity = id
	if lot.x>certificates[best_ids.mass].lot.x: best_ids.mass = id
	if q>certificates[best_ids.grade].grade: best_ids.grade = id

var specimens = {}
var cargo_tags = []
var first = {}
var best = {}
var record = []

static func grade(roll):
	if roll<650: return 0
	if roll<900: return 1
	if roll<980: return 2
	return 3 if roll<999 else 4

static func at(world,cell,kind):
	if kind not in MINERALS: return 0
	return grade(posmod(hash([world,cell,0x30A7]),1000))

static func label(q):
	return Loc.t(NAMES[q])

static func value(kind,q):
	return roundi(Catalog.VALUES[kind]*FACTORS[q])

func state():
	return {"certificates":certificates,"champions":champions,"exhibits":exhibits,"bag":bag,"specimens":specimens,"cargo_tags":cargo_tags,"cargo":cargo,"first":first,"best":best,"record":record}

func restore(data):
	certificates = {}
	champions = {}
	exhibits = {}
	specimens = {}
	cargo_tags = []
	for key in state():
		if data.has(key): set(key,data[key])

func log_find(kind,q,depth):
	if kind in MINERALS and (record.is_empty() or value(kind,q)>value(record[0],record[1])):
		record = [kind,q]
	if not first.has(kind):
		first[kind] = [Time.get_date_string_from_system(),depth]
	if not best.has(kind) or q>best[kind]: best[kind] = q

# Only premium copies need a separate entry. The original integer inventories
# remain the authority for quantities and all existing crafting recipes.
static func assessed(kind,q,tag):
	return roundi(value(kind,q)*(1.0+floori((tag%Assay.STRIDE)/3.0)*0.01))

func tag_at(kind,q,records=specimens,index=0):
	var tags = records.get(Vector2i(kind,q),[])
	return tags[-1-index] if index<tags.size() else 0

func add(kind,q,store=bag,tag=0,records=specimens):
	if tag:
		var key = Vector2i(kind,q)
		if not records.has(key): records[key] = []
		records[key].append(tag)
		records[key].sort_custom(func(a,b): return a%Assay.STRIDE<b%Assay.STRIDE if a%Assay.STRIDE!=b%Assay.STRIDE else a<b)
	if q<=0: return
	if not store.has(kind): store[kind] = []
	store[kind].append(q)
	store[kind].sort()

func lowest(kind,count,store=bag):
	if not store.has(kind) or store[kind].size()<count: return 0
	return store[kind][-count]

func pop_grade(kind,q,store=bag,records=specimens,cheapest=false):
	var key = Vector2i(kind,q)
	if records.has(key):
		records[key].pop_at(0 if cheapest else -1)
		if records[key].is_empty(): records.erase(key)
	if q>0:
		store[kind].erase(q)
		if store[kind].is_empty(): store.erase(kind)
	return q

func take(items,kind,highest=false,store=bag,records=specimens):
	var count = items.count(kind)
	var q = store[kind].back() if highest and store.has(kind) else lowest(kind,count,store)
	items.erase(kind)
	# Recipes consume unexamined copies first within the lowest grade.
	if not highest:
		var grades = store.get(kind,[])
		var copies = grades.count(q) if q else count-grades.size()
		var tags = records.get(Vector2i(kind,q),[])
		if copies>tags.size(): return pop_grade(kind,q,store,{})
		return pop_grade(kind,q,store,records,true)
	return pop_grade(kind,q,store,records)

func move_one(items,kind,src,src_tags,dest,dest_tags):
	var q = src.get(kind,[0]).back()
	var tag = tag_at(kind,q,src_tags)
	take(items,kind,true,src,src_tags)
	add(kind,q,dest,tag,dest_tags)

func ship(kind):
	while cargo_tags.size()<cargo.size(): cargo_tags.append(0)
	var q = bag.get(kind,[0]).back()
	cargo_tags.append(tag_at(kind,q))
	cargo.append(pop_grade(kind,q))

var rates = {}

func market(kind,amount):
	return roundi(amount*rates[kind]/100.0) if rates.has(kind) else amount

func sell_amount(kind,count,apply_market=true,common=false):
	var total = 0
	var grades = [] if common else bag.get(kind,[])
	var previous = -1
	var offset = 0
	for i in count:
		var q = grades[-1-i] if i<grades.size() else 0
		offset = offset+1 if previous==q else 0
		total += assessed(kind,q,tag_at(kind,q,specimens,offset))
		previous = q
	return market(kind,total) if apply_market else total

func settle(sold,common=false):
	for kind in sold:
		for i in sold[kind]:
			pop_grade(kind,0 if common else bag.get(kind,[0]).back())

func cargo_value(items,kind=-1,excluded={}):
	var grouped = {}
	for i in items.size():
		if not excluded.has(items[i]) and (kind<0 or kind==items[i]):
			var k = items[i]
			grouped[k] = grouped.get(k,0)+assessed(k,cargo[i] if i<cargo.size() else 0,cargo_tags[i] if i<cargo_tags.size() else 0)
	var total = 0
	for k in grouped: total += market(k,grouped[k])
	return total

func receive(items,i):
	var kind = items[i]
	if i<cargo.size(): add(kind,cargo.pop_at(i),bag,cargo_tags.pop_at(i) if i<cargo_tags.size() else 0)
	items.remove_at(i)
	return kind

func breakdown(kind,count):
	var lines = []
	var grades = bag.get(kind,[])
	for q in range(4,-1,-1):
		var n = grades.count(q) if q else count-grades.size()
		if n: lines.append("%s ×%d   ·   %s ×%s   ·   %d" % [label(q),n,Loc.t("기본가"),str(FACTORS[q]),value(kind,q)])
	return lines
