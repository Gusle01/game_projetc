extends RefCounted

const Loc = preload("res://locales.gd")

const _STORIES = [
	"이 저울은 할아버지 물건이야. 첫 동전의 무게도 기억하지.",
	"내 첫 삽은 숟가락이었어. 부엌에서 쫓겨났지만!",
	"내 빵 반죽엔 비밀이 있어요. 토리가 발로 꾹꾹 눌러 줘요.",
	"지하에서 멈춘 시계라니… 시간이 멈춘 건 아니겠지?",
	"빈 승강기가 가끔 울려요. 누가 밑에서 부르는 걸까요?"
]
static var STORIES:
	get: return Loc.group("town_lines.STORIES", _STORIES)

static func greeting(g,i):
	match i:
		0:
			if g.bag.has(29): return Loc.t("잠깐, 봉인이 남아 있네! 팔기 전에 감정부터 해 볼까?")
			if g.orders.ready(): return Loc.t("주문한 물건이 다 왔군! 납품 의뢰에서 정산하자고.")
			if g.total()>0:
				if g.travel.debt>0: return Loc.t("구조비를 먼저 정산하고 남은 돈을 줄게.")
				if g.reserved_count()>0: return Loc.t("챙겨 둔 건 뺐어. 나머지만 저울에 올렸지.")
				return Loc.t("어떤 걸 팔까? 남길 건 자물쇠로 표시해 줘.")
			if not g.bag.is_empty(): return Loc.t("모두 따로 챙겨 뒀구나. 보관할 건 그대로 가져가.")
			if g.guide.sold and not g.steel and not g.drill and g.cash>=g.social.price(1,g.PRICES.steel): return Loc.t("이제 옆집 단비를 찾아봐. 강철 곡괭이를 살 수 있겠어!")
			if not g.guide.sold: return Loc.t("마당에서 하나만 캐 와 봐. 첫 거래는 내가 맡지!")
			return Loc.t("오늘은 뭘 찾아냈나? 저울은 늘 준비돼 있어.")
		1:
			if g.forge.ranks[g.equipped]>=5: return Loc.t("이 빛깔 좀 봐! 더 손댈 데가 없는 명작이야.")
			if g.drill or g.steel: return Loc.t("날이 좀 무뎌졌네. K로 다음 강화 재료를 확인해 봐.")
			if g.cash<g.social.price(1,g.PRICES.steel): return Loc.t("강철 곡괭이까지 %d원 남았어. 구리부터 모아 봐!") % (g.social.price(1,g.PRICES.steel)-g.cash)
			return Loc.t("손에 딱 맞게 손봐 뒀어. 삽은 가볍고 드릴은 빨라!")
		2:
			if g.stamina<30: return Loc.t("어머, 얼굴이 창백해요! 빵을 챙겨 B로 드세요.")
			if g.village.daylight<0.4: return Loc.t("밤에도 화덕은 따뜻해요. 한 조각 챙겨 가실래요?")
			return Loc.t("방금 구운 빵이에요! B로 먹으면 기운이 날 거예요.")
		3:
			if g.rewarded: return Loc.t("태양 드릴은 잘 돌아가나? 더 깊은 곳의 기록이 궁금해.")
			if g.solved: return Loc.t("초침 소리가 들려! 약속한 태양 드릴을 받아 가게.")
			if g.discovered.has(6): return Loc.t("황동 열쇠에 새겨진 숫자… %dm의 시계와 관련 있겠군.") % g.expedition.depth(1)
			return Loc.t("%dm에서 이상한 빛을 봤네. Q로 내 기록을 읽어 보게.") % g.expedition.depth(0)
		4:
			return Loc.t("원하는 깊이까지 직접 파세요. 역을 설치하면 제가 데리러 갈게요.")
	return ""

static func aside(g,i):
	if g.social.chapters[i]>0: return g.social.STORIES[i][g.social.chapters[i]-1][3]
	if i==0 and not g.guide.sold: return Loc.t("첫 판매 뒤엔 오른쪽 철물점! 강철 곡괭이는 %d원이야.") % g.social.price(1,g.PRICES.steel)
	if i==1 and g.workshop.freight>0: return Loc.t("창고에 강화 재료가 있으면 K에서 바로 꺼낼 수 있어.")
	if i==2 and g.bread>0: return Loc.t("빵은 %d개 챙기셨네요. 한 개에 체력 60이 돌아와요.") % g.bread
	if i==3 and g.progress.record>=300: return Loc.t("%dm 호숫가에서 쉬어 보게. 물에 닿으면 기운이 돌아와.") % g.expedition.depth(7)
	if i==4 and g.express: return Loc.t("급행은 가장 깊은 귀환 지점도 잊지 않아요.")
	return STORIES[i]
