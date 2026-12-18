extends RefCounted

const Loc = preload("res://locales.gd")

# IDs are stable so an accepted order stays the same after going deeper.
const _JOBS = [
	["빵집의 새 오븐", {0:2,1:1}, "소미가 오븐 손잡이와 장식에 쓸 재료를 찾고 있어요."],
	["기념 동전 전시", {1:2,0:1}, "로이가 마을의 첫 전시회를 준비하고 있어요."],
	["승강기 배선 교체", {0:3}, "루카가 낡은 배선을 바꿀 구리를 부탁했어요."],
	["연구소의 빛 실험", {2:2}, "진 박사가 빛을 나눠 볼 수정 두 점을 찾고 있어요."],
	["광부의 머리등", {2:1,0:2}, "단비가 새 머리등에 쓸 렌즈와 전선을 만들고 있어요."],
	["비취 브로치", {4:1,1:2}, "소미가 단골손님에게 선물할 브로치를 만들고 싶대요."],
	["보랏빛 유리창", {5:1,2:1}, "진 박사가 관측실 창에 색을 입히려고 해요."],
	["폐광의 수레 복원", {8:1,9:2}, "모루가 멈춰 선 수레를 다시 움직이려고 해요."],
	["지하 정글 표본", {14:1,15:1}, "이슬이 정글의 빛을 연구할 표본을 부탁했어요."],
	["바닷속의 흔적", {20:1,21:1}, "솔이 이곳이 바다였다는 증거를 전시하고 싶대요."]
]
static var JOBS:
	get: return Loc.group("orders.JOBS", _JOBS)

const DEPTHS = [0,0,0,0,0,26,42,72,126,184]
var game
var active = -1
var completed = 0

func state():
	return {"active":active,"completed":completed}

func restore(data):
	var id = data.get("active",-1)
	active = id if id is int and id>=0 and id<JOBS.size() else -1
	completed = maxi(0,data.get("completed",0))

func offers():
	var specialist = 4
	for i in range(5,JOBS.size()):
		if game.progress.record>=DEPTHS[i]: specialist = i
	# Keep one starter order and rotate through every unlocked special order.
	var second = 3+completed%2 if specialist==4 else specialist-completed%(specialist-2)
	return [completed%3,second]

func required(kind):
	return JOBS[active][1].get(kind,0) if active>=0 else 0

func available(kind):
	if game.held.has(kind): return 0
	return maxi(0,game.bag.count(kind)-game.lodge.required(kind))

func requirements(id):
	var parts = []
	for k in JOBS[id][1]:
		var count = JOBS[id][1][k]
		parts.append("%s %d/%d" % [game.LOOT[k],mini(count,available(k)),count])
	return "   ·   ".join(parts)

func ready():
	if active<0: return false
	for k in JOBS[active][1]:
		if available(k)<required(k): return false
	return true

func premium(id):
	return (40 if id<3 else 60)+(10 if game.lodge.expanded.has(0) else 0)

func price(id):
	var base = 0
	for k in JOBS[id][1]:
		base += game.VALUES[k]*JOBS[id][1][k]
	return floori(base*(100+premium(id))/100.0)

func accept(id):
	if active>=0 or id not in offers(): return
	active = id
	game.SaveData.write(game)

func cancel():
	active = -1
	game.SaveData.write(game)

func deliver():
	if not ready() or game.nearby()!=0 or game.lodge.inside: return false
	var payout = price(active)
	for k in JOBS[active][1]:
		for n in required(k): game.quality.take(game.bag,k)
	game.cash += payout
	game.guide.sold = true
	completed += 1
	active = -1
	game.sound.play("sale")
	game.message(Loc.t("납품 완료   +%d원   ·   누적 %d건") % [payout,completed])
	game.SaveData.write(game)
	return true
