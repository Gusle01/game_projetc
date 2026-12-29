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
	return {"bag":bag,"cargo":cargo,"first":first,"best":best,"record":record}

func restore(data):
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
func add(kind,q,store=bag):
	if q<=0: return
	if not store.has(kind): store[kind] = []
	store[kind].append(q)
	store[kind].sort()

func lowest(kind,count,store=bag):
	if not store.has(kind) or store[kind].size()<count: return 0
	return store[kind][-count]

func pop_grade(kind,q,store=bag):
	if q>0:
		store[kind].erase(q)
		if store[kind].is_empty(): store.erase(kind)
	return q

func take(items,kind,highest=false,store=bag):
	var q = store[kind].back() if highest and store.has(kind) else lowest(kind,items.count(kind),store)
	items.erase(kind)
	return pop_grade(kind,q,store)

var rates = {}

func market(kind,amount):
	return roundi(amount*rates[kind]/100.0) if rates.has(kind) else amount

func sell_amount(kind,count,apply_market=true):
	var total = count*Catalog.VALUES[kind]
	if bag.has(kind):
		var list = bag[kind]
		for i in mini(count,list.size()):
			total += value(kind,list[-1-i])-Catalog.VALUES[kind]
	return market(kind,total) if apply_market else total

func settle(sold):
	for kind in bag.keys():
		var list = bag[kind]
		list.resize(maxi(0,list.size()-sold.get(kind,0)))
		if list.is_empty(): bag.erase(kind)

func cargo_value(items,kind=-1,excluded={}):
	var grouped = {}
	for i in items.size():
		if not excluded.has(items[i]) and (kind<0 or kind==items[i]):
			var k = items[i]
			grouped[k] = grouped.get(k,0)+value(k,cargo[i] if i<cargo.size() else 0)
	var total = 0
	for k in grouped: total += market(k,grouped[k])
	return total

func receive(items,i):
	var kind = items[i]
	if i<cargo.size(): add(kind,cargo.pop_at(i))
	items.remove_at(i)
	return kind

func breakdown(kind,count):
	var lines = []
	var grades = bag.get(kind,[])
	for q in range(4,-1,-1):
		var n = grades.count(q) if q else count-grades.size()
		if n: lines.append("%s ×%d   ·   %s ×%s   ·   %d" % [label(q),n,Loc.t("기본가"),str(FACTORS[q]),value(kind,q)])
	return lines
