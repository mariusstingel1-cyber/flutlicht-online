extends Control

var grass
var ball_image
var kits=[]
var teams=[]
var actions=[]
var slots=[]
var game_time=42.0
var agents=[]
var runners=[]
var ball_pos=Vector2.ZERO
var trail=Vector2.ZERO
var segment=0
var action_text=""
var color_side=0
var active=-1
var target=-1
var frame_index=0
var celebrate=false
var open_play=true

func setup(l,g,grass_tex,ball_tex,colors):
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	grass=grass_tex
	ball_image=ball_tex
	teams=[l.s.teams[g.a],l.s.teams[g.b]]
	actions=g.plays
	game_time=g.runtime
	var art=preload("res://art.gd").new()
	for c in [colors[0],colors[1],Color("ffbb32"),Color("c68eff")]:
		kits.append([art.runner(c,false),art.runner(c,true)])
	for side in 2:
		var positions=preload("res://engine.gd").formation(l.FORMS[teams[side].shape])
		for p in positions:
			slots.append(p if side==0 else Vector2(160-p.x,94-p.y))
	seek(0)

func who(id):
	if id<0: return ""
	return teams[id/11].squad[id%11].name.split(" ",false,1)[-1]

func seek(progress):
	var time=clampf(progress,0,0.999999)
	while segment+1<actions.size() and time>=actions[segment+1].start: segment+=1
	while segment>0 and time<actions[segment].start: segment-=1
	var act=actions[segment]
	active=act.owner
	target=act.receiver
	color_side=act.side
	var local=(time-act.start)*game_time
	var duration=act.duration*game_time
	var hold=0.11 if act.kind=="Schuss" else 0.06
	var end=duration-(0.68 if act.goal else hold)
	var u=clampf((local-0.13)/(end-0.13),0,1)
	ball_pos=act.from.lerp(act.dest,u)
	trail=(ball_pos-act.from).limit_length(5.0) if u>0 and u<1 else Vector2.ZERO
	celebrate=act.goal and u>=1.0
	open_play=u>0 and u<1.0
	agents=[]
	runners=[]
	for i in 22:
		var start=act.begin[i]
		var finish=act.end[i]
		var step=smoothstep(0.0,end,local)
		if i==active: step=smoothstep(0.13,end,local)
		var body=start.lerp(finish,step)
		agents.append(body+Vector2(-2.2 if i<11 else 2.2,-0.5))
		runners.append(start.distance_to(finish)>1 and local<end)
	frame_index=int(time*game_time*8)%2
	if celebrate:
		action_text="TOR!   "+who(active)
	elif act.kind=="Schuss":
		if u>=1 and act.wide: action_text="Vorbei   ·   "+who(active)
		elif u>=1:
			color_side=1-color_side
			action_text="Gehalten   ·   "+who(target)
		else: action_text="Schuss   ·   "+who(active)
	elif act.kind=="Ballgewinn":
		color_side=1-color_side
		action_text="Ballgewinn   ·   "+who(target)
	elif active==-1: action_text="Anstoß   ·   "+who(target)
	else: action_text="%s   ·   %s  ›  %s" % [act.kind,who(active),who(target)]
	queue_redraw()

func _draw():
	if agents.is_empty(): return
	var scale_factor=size/Vector2(160,94)
	draw_texture_rect(grass,Rect2(Vector2.ZERO,size),false)
	var unit=size.x/160.0
	var order=range(22)
	order.sort_custom(func(a,b):return agents[a].y<agents[b].y)
	for id in order:
		var at=(agents[id]*scale_factor).round()
		var kit=id/11+(2 if id%11==0 else 0)
		var texture=kits[kit][frame_index if runners[id] or (open_play and id==active) else 0]
		var w=roundf(unit*7.9)
		var h=roundf(unit*10.2)
		draw_rect(Rect2(at+Vector2(-w*0.49,-unit),Vector2(w,unit*1.7)),Color("00233188"))
		if id==active or id==target:
			draw_rect(Rect2(at+Vector2(-w*0.5,unit*0.9),Vector2(w,unit*0.85)),Color("ffcf54") if id==active else Color.WHITE)
		draw_texture_rect(texture,Rect2(at+Vector2(-w*0.5,-h),Vector2(w,h)),false)
	var ball_at=ball_pos*scale_factor
	if trail.length()>3:
		draw_line(ball_at-trail*scale_factor,ball_at,Color("ffffdb9f"),unit*1.05)
	var d=roundf(unit*4.6)
	draw_texture_rect(ball_image,Rect2((ball_at-Vector2(d,d)*0.5).round(),Vector2(d,d)),false)
