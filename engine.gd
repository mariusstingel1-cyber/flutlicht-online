extends RefCounted

# One coordinate system for the team board, passing decisions and the replay.
static func formation(counts):
	var places=[Vector2(11,47)]
	for line in 3:
		var n=counts[line]
		for row in n:
			var lane=(row+0.5)/float(n)
			var wide=absf(lane-0.5)*2
			var x=[29+wide*7,68-wide*5,115-wide*9][line]
			places.append(Vector2(x,10+lane*76))
	return places

var teams=[]
var home_coords=[]
var logbook=[]
var coords=[]
var league
var usage={}
var trace=[]
var seconds=0.0
var result={}
var expected=[0.0,0.0]
var shots=[0,0]
var passes=[0,0]
var scores=[0,0]
var control=[0.0,0.0]
var strengths=[]
var advantage=[0,0]
var starter=-1
var possession=0
var detail=false

func pos(side,i):
	return coords[side*11+i]

# Move into space while the pass is travelling. A pass has one fixed
# departure point and one fixed reception point, even when both teams move.
func step_positions(side,who,to,kind,goal,wide):
	var next=coords.duplicate()
	var dir=1 if side==0 else -1
	var aim=home_coords[to] if to>=0 else Vector2(155 if side==0 else 5,47)
	var ball_x=(aim.x-80)*dir
	var wing=aim.y-47
	var shot=kind=="Schuss"
	var finish_y=(42 if (shots[side]+who+league.s.week)%2==0 else 52)
	if wide: finish_y=32 if finish_y<47 else 62
	for id in 22:
		var j=id%11
		var own=id/11==side
		var base=home_coords[id]
		var point=base
		if j==0:
			point.y+=clampf(wing*0.18,-5,5)
			if not own and shot:
				point.x+=dir*2.7
				point.y=lerpf(47.0,float(finish_y),0.32 if goal or wide else 1.0)
		else:
			var line=league.position(teams[id/11],j)
			var advance=clampf(ball_x*0.25+3,-8,14)
			if own: advance+=3 if teams[side].tac==0 else 0
			point.x+=dir*advance
			point.y+=wing*(0.16 if own else 0.23)
			var lane=((id*7+possession*3+passes[side])%11)-5
			if own:
				point.y+=lane*0.75
				if id==to:
					point.x+=dir*(7+possession%5 if line==3 else 2)
					point.y-=wing*0.19
				if line==3 and ball_x>14: point.y=lerpf(point.y,47.0,0.32)
			else:
				var pressing=teams[1-side].tac==0
				var radius=30 if pressing else 23
				if line==1 and ball_x>14 and not shot:
					var d=teams[1-side].squad[j]
					var run=teams[side].squad[to%11]
					var quality=teams[side].squad[who%11].skill[1] if who>=0 else 60
					var skill_gap=d.skill[0]-(run.skill[3]+quality)*0.5
					var mark=clampf(0.30+skill_gap*0.009+(0.10 if pressing else 0.0),0.08,0.72)
					if absf(point.y-aim.y)<11:
						point=point.lerp(aim+Vector2(dir*12,-wing*0.25),mark)
					else: point.x-=dir*5
				elif point.distance_to(aim)<radius:
					point=point.lerp(aim+Vector2(dir*6,0),0.40)
				point.y-=lane*0.45
			point.x=clampf(point.x,17,143)
			point.y=clampf(point.y,12,86)
			point=coords[id].move_toward(point,17.0 if id==to and line==3 else 11.0)
		next[id]=point
	for iteration in 2:
		for i in 22:
			if i%11==0: continue
			for j in range(i):
				var gap=next[i]-next[j]
				if gap.length_squared()>=79: continue
				var distance=gap.length()
				var push=gap.normalized()*(9.0-distance) if distance>0.01 else Vector2(0,4)
				next[i]=(next[i]+push*0.55).clamp(Vector2(15,11),Vector2(145,86))
				if j%11!=0: next[j]=(next[j]-push*0.45).clamp(Vector2(15,11),Vector2(145,86))
	return [next,Vector2(155 if side==0 else 5,finish_y)]

func add_action(kind,who,to,side,goal=false,wide=false):
	var from=coords[who] if who>=0 else Vector2(80,47)
	var move=step_positions(side,who,to,kind,goal,wide)
	var next=move[0]
	var dest=next[to] if to>=0 else move[1]
	var d=from.distance_to(dest)
	var duration=0.28+minf(d/106.0,0.64)
	if kind=="Schuss": duration+=0.19
	if goal: duration+=0.57
	control[side]+=duration
	if detail:
		trace.append({"kind":kind,"owner":who,"receiver":to,"side":side,"from":from,"dest":dest,"start":seconds,"duration":duration,"goal":goal,"wide":wide,"begin":PackedVector2Array(coords),"end":PackedVector2Array(next)})
	coords=next
	seconds+=duration
	return [from,dest]

func actor(side,role,index):
	var choices=[]
	for j in 11:
		if league.position(teams[side],j)==role: choices.append(j)
	return choices[index%choices.size()]

func receiver(side,source,desired,turn,visited):
	var t=teams[side]
	var best=-100000.0
	var choice=-1
	var dir=1 if side==0 else -1
	var origin=pos(side,source)
	var lane=18+((turn*17+source*7+t.id*13+league.s.week*11)%59)
	for j in range(1,11):
		if j==source or j in visited: continue
		var point=pos(side,j)
		var dist=origin.distance_to(point)
		var role=league.position(t,j)
		var space=100.0
		for rival in range(1,11):
			var marker=pos(1-side,rival)
			var closest=Geometry2D.get_closest_point_to_segment(marker,origin,point)
			space=minf(space,marker.distance_to(closest))
		var p=t.squad[j]
		var score=0.32*league.position_score(p,role)+0.34*p.skill[3]+minf(12,space)*1.8
		score-=0.47*absf(lane-point.y)+0.22*absf(dist-34)
		score-=usage.get([side,source,j],0)*18
		score+=0.10*(point.x-origin.x)*dir
		if role==desired: score+=42
		if score>best:
			best=score
			choice=j
	usage[[side,source,choice]]=usage.get([side,source,choice],0)+1
	return choice

static func shot_value(aim,strength):
	return clampf(aim-(strength-70)*0.0058,0.01,0.95)

static func minimum_keeper(aim,threshold):
	for skill in range(1,100):
		if shot_value(aim,skill)<threshold: return skill
	return 100

func run_attack(side,turn,shot):
	var t=teams[side]
	var opp=teams[1-side]
	possession=turn
	var carrier=starter
	if carrier<0:
		carrier=actor(side,2,turn+side)
		add_action("Anstoß",-1,side*11+carrier,side)
	var visited=[carrier]
	var path=[]
	var style=(turn+league.s.week+t.id*2+carrier+t.tac)%5
	if carrier==0: path.append(1)
	if style==0 and carrier!=0: path.append(1)
	path.append(2)
	if t.tac==1 or style in [1,4]: path.append(2)
	if shot or style in [1,3]: path.append(3)
	if shot and style==2 and league.FORMS[t.shape][2]>1: path.append(3)
	var provider=carrier
	for step in path:
		var target=receiver(side,carrier,step,turn+visited.size(),visited)
		if target<0: break
		var wide=absf(pos(side,carrier).y-47)>20
		var kind="Flanke" if wide and step==3 else "Pass"
		add_action(kind,side*11+carrier,side*11+target,side)
		passes[side]+=1
		provider=carrier
		carrier=target
		visited.append(carrier)
	if not shot:
		var nearest=-1
		var distance=999.0
		for j in range(1,11):
			var d=pos(side,carrier).distance_to(pos(1-side,j))-0.11*opp.squad[j].skill[0]
			if d<distance:
				distance=d
				nearest=j
		add_action("Ballgewinn",side*11+carrier,(1-side)*11+nearest,side)
		starter=nearest
		return
	var striker=t.squad[carrier]
	var supplier=t.squad[provider]
	var keeper=opp.squad[0]
	var source=pos(side,carrier)
	var nearest=1000.0
	var marker=-1
	for j in range(1,11):
		var gap=source.distance_to(pos(1-side,j))
		if gap<nearest:
			nearest=gap
			marker=j
	var goal_center=Vector2(153 if side==0 else 7,47)
	var distance=source.distance_to(goal_center)*0.71
	var gap_m=nearest*0.71
	var angle=absf(source.y-47)
	var pressure=clampf((12-gap_m)/7.0,0.0,1.0)
	var attacking=strengths[side]
	var defending=strengths[1-side]
	var edge=attacking[2]-defending[0]+advantage[side]+(1.7 if side==0 else 0.0)
	var setup=0.14*(supplier.skill[1]-62)+0.08*(supplier.skill[5]-55)
	var cross=absf(pos(side,provider).y-47)>20
	if cross: setup+=0.17*(supplier.skill[4]-55)
	var finish=0.45*(striker.skill[2]-70)+0.13*(striker.skill[3]-55)
	var angle_cost=angle*0.003
	var open_space=0.085-0.165*pressure
	var range_effect=clampf((21-distance)*0.008,-0.13,0.12)
	var role_cost=0.0 if striker.role==3 else 0.09
	var quality=clampf(0.254+0.010*(edge+setup)+open_space+range_effect-angle_cost-role_cost,0.025,0.83)
	var aim=clampf(quality+0.013*finish,0.02,0.92)
	var keeper_skill=league.position_score(keeper,0)
	var adjusted=shot_value(aim,keeper_skill)
	# Deterministic placement sequence. Each chance is resolved by its own
	# finish and save comparison. No carry-over from earlier attempts.
	var pattern=(shots[side]*3+int(angle/7)+int(distance/5)+t.tac+league.s.week)%8
	var threshold=[0.07,0.19,0.31,0.43,0.56,0.69,0.81,0.94][pattern]
	var wide=threshold>clampf(0.84+(striker.skill[2]-70)*0.005-angle*0.003-0.09*pressure,0.65,0.96)
	var goal=not wide and adjusted>=threshold
	expected[side]+=quality
	shots[side]+=1
	var target=-1 if goal or wide else (1-side)*11
	var def_spot=pos(1-side,marker)
	var pass_from=trace.back().from if detail and trace.size()>0 else source
	var flight=add_action("Schuss",side*11+carrier,target,side,goal,wide)
	var moment=seconds-(0.68 if goal else 0.11)
	var record={"side":side,"time":moment,"goal":goal,"wide":wide,"name":striker.name,"role":striker.role,"provider":supplier.name,"keeper":keeper.name,"keeper_skill":keeper_skill,"marker":opp.squad[marker].name,"defender":opp.squad[marker].skill[0],"distance":distance,"space":gap_m,"angle":angle,"pressure":pressure,"xg":quality,"aim":aim,"adjusted":adjusted,"threshold":threshold,"skill":striker.skill[2],"spot":source,"def_spot":def_spot,"pass_from":pass_from,"cross":cross,"dest":flight[1]}
	logbook.append(record)
	if goal:
		scores[side]+=1
		result.events.append([0,t.id,striker.name,moment])
		starter=-1
	else: starter=0

func simulate(l,a,b):
	league=l
	teams=[a,b]
	result={"a":a.id,"b":b.id,"events":[],"plays":[]}
	detail=a.boss!="" or b.boss!=""
	for j in 2:
		var t=teams[j]
		var arr=formation(l.FORMS[t.shape])
		for p in arr:
			coords.append(p if j==0 else Vector2(160-p.x,94-p.y))
		strengths.append([l.rating(t,0),l.rating(t,1),l.rating(t,2)])
		if (t.tac+1)%3==teams[1-j].tac:
			advantage[j]=5
			advantage[1-j]=-5
	home_coords=coords.duplicate()
	var center=[l.has_center(a),l.has_center(b)]
	for side in 2:
		if not center[side]: strengths[side][2]-=6
	var mid=strengths[0][1]-strengths[1][1]+advantage[0]*0.55
	var targets=[]
	for side in 2:
		var flow=mid if side==0 else -mid
		var edge=strengths[side][2]-strengths[1-side][0]
		var n=roundi(5.2+0.145*flow+0.065*edge+(0.47 if side==0 else 0.0))
		targets.append(clampi(n-(0 if center[side] else 1),2,8))
	var opening=(a.id+b.id+l.s.week)%2
	for turn in 16:
		var side=(opening+turn)%2
		var attempt=turn/2
		# Distribute shots and turnovers across both halves, with no fixed route.
		var offset=(teams[side].id*3+l.s.week+teams[side].tac)%8
		var shot=(attempt*5+offset)%8<targets[side]
		run_attack(side,turn,shot)
	for act in trace:
		act.start/=seconds
		act.duration/=seconds
	for item in logbook:
		item.time=ceili(item.time*90.0/seconds)
	for e in result.events:
		e[3]=90.0*e[3]/seconds
		e[0]=ceili(e[3])
	result.runtime=seconds
	result.plays=trace
	result.x=scores[0]
	result.y=scores[1]
	var share=roundi(100.0*control[0]/seconds)
	result.analysis={"plans":[a.tac,b.tac],"log":logbook,"center":center,"chem":[l.chemistry(a),l.chemistry(b)],"morale":[l.morale(a),l.morale(b)],"keeper_ids":[a.squad[0].uid,b.squad[0].uid],"keepers":[a.squad[0].name,b.squad[0].name],"shots":shots,"passes":passes,"possession":[share,100-share],"xg":expected,"ratings":strengths,"tactics":advantage,"shapes":[a.shape,b.shape]}
	return result
