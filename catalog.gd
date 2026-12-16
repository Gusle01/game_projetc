extends RefCounted

# IDs are persisted in inventories and journals. Append new entries at the end.
const NAMES = [
	"구리","옛 동전","수정","금괴","비취","자수정","황동 열쇠","태양 나침반",
	"무연탄","철광석","은광석","황철석","광부의 회중시계","별빛 사파이어",
	"이끼돌","야광 포자","호박석","옥빛 씨앗","달빛 난초","숲의 심장",
	"조개 화석","상어 이빨","삼엽충","암모나이트","공룡 알","용의 눈",
	"마지막 열차표","정글 왕관","시조새 골격","봉인된 유물","청동 거울","왕실 인장","별의 파편"
]
const VALUES = [35,65,110,300,180,260,750,1500,90,135,210,340,620,1500,135,165,280,420,850,2200,190,230,360,520,1100,3100,1800,2800,4500,100,300,950,3500]
const TIERS = [0,0,1,2,1,1,2,3,0,0,1,1,2,3,0,0,1,1,2,3,0,0,1,1,2,3,2,3,3,1,1,2,3]
const LABELS = ["일반","희귀","영웅","전설"]
const TINTS = ["d4e5e9","67cbff","e1a3ff","ffd066"]
const SEALED = 29
const CHESTS = [6,7,26,27,28]
const COLORS = [
	"e98956","ffbd52","68e2fa","ffdd52","63ffcc","df9bff","ffbf6c","ffe899",
	"727987","cb9278","deeef7","ffd657","ffa864","5a96ff",
	"93bc64","71ffd2","ff9d52","46ebb0","eea6ff","eaff63",
	"ffdfa6","e7eef9","9dc1bf","ffa88f","fff1c5","ff6650",
	"ffa940","ffdc48","ffeeac","85c9ff","e4a268","cb81ff","ffffa5"
]

static func hint(i):
	if i<8: return ["흙 속","흙 속","암석 사이","희귀 광맥","19m 아래","33m 아래","26m 상자","42m 상자"][i]
	if i<14: return "폐광층 · 49~99m"
	if i<20: return "정글층 · 100~149m"
	if i<26: return "화석층 · 150~200m"
	if i<29: return ["72m 상자","126m 상자","184m 상자"][i-26]
	return "49m 아래" if i==SEALED else "매입소에서 유물 감정"
