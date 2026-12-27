extends RefCounted

# All distances are measured along the track, not along its end-to-end chord.
const GRADE = 0.55
const STEP = 0.28
var points = PackedVector3Array()
var distances = PackedFloat32Array()
var length = 0.0
var grade = 0.0
var valid = true
var supports = PackedFloat32Array()

func plan(a,b,via=null):
	var control = (a+b)*0.5 if via==null else via*2.0-(a+b)*0.5
	var chord = b-a
	var span = Vector2(chord.x,chord.z).length()
	if span<2.0 or span>16.0: valid = false
	var n = clampi(ceili((a.distance_to(control)+control.distance_to(b))/STEP),2,128)
	if n%2: n += 1
	var last = Vector3.ZERO
	for i in range(n+1):
		var u = float(i)/n
		var pos = a.lerp(control,u).lerp(control.lerp(b,u),u)
		points.append(pos)
		if i==0: continue
		var delta = pos-points[i-1]
		var flat = Vector3(delta.x,0,delta.z)
		if flat.length()<0.025 or flat.dot(chord)<=0: valid = false
		if i>1 and last.angle_to(flat)>0.5*(last.length()+flat.length())/1.25: valid = false
		last = flat
	measure()

func measure():
	length = 0.0
	grade = 0.0
	distances.clear()
	distances.append(0)
	for i in range(1,points.size()):
		var delta = points[i]-points[i-1]
		length += delta.length()
		distances.append(length)
		grade = maxf(grade,absf(delta.y)/maxf(0.001,Vector2(delta.x,delta.z).length()))
	if length<1.999 or length>16.001 or grade>GRADE+0.001: valid = false

func position_at(d):
	var j = clampi(distances.bsearch(d),1,points.size()-1)
	return points[j-1].lerp(points[j],clampf((d-distances[j-1])/maxf(0.0001,distances[j]-distances[j-1]),0,1))

func tangent(d):
	return (position_at(d+0.32)-position_at(d-0.32)).normalized()

func frame(d):
	var p = position_at(d)
	return Transform3D(Basis.looking_at(tangent(d),Vector3.UP),p)

func touches(area):
	for i in range(1,points.size()):
		if area.intersects_segment(points[i-1],points[i])!=null: return true
	return false

func compatible(other):
	# Only allow transverse crossings with space for a complete cart to pass
	# on either side. Track ends must never become a parked obstruction.
	var crossing = null
	var close = false
	for i in range(1,points.size()):
		var a = points[i-1]
		var b = points[i]
		for j in range(1,other.points.size()):
			var c = other.points[j-1]
			var d = other.points[j]
			if a.distance_squared_to(c)>4.85: continue
			var pair = Geometry3D.get_closest_points_between_segments(a,b,c,d)
			if pair[0].distance_to(pair[1])>1.32: continue
			if absf(pair[0].y-pair[1].y)>1.2: continue
			if absf((a-b).normalized().dot((c-d).normalized()))>0.68: return false
			close = true
			var hit = Geometry2D.segment_intersects_segment(Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z),Vector2(d.x,d.z))
			if hit!=null:
				if absf(pair[0].y-pair[1].y)>0.11: return false
				if crossing!=null and crossing.distance_to(pair[0])>0.2: return false
				crossing = pair[0]
	if close and crossing==null: return false
	if crossing!=null:
		for end in [points[0],points[-1],other.points[0],other.points[-1]]:
			if end.distance_to(crossing)<1.75: return false
	return true

# Share the exact first part of the main track. Only the rail after the
# turnout is built again, with its initial tangent matching the main line.
func diverge(main,end):
	var cut = roundi((main.points.size()-1)*0.36)
	var p = main.points[cut]
	var forward = main.tangent(main.distances[cut])
	var delta = end-p
	var ahead = forward.dot(delta)
	var lateral = absf(main.frame(main.length).basis.x.dot(end-main.points[-1]))
	if ahead<1.7 or lateral<1.35 or end.distance_to(main.points[-1])<2.0:
		valid = false
		return cut
	var control = p+forward*minf(ahead*0.63,delta.length()*0.54)
	var n = clampi(ceili((p.distance_to(control)+control.distance_to(end))/STEP),4,100)
	points = main.points.slice(0,cut+1)
	var prev = forward
	for i in range(1,n+1):
		var t = float(i)/n
		var next = p.lerp(control,t).lerp(control.lerp(end,t),t)
		var step = next-points[-1]
		if step.length()<0.02 or prev.angle_to(step)>step.length()/1.20: valid = false
		points.append(next)
		prev = step
	measure()
	# The two exits must split once and may not rejoin farther on.
	var clear = false
	for i in range(cut+1,points.size()):
		var gap = INF
		for j in range(1,main.points.size()):
			gap = minf(gap,points[i].distance_to(Geometry3D.get_closest_point_to_segment(points[i],main.points[j-1],main.points[j])))
		if clear and gap<1.32: valid = false
		if gap>1.35: clear = true
	if not clear: valid = false
	return cut
