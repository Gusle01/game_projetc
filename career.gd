extends RefCounted

const Loc = preload("res://locales.gd")
signal achievement_unlocked(id: String)

# Stable IDs in Journey order, followed by the notebook milestones.
const IDS = ["FIRST_TRADE","CHEST_HUNTER","NEIGHBOR","ARTISAN","CURATOR","DEPTH_200","PIONEER","STAR_HEIR","FIRST_SHIFT","DEPTH_500","SURVEY"]
const DEPTHS = [50,150,300]
const PAY = [450,900,1500]
var unlocked = {}
var first = false
var ended = false
var shifts = 0
var samples = 0
var excluded = {}
var toast = ""
var remaining = 0.0
var timer = 0.0

func state():
	return {"unlocked":unlocked,"first":first,"ended":ended,"shifts":shifts,"samples":samples,"excluded":excluded}

func restore(data,record):
	first = data.get("first",false)
	ended = data.get("ended",record>=500)
	shifts = maxi(0,data.get("shifts",0))
	samples = clampi(data.get("samples",0),0,required())
	excluded = data.get("excluded",{})
	unlocked.clear()
	for id in data.get("unlocked",{}):
		if id in IDS: unlocked[id] = true

func tasks(g):
	return g.menu.journey.challenges()+[
		[Loc.t("첫 탐사"),Loc.t("첫 탐사 보상 받기"),int(first),1],
		[Loc.t("반대편의 빛"),Loc.t("500m 도달"),int(ended),1],
		[Loc.t("지질 조사원"),Loc.t("심층 조사 완료"),mini(1,shifts),1]]

func sync(g,notify=true):
	var rows = tasks(g)
	for i in rows.size():
		if rows[i][2]>=rows[i][3] and not unlocked.has(IDS[i]):
			unlocked[IDS[i]] = true
			if notify:
				toast = "★   "+rows[i][0]+"   ·   J "+Loc.t("광부 수첩")
				remaining = 3.0
				achievement_unlocked.emit(IDS[i])

func step(g,dt):
	remaining = maxf(0,remaining-dt)
	timer -= dt
	if timer<=0:
		timer = 1.0
		sync(g)

func land(g):
	if ended or g.progress.record<500 or g.player.position.y > -499.5 or not g.player.is_on_floor(): return false
	ended = true
	start_survey(g)
	g.SaveData.write(g)
	g.menu.show_page(g.menu.ENDING)
	return true

func required(): return 3+shifts%3
func depth(): return DEPTHS[shifts%3]
func payout(): return PAY[shifts%3]

# Already loose pieces belong to the previous survey, even after a reload.
func start_survey(g):
	samples = 0
	excluded.clear()
	for cell in g.deposits.loose:
		if cell is Vector3i: excluded[cell] = true

func collect(kind,cell: Vector3i):
	if excluded.erase(cell): return
	if ended and -cell.y>=depth() and kind in preload("res://ore_quality.gd").MINERALS:
		samples = mini(samples+1,required())

func trained(g):
	return g.guide.sold and (g.steel or g.drill) and g.progress.record>=10

func claim(g,index):
	if g.travel.underground(): return
	if index==-1:
		if first or not trained(g): return
		first = true
		g.travel.stock += 1
	else:
		if not ended or index!=shifts or samples<required(): return
		g.cash += payout()
		shifts += 1
		start_survey(g)
	g.sound.play("sale")
	sync(g)
	g.SaveData.write(g)
	g.menu.refresh()

func hint(g):
	if ended:
		if samples<required(): return Loc.t("J 조사   ·   %dm 이상에서 F로 광물 수집   %d / %d") % [depth(),samples,required()]
	elif first or not (g.steel or g.drill) or not g.guide.sold: return ""
	elif not trained(g):
		if g.progress.record>=3 and g.travel.underground():
			return Loc.t("첫 탐사   %d / 10m   ·   계단식으로 파세요   ·   J 수첩") % int(g.progress.record)
		return ""
	if g.travel.underground():
		if not ended and g.progress.record>16: return ""
		return g.guide.return_tip()
	return Loc.t("J 광부 수첩에서 보상 받기")
