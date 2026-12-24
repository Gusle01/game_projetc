extends RefCounted

const Loc = preload("res://locales.gd")

# IDs are persisted in inventories and journals. Append new entries at the end.
const _NAMES = [
	"구리","옛 동전","수정","금괴","비취","자수정","황동 열쇠","태양 나침반",
	"무연탄","철광석","은광석","황철석","광부의 회중시계","별빛 사파이어",
	"이끼돌","야광 포자","호박석","옥빛 씨앗","달빛 난초","숲의 심장",
	"조개 화석","상어 이빨","삼엽충","암모나이트","공룡 알","용의 눈",
	"마지막 열차표","정글 왕관","시조새 골격","봉인된 유물","청동 거울","왕실 인장","별의 파편",
	"청금석","울림 수정","극광석","현무암","화염석","태양석","별의 소리굽쇠","지열 코어",
	"월광석","심해 진주","흑요석","홍련석","고대 합금","성운 수정","물결 귀걸이","불꽃 팔찌","왕의 반지",
	"니켈 광석","티타늄 광석","텅스텐 광석","다이아몬드"
]
static var NAMES:
	get: return Loc.group("catalog.NAMES", _NAMES)

const VALUES = [50,60,90,225,180,260,750,1500,90,135,210,340,620,1500,135,165,280,420,850,2200,190,230,360,520,1100,3100,1800,2800,4500,100,300,950,3500,240,390,980,270,480,1250,5300,6600,510,1580,650,1850,820,2250,7200,8400,9800,240,440,750,1750]
const TIERS = [0,0,1,2,1,1,2,3,0,0,1,1,2,3,0,0,1,1,2,3,0,0,1,1,2,3,2,3,3,1,1,2,3,1,2,3,1,2,3,3,3,1,2,1,2,1,2,3,3,3,1,1,2,3]
const _LABELS = ["일반","희귀","영웅","전설"]
static var LABELS:
	get: return Loc.group("catalog.LABELS", _LABELS)

const TINTS = ["d4e5e9","67cbff","e1a3ff","ffd066"]
const SEALED = 29
const CHESTS = [6,7,26,27,28,39,40,47,48,49]
const COLORS = [
	"e98956","ffbd52","68e2fa","ffdd52","63ffcc","df9bff","ffbf6c","ffe899",
	"727987","cb9278","deeef7","ffd657","ffa864","5a96ff",
	"93bc64","71ffd2","ff9d52","46ebb0","eea6ff","eaff63",
	"ffdfa6","e7eef9","9dc1bf","ffa88f","fff1c5","ff6650",
	"ffa940","ffdc48","ffeeac","85c9ff","e4a268","cb81ff","ffffa5",
	"548cff","65f6ff","be94ff","858394","ff8347","ffcf57","92fbff","ff963b",
	"7af5ff","ffdfef","855cb9","ff6b43","ffb552","8effc4","64dfff","ff8254","ffe471",
	"98b88a","92a8ca","b39779","95edff"
]

const NICKEL = 50
const TITANIUM = 51
const TUNGSTEN = 52
const DIAMOND = 53
const BANDS = [[55,99],[110,190],[207,290],[314,420]]

static func hint(i,expedition=null):
	if i>=NICKEL:
		var band = BANDS[i-NICKEL]
		return "%d–%d m"%band
	if i in CHESTS:
		if expedition==null: return Loc.t("보물상자 열기")
		return Loc.t("%dm 상자") % expedition.depth(CHESTS.find(i))
	if i<6: return [Loc.t("흙 속"),Loc.t("흙 속"),Loc.t("암석 사이"),Loc.t("희귀 광맥"),Loc.t("19m 아래"),Loc.t("33m 아래")][i]
	if i<14: return Loc.t("폐광층 · 49~99m")
	if i<20: return Loc.t("정글층 · 100~149m")
	if i<26: return Loc.t("화석층 · 150~200m")
	if i>=41: return [Loc.t("호수층 · 301~369m"),Loc.t("용암층 · 370~439m"),Loc.t("유적층 · 440~500m")][(i-41)/2]
	if i>=33: return Loc.t("수정층 · 201~250m") if i<36 else Loc.t("지열층 · 251~300m")
	return Loc.t("49m 아래") if i==SEALED else Loc.t("매입소에서 유물 감정")
