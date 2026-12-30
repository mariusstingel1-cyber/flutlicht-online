extends Control

const Art=preload("res://art.gd")
const League=preload("res://league.gd")
const INK=Color("0a1226")
const PANEL=Color("152440")
const ROW=Color("1c3050")
const LIGHT=Color("2a4368")
const WHITE=Color("f6f7ff")
const MUTED=Color("b1c6e1")
const MINT=Color("4bebb0")
const GOLD=Color("ffcf54")
const RED=Color("ff8797")
const BLUE=Color("6ecfff")
const BORDER=Color("375279")
const CENTER=HORIZONTAL_ALIGNMENT_CENTER
const LEFT=HORIZONTAL_ALIGNMENT_LEFT
const RIGHT=HORIZONTAL_ALIGNMENT_RIGHT

var art=Art.new()
var icons={}
var star_images=[]
var league=League.new()
var bg
var logo
var ball
var pitch
var players=[]
var ui
var screen=""
var count=2
var clubs=8
var picks=[]
var names=[]
var name_box
var pick_page=0
var count_box
var roster=-1
var skills=[]
var market=false
var draft
var custom_name=""
var custom_id=0
var custom_tint=0
var custom_symbol=0
var focus=-1
var team_note=""
var full_roster=false
var show_skills=false
var full_table=false
var market_page=0
var training_page=0
var review={}
var return_analysis=Callable()
var deal_entry={}
var reply=""
var bid=0
var counter=0
var salary=0
var record_type=0
var role=1
var slot=1
var offer=1
var rank_page=0
var return_to=Callable()
var page=0
var selected_game=0
var minute=0
var elapsed=0.0
const MATCH_TIME=42.0
var human_games=[]
var cpu_games=[]
var live_page=0
var views=[]
var ticker
var ticker_event
var match_clock
var timer_left=0.0
var menu_ball
var clock=0.0
var test_mode=false
var bold=FontVariation.new()

func _ready():
	get_window().title="Flutlicht 5.1  ·  Fußballmanager"
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=0.7
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for id in ["train","team","trade","finance","tactic","table","check","light","castle"]:
		icons[id]=art.icon(id)
	for i in 3: star_images.append(art.star(i))
	bg=art.stadium()
	logo=art.logo()
	ball=art.ball()
	pitch=art.pitch()
	players=[art.player(league.color(0),false),art.player(league.color(1),true)]
	test_mode="--test-league" in OS.get_cmdline_user_args()
	if test_mode: league.save_path="user://flutlicht_tests.save"
	league.restore()
	menu()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F11:
			var win=get_window()
			win.mode=Window.MODE_FULLSCREEN if win.mode!=Window.MODE_FULLSCREEN else Window.MODE_WINDOWED
		if event.keycode==KEY_ESCAPE:
			match screen:
				"rules","table","confirm": return_to.call()
				"team","market","training","sponsors","tactics","office","history": hub()
				"listed": show_market()
				"create": pick()
				"analysis": return_analysis.call()
				"talk": show_market()
				"stadium","success": hub()
				"records":
					if record_type==2: hub()
					else: stadium()
				"pick": back_pick()
				"more": hub()
				"setup": menu()
				"hub","pass","results","kick": menu()
				"live": show_outcome()

func put(node,x,y,w,h,parent=null):
	if parent==null: parent=ui
	parent.add_child(node)
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
	return node

func rect(x,y,w,h,color,parent=null):
	var r=ColorRect.new()
	r.color=color
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return put(r,x,y,w,h,parent)

func pic(tex,x,y,w,h,parent=null):
	var node=TextureRect.new()
	node.texture=tex
	node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return put(node,x,y,w,h,parent)

func label(value,x,y,w,h,fs=18,color=WHITE,align=LEFT,heavy=false,parent=null):
	var node=Label.new()
	node.text=str(value)
	node.horizontal_alignment=align
	node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.add_theme_color_override("font_color",color)
	node.add_theme_font_size_override("font_size",fs)
	if heavy: node.add_theme_font_override("font",bold)
	node.clip_text=true
	node.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return put(node,x,y,w,h,parent)

func style(color,depth=0,edge=null):
	var b=StyleBoxFlat.new()
	b.bg_color=color
	b.border_width_bottom=depth
	b.border_color=color.darkened(0.35)
	if edge!=null:
		b.set_border_width_all(2)
		b.border_color=edge
	return b

func button(title,x,y,w,h,action,fill=LIGHT,fg=WHITE,fs=18,enabled=true,depth=4):
	var b=Button.new()
	b.text=title
	b.flat=false
	b.focus_mode=Control.FOCUS_NONE
	b.disabled=not enabled
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	b.add_theme_stylebox_override("normal",style(fill,depth))
	b.add_theme_stylebox_override("hover",style(fill.lightened(0.14),depth))
	b.add_theme_stylebox_override("pressed",style(fill.darkened(0.1),0))
	b.add_theme_stylebox_override("disabled",style(fill.darkened(0.42),depth))
	for key in ["font_color","font_pressed_color","font_hover_color","font_focus_color"]:
		b.add_theme_color_override(key,fg)
	b.add_theme_color_override("font_disabled_color",MUTED.darkened(0.25))
	b.add_theme_font_size_override("font_size",fs)
	b.add_theme_font_override("font",bold)
	if enabled: b.pressed.connect(action)
	return put(b,x,y,w,h)

func field(x,y,w,h,placeholder,initial,limit,center=false):
	var b=LineEdit.new()
	b.placeholder_text=placeholder
	b.text=initial
	b.max_length=limit
	b.alignment=CENTER if center else LEFT
	b.add_theme_font_size_override("font_size",24 if center else 20)
	b.add_theme_color_override("font_color",WHITE)
	b.add_theme_color_override("font_placeholder_color",MUTED)
	var normal=style(INK,0,BORDER)
	normal.content_margin_left=12
	var focus=style(INK,0,MINT)
	focus.content_margin_left=12
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("focus",focus)
	b.select_all_on_focus=true
	return put(b,x,y,w,h)

func panel(x,y,w,h,c=PANEL,accent=null):
	rect(x,y+5,w,h,Color("071020"))
	rect(x,y,w,h,c)
	if accent!=null: rect(x,y,w,4,accent)

func badge(id,x,y,scale_factor=2,parent=null):
	var source=draft if screen=="pick" else league
	pic(art.crest(source.s.teams[id].get("emblem",id),source.color(id)),x,y,18*scale_factor,20*scale_factor,parent)

func clear(which,outside=false):
	if is_instance_valid(ui):
		remove_child(ui)
		ui.queue_free()
	screen=which
	ui=Control.new()
	add_child(ui)
	ui.size=Vector2(1280,720)
	if outside:
		pic(bg,0,0,1280,720)
	else:
		rect(0,0,1280,720,INK)
		pic(bg,0,-118,1280,720)
		rect(0,0,1280,720,Color("091328ee"))
		rect(0,0,1280,68,PANEL)
		pic(logo,22,14,275,42)
	if league.warning!="": label(league.warning,400,688,480,28,16,RED,CENTER,true)

func menu():
	clear("menu",true)
	pic(logo,195,46,890,136)
	for i in 2:
		var x=159 if i==0 else 929
		rect(x+7,631,176,10,Color("074e48"))
		rect(x+23,640,144,6,Color("074e48"))
		var p=pic(players[i],x,376,192,264)
		p.flip_h=i==1
	menu_ball=pic(ball,332,592,56,56)
	var has=not league.s.is_empty()
	var y=247 if has else 293
	panel(392,y,496,294 if has else 211,PANEL)
	if has:
		var s=league.s
		label("Saison %d    ·    Woche %d" % [s.season,s.week+1],411,y+18,458,41,20,MUTED,CENTER,true)
		var title="Weiterspielen" if s.week+1<league.rounds() or s.phase!="results" else "Saisonergebnis"
		button(title+"   ›",422,y+72,436,70,resume_game,MINT,INK,25)
		button("Neue Liga",422,y+156,436,59,setup_league,LIGHT,WHITE,20)
	else:
		button("Neue Liga starten   ›",422,y+31,436,74,setup_league,MINT,INK,24)
	button("So geht’s",422,y+(225 if has else 121),436,53,rules.bind(menu),PANEL,MUTED,18,true,0)
	rect(0,676,1280,44,INK)
	label("FLUTLICHT  5.1",36,676,620,44,16,MUTED,LEFT,true)
	label("F11   Vollbild",950,676,290,44,16,MUTED,RIGHT,true)

func setup_league():
	clear("setup")
	nav("Neue Liga",menu,"‹   Zurück")
	panel(278,136,724,450,PANEL,MINT)
	label("Wie viele spielen mit?",307,162,666,60,32,WHITE,CENTER,true)
	label("Spieler am PC",335,251,265,54,22,WHITE,LEFT,true)
	button("−",656,251,53,54,adjust.bind(-1),LIGHT,WHITE,27,count>1)
	count_box=field(718,251,165,54,"2",str(count),5,true)
	count_box.text_submitted.connect(func(_v):adjust(0))
	count_box.focus_exited.connect(sync_count)
	button("+",892,251,53,54,adjust.bind(1),LIGHT,WHITE,25)
	label("Vereine insgesamt",335,328,288,54,22,WHITE,LEFT,true)
	button("−",656,328,53,54,resize_league.bind(-2),LIGHT,WHITE,27)
	label(clubs,718,328,165,54,24,WHITE,CENTER,true).name="Total"
	button("+",892,328,53,54,resize_league.bind(2),LIGHT,WHITE,25,clubs<100000)
	label(summary(),307,398,666,40,18,MUTED,CENTER).name="Summary"
	button("Vereine wählen   ›",333,467,614,70,begin_picks,MINT,INK,23)

func summary():
	return "%d Computerteams    ·    %d Spieltage" % [clubs-count,2*(clubs-1)]

func sync_count():
	if screen!="setup" or not is_instance_valid(count_box) or not count_box.is_inside_tree(): return
	count=clampi(count_box.text.to_int(),1,99999)
	clubs=maxi(clubs,count+count%2)
	count_box.text=str(count)
	ui.get_node("Total").text=str(clubs)
	ui.get_node("Summary").text=summary()

func adjust(by):
	sync_count()
	count=clampi(count+by,1,99999)
	clubs=maxi(clubs,count+count%2)
	setup_league()

func resize_league(by):
	sync_count()
	clubs=clampi(clubs+by,maxi(4,count+count%2),100000)
	setup_league()

func begin_picks():
	sync_count()
	draft=League.new()
	draft.prepare(clubs)
	picks=[]
	names=[]
	pick_page=0
	pick()

func back_pick():
	if picks.is_empty(): setup_league()
	else:
		var id=picks.pop_back().id
		pick_page=id/8
		for k in ["title","tint","emblem"]: draft.s.teams[id].erase(k)
		pick()

func pager(curr,total,x,y,change):
	button("‹",x,y,42,39,change.bind(curr-1),LIGHT,WHITE,25,curr>0)
	label("%d / %d" % [curr+1,total],x+45,y,132,39,16,WHITE,CENTER,true)
	button("›",x+180,y,42,39,change.bind(curr+1),LIGHT,WHITE,25,curr+1<total)

func pick():
	clear("pick")
	var idx=picks.size()
	if names.size()<=idx: names.append("")
	label("VEREINSWAHL",319,0,380,68,17,GOLD,LEFT,true)
	button("+   Eigener Verein",828,13,254,41,creator,MINT,INK,18)
	button("Zurück",1106,13,140,41,back_pick)
	label("Spieler %d von %d" % [idx+1,count],36,82,400,48,30,WHITE,LEFT,true)
	label("Wähle deinen Verein.",36,129,406,32,18,MUTED)
	name_box=field(452,94,320,52,"Dein Name (optional)",names[idx],16)
	name_box.text_changed.connect(func(v):names[idx]=v)
	if clubs>8: pager(pick_page,ceili(clubs/8.0),1024,99,change_pick_page)
	for i in 8:
		var id=pick_page*8+i
		if id>=clubs: break
		var taken=""
		for p in picks:
			if p.id==id: taken=p.boss
		var x=36+(i%4)*306
		var y=182+(i/4)*226
		var c=draft.color(id)
		var stats=draft.profile(draft.s.teams[id])
		var b=button("",x,y,288,209,choose.bind(id),PANEL,WHITE,18,taken=="")
		rect(0,0,288,4,c,b)
		badge(id,24,23,3,b)
		label(draft.club(id),94,22,186,34,19,WHITE,LEFT,true,b)
		star_row(draft.stars(draft.s.teams[id]),94,58,18,b)
		var strength=["Starke Abwehr","Starkes Mittelfeld","Starker Angriff"][stats.find(stats.max())]
		if stats.max()-stats.min()<3: strength="Ausgeglichen"
		label(strength,20,99,248,43,20,WHITE,CENTER,true,b)
		b.tooltip_text="Abwehr %d   ·   Mittelfeld %d   ·   Angriff %d" % stats
		rect(14,161,260,32,ROW,b)
		label("Auswählen   ›" if taken=="" else "Vergeben  ·  "+taken,14,161,260,32,16,MINT if taken=="" else RED,CENTER,true,b)
		if taken!="": rect(0,0,288,156,Color("091327a0"),b)
	label("Gleiche Startstärke   ·   18 Mio. für jeden Verein",36,638,710,50,16,MUTED)
	label("%d Vereine   /   %d Wochen" % [clubs,2*(clubs-1)],900,638,345,50,17,GOLD,RIGHT,true)

func creator():
	var taken={}
	for p in picks: taken[p.id]=true
	custom_id=clubs-1
	while taken.has(custom_id): custom_id-=1
	custom_name=""
	custom_tint=(picks.size()*3+1)%League.COLORS.size()
	custom_symbol=picks.size()%6
	create_view()

func create_view():
	clear("create")
	label("VEREIN GRÜNDEN",318,0,500,68,17,GOLD,LEFT,true)
	button("Zurück",1106,13,140,41,pick)
	var accent=Color(League.COLORS[custom_tint])
	panel(80,107,600,511)
	label("Dein Verein",111,123,527,54,30,WHITE,LEFT,true)
	var input=field(111,192,538,52,"Vereinsname",custom_name,16)
	input.text_changed.connect(func(value):
		custom_name=value
		ui.get_node("Preview").text=value if value.strip_edges()!="" else "Dein Verein"
		ui.get_node("Error").text="")
	input.text_submitted.connect(func(_value):create_club())
	label("Trikotfarbe",111,266,470,40,20,WHITE,LEFT,true)
	for j in League.COLORS.size():
		var c=Color(League.COLORS[j])
		button("✓" if custom_tint==j else "",111+j*45,315,40,43,change_tint.bind(j),c,INK,20)
	label("Wappen",111,381,420,39,20,WHITE,LEFT,true)
	for j in 6:
		var b=button("",111+j*91,432,81,75,change_symbol.bind(j),LIGHT if custom_symbol!=j else MINT)
		pic(art.crest(j,accent),18,10,45,50,b)
	label("",111,526,540,53,17,RED,LEFT,true).name="Error"
	panel(706,107,494,511,PANEL,accent)
	pic(art.crest(custom_symbol,accent),838,153,108,120)
	pic(art.shirt(accent),976,178,96,80)
	label(custom_name if custom_name!="" else "Dein Verein",717,293,472,56,30,WHITE,CENTER,true).name="Preview"
	star_row(draft.stars(draft.s.teams[custom_id]),891,356,22)
	var stats=draft.profile(draft.s.teams[custom_id])
	for j in 3:
		label(["Abwehr","Passspiel","Abschluss"][j],738+145*j,403,140,32,16,MUTED,CENTER)
		label(stats[j],738+145*j,434,140,46,26,accent,CENTER,true)
	button("Verein gründen   ›",743,520,420,62,create_club,MINT,INK,22)
	label("Dein Verein übernimmt einen freien Ligaplatz. Die Zahl der Spieltage bleibt gleich.",70,643,1140,45,18,MUTED,CENTER)

func change_tint(j):
	custom_tint=j
	create_view()

func change_symbol(j):
	custom_symbol=j
	create_view()

func create_club():
	var title=custom_name.strip_edges()
	if title.length()<2:
		ui.get_node("Error").text="Bitte gib mindestens zwei Zeichen ein."
		return
	for i in clubs:
		if i!=custom_id and draft.club(i).to_lower()==title.to_lower():
			ui.get_node("Error").text="Dieser Vereinsname ist schon vergeben."
			return
	var t=draft.s.teams[custom_id]
	t.title=title
	t.tint=custom_tint
	t.emblem=custom_symbol
	choose(custom_id)

func change_pick_page(p):
	pick_page=p
	pick()

func choose(id):
	var username=names[picks.size()].strip_edges()
	if username=="": username="Spieler "+str(picks.size()+1)
	picks.append({"id":id,"boss":username})
	if picks.size()==count:
		if league.s.is_empty(): start_season()
		else: confirm("Neue Liga starten?","Dabei wird der aktuelle Spielstand ersetzt.","Liga starten",start_season,back_pick)
	else:
		while true:
			var occupied=0
			for p in picks:
				if p.id/8==pick_page: occupied+=1
			if occupied<mini(clubs-pick_page*8,8): break
			pick_page=(pick_page+1)%ceili(clubs/8.0)
		pick()

func start_season():
	draft.save_path=league.save_path
	league=draft
	league.launch(picks)
	resume_game()

func confirm(title,detail,yes,accept,cancel):
	clear("confirm",true)
	return_to=cancel
	panel(318,220,644,260,PANEL,GOLD)
	label(title,332,246,616,52,30,WHITE,CENTER,true)
	label(detail,334,306,612,50,18,MUTED,CENTER)
	button("Zurück",350,390,225,56,cancel)
	button(yes,597,390,330,56,accept,GOLD,INK,19)

func resume_game():
	match league.s.phase:
		"pass":
			if league.s.people.size()==1: begin_turn()
			else: handoff()
		"kick": kick()
		"results":
			collect_games()
			results()


func week_text():
	return "Woche %d / %d" % [league.s.week+1,league.rounds()]

func handoff():
	clear("pass",true)
	var t=league.current()
	panel(328,136,624,448,PANEL,league.color(t.id))
	label("Saison %d    /    %s    /    Zug %d von %d" % [league.s.season,week_text(),league.s.turn+1,league.s.people.size()],344,161,592,36,19,MUTED,CENTER,true)
	badge(t.id,595,212,5)
	label(t.boss+" ist dran",345,318,590,59,35,WHITE,CENTER,true)
	label(league.club(t.id),350,379,580,40,25,league.color(t.id),CENTER,true)
	button("Zum Verein   ›",410,454,460,60,begin_turn,MINT,INK,23)
	button("Menü",560,527,160,40,menu,ROW,MUTED,16)
	
func begin_turn():
	focus=-1
	team_note=""
	market_page=0
	training_page=0
	roster=-1
	skills=[]
	role=1
	slot=1
	offer=1
	var t=league.current()
	if t.has("last_result") and t.get("seen_week",-1)!=league.s.week:
		t.seen_week=league.s.week
		league.save()
		clear("recap",true)
		var r=t.last_result
		var v=verdict(r[0],r[1])
		timer_left=2.0
		panel(320,182,640,356,PANEL,v[1])
		label(t.boss+"   /   Letzter Spieltag",330,202,620,48,22,WHITE,CENTER,true)
		label(v[0],330,259,620,57,36,v[1],CENTER,true)
		badge(t.id,438,335,4)
		badge(r[2],770,335,4)
		label("%d : %d" % [r[0],r[1]],510,333,260,84,54,WHITE,CENTER,true)
		label(league.club(t.id),342,432,264,52,22,WHITE,CENTER,true)
		label(league.club(r[2]),674,432,264,52,22,WHITE,CENTER,true)
		return
	hub()

func star_row(halves,x,y,side=24,parent=null):
	for i in 5: pic(star_images[clampi(halves-2*i,0,2)],x+i*(side+3),y,side,side,parent)

func nav(title,back=hub,caption="‹   Mein Verein"):
	label(title,312,0,440,68,24,WHITE,LEFT,true)
	button(caption,1004,11,242,46,back,LIGHT,WHITE,19)

func shortcut(x,y,w,h,title,kind,action,detail="",enabled=true):
	var b=button("",x,y,w,h,action,PANEL,WHITE,17,enabled,5)
	var size=54
	var top=(h-size)/2-2
	if kind=="mail":
		rect(29,top+8,54,38,BLUE,b)
		rect(33,top+12,46,30,INK,b)
		for j in 6:
			rect(33+j*4,top+12+j*3,5,5,BLUE,b)
			rect(74-j*4,top+12+j*3,5,5,BLUE,b)
	elif kind=="more":
		for k in 3: rect(32+k*18,top+21,11,11,MINT,b)
	else:
		pic(icons[kind],29,top,size,size,b)
	label(title,103,10 if detail!="" else 0,w-156,48 if detail!="" else h-5,23,WHITE if enabled else MUTED,LEFT,true,b)
	if detail!="": label(detail,104,55,w-153,33,17,MUTED,LEFT,false,b)
	if enabled: label("›",w-46,0,33,h-5,28,MUTED,CENTER,true,b)
	return b

func hub():
	clear("hub")
	market=false
	full_roster=false
	show_skills=false
	focus=-1
	team_note=""
	var t=league.current()
	var next=league.opponent(t.id)
	var done=t.training!=""
	var need=t.partner<0 and league.rounds()-league.s.week>=4
	var unread=t.get("news_id",0)>t.get("read_count",0)
	var accent=league.color(t.id)
	label("Saison %d     ·     Woche %d" % [league.s.season,league.s.week+1],308,0,488,68,19,MUTED,LEFT,true)
	button("Hauptmenü",1054,12,190,44,menu,ROW,WHITE,17)
	panel(60,102,1160,158,PANEL,accent)
	badge(t.id,92,134,5)
	label(t.boss,212,125,312,40,21,accent,LEFT,true)
	label(league.club(t.id),210,164,335,59,32,WHITE,LEFT,true)
	var artbox=put(Control.new(),550,106,267,154)
	artbox.clip_contents=true
	artbox.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pic(bg,-572,-177,974,548,artbox)
	rect(0,0,267,154,Color("13244142"),artbox)
	pic(art.player(accent,false),82,5,104,143,artbox)
	label("Heimspiel gegen" if next[1] else "Auswärts gegen",851,129,328,36,19,MUTED,LEFT)
	label(league.club(next[0]),849,163,334,57,27,WHITE,LEFT,true)
	prepare_training()
	panel(60,287,1160,130,Color("153445") if not done else PANEL)
	pic(icons.check if done else icons.train,90,318,64,64)
	label("Training erledigt" if done else "Training der Startelf",180,307,498,46,25,MINT if done else WHITE,LEFT,true)
	var names_list=[]
	for k in skills: names_list.append(League.LINES[k])
	var status="  ·  ".join(names_list)
	if done:
		status="Nächste Einheit in der nächsten Woche."
		if t.has("session"):
			var improved=0
			for unit in t.session: improved+=unit[1]
			if improved>0: status="+%d Fähigkeitspunkte im Team" % improved
			elif t.session.size()>0:
				for unit in t.session: names_list.append(League.LINES[unit[0]])
				status="  ·  ".join(names_list)
	elif skills.is_empty(): status="Alle Fähigkeiten der Startelf auf Maximum."
	label(status,181,353,492,39,18,MUTED)
	if done:
		button("Fortschritt ansehen",876,320,311,63,training,ROW,WHITE,19)
	else:
		button("Ändern",691,320,166,63,training,LIGHT,WHITE,20)
		button("Trainieren",876,320,311,63,quick_train,MINT,INK,23,not skills.is_empty())
	shortcut(60,444,374,106,"Team","team",team)
	shortcut(453,444,374,106,"Transfers","trade",enter_market)
	shortcut(846,444,374,106,"Mehr","more",more)
	rect(0,590,1280,130,PANEL)
	if need:
		button("Sponsor wählen",60,623,255,62,sponsors,LIGHT,WHITE,19)
		label("Für monatliche Einnahmen",338,625,449,58,18,MUTED)
	elif unread:
		button("Neue Post",60,623,207,62,records.bind(2,0),LIGHT,WHITE,19)
		label(t.news[0][1] if t.news else "",290,624,543,60,17,MUTED)
	elif league.hurt_count(t)>0:
		label("%d verletzt. Ersatz ist aufgestellt." % league.hurt_count(t),60,626,740,54,20,MUTED)
	else:
		label("Platz %d    ·    %d Punkte" % [league.ranking().find(t)+1,t.pts] if league.s.week>0 else "Erster Spieltag",60,626,740,54,21,MUTED,LEFT,true)
	button("Zug beenden   ›",856,618,364,71,end_turn,MINT if done else LIGHT,INK if done else WHITE,23)

func more():
	clear("more")
	nav("Mehr")
	var t=league.current()
	var unread=t.get("news_id",0)>t.get("read_count",0)
	var rank=league.ranking().find(t)+1
	shortcut(106,122,520,109,"Tabelle","table",open_table.bind(more),"Platz %d   ·   %d Punkte" % [rank,t.pts] if league.s.week>0 else "Alle Vereine")
	shortcut(654,122,520,109,"Taktik","tactic",tactics,League.TACTICS[t.tac])
	shortcut(106,251,520,109,"Stadion & Geld","castle",stadium,"Budget   ·   "+league.money(t.cash))
	shortcut(654,251,520,109,"Sponsoren","finance",sponsors,League.PARTNERS[t.partner] if t.partner>=0 else "Verträge ansehen")
	shortcut(106,380,520,109,"Analyse","team",history.bind(0,-1),"Spiele und Torhüter" if t.history else "Nach dem ersten Spiel",not t.history.is_empty())
	shortcut(654,380,520,109,"Post","mail",records.bind(2,0),"Neue Nachricht" if unread else "Meldungen vom Verein")
	button("So geht’s",445,556,390,63,rules.bind(more),LIGHT,WHITE,20)

func prepare_training():
	roster=-1
	training_page=0
	skills=[]
	var t=league.current()
	for k in t.get("plan",[0,1,2]):
		if league.can_train(t,-1,k): skills.append(k)
	if skills.is_empty():
		for k in 6:
			if league.can_train(t,-1,k): skills.append(k)
			if skills.size()==3: break

func start_training():
	prepare_training()
	training()

func training():
	clear("training")
	nav("Training")
	var t=league.current()
	if t.training!="":
		panel(193,149,894,416,PANEL,MINT)
		pic(icons.check,598,183,84,84)
		label("Training geschafft!",211,286,858,53,33,MINT,CENTER,true)
		if t.has("session"):
			var n=t.session.size()
			for i in n:
				var entry=t.session[i]
				var x=640-n*136+i*272
				var report="%d von 4 Einheiten" % entry[3]
				if entry[2]!=entry[3]: report="%d bis %d von 4 Einheiten" % [entry[2],entry[3]]
				if entry[1]>0: report="+1 Punkt" if entry[1]==1 else "+1 für %d Spieler" % entry[1]
				label(League.LINES[entry[0]],x,341,272,30,19,WHITE,CENTER,true)
				label(report,x,371,272,28,17,GOLD,CENTER)
		else: label(t.training,214,348,852,42,20,WHITE,CENTER,true)
		label("Nach vier Einheiten steigt die jeweilige Fähigkeit um einen Punkt.",216,409,848,38,17,MUTED,CENTER)
		button("Zum Verein   ›",423,468,434,62,hub,MINT,INK,22)
		button("Spielerwerte ansehen",452,604,376,53,office,LIGHT,WHITE,18)
		return
	label("Was soll deine Startelf üben?",46,105,1188,54,33,WHITE,CENTER,true)
	var help_text="Wähle bis zu drei Bereiche aus." if skills.size()<3 else "Zum Wechseln erst einen Haken entfernen."
	label(help_text,46,164,1188,39,20,MUTED,CENTER)
	for k in 6:
		var chosen=k in skills
		var enabled=league.can_train(t,-1,k) and (skills.size()<3 or chosen)
		var x=115+(k%3)*356
		var y=238+(k/3)*117
		var b=button("",x,y,337,99,toggle_training.bind(k),Color("1a4c50") if chosen else ROW,WHITE,16,enabled)
		if chosen: rect(0,0,5,95,MINT,b)
		rect(21,27,37,37,INK,b)
		if chosen: pic(icons.check,26,32,27,27,b)
		label(League.LINES[k],76,11,239,44,24,MINT if chosen else (WHITE if enabled else MUTED),LEFT,true,b)
		label(["Tore verhindern","Pässe spielen","Tore schießen","Gegner ausspielen","Von außen vorlegen","Eckbälle schlagen"][k],77,53,252,30,16,MUTED,LEFT,false,b)
	label("1 Training pro Woche   ·   4 Einheiten pro Fähigkeit bringen +1 Punkt",40,468,1200,43,18,MUTED,CENTER)
	button("Jetzt trainieren   ›" if skills else "Wähle einen Bereich",405,529,470,68,quick_train,MINT,INK,23,not skills.is_empty())
	button("Einzeltraining & Spielerwerte",405,619,470,51,office,LIGHT,WHITE,18)

func toggle_training(k):
	if k in skills: skills.erase(k)
	elif skills.size()<3: skills.append(k)
	training()

func quick_train():
	if league.train(league.current(),-1,skills):
		league.save()
		skills=[]
		hub()
	else: training()

func sponsors():
	clear("sponsors")
	nav("Sponsoren")
	var t=league.current()
	var remaining=league.rounds()-league.s.week
	if t.partner!=-1:
		contract(t,remaining)
		return
	label("Wähle einen Sponsor",32,87,1216,57,32,WHITE,CENTER,true)
	label("Der Vertrag gilt bis Saisonende. Du bekommst alle vier Spielwochen Geld.",31,147,1218,40,19,MUTED,CENTER)
	for j in 3:
		var x=34+j*410
		var c=[GOLD,MINT,BLUE][j]
		panel(x,217,392,386,PANEL,c)
		pic([icons.light,ball,icons.castle][j],x+168,246,56,56)
		label(League.PARTNERS[j],x+10,309,372,45,26,WHITE,CENTER,true)
		label(["4 Mio. fest","3 Mio. + Bonus","3 Mio. + Bonus"][j],x+10,363,372,45,24,c,CENTER,true)
		label(["Jeden Monat derselbe Betrag.","+2 Mio. bei mindestens 6 Toren","+2 Mio. bei höchstens 5 Gegentoren"][j],x+8,416,376,34,17,WHITE,CENTER)
		label("Ohne Bedingungen" if j==0 else "in vier Spielen",x+8,448,376,35,17,MUTED,CENTER)
		button("Auswählen",x+34,515,324,55,offer_contract.bind(j),c,INK,20,remaining>=4)
	var tip="Die Saison endet vor der ersten Auszahlung." if remaining<4 else "Tipp für den Einstieg   ·   Nordlicht zahlt auch bei Niederlagen."
	label(tip,34,630,1212,50,19,GOLD,CENTER,true)

func offer_contract(j):
	confirm("Bei "+League.PARTNERS[j]+" unterschreiben?","Der Vertrag bleibt bis zum Saisonende bestehen.","Unterschreiben",sign_contract.bind(j),sponsors)

func sign_contract(j):
	if league.sign_sponsor(league.current(),j):
		league.save()
		hub()
	else: sponsors()

func contract(t,remaining):
	var j=t.partner
	panel(130,123,1020,455,PANEL,MINT)
	pic([icons.light,ball,icons.castle][j],180,173,84,84)
	label("Dein Sponsor",300,152,460,35,19,MUTED)
	label(League.PARTNERS[j],298,192,437,59,35,WHITE,LEFT,true)
	label(str(League.MONTHLY[j])+" Mio. pro Monat",735,182,357,54,27,GOLD,RIGHT,true)
	rect(179,287,920,2,BORDER)
	var until=4-t.month
	var text="Nächste Zahlung nach Woche %d" % (league.s.week+until)
	if until>remaining: text="Keine weitere Zahlung vor Saisonende"
	label(text,180,306,899,53,26,WHITE,LEFT,true)
	for k in 4:
		rect(180+k*232,374,218,14,MINT if k<t.month else LIGHT)
	var message="Du erhältst den festen Betrag unabhängig vom Ergebnis."
	if j==1: message="Du hast %d Tore erzielt. Ab 6 Toren gibt es 2 Mio. extra." % t.month_goals
	if j==2: message="Du hast %d Gegentore. Bei höchstens 5 gibt es 2 Mio. extra." % t.month_against
	label(message,180,405,925,51,20,MUTED)
	var total=0
	for payment in t.payments: total+=payment[1]
	var last="" if t.payments.is_empty() else "     ·     Letzte Zahlung   %d Mio." % t.payments[-1][1]
	label("Bisher erhalten   %d Mio." % total+last,180,476,927,53,22,MINT,LEFT,true)
	button("Zum Verein   ›",430,610,420,61,hub,MINT,INK,21)

func tactics():
	clear("tactics")
	nav("Taktik")
	var t=league.current()
	label("Wie soll dein Team spielen?",30,89,1220,49,31,WHITE,CENTER,true)
	label("Deine Wahl bleibt aktiv, bis du sie änderst.",30,142,1220,43,19,MUTED,CENTER)
	for j in 3:
		var x=34+j*410
		var active=t.tac==j
		panel(x,209,392,306,PANEL,MINT if active else LIGHT)
		label(League.TACTICS[j],x+7,233,378,54,27,WHITE,CENTER,true)
		label(["Früh angreifen","Den Ball halten","Hinten sicher stehen"][j],x+9,300,374,38,20,MUTED,CENTER)
		label("Stark gegen "+League.TACTICS[(j+1)%3],x+7,352,378,39,18,BLUE,CENTER,true)
		button("Aktiv" if active else "Auswählen",x+33,422,326,57,change_tactic.bind(j),MINT if active else LIGHT,INK if active else WHITE,20)
	label(["Dein Abschluss steigt um 6. Deine Abwehr sinkt um 4.","Dein Passspiel steigt um 5.","Deine Abwehr steigt um 5."][t.tac],30,532,1220,53,20,WHITE,CENTER)
	button("Zum Verein   ›",430,612,420,60,hub,MINT,INK,20)

func change_tactic(j):
	league.current().tac=j
	league.save()
	hub()

func team_bar():
	var t=league.current()
	nav({"team":"Team","office":"Einzeltraining & Spielerwerte","market":"Transfermarkt"}[screen])
	badge(t.id,38,86,3)
	label(league.club(t.id),112,82,355,41,26,WHITE,LEFT,true)
	star_row(league.stars(t),113,128,18)
	rect(465,86,2,63,BORDER)
	if market:
		label("VERFÜGBAR",500,83,315,27,15,MUTED,LEFT,true)
		label(league.money(t.cash),499,108,222,42,26,GOLD,LEFT,true)
		label("Ein Kauf pro Woche",735,92,215,49,17,MUTED,RIGHT)
		button("Meine Liste   ·   "+str(league.listed(t)),977,92,267,49,my_list,LIGHT,WHITE,18)
	elif screen=="team" and not full_roster:
		label("Zum Tauschen zwei Spieler anklicken.",504,94,716,50,21,MUTED)
	elif screen=="office":
		label("Wähle links einen Spieler und rechts die Übungen.",500,89,733,48,20,MUTED,LEFT)
	else:
		for j in 3:
			var x=504+j*239
			label(["Budget","Chemie","Moral"][j],x,83,203,27,16,MUTED,LEFT,true)
			label([league.money(t.cash),"%d %%" % league.chemistry(t),"%d %%" % league.morale(t)][j],x,108,210,41,23,[GOLD,MINT,BLUE][j],LEFT,true)
	rect(0,638,1280,82,PANEL)
	if market:
		label("Der Punkt • zeigt Angebote von Mitspielern.",35,651,602,51,17,MUTED)
		button("Spieler anbieten",910,652,336,51,team,LIGHT,WHITE,18)
	elif screen=="office":
		label("Nach vier Einheiten steigt die trainierte Fähigkeit um einen Punkt.",35,650,855,54,18,MUTED)
	else:
		if not league.has_center(t):
			label("Vorne fehlt ein Mittelstürmer. Das kostet 6 Angriffspunkte und eine Chance.",35,650,878,54,18,GOLD,LEFT,true)
		elif focus>=0:
			var p=t.squad[focus]
			var tip="Zum Tauschen einen zweiten Spieler wählen."
			if p.hurt>0: tip="Verletzt. Er kann erst nach der Pause spielen."
			elif p.reserved: tip="Dieser Spieler wechselt nach dem Spieltag."
			elif p.listed<0 and not league.releasable(t,p): tip="Du brauchst 14 Spieler, davon 13 fit und mindestens einen Torwart."
			label(tip,35,650,872,54,17,MUTED)
		elif not full_roster:
			label("Chemie   %d %%        Moral   %d %%" % [league.chemistry(t),league.morale(t)],34,650,533,54,19,MUTED,LEFT,true)
	if screen=="team": button("Spielerwerte",932,651,314,55,view_squad,LIGHT,WHITE,19)

func view_squad():
	roster=focus
	training_page=1 if roster>=11 else 0
	skills=[]
	office()

func toggle_team_list():
	full_roster=not full_roster
	team()

func team():
	clear("team")
	market=false
	team_bar()
	var t=league.current()
	if focus>=t.squad.size(): focus=-1
	panel(34,170,415,450)
	label("Alle Spieler" if full_roster else "Bank",52,178,180,42,22,WHITE,LEFT,true)
	button("Nur Bank" if full_roster else "Alle Spieler",267,179,164,39,toggle_team_list,LIGHT,WHITE,17)
	var height=mini(22,355/t.squad.size())
	if not full_roster:
		label("Position",48,234,84,29,14,MUTED,CENTER)
		label("Name",140,234,150,29,15,MUTED)
		label("Stärke",340,234,90,29,15,MUTED,CENTER)
		for j in range(11,t.squad.size()):
			var p=t.squad[j]
			var b=button("",49,270+(j-11)*49,385,46,team_pick.bind(j),Color("24575c") if focus==j else ROW,WHITE,15,true,0)
			label(League.SHORT[p.role],0,0,81,46,16,[GOLD,BLUE,MINT,RED][p.role],CENTER,true,b)
			var state=" · "+str(p.hurt)+" W." if p.hurt>0 else ("  •" if p.listed>=0 else "")
			label(p.name+state,90,0,216,46,17,RED if p.hurt>0 else (MINT if p.listed>=0 else WHITE),LEFT,true,b)
			label(league.overall(p),295,0,79,46,19,GOLD,CENTER,true,b)
	for i in (t.squad.size() if full_roster else 0):
		var p=t.squad[i]
		var y=229+i*height+(23 if i>=11 else 0)
		if i==11:
			label("ERSATZBANK",52,y-24,231,23,13,BLUE,LEFT,true)
		var b=button("",42,y,399,height-1,team_pick.bind(i),Color("24575c") if focus==i else (ROW if i%2==0 else PANEL),WHITE,14,true,0)
		label(League.SHORT[p.role],0,0,50,height-1,14,[GOLD,BLUE,MINT,RED][p.role],CENTER,true,b)
		var state="  · "+str(p.hurt)+" W." if p.hurt>0 else ("  ›" if p.reserved else ("  •" if p.listed>=0 else ""))
		label(p.name+state,53,0,197,height-1,15,RED if p.hurt>0 else (MINT if p.listed>=0 else WHITE),LEFT,true,b)
		label(league.overall(p),250,0,57,height-1,15,GOLD,CENTER,true,b)
		label("%d Mio." % league.value(p),311,0,83,height-1,14,MUTED,CENTER,false,b)
		b.tooltip_text="%s  ·  %d Jahre  ·  %s  ·  %d Spiele" % [p.name,p.age,p.nation,p.weeks]
	panel(465,170,781,450)
	label("Aufstellung",483,178,205,41,23,WHITE,LEFT,true)
	for j in 5:
		var selected=t.shape==j
		button(League.FORM_NAMES[j],678+j*110,180,102,38,set_shape.bind(j),MINT if selected else LIGHT,INK if selected else WHITE,17)
	pic(pitch,483,228,744,314)
	var places=preload("res://engine.gd").formation(League.FORMS[t.shape])
	var kit=art.shirt(league.color(t.id))
	for i in 11:
		var point=places[i]
		var x=476+int(point.x*5.45) if i!=0 else 501
		var y=231+int((point.y-10)*4.0)-26
		var p=t.squad[i]
		var r=league.position(t,i)
		var score=league.position_score(p,r)
		var b=button("",x,y,119,53,team_pick.bind(i),Color("126653") if focus!=i else MINT,WHITE,15,true,0)
		pic(kit if i!=0 else art.shirt(GOLD),7,3,28,23,b)
		label(League.SHORT[r]+" "+str(score),39,0,76,26,15,INK if focus==i else (GOLD if p.role!=r else WHITE),CENTER,true,b)
		rect(0,27,119,26,INK if focus!=i else MINT,b)
		var tag=p.name.left(1)+". "+p.name.split(" ",false,1)[-1]
		label(tag,0,26,119,26,15,WHITE if focus!=i else INK,CENTER,true,b)
		b.tooltip_text=p.name+"   ·   "+League.POS[r]+"   ·   Stärke "+str(score)
	if focus<0:
		label(team_note if team_note!="" else "Klicke zum Trainieren oder Anbieten auf einen Spieler.",486,553,574,52,17,MUTED)
		button("Beste Elf",1075,558,150,44,set_shape.bind(t.shape),LIGHT,WHITE,17)
	else:
		var player=t.squad[focus]
		label(player.name+"   ·   "+league.money(league.value(player)),485,547,245,32,16,WHITE,LEFT,true)
		var caption="Gehalt   "+league.money(league.wage(player)/1000.0)+" / Woche"
		if player.hurt>0: caption=player.knock+" · "+str(player.hurt)+" Woche(n)"
		if player.listed>=0: caption="Auf der Liste seit Woche "+str(player.listed+1)
		if player.reserved: caption="Wechsel nach dem Spieltag"
		label(caption,485,574,250,33,15,RED if player.hurt>0 else MUTED)
		button("Trainieren",739,557,135,46,individual,MINT,INK,16,t.training=="" and player.hurt==0)
		var enabled=player.listed>=0 or (league.releasable(t,player) and league.s.week+1<league.rounds())
		var title="Anbieten" if player.listed<0 else "Zurückziehen"
		if not enabled: title="Kadergrenze" if player.hurt==0 else "Verletzt"
		if player.reserved: title="Wechsel vereinbart"
		if league.s.week+1>=league.rounds(): title="Saisonende"
		var sale=button(title,886,557,239,46,sale_request,GOLD,INK,16,enabled and not player.reserved)
		sale.tooltip_text="Auf der Liste bleibt er bis zum Wechsel. Du brauchst 14 Spieler und einen fitten Torwart."
		button("×",1138,557,86,46,team_pick.bind(focus),LIGHT,WHITE,22)

func set_shape(shape):
	league.arrange(league.current(),shape)
	team_note=League.FORM_NAMES[shape]+" aufgestellt. Gelb markiert eine ungewohnte Position."
	changed_team()

func changed_team():
	focus=-1
	roster=-1
	training_page=0
	skills=[]
	league.save()
	team()

func team_pick(i):
	if focus==i:
		focus=-1
		team_note=""
	elif focus==-1: focus=i
	else:
		var t=league.current()
		if t.squad[focus].hurt>0 or t.squad[i].hurt>0:
			team_note="Verletzte Spieler können nicht eingewechselt werden."
		else: team_note="Getauscht." if league.swap(t,focus,i) else "Torhüter können nur mit Torhütern getauscht werden."
		changed_team()
		return
	team()

func individual():
	training_page=1 if focus>=11 else 0
	select_player(focus)

func training_toggle():
	training_page=1-training_page
	roster=-1
	skills=[]
	office()

func office():
	clear("office")
	market=false
	team_bar()
	var t=league.current()
	panel(34,170,698,448)
	button("Startelf" if training_page==1 else "Bank",52,179,114,36,training_toggle,LIGHT,WHITE,16,t.squad.size()>11)
	button("Alle 11",578,179,136,36,select_player.bind(-1),MINT if roster==-1 else LIGHT,INK if roster==-1 else WHITE,16)
	for v in [["POS",42,48],["NAT",241,50],["ALT",293,42],["GES",663,54]]:
		label(v[0],v[1],223,v[2],28,14,MUTED,CENTER,true)
	label("SPIELER",94,223,135,28,14,MUTED,LEFT,true)
	for k in 6:
		label(League.ABBR[k],336+54*k,223,54,28,14,MINT if k in skills else MUTED,CENTER,true)
	for i in range(0 if training_page==0 else 11,11 if training_page==0 else t.squad.size()):
		var p=t.squad[i]
		var y=254+(i%11)*32
		var sel=roster==i
		var b=button("",42,y,682,31,select_player.bind(i),Color("24575c") if sel else (ROW if i%2==0 else PANEL),WHITE,16,true,0)
		b.tooltip_text="%s   ·   %s   ·   %d Spiele im Verein" % [p.name,p.nation,p.weeks]
		if sel: rect(0,0,4,31,MINT,b)
		label(League.SHORT[p.role],0,0,48,31,15,[GOLD,BLUE,MINT,RED][p.role],CENTER,true,b)
		label(p.name,52,0,148,31,16,RED if p.hurt>0 else WHITE,LEFT,true,b)
		label(p.nation,199,0,50,31,14,BLUE,CENTER,true,b)
		label(p.age,251,0,42,31,15,MINT if p.age<=22 else MUTED,CENTER,false,b)
		for k in 6:
			var important=League.MAIN[p.role]==k
			var chosen=k in skills and (sel or roster==-1)
			label(p.skill[k],294+k*54,0,54,31,16,MINT if chosen else (WHITE if important else MUTED),CENTER,important or chosen,b)
		label(league.overall(p),621,0,54,31,17,GOLD,CENTER,true,b)
	panel(750,170,496,280,PANEL,MINT)
	label("Training",771,180,220,35,23,WHITE,LEFT,true)
	label("1× PRO WOCHE",996,180,227,35,15,MINT,RIGHT,true)
	if t.training=="":
		var target="Alle 11 Spieler" if roster<0 else t.squad[roster].name
		var target_index=0 if roster==-1 else roster
		label(target,772,218,272,32,19,WHITE,LEFT,true)
		label("4 Einheiten = +1",1022,218,201,32,17,GOLD,RIGHT,true)
		for k in 6:
			var chosen=k in skills
			var enabled=league.can_train(t,roster,k) and (skills.size()<3 or chosen)
			var progress=t.squad[target_index].xp[k]
			if roster==-1:
				progress=0
				for j in 11: progress=maxi(progress,t.squad[j].xp[k] if t.squad[j].skill[k]<99 else 0)
			var b=button(League.LINES[k]+"  "+str(progress)+"/4",772+153*(k%3),259+49*(k/3),145,43,select_skill.bind(k),MINT if chosen else LIGHT,INK if chosen else WHITE,15,enabled)
			b.tooltip_text="Höchster Fortschritt in der Startelf" if roster<0 else "Persönlicher Fortschritt"
		var title="Bis zu 3 Bereiche wählen" if skills.is_empty() else "Trainieren   ·   %d / 3" % skills.size()
		button(title,772,374,452,54,train,GOLD,INK,19,not skills.is_empty())
	else:
		rect(772,244,452,107,ROW)
		label("Training abgeschlossen",780,253,436,35,19,MINT,CENTER,true)
		label(t.training,774,294,448,39,16,WHITE,CENTER,true)
		label("Nächste Einheit in Woche %d." % (league.s.week+2) if league.s.week+1<league.rounds() else "Letzte Einheit der Saison.",760,364,476,46,17,MUTED,CENTER)
	panel(750,466,496,152)
	if roster==-1:
		label("Teamtraining",772,478,445,41,22,WHITE,LEFT,true)
		label("Alle elf Spieler auf dem Feld trainieren mit.",772,524,462,32,17,MUTED)
		label("Für Einzeltraining links einen Namen anklicken.",772,556,462,32,17,MUTED)
	else:
		var p=t.squad[roster]
		label("Fortschritt von "+p.name,772,471,450,41,20,WHITE,LEFT,true)
		for j in 6:
			var x=772+(j/3)*231
			var y=512+(j%3)*31
			label(League.LINES[j],x,y,123,30,16,MUTED)
			for k in 4: rect(x+122+k*21,y+9,17,12,MINT if p.xp[j]>k else LIGHT)
	var hint="Einzelspieler oder Startelf wählen" if training_page==0 else "Einzeltraining für die Ersatzbank"
	if roster!=-1: hint="%d Spiele im Verein   ·   Wert %d Mio." % [t.squad[roster].weeks,league.value(t.squad[roster])]
	if roster>=0 and t.squad[roster].hurt>0: hint="Verletzt · noch %d Woche(n)" % t.squad[roster].hurt
	label(hint,190,179,379,38,16,MUTED)

func select_player(i):
	if i==-1: training_page=0
	roster=i
	if i>=0:
		role=league.current().squad[i].role if i>=11 else league.position(league.current(),i)
		slot=i if i<11 else 0
	skills=skills.filter(func(k): return league.can_train(league.current(),i,k))
	office()

func select_skill(k):
	if k in skills: skills.erase(k)
	elif skills.size()<3 and league.can_train(league.current(),roster,k): skills.append(k)
	office()

func train():
	if league.train(league.current(),roster,skills):
		league.save()
		skills=[]
		hub()
	else: office()

func end_turn():
	if league.current().training=="":
		confirm("Training auslassen?","Du kannst diese Woche noch einmal kostenlos trainieren.","Ohne Training weiter",lock_turn,hub)
	else: lock_turn()

func lock_turn():
	league.lock()
	resume_game()

func signed_number(n):
	return ("+" if n>0 else "")+str(n)

func diff_color(n):
	return MINT if n>0 else (RED if n<0 else MUTED)

func sale_request():
	var t=league.current()
	var p=t.squad[focus]
	if p.listed>=0:
		confirm("Angebot zurückziehen?",p.name+" bleibt bei deinem Verein.","Zurückziehen",sell,team)
	else:
		confirm("Auf die Transferliste?",p.name+" bleibt bis zum Verkauf im Kader.","Für "+league.money(league.value(p))+" anbieten",sell,team)

func sell():
	var t=league.current()
	var p=t.squad[focus]
	if league.toggle_listing(t,focus):
		team_note="Angeboten. Geld gibt es erst beim Wechsel." if p.listed>=0 else "Von der Liste genommen."
		changed_team()

func enter_market():
	# Give offers from friends priority over the rotating external pool.
	for friend in league.s.people:
		if friend.id==league.current().id: continue
		for p in league.s.teams[friend.id].squad:
			if p.listed>=0 and not p.reserved:
				pick_role(p.role)
				return
	pick_role(1)

func inspect_listing(i):
	focus=i
	team()

func my_list():
	clear("listed")
	nav("Meine Transferliste",show_market,"‹   Transfermarkt")
	var t=league.current()
	panel(54,100,1172,416,PANEL,MINT)
	label("Zum Verkauf   ·   "+league.club(t.id),82,118,996,46,24,WHITE,LEFT,true)
	for h in [["Spieler",84],["Position",347],["Marktwert",504],["Seit",691],["Status",844]]:
		label(h[0],h[1],177,181,31,16,MUTED,LEFT,true)
	var y=219
	for i in t.squad.size():
		var p=t.squad[i]
		if p.listed<0: continue
		var b=button("",73,y,1134,58,inspect_listing.bind(i),ROW,WHITE,17,true,0)
		var status="Für alle sichtbar"
		if p.reserved:
			for d in league.s.deals:
				if p.uid==d.uid: status="Verkauft für "+league.money(d.fee)
		for f in [[p.name,12,249],[League.POS[p.role],274,149],[league.money(league.value(p)),431,173],["Woche "+str(p.listed+1),618,150],[status,771,309]]:
			label(f[0],f[1],0,f[2],58,18,MINT if f[1]==771 else WHITE,LEFT,true,b)
		label("›",1078,0,45,58,24,BLUE,CENTER,true,b)
		y+=66
	if y==219:
		label("Noch niemand auf der Liste.",80,270,1110,49,23,WHITE,CENTER,true)
		label("Öffne dein Team, wähle einen Spieler und klicke auf „Auf Transferliste“.",80,326,1110,50,19,MUTED,CENTER)
	label("Mitspieler können direkt verhandeln. Auswärtige Vereine kaufen pro Woche mit 22 % Chance zum Marktwert.",55,529,1170,45,18,WHITE,CENTER,true)
	label("Bis zum Wechsel nach dem Spieltag bleibt der Spieler im Team. Erst dann erhältst du das Geld.",55,573,1170,40,17,MUTED,CENTER)
	button("Zum Team   ›",436,634,408,58,team,MINT,INK,20)

func pick_role(r):
	role=r
	offer=0
	market_page=0
	show_market()

func change_market_page(j):
	market_page=j
	offer=j*5
	show_market()

func pick_offer(j):
	offer=j
	show_market()

func market_stats():
	show_skills=not show_skills
	show_market()

func show_market():
	clear("market")
	market=true
	team_bar()
	var t=league.current()
	var group=league.marketplace(t,role)
	offer=clampi(offer,0,maxi(0,group.size()-1))
	market_page=offer/5
	panel(34,170,700,448)
	label("Transferliste",55,183,300,42,23,WHITE,LEFT,true)
	if group.size()>5: pager(market_page,ceili(group.size()/5.0),490,183,change_market_page)
	for j in 4:
		var friends=false
		for item in league.marketplace(t,j):
			if item.owner>=0 and league.s.teams[item.owner].boss!="":
				friends=true
				break
		button(League.POS[j]+("  •" if friends else ""),54+165*j,235,156,40,pick_role.bind(j),MINT if j==role else LIGHT,INK if j==role else WHITE,17)
	for col in [["Spieler",66,190],["Verein",282,175],["Stärke",486,78],["Marktwert",591,110]]:
		label(col[0],col[1],283,col[2],28,15,MUTED,LEFT,true)
	for j in range(market_page*5,mini(group.size(),market_page*5+5)):
		var data=group[j]
		var p=data.p
		var b=button("",52,320+55*(j%5),662,49,pick_offer.bind(j),Color("24575c") if j==offer else ROW,WHITE,16,true,0)
		if j==offer: rect(0,0,4,49,MINT,b)
		label(p.name,14,0,211,49,17,WHITE,LEFT,true,b)
		label(data.source,230,0,192,49,16,BLUE if data.owner>=0 else MUTED,LEFT,false,b)
		label(league.overall(p),421,0,85,49,18,GOLD,CENTER,true,b)
		label(league.money(league.value(p)),514,0,136,49,17,WHITE,CENTER,true,b)
	if group.is_empty():
		label("Keine Angebote auf dieser Position",50,350,659,90,20,MUTED,CENTER)
		return
	var candidate=group[offer]
	var p=candidate.p
	var boss=league.s.teams[candidate.owner].boss if candidate.owner>=0 else ""
	panel(750,170,496,448,PANEL,GOLD)
	label(p.name,774,185,291,42,24,WHITE,LEFT,true)
	button("Zurück" if show_skills else "Werte",1078,188,144,42,market_stats,LIGHT,WHITE,17)
	label("%s   ·   %s   ·   %d Jahre" % [League.POS[p.role],p.nation,p.age],774,229,436,30,17,MUTED)
	label("Anbieter   ·   "+candidate.source+("  /  "+boss if boss!="" else ""),774,267,450,33,17,BLUE,LEFT,true)
	if show_skills:
		for k in 6:
			var y=318+(k%3)*34
			var x=774+232*(k/3)
			label(League.LINES[k],x,y,141,33,16,MUTED)
			label(p.skill[k],x+143,y,52,33,18,WHITE,RIGHT,true)
	else:
		rect(774,321,448,92,ROW)
		label("Stärke",778,329,218,31,16,MUTED,CENTER)
		label("Marktwert",997,329,220,31,16,MUTED,CENTER)
		label(league.overall(p),778,359,218,44,26,WHITE,CENTER,true)
		label(league.money(league.value(p)),997,359,220,44,25,GOLD,CENTER,true)
	rect(774,431,447,2,BORDER)
	label("Gehaltswunsch pro Woche",774,444,270,36,16,MUTED)
	label(league.money(league.asking_wage(p)/1000.0),1024,444,197,36,17,WHITE,RIGHT,true)
	var note="Zuerst verhandelst du mit dem Verein."
	if boss=="" and ceilf(league.value(p)/2.0)>t.cash:
		note="Mindestangebot   ·   "+league.money(ceilf(league.value(p)/2.0))
	label(note,774,487,453,34,17,MUTED,CENTER)
	var title="Verhandeln   ›"
	if t.signed!="": title="Kauf bereits vereinbart"
	elif t.squad.size()>=League.MAX_ROSTER: title="Kader voll"
	elif league.s.week+1>=league.rounds(): title="Transferfenster geschlossen"
	elif t.cash<1: title="Budget zu klein"
	button(title,774,540,448,56,open_talk.bind(candidate),MINT,INK,20,title.begins_with("Verhandeln"))

func open_talk(entry):
	deal_entry=entry
	var t=league.current()
	var p=entry.p
	var d=league.talk(t,p)
	salary=maxi(d.wage_floor+1,league.asking_wage(p))
	bid=maxi(d.floor+1,mini(league.value(p),floori(t.cash)))
	reply=""
	talk_view()

func is_human_deal():
	return deal_entry.owner>=0 and league.s.teams[deal_entry.owner].boss!=""

func adjust_bid(diff):
	var t=league.current()
	var p=deal_entry.p
	var d=league.talk(t,p)
	if d.fee==0: bid=clampi(bid+diff,1,2*league.value(p))
	else: salary=clampi(salary+diff,1,2*league.asking_wage(p))
	talk_view()

func talk_view():
	clear("talk")
	nav("Verhandlung",show_market,"‹   Transferliste")
	var t=league.current()
	var p=deal_entry.p
	var d=league.talk(t,p)
	var personal=d.fee>0
	var ref=league.asking_wage(p) if personal else league.value(p)
	var amount=salary if personal else bid
	var floor_offer=d.wage_floor if personal else d.floor
	var tries=d.salary_attempts if personal else d.tried
	var chance=league.chance(amount,ref)
	var local=is_human_deal() and not personal
	var tone=MINT if personal else GOLD
	panel(55,109,435,502,PANEL,tone)
	pic(art.player(league.color(t.id) if personal else BLUE,false),207,148,120,165)
	label(p.name,70,321,403,54,26,WHITE,CENTER,true)
	label(deal_entry.source+"   ·   Stärke "+str(league.overall(p)),65,381,413,31,17,MUTED,CENTER)
	rect(86,435,370,2,BORDER)
	label("Budget   "+league.money(t.cash),68,453,409,38,19,WHITE,CENTER,true)
	var text="Ablöse vereinbart   ·   "+league.money(d.fee) if personal else "Marktwert   ·   "+league.money(league.value(p))
	label(text,65,503,414,56,20,tone,CENTER,true)
	panel(512,109,712,502)
	label("2 / 2    Gehalt mit dem Spieler" if personal else "1 / 2    Ablöse mit dem Verein",530,127,676,48,25,tone,CENTER,true)
	label(("Gehaltswunsch   "+league.money(ref/1000.0)+" pro Woche") if personal else ("Dein Angebot an "+deal_entry.source),537,189,662,36,18,MUTED,CENTER)
	var big=10 if personal or ref>45 else 5
	for j in 4:
		var delta=[-big,-1,1,big][j]
		button(signed_number(delta),[547,630,1030,1113][j],252,73,55,adjust_bid.bind(delta),LIGHT,WHITE,19)
	label(league.money(amount/1000.0 if personal else amount),707,242,318,70,29,WHITE,CENTER,true)
	if local:
		label(league.s.teams[deal_entry.owner].boss+" entscheidet am selben PC.",530,336,673,51,19,BLUE,CENTER,true)
	else:
		label("Chance auf Zusage   ·   %d %%" % chance,532,328,672,36,19,WHITE,CENTER,true)
		rect(628,376,480,12,LIGHT)
		rect(628,376,4.8*chance,12,MINT if chance>=65 else GOLD)
	var blocked=tries>=3 or amount<=floor_offer or (not personal and amount>t.cash) or (not local and chance==0)
	var hint=reply
	if tries>=3: hint="Keine weiteren Versuche in dieser Woche."
	elif not personal and amount>t.cash: hint="Dein Budget reicht dafür nicht."
	elif not local and chance==0: hint="Mindestangebot   ·   "+league.money(ceilf(ref*0.5)/(1000.0 if personal else 1.0))
	elif personal and d.fee>t.cash:
		blocked=true
		hint="Das Budget reicht nicht mehr für die Ablöse."
	elif floor_offer>0 and amount<=floor_offer: hint="Erhöhe dein Angebot."
	elif hint=="":
		hint="Bei Zusage wird die Ablöse reserviert." if personal else "Noch %d Angebote möglich." % (3-tries)
	label(hint,530,410,677,53,18,RED if blocked else MUTED,CENTER,true)
	button("Gehalt anbieten" if personal else ("An Mitspieler übergeben" if local else "Ablöse anbieten"),598,488,540,64,negotiate,tone,INK,21,not blocked)
	label("Der Wechsel erfolgt nach dem Spieltag. Erst dann erhält der Verkäufer das Geld.",55,637,1171,47,18,MUTED,CENTER)

func negotiate():
	var t=league.current()
	var p=deal_entry.p
	var d=league.talk(t,p)
	if d.fee>0:
		if league.reserve(t,deal_entry,salary):
			league.save()
			success()
			return
		reply="Der Spieler möchte mehr Gehalt."
		salary=mini(league.asking_wage(p)*2,salary+1)
	elif is_human_deal():
		counter=bid
		human_view()
		return
	else:
		if league.offer_club(t,p,bid): reply="Der Verein ist einverstanden."
		else:
			reply="Abgelehnt. Versuche ein höheres Angebot."
			bid+=1
	league.save()
	talk_view()

func human_view():
	clear("human")
	var seller=league.s.teams[deal_entry.owner]
	var buyer=league.current()
	var p=deal_entry.p
	panel(176,82,928,568,PANEL,league.color(seller.id))
	label("Jetzt entscheidet "+seller.boss,186,109,908,58,32,WHITE,CENTER,true)
	label(league.club(buyer.id)+" bietet für "+p.name,185,188,910,52,22,MUTED,CENTER)
	label(league.money(bid),188,243,904,66,36,GOLD,CENTER,true)
	label("Marktwert   "+league.money(league.value(p)),190,311,900,42,18,MUTED,CENTER,true)
	button("−1",402,377,86,52,adjust_counter.bind(-1))
	label("Gegenangebot   "+league.money(counter),488,372,304,60,18,WHITE,CENTER,true)
	button("+1",792,377,86,52,adjust_counter.bind(1))
	button("Ablehnen",213,487,241,61,human_answer.bind(0),LIGHT,WHITE,19)
	button("Kontern",469,487,269,61,human_answer.bind(1),GOLD,INK,19,counter!=bid)
	button("Annehmen",753,487,314,61,human_answer.bind(2),MINT,INK,19)
	label("Der Spieler muss anschließend dem Gehalt zustimmen.",196,573,888,39,18,MUTED,CENTER)

func adjust_counter(diff):
	counter=clampi(counter+diff,1,2*league.value(deal_entry.p))
	human_view()

func human_answer(action):
	var t=league.current()
	var d=league.talk(t,deal_entry.p)
	d.tried+=1
	if action==2: d.fee=bid
	else: d.floor=bid
	league.save()
	if action==1:
		clear("counter")
		panel(245,160,790,395,PANEL,GOLD)
		label(t.boss+" ist wieder dran",260,190,760,49,28,WHITE,CENTER,true)
		label("Gegenangebot   ·   "+league.money(counter),258,265,764,66,31,GOLD,CENTER,true)
		label("Verfügbar   "+league.money(t.cash),260,342,760,37,18,MUTED,CENTER)
		button("Ablehnen",300,435,309,62,counter_answer.bind(false))
		button("Annehmen",650,435,330,62,counter_answer.bind(true),MINT,INK,20,counter<=t.cash)
	else:
		reply="Zurück an "+t.boss+"   ·   "+("Ablöse akzeptiert." if action==2 else "Angebot abgelehnt.")
		bid+=1
		talk_view()

func counter_answer(yes):
	if yes:
		league.talk(league.current(),deal_entry.p).fee=counter
		reply="Jetzt noch das Gehalt vereinbaren."
	else:
		reply="Gegenangebot abgelehnt."
		bid+=1
	league.save()
	talk_view()

func success():
	clear("success")
	panel(220,154,840,409,PANEL,MINT)
	pic(icons.check,608,189,64,64)
	label("Transfer vereinbart",235,273,810,58,33,MINT,CENTER,true)
	label(deal_entry.p.name+" kommt nach dem Spieltag auf deine Bank.",240,344,800,55,21,WHITE,CENTER)
	label(league.money(salary/1000.0)+" Gehalt pro Woche",235,400,810,40,18,MUTED,CENTER)
	button("Zum Verein   ›",442,470,396,58,hub,MINT,INK,20)

func stadium():
	clear("stadium")
	nav("Stadion & Geld")
	var t=league.current()
	var level=t.stadium
	panel(34,95,580,511,PANEL,GOLD)
	var artbox=put(Control.new(),54,117,540,179)
	artbox.clip_contents=true
	pic(bg,0,-89,540,304,artbox)
	for i in 5:
		var col=league.color(t.id) if i<=level else BORDER
		rect(0+i*108,156,106,22,col,artbox)
		if i<=level: rect(4+i*108,159,98,4,col.lightened(0.35),artbox)
	label("Tribüne   ·   Stufe %d / 5" % (level+1),58,305,535,50,24,WHITE,LEFT,true)
	label(league.money(league.stadium_income(t))+" pro Heimspiel",58,363,535,47,25,MINT,LEFT,true)
	if level<4:
		var cost=League.BUILD_COST[level]
		label("Ausbau   +250.000 € pro Heimspiel",58,426,535,36,18,WHITE)
		label("Zusätzlicher Betrieb   15.000 € pro Woche",58,460,535,33,16,MUTED)
		button("Ausbauen   ·   "+league.money(cost) if t.cash>=cost else "Budget reicht nicht",57,520,533,58,ask_upgrade,GOLD,INK,20,t.cash>=cost)
	else: label("Stadion vollständig ausgebaut",58,462,535,65,21,GOLD,CENTER,true)
	panel(636,95,610,511)
	label("Budget",662,112,192,50,24,WHITE,LEFT,true)
	label(league.money(t.cash),850,111,366,52,27,GOLD,RIGHT,true)
	rect(662,179,556,2,BORDER)
	var home=league.opponent(t.id)[1]
	label("Diese Woche   ·   "+("Heimspiel" if home else "Auswärts"),661,191,550,44,19,MUTED,LEFT,true)
	var items=league.statement(t,home)
	if t.partner!=-1 and t.month==3: items.append(["Sponsor ohne Bonus",League.MONTHLY[t.partner]])
	var sum=0.0
	for i in items.size():
		var pair=items[i]
		var y=247+i*37
		sum+=pair[1]
		label(pair[0],662,y,342,36,18,WHITE)
		label(("+" if pair[1]>0 else "")+league.money(pair[1]),982,y,233,36,18,diff_color(pair[1]),RIGHT,true)
	rect(661,522,556,2,BORDER)
	label("Prognose ohne Transfers",661,538,332,47,18,WHITE,LEFT,true)
	label(("+" if sum>0 else "")+league.money(sum),956,538,260,47,22,diff_color(sum),RIGHT,true)
	button("Sponsoren",34,633,303,56,sponsors,LIGHT,WHITE,18)
	button("Gehaltsliste",353,633,261,56,records.bind(1,0),LIGHT,WHITE,18)
	button("Alle Buchungen   ›",636,633,610,56,records.bind(0,0),MINT,INK,20)

func ask_upgrade():
	var t=league.current()
	confirm("Tribüne ausbauen?","Danach erhältst du "+league.money(league.stadium_income(t)+0.25)+" pro Heimspiel.","Für "+league.money(League.BUILD_COST[t.stadium])+" bauen",build_stand,stadium)

func build_stand():
	if league.upgrade(league.current()): league.save()
	stadium()

func records(kind,index):
	clear("records")
	record_type=kind
	var t=league.current()
	var data=[t.ledger,t.squad,t.news][kind]
	nav(["Buchungen","Gehälter pro Woche","Vereinspost"][kind],hub if kind==2 else stadium,"‹   Mein Verein" if kind==2 else "‹   Stadion & Geld")
	panel(78,100,1124,509)
	if data.size()==0: label("Noch keine Einträge.",100,306,1080,55,23,MUTED,CENTER)
	for i in 9:
		var n=index*9+i
		if n>=data.size(): break
		var row=data[n]
		var y=120+i*52
		if i%2==0: rect(95,y,1090,50,ROW)
		if kind==1:
			label(League.SHORT[row.role],114,y,145,50,18,BLUE,LEFT,true)
			label(row.name,252,y,645,50,20,WHITE)
			label(league.money(league.wage(row)/1000.0),916,y,247,50,19,GOLD,RIGHT,true)
		else:
			label("Woche "+str(row[0]),114,y,133,50,16,BLUE,LEFT,true)
			label(row[1],252,y,903 if kind==2 else 640,50,18,WHITE)
			if kind==0: label(("+" if row[2]>0 else "")+league.money(row[2]),903,y,260,50,19,diff_color(row[2]),RIGHT,true)
	if data.size()>9: pager(index,ceili(data.size()/9.0),980,640,record_page)
	label("Aktuelles Budget   ·   "+league.money(t.cash),82,630,682,61,21,GOLD,LEFT,true)
	if kind==2:
		t.read_count=t.get("news_id",0)
		league.save()

func record_page(i):
	records(record_type,i)

func rules(back):
	clear("rules")
	return_to=back
	label("SPIELREGELN",316,0,550,68,17,GOLD,LEFT,true)
	button("Zurück",1094,13,150,43,back)
	var tips=[
		["01   Dein Zug","„Trainieren“ reicht für die ganze Startelf.","Unter „Ändern“ wählst du die Übungen.","Mit „Zug beenden“ gibst du den PC weiter."],
		["02   Training","Wähle bis zu drei Fähigkeiten für eine Einheit pro","Woche. Jede Fähigkeit steigt nach vier Einheiten um","einen Punkt. Einzeltraining ist auch auf der Bank möglich."],
		["03   Chemie und Moral","Viele Nationen und Wechsel senken die Chemie.","Nach acht Spielen ist ein Neuzugang eingespielt.","Die letzten fünf Spiele bestimmen die Moral."],
		["04   Transfers","Biete im Teamfenster Spieler an. Pro Woche gibt es","22 % Chance auf einen externen Kauf. Freunde dürfen","mitbieten. Bezahlt wird erst nach dem Spieltag."],
		["05   Mehr","Hier findest du Tabelle, Taktik, Analysen, Post,","Stadion und Sponsoren. Ein Sponsor zahlt nach","jeweils vier Spielwochen automatisch aus."],
		["06   Meisterschaft","Sieg 3 Punkte, Remis 1 Punkt. Danach entscheiden","Tordifferenz, erzielte Tore und Vereinsnummer.","Nach der Rückrunde gewinnt der Tabellenerste."]]
	for i in 6:
		var x=34+i%2*614
		var y=96+i/2*181
		var tip=tips[i]
		panel(x,y,598,163,PANEL,MINT if i%2==0 else GOLD)
		label(tip[0],x+22,y+12,551,39,22,WHITE,LEFT,true)
		for j in 3: label(tip[j+1],x+22,y+55+j*29,559,30,17,MUTED)
	label("Automatische Speicherung ab Saisonstart    /    Esc  Zurück oder Menü    /    F11  Vollbild",36,643,1210,54,18,GOLD,CENTER,true)

func toggle_table():
	full_table=not full_table
	table()

func open_table(back):
	full_table=false
	return_to=back
	rank_page=0
	table()

func change_rank(p):
	rank_page=p
	table()

func table():
	clear("table")
	var order=league.ranking()
	var champion=order[0]
	var final_week=league.s.week+1==league.rounds() and league.s.phase=="results"
	label(week_text(),316,0,550,68,19,MUTED,LEFT,true)
	button("Kurzansicht" if full_table else "Alle Werte",870,13,200,43,toggle_table,LIGHT,WHITE,17)
	button("Zurück",1094,13,150,43,return_to)
	if final_week:
		badge(champion.id,36,82,3)
		label("Meister   ·   "+league.club(champion.id),110,80,610,62,32,GOLD,LEFT,true)
		label(champion.boss if champion.boss!="" else "Computer",715,81,285,60,21,WHITE,LEFT,true)
	else: label("Ligatabelle",34,78,580,59,32,WHITE,LEFT,true)
	if order.size()>10: pager(rank_page,ceili(order.size()/10.0),1024,94,change_rank)
	panel(34,150,1212,469)
	if not full_table:
		for col in [["Platz",46,92],["Verein",190,277],["Manager",505,230],["Spiele",760,116],["Tore",911,121],["Punkte",1072,141]]:
			label(col[0],col[1],154,col[2],38,16,MUTED,LEFT if col[2]>=200 else CENTER,true)
		for j in 10:
			var i=rank_page*10+j
			if i>=order.size(): break
			var t=order[i]
			var y=196+j*41
			if j%2==0: rect(40,y,1200,40,ROW)
			if i==0: rect(36,y,4,40,GOLD)
			label(i+1,46,y,92,40,19,GOLD if i==0 else WHITE,CENTER,true)
			badge(t.id,140,y+3,1.7)
			label(league.club(t.id),190,y,295,40,19,WHITE,LEFT,true)
			label(t.boss if t.boss!="" else "Computer",505,y,245,40,18,MINT if t.boss!="" else MUTED)
			label(t.w+t.d+t.l,760,y,116,40,18,WHITE,CENTER)
			label("%d : %d" % [t.gf,t.ga],911,y,121,40,18,WHITE,CENTER)
			label(t.pts,1072,y,141,40,21,GOLD,CENTER,true)
		return
	for col in [["#",37,60],["SP",525,60],["S",591,50],["U",645,50],["N",699,50],["TORE",754,100],["DIFF",863,72],["FORM",954,164],["PKT",1135,90]]:
		label(col[0],col[1],154,col[2],38,15,MUTED,CENTER,true)
	label("VEREIN",144,154,180,38,15,MUTED,LEFT,true)
	label("MANAGER",345,154,169,38,15,MUTED,LEFT,true)
	for j in 10:
		var i=rank_page*10+j
		if i>=order.size(): break
		var t=order[i]
		var y=196+j*41
		if j%2==0: rect(40,y,1200,40,ROW)
		if i==0: rect(36,y,4,40,GOLD)
		label(i+1,36,y,60,40,18,GOLD if i==0 else WHITE,CENTER,true)
		badge(t.id,100,y+3,1.7)
		label(league.club(t.id),144,y,193,40,18,WHITE,LEFT,true)
		label("Computer" if t.boss=="" else t.boss,345,y,173,40,16,MUTED if t.boss=="" else MINT)
		label(t.w+t.d+t.l,525,y,60,40,17,WHITE,CENTER)
		for k in 3: label([t.w,t.d,t.l][k],591+k*54,y,50,40,17,WHITE,CENTER)
		label("%d : %d" % [t.gf,t.ga],754,y,100,40,17,WHITE,CENTER)
		label(signed_number(t.gf-t.ga),863,y,72,40,17,WHITE,CENTER)
		for k in t.form.size():
			var c={"S":MINT,"U":GOLD,"N":RED}[t.form[k]]
			rect(962+k*30,y+7,25,26,c)
			label(t.form[k],962+k*30,y+7,25,26,15,INK,CENTER,true)
		label(t.pts,1135,y,90,40,22,GOLD,CENTER,true)
	label("SP  Spiele      S  Siege      U  Unentschieden      N  Niederlagen      DIFF  Tordifferenz      PKT  Punkte",36,639,1210,50,16,MUTED,CENTER)

func kick():
	clear("kick",true)
	panel(300,148,680,423,PANEL,GOLD)
	label(week_text(),330,174,620,37,22,GOLD,CENTER,true)
	label("Alle Züge sind fertig",310,227,660,64,36,WHITE,CENTER,true)
	label("Jetzt spielt die ganze Liga.",330,299,620,42,21,MUTED,CENTER)
	button("Anpfiff   ›",365,374,550,65,start_matches,MINT,INK,25)
	button("Direkt zum Ergebnis",365,460,550,55,instant,LIGHT,WHITE,18)

func instant():
	league.play()
	collect_games()
	show_outcome()

func start_matches():
	league.play()
	collect_games()
	minute=0
	elapsed=0.0
	live_page=0
	live()

func collect_games():
	human_games=[]
	cpu_games=[]
	var by_team={}
	for i in league.s.games.size():
		var g=league.s.games[i]
		by_team[g.a]=i
		by_team[g.b]=i
		if league.s.teams[g.a].boss=="" and league.s.teams[g.b].boss=="": cpu_games.append(i)
	var included={}
	for p in league.s.people:
		var i=by_team[p.id]
		if not included.has(i):
			human_games.append(i)
			included[i]=true
	selected_game=human_games[0]
	page=selected_game/6

func change_games(p):
	page=p
	select_game(page*6)

func select_game(i):
	selected_game=i
	results()

func match_list():
	var games=league.s.games
	panel(34,103,572,493)
	label("Ergebnisse",53,117,277,49,26,WHITE,LEFT,true)
	if games.size()>6: pager(page,ceili(games.size()/6.0),365,120,change_games)
	for j in 6:
		var i=page*6+j
		if i>=games.size(): break
		var g=games[i]
		var b=button("",49,179+j*61,542,55,select_game.bind(i),Color("24575c") if selected_game==i else ROW,WHITE,18,true,0)
		badge(g.a,8,12,1.5,b)
		badge(g.b,505,12,1.5,b)
		label(league.club(g.a),44,0,180,55,17,WHITE if league.s.teams[g.a].boss=="" else MINT,LEFT,true,b)
		label(league.club(g.b),319,0,178,55,17,WHITE if league.s.teams[g.b].boss=="" else MINT,RIGHT,true,b)
		label("%d : %d" % [g.x,g.y],224,0,94,55,21,GOLD,CENTER,true,b)
	label("Wähle ein Spiel für die Detailansicht.",52,548,520,36,16,MUTED,CENTER)

func live_switch(p):
	live_page=p
	live()

func live():
	clear("live")
	label("KONFERENZ   /   "+week_text(),310,0,340,68,17,MINT,LEFT,true)
	match_clock=label("0′",639,0,109,66,28,GOLD,CENTER,true)
	if human_games.size()>4: pager(live_page,ceili(human_games.size()/4.0),763,14,live_switch)
	button("Zum Ergebnis   ›",1025,13,232,42,show_outcome,LIGHT,WHITE,18)
	views=[]
	var amount=mini(human_games.size()-4*live_page,4)
	for j in amount:
		build_tile(human_games[live_page*4+j],j,amount)
	rect(0,622,1280,98,PANEL)
	rect(0,622,1280,3,BORDER)
	label("LIGATICKER",24,628,141,42,16,GOLD,LEFT,true)
	label("LIVE",24,667,135,40,15,MINT,LEFT,true)
	ticker=label("",163,628,1094,42,17,WHITE,LEFT,true)
	ticker_event=label("",163,668,1094,40,16,MUTED)
	update_live()

func manager_or_team(id):
	var t=league.s.teams[id]
	return t.boss if t.boss!="" else "Computer"

func build_tile(index,j,amount):
	var g=league.s.games[index]
	var small=amount>2
	var x=20+(j%2)*628
	var y=80+(j/2)*271
	var w=1240 if amount==1 else 612
	var h=259 if small else 530
	var field_width=332 if small else (724 if amount==1 else 578)
	var fh=roundi(field_width*94/160.0)
	var fx=x+(w-field_width)/2
	var fy=y+(37 if small else (53 if amount==1 else 101))
	panel(x,y,w,h)
	var colors=[league.color(g.a),league.color(g.b)]
	var a=colors[0]
	var b=colors[1]
	if Vector3(a.r,a.g,a.b).distance_to(Vector3(b.r,b.g,b.b))<0.51:
		colors[1]=Color("ff754f") if a.b>a.r or a.g>a.r else Color("4fdfff")
	var board=preload("res://field.gd").new()
	put(board,fx,fy,field_width,fh)
	board.setup(league,g,pitch,ball,colors)
	var score=label("0 : 0",x+w/2-67,y,134,36 if small else 51,22 if small else 29,GOLD,CENTER,true)
	for side in 2:
		var id=g.a if side==0 else g.b
		var accent=colors[side]
		var align=LEFT if side==0 else RIGHT
		rect(x if side==0 else x+w-6,y,6,36 if small else 50,accent)
		var heading_x=x+16 if side==0 else x+w/2+68
		label(manager_or_team(id),heading_x,y,w/2-84,36 if small else 50,17 if small else 22,accent,align,true)
		if amount==2:
			badge(id,x+15 if side==0 else x+w-51,y+51,2)
			label(league.club(id),x+65 if side==0 else x+w-290,y+48,225,43,20,WHITE,align,true)
		else:
			var lane=(w-field_width)/2
			var edge=x if side==0 else x+w-lane
			var factor=3 if small else 5
			badge(id,edge+lane/2-9*factor,fy+fh/2-42 if small else fy+fh/2-84,factor)
			label(league.club(id),edge+2,fy+fh/2+(24 if small else 32),lane-4,38,15 if small else 23,WHITE,CENTER,true)
	var text_y=fy+fh+(0 if small else 4)
	var state=label("",x+12,text_y,w-24,33 if small else 42,16 if small else 20,WHITE,CENTER,true)
	if amount==2:
		label("HEIM",x+17,y+482,118,32,14,colors[0],LEFT,true)
		label("AUSWÄRTS",x+w-141,y+482,124,32,14,colors[1],RIGHT,true)
		rect(x+146,y+496,w-292,3,BORDER)
	views.append({"board":board,"index":index,"score":score,"state":state,"colors":colors})

func running_score(g,moment):
	var home=0
	var away=0
	for event in g.events:
		if event[3]>moment: break
		if event[1]==g.a: home+=1
		else: away+=1
	return "%d : %d" % [home,away]

func update_live():
	var fraction=clampf(elapsed/MATCH_TIME,0.0,1.0)
	var now=fraction*90.0
	minute=ceili(now)
	match_clock.text=str(minute)+"′"
	for view in views:
		var field=view.board
		field.seek(fraction)
		view.score.text=running_score(league.s.games[view.index],now)
		view.state.text=field.action_text
		view.state.add_theme_color_override("font_color",GOLD if field.celebrate else view.colors[field.color_side])
	var line=[]
	var feed=cpu_games if not cpu_games.is_empty() else human_games
	var offset=(int(elapsed/3.5)*3)%feed.size() if feed.size()>3 else 0
	var last=null
	for i in feed:
		var g=league.s.games[i]
		for e in g.events:
			if e[3]>now: break
			if last==null or e[3]>last[3]: last=e
	for j in mini(3,feed.size()):
		var g=league.s.games[feed[(offset+j)%feed.size()]]
		line.append("%s   %s   %s" % [league.club(g.a),running_score(g,now),league.club(g.b)])
	ticker.text="     /     ".join(line)
	ticker_event.text="Alle Partien laufen." if last==null else "%d′    Tor für %s   ·   %s" % [last[0],league.club(last[1]),last[2]]

func verdict(f,a):
	return ["GEWONNEN",MINT] if f>a else (["VERLOREN",RED] if f<a else ["UNENTSCHIEDEN",GOLD])

func show_outcome():
	clear("outcome",true)
	timer_left=2.0
	rect(0,0,1280,720,Color("060d20bc"))
	label("ABPFIFF   /   "+week_text(),0,27,1280,65,28,WHITE,CENTER,true)
	var n=mini(8,league.s.people.size())
	var cols=2 if n>1 else 1
	var rows=ceili(float(n)/cols)
	var h=mini(211,536/rows)
	for j in n:
		var t=league.s.teams[league.s.people[j].id]
		var r=t.last_result
		var v=verdict(r[0],r[1])
		var x=342 if n==1 else 34+(j%2)*615
		var y=363-rows*h/2+j/cols*h
		panel(x,y,596,h-13,PANEL,v[1])
		badge(t.id,x+26,y+(h-73)/2,3)
		label(t.boss,x+104,y+9,335,35,20,WHITE,LEFT,true)
		label(v[0],x+103,y+(h-55)/2,353,43,28,v[1],LEFT,true)
		label("%d : %d" % [r[0],r[1]],x+424,y+(h-69)/2,160,56,39,GOLD,CENTER,true)
		label(league.club(t.id)+"  ·  "+league.club(r[2]),x+104,y+h-52,425,32,16,MUTED)
	if league.s.people.size()>n: label("Weitere Ergebnisse in der Übersicht",0,634,1280,32,18,WHITE,CENTER,true)

func _process(delta):
	clock+=delta
	if screen=="menu": menu_ball.position.y=592-abs(sin(clock*2.0))*15
	if screen=="live":
		elapsed+=delta
		update_live()
		if elapsed>=MATCH_TIME: show_outcome()
	elif screen=="outcome" or screen=="recap":
		timer_left-=delta
		ui.modulate.a=clampf(timer_left/0.22,0.0,1.0)
		if timer_left<=0.0:
			if screen=="outcome": results()
			else: hub()

func results():
	clear("results")
	var s=league.s
	if selected_game>=s.games.size():
		page=0
		selected_game=0
	var final_week=s.week+1==league.rounds()
	label("ABPFIFF    /    "+week_text(),316,0,550,68,17,GOLD,LEFT,true)
	button("Menü",1105,13,141,43,menu)
	match_list()
	var g=s.games[selected_game]
	panel(624,103,622,493,PANEL,GOLD)
	badge(g.a,718,135,4)
	badge(g.b,1081,135,4)
	label("%d : %d" % [g.x,g.y],814,137,242,80,47,GOLD,CENTER,true)
	label(league.club(g.a),631,228,249,44,22,WHITE,CENTER,true)
	label(league.club(g.b),992,228,249,44,22,WHITE,CENTER,true)
	for i in 2:
		var t=s.teams[g.a if i==0 else g.b]
		label(League.FORM_NAMES[t.shape]+"   ·   "+League.TACTICS[t.tac],631+i*361,273,249,33,17,MUTED,CENTER)
	if g.has("analysis"): button("Analyse",869,258,132,44,analysis,LIGHT,WHITE,17)
	rect(650,321,570,2,BORDER)
	if g.events.is_empty(): label("Keine Tore",646,359,578,98,22,MUTED,CENTER)
	var counts=[0,0]
	for e in g.events:
		var side=0 if e[1]==g.a else 1
		label("%d'   %s" % [e[0],e[2]],654+side*293,333+counts[side]*27,272,27,17,WHITE,LEFT if side==0 else RIGHT)
		counts[side]+=1
	if final_week:
		var first=league.ranking()[0]
		var boss=first.boss if first.boss!="" else "Computer"
		pic(art.trophy(),36,621,64,72)
		label("Meister   ·   "+league.club(first.id),120,623,451,40,22,GOLD,LEFT,true)
		label(boss+"    /    Saison "+str(league.s.season),120,662,450,31,17,WHITE)
		button("Abschlusstabelle",582,630,295,56,open_table.bind(results),LIGHT,WHITE,19)
		button("Nächste Saison   ›",902,630,343,56,confirm_season,GOLD,INK,21)
	else:
		button("Zur Tabelle",34,630,293,56,open_table.bind(results),LIGHT,WHITE,20)
		button("Nächste Woche   ›",902,630,343,56,next_week,MINT,INK,21)

func confirm_season():
	clear("confirm",true)
	return_to=results
	panel(226,148,828,424,PANEL,GOLD)
	label("Weiter in Saison "+str(league.s.season+1)+"?",245,178,790,58,32,WHITE,CENTER,true)
	label("Ihr behaltet eure Spieler, Trainingsfortschritte, Stadien und Budgets.",249,258,782,40,20,MINT,CENTER,true)
	label("Alle starten gesund. Verträge mit Sponsoren und Transferlisten enden.",249,316,782,36,18,MUTED,CENTER)
	label("Tabelle, Saisonanalysen und Buchungsliste beginnen neu.",249,355,782,36,18,MUTED,CENTER)
	button("Zurück",282,450,313,62,results)
	button("Saison starten   ›",621,450,375,62,continue_season,GOLD,INK,21)

func continue_season():
	if league.next_season():
		page=0
		selected_game=0
		resume_game()

func next_week():
	league.advance()
	page=0
	selected_game=0
	resume_game()

func last_match():
	if not league.current().history.is_empty(): open_report(league.current().history[0],0,-1)

func open_report(g,index,keeper):
	review=g
	return_analysis=history.bind(index,keeper)
	var side=0 if g.a==league.current().id else 1
	var shot=0
	for e in g.analysis.log:
		if e.side==side: continue
		if e.goal: break
		shot+=1
	if shot>=g.analysis.shots[1-side]: shot=0
	keeper_report(side,shot)

func history(index=0,keeper=-1):
	clear("history")
	var t=league.current()
	nav("Torwartbilanz")
	var data=[]
	var keepers=[-1]
	var names=["Alle Torhüter"]
	var on=0
	var free=0
	var goals=0
	var reference=0
	var expected=0.0
	for g in t.history:
		var side=0 if g.a==t.id else 1
		var m=g.analysis
		var uid=m.keeper_ids[side]
		if uid not in keepers:
			keepers.append(uid)
			names.append(m.keepers[side])
		if keeper>=0 and keeper!=uid: continue
		var shots=0
		var conceded=0
		var xgot=0.0
		var reference_goals=0
		for e in m.log:
			if e.side==side or e.wide: continue
			shots+=1
			if e.space>=8: free+=1
			if e.goal: conceded+=1
			if e.aim>=e.threshold: reference_goals+=1
			xgot+=e.aim
		reference+=reference_goals
		expected+=xgot
		on+=shots
		goals+=conceded
		data.append([g,side,shots,conceded,xgot,reference_goals])
	var k=keepers.find(keeper)
	badge(t.id,39,89,3)
	label(league.club(t.id),116,80,333,42,24,WHITE,LEFT,true)
	button(names[k]+("   ›" if keepers.size()>1 else ""),115,124,266,37,history.bind(0,keepers[(k+1)%keepers.size()]),LIGHT,WHITE,16,keepers.size()>1)
	var rate="%d %%" % roundi((on-goals)*100.0/on) if on>0 else "–"
	var values=[data.size(),on,on-goals,goals,rate,"%.2f" % expected]
	for j in 6:
		var x=407+j*141
		label(["Spiele","Aufs Tor","Gehalten","Gegentore","Haltequote","xG aufs Tor"][j],x,84,137,32,16,MUTED,CENTER,true)
		label(values[j],x,117,137,42,26,GOLD if j==3 else WHITE,CENTER,true)
	panel(34,184,1212,350)
	for h in [["Woche",59,80],["Gegner",162,210],["Torwart",411,210],["Aufs Tor",662,112],["Paraden",793,117],["Tore",935,98],["xG aufs Tor",1052,130]]:
		label(h[0],h[1],193,h[2],33,16,MUTED,LEFT if h[1]<650 else CENTER,true)
	for j in 6:
		var pos=index*6+j
		if pos>=data.size(): break
		var line=data[pos]
		var g=line[0]
		var b=button("",49,233+j*48,1182,44,open_report.bind(g,index,keeper),ROW if j%2==0 else PANEL,WHITE,17,true,0)
		var opponent=league.club(g.b if line[1]==0 else g.a)
		for f in [[str(g.week),10,80],[opponent,113,237],[g.analysis.keepers[line[1]],362,223],[line[2],613,112],[line[2]-line[3],744,117],[line[3],886,98],["%.2f" % line[4],1003,130]]:
			label(f[0],f[1],0,f[2],44,17,GOLD if f[1]==886 else WHITE,LEFT if f[1]<600 else CENTER,true,b)
		label("›",1132,0,45,44,23,BLUE,CENTER,true,b)
	var difference=reference-goals
	var verdict="Gleich viele Gegentore wie mit einem 70er-Torwart."
	if difference>0: verdict="%d Gegentor%s weniger als mit einem 70er-Torwart." % [difference,"" if difference==1 else "e"]
	if difference<0: verdict="%d Gegentor%s mehr als mit einem 70er-Torwart." % [-difference,"" if difference==-1 else "e"]
	label(verdict+"   ·   "+str(free)+" von "+str(on)+" Schüssen aufs Tor mit mindestens 8 m Platz.",34,546,1212,39,19,WHITE,CENTER,true)
	label("Verglichen werden dieselben Schüsse. xG aufs Tor schätzt ihre Gefahr vor dem Einfluss des Torwarts.",36,586,1208,36,17,MUTED,CENTER)
	label("Spiel anklicken für alle Abschlüsse   ·   Erfasst ab Flutlicht 5",44,642,898,43,18,BLUE,LEFT,true)
	if data.size()>6: pager(index,ceili(data.size()/6.0),1010,642,history.bind(keeper))

func analysis():
	review=league.s.games[selected_game]
	return_analysis=results
	comparison()

func report_top(active):
	var g=review
	button("Vergleich",302,13,142,43,comparison,MINT if active<0 else LIGHT,INK if active<0 else WHITE,17)
	if g.analysis.has("log"):
		for j in 2:
			var id=g.a if j==0 else g.b
			button("TW  ·  "+league.club(id),456+j*284,13,274,43,keeper_report.bind(j,0),MINT if active==j else LIGHT,INK if active==j else WHITE,16)
	button("Zurück",1068,13,175,43,return_analysis,LIGHT,WHITE,17)

func keeper_report(side,index):
	if not review.has("analysis") or not review.analysis.has("log"):
		if review.has("analysis"): comparison()
		else: hub()
		return
	clear("analysis")
	report_top(side)
	var m=review.analysis
	var shots=[]
	var parades=0
	var on=0
	var free=0
	var faced=0.0
	var stopped=0
	var missed=0
	for e in m.log:
		if e.side==side: continue
		shots.append(e)
		if e.wide: continue
		on+=1
		faced+=e.aim
		if not e.goal: parades+=1
		if not e.goal and e.aim>=e.threshold: stopped+=1
		if e.goal and e.aim<e.threshold: missed+=1
		if e.space>=8: free+=1
	var id=review.a if side==0 else review.b
	var item=shots[index]
	badge(id,36,90,3)
	label(item.keeper,110,78,308,46,24,WHITE,LEFT,true)
	label("Torwartstärke "+str(item.keeper_skill),111,122,308,32,17,GOLD)
	var vals=[str(on),str(parades),str(on-parades),("%d %%" % roundi(parades*100.0/on)) if on>0 else "–","%.2f" % faced]
	for j in 5:
		var x=416+j*167
		label(["Aufs Tor","Gehalten","Gegentore","Haltequote","xG aufs Tor"][j],x,82,161,33,16,MUTED,CENTER,true)
		label(vals[j],x,115,161,43,26,GOLD if j==2 else WHITE,CENTER,true)
	panel(34,178,571,414)
	label("Schüsse auswählen",56,193,497,41,21,WHITE,LEFT,true)
	label("Minute",57,242,88,31,14,MUTED)
	label("Schütze",150,242,214,31,14,MUTED)
	label("xG",345,242,65,31,14,MUTED,CENTER)
	label("Ergebnis",426,242,147,31,14,MUTED,RIGHT)
	for j in shots.size():
		var e=shots[j]
		var y=277+j*38
		var b=button("",49,y,540,36,keeper_report.bind(side,j),Color("24575c") if j==index else (ROW if j%2==0 else PANEL),WHITE,16,true,0)
		if j==index: rect(0,0,4,36,MINT,b)
		label(str(e.time)+"′",12,0,80,36,16,WHITE,LEFT,true,b)
		label(e.name,101,0,191,36,16,WHITE,LEFT,true,b)
		label("%.2f" % e.xg,296,0,65,36,16,WHITE,CENTER,false,b)
		label("Tor" if e.goal else ("Vorbei" if e.wide else "Parade"),370,0,155,36,16,RED if e.goal else (MUTED if e.wide else MINT),RIGHT,true,b)
	panel(623,178,623,414,PANEL,RED if item.goal else MINT)
	label("%d′   %s   ·   %s" % [item.time,item.name,"Flanke" if item.cross else "Pass"],644,189,578,39,20,WHITE,LEFT,true)
	pic(pitch,644,242,270,159)
	var here=item.spot
	var there=item.dest
	if item.has("pass_from"):
		for j in 14:
			var start=item.pass_from.lerp(here,j/14.0)
			rect(644+start.x*270/160,242+start.y*159/94,3,3,BLUE)
		var d=item.def_spot
		rect(640+d.x*270/160,238+d.y*159/94,9,9,INK)
		rect(642+d.x*270/160,240+d.y*159/94,5,5,RED)
	for j in 15:
		var at=here.lerp(there,j/14.0)
		rect(644+at.x*270/160,242+at.y*159/94,4,4,GOLD)
	pic(ball,638+here.x*270/160,236+here.y*159/94,16,16)
	for j in 5:
		var pair=[["Distanz","%.1f m" % item.distance],["Gegnerabstand","%.1f m" % item.space],["Abschluss",str(item.skill)],["Torwart",str(item.keeper_skill)],["Druck","%d %%" % roundi(100*item.pressure)]][j]
		label(pair[0],943,237+34*j,160,32,16,MUTED)
		label(pair[1],1108,237+34*j,111,32,17,WHITE,RIGHT,true)
	label("Pass   "+item.provider,644,407,246,34,16,BLUE)
	label("Gegner   "+item.marker+"   (AB "+str(item.defender)+")",884,407,337,34,16,RED,RIGHT)
	var verdict_text="Der Ball ging am Tor vorbei. Kein Eingriff nötig."
	if not item.wide:
		if item.goal:
			verdict_text="Auch ein 70er-Torwart hätte diesen Ball nicht gehalten." if item.aim>=item.threshold else "Ein 70er-Torwart hätte diesen Ball im Modell gehalten."
		else:
			verdict_text="Die Stärke des Torwarts war entscheidend für die Parade." if item.aim>=item.threshold else "Auch ein 70er-Torwart hätte den Schuss gehalten."
	label(verdict_text,644,449,580,40,17,WHITE,LEFT,true)
	if not item.wide:
		var need=preload("res://engine.gd").minimum_keeper(item.aim,item.threshold)
		var note="Bei dieser Platzierung haltbar ab Torwartstärke "+str(need)+"."
		if need>99: note="Selbst ein 99er hätte den Schuss kassiert."
		elif need==1: note="Im Modell hält jeder Torwart diesen Schuss."
		label(note,644,491,580,33,17,GOLD)
		label("Schuss %.3f   ·   Mit Torwart %.3f   ·   Tor ab %.3f" % [item.aim,item.adjusted,item.threshold],644,532,583,34,16,MUTED)
	else: label("Dieser Versuch zählt nicht zur Haltequote.",644,507,580,39,16,MUTED)
	var summary="%d von %d Schüssen aufs Tor mit mindestens 8 m Platz. " % [free,on]
	if on==0: summary="Alle Schüsse gingen am Tor vorbei. "
	if stopped>0: summary+="Der Keeper hielt %d mehr als ein 70er." % stopped
	elif missed>0: summary+="Ein 70er-Torwart hätte %d mehr gehalten." % missed
	else: summary+="Ein 70er-Torwart hätte gleich viele Gegentore kassiert."
	label(summary,34,608,1212,40,18,WHITE,CENTER,true)
	var advice="xG bewertet die Chance vor dem Schuss. xG aufs Tor zählt nur platzierte Schüsse gegen einen 70er-Torwart."
	if not m.center[side]: advice="Vorne fehlt ein gelernter Mittelstürmer. Das kostet sechs Angriffspunkte und eine Chance."
	elif free>=3: advice="Tipp   ·   Probier eine Fünferkette oder Konter, um die Abwehr zu stärken."
	label(advice,34,652,1212,41,17,BLUE,CENTER)

func comparison():
	clear("analysis")
	report_top(-1)
	var g=review
	var m=g.analysis
	panel(75,90,1130,530)
	for j in 2:
		var id=g.a if j==0 else g.b
		badge(id,112+j*1000,117,3)
		label(league.club(id),187+j*537,113,366,47,24,WHITE,LEFT if j==0 else RIGHT,true)
		label(League.FORM_NAMES[m.shapes[j]]+"   ·   "+League.TACTICS[m.get("plans",[league.s.teams[g.a].tac,league.s.teams[g.b].tac])[j]],187+j*537,158,366,30,17,MUTED,LEFT if j==0 else RIGHT)
	label("%d : %d" % [g.x,g.y],535,111,210,65,41,GOLD,CENTER,true)
	var data=[["Ballbesitz",m.possession],["Pässe",m.passes],["Schüsse",m.shots],["Erwartete Tore",m.xg],["Abwehr",[m.ratings[0][0],m.ratings[1][0]]],["Mittelfeld",[m.ratings[0][1],m.ratings[1][1]]],["Angriff",[m.ratings[0][2],m.ratings[1][2]]],["Taktikbonus",m.tactics]]
	for i in data.size():
		var y=208+i*49
		var vals=data[i][1]
		label(data[i][0],500,y,280,41,18,WHITE,CENTER,true)
		for j in 2:
			var txt=("%.2f" % vals[j]) if i==3 else str(roundi(vals[j]))
			if i==0: txt+=" %"
			if i==7: txt=signed_number(vals[j])
			var c=MINT if vals[j]>vals[1-j] else MUTED
			var ratio=clampf((vals[j]+6.0)/(vals[0]+vals[1]+12.0),0,1)
			label(txt,105+986*j,y,85,41,20,c,CENTER,true)
			rect(205+j*601,y+16,267,10,BORDER)
			rect(205+j*601+(1-j)*(1-ratio)*267,y+16,267*ratio,10,c)
	var chance_a=m.xg[0]/m.shots[0]
	var chance_b=m.xg[1]/m.shots[1]
	var a=league.club(g.a)
	var b=league.club(g.b)
	var context="Beide Teams kamen gleich oft zum Abschluss."
	if m.shots[0]!=m.shots[1]:
		var leader=0 if m.shots[0]>m.shots[1] else 1
		context="%s erspielte sich %d Schüsse mehr" % [a if leader==0 else b,absi(m.shots[0]-m.shots[1])]
		context+=" durch das stärkere Mittelfeld." if m.ratings[leader][1]>m.ratings[1-leader][1] else "."
	label(context,45,629,1190,35,18,WHITE,CENTER,true)
	label("Chancenqualität pro Schuss    ·    %s  %.2f    /    %s  %.2f" % [a,chance_a,b,chance_b],45,663,1190,34,17,MUTED,CENTER)
