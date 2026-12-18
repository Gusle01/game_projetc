extends RefCounted

# Depths are measured at the floor. Leave solid rock between rooms, including
# the tallest (7-cell) vaults and the protected foundations below them.
const CAVES = [[61,65],[75,79],[95,99],[140,146],[184,194],[224,230],[275,285],[325,341],[400,414],[469,486]]
const TREASURE = [[30,35],[152,156],[200,204],[210,214],[301,313],[421,437]]
const HAZARDS = [[105,109],[129,132],[171,175],[236,239],[255,264],[349,367],[377,389],[445,457]]
const LANDMARKS = [[42,49],[85,87],[115,118]]
const POCKETS = [[123,125],[162,165],[245,248]]
var data = {}

func roll(world_seed):
	var rng = RandomNumberGenerator.new()
	rng.seed = world_seed ^ 0x29E17
	data = {"caves":[],"events":[]}
	data.capsule = Vector3i(rng.randi_range(-4,4),-rng.randi_range(23,27),rng.randi_range(-4,4))
	for band in CAVES:
		# A full chamber spans 11 of the mine's 13 cells.
		data.caves.append(Vector3i(rng.randi_range(-1,1),1-rng.randi_range(band[0],band[1]),rng.randi_range(-1,1)))
	for depth in [52,61,82,94,105,115,138,151,163,194]:
		data.events.append(depth+rng.randi_range(-3,3))

# Small rooms can face either side of the main shaft. Keep their walls,
# doors and ore seams reachable within the excavatable -6..6 square.
func candidates(band,half_width=2):
	var result = []
	for depth in range(band[0],band[1]+1):
		for side in [-1,1]:
			for x in range(half_width+1,7-half_width):
				for z in range(-3,5):
					result.append(Vector3i(side*x,1-depth,z))
	return result

func capsule_depth():
	return 8 if data.is_empty() else -data.capsule.y

func found_capsule(hit,removed):
	if data.is_empty(): return hit.y<=-8
	return data.capsule in removed

func capsule_hint(player):
	if data.is_empty(): return ""
	var diff = player.to_local(Vector3(data.capsule))
	if absf(diff.y)>4.5: return ""
	var direction = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(diff.x,-diff.z)/(PI/4)),8)]
	if Vector2(diff.x,diff.z).length()<1.2: direction = "▲" if diff.y>0 else "▼"
	return "%s   %s   %.1fm" % [direction,preload("res://locales.gd").t("타임캡슐"),diff.length()]
