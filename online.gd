extends "res://main.gd"
# Online: Der Browser des Gastgebers hält die Liga, alle ziehen gleichzeitig.

const TURN_TIME=180.0
var server=false   # true = dieser Browser ist der Gastgeber
var room=League.new()
var s_left=0.0
var from=0
var me=randi_range(2,2000000000)
var code=""
var bridge
var cb
var online={}   # Server: peer -> Name
var seats={}     # Server: Name -> Team-ID
var sent={}      # Server: Team-ID -> [team, deals]
var ready_ids={}
var stage="lobby"
var left=0.0
var my_id=-1
var locked=false
var my_name=""
var info:Label
var clock_label:Label

func _ready():
	super()
	var layer=CanvasLayer.new()
	add_child(layer)
	clock_label=Label.new()
	clock_label.position=Vector2(850,22)
	clock_label.add_theme_font_size_override("font_size",24)
	clock_label.add_theme_color_override("font_color",GOLD)
	layer.add_child(clock_label)
	if OS.has_feature("web"):
		bridge=JavaScriptBridge.get_interface("window")
		cb=JavaScriptBridge.create_callback(_net)
		bridge.fl_cb=cb

# ---------- Transport über einen öffentlichen MQTT-Broker ----------
func tx(to,what,args=[]):
	var raw=var_to_bytes([me,what,args])
	var data="%d:%s" % [raw.size(),Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_GZIP))]
	if (to==1 and server) or to==me: handle.call_deferred(data)
	else: bridge.fl_send("h" if to==1 else str(to),data)

func _net(a):
	if a[0]=="open": tx(1,"join",[my_name])
	elif a[0]=="error": offline("Keine Verbindung zum Vermittler.")
	else: handle(a[0])

func handle(data):
	var cut=data.find(":")
	var n=data.left(cut).to_int()
	if n<=0 or n>(1<<24): return
	var msg=bytes_to_var(Marshalls.base64_to_raw(data.substr(cut+1)).decompress(n,FileAccess.COMPRESSION_GZIP))
	if not msg is Array or msg.size()!=3: return
	from=msg[0]
	var what=msg[1]
	var server_calls=["join","begin","submit","ready_next"]
	if (what in server_calls and server) or what in ["rejected","lobby","sync"]:
		callv(what,msg[2])

# ---------- Client ----------
func menu():
	if my_id>=0:
		if locked: return
		if league.s.phase=="results": results()
		else: hub()
		return
	clear("join",true)
	panel(390,170,500,420)
	label("FLUTLICHT ONLINE",390,185,500,50,30,WHITE,CENTER,true)
	field(440,260,400,54,"Dein Name",my_name,16,true).text_changed.connect(func(v): my_name=v)
	field(440,325,400,54,"Raumcode (zum Beitreten)",code,8,true).text_changed.connect(func(v): code=v)
	button("Beitreten   ›",440,400,400,60,connect_now.bind(false),MINT,INK,23)
	button("Neuen Raum erstellen",440,475,400,52,connect_now.bind(true),LIGHT,WHITE,19)
	info=label("",400,540,480,40,17,MUTED,CENTER)

func connect_now(host):
	my_name=my_name.strip_edges()
	code=code.strip_edges().to_upper()
	if my_name.length()<2 or (not host and code.length()<4):
		info.text="Bitte Name und Raumcode eingeben."
		return
	if bridge==null:
		info.text="Online geht nur in der Web-Version."
		return
	server=host
	if host:
		code=""
		for i in 6: code+="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"[randi()%32]
		room.save_path="user://online_host.save"
		stage="lobby"
		online={}
		seats={}
	info.text="Verbinde …"
	bridge.fl_open(code,"h" if host else "",str(me))

func offline(text):
	bridge.fl_close()
	server=false
	my_id=-1
	locked=false
	left=0.0
	league.s={}
	menu()
	info.text=text

func rejected(text):
	offline(text)

func lobby(list,host):
	clear("lobby",true)
	panel(340,100,600,520)
	label("Raum %s · %d Spieler" % [code,list.size()],340,120,600,50,30,WHITE,CENTER,true)
	for i in mini(list.size(),20):
		label(list[i],370+(i%2)*280,190+(i/2)*34,260,32,20,WHITE,CENTER)
	if host: button("Liga starten   ›",440,540,400,60,func(): tx(1,"begin"),MINT,INK,23)
	else: label("Der erste Spieler startet die Liga.",340,545,600,50,19,MUTED,CENTER)

func sync(state,id,phase,seconds,done):
	league.s=state
	my_id=id
	left=seconds
	locked=done
	for i in league.s.people.size():
		if league.s.people[i].id==id: league.s.turn=i
	if phase=="turn":
		if done: waiting()
		else:
			league.s.phase="pass"
			begin_turn()
	else:
		collect_games()
		for i in human_games:
			var g=league.s.games[i]
			if g.a==id or g.b==id: selected_game=i
		page=selected_game/6
		if done: results()
		else:
			minute=0
			elapsed=0.0
			live_page=0
			live()

func waiting():
	clear("wait",true)
	panel(340,250,600,200)
	label("Zug abgegeben",340,280,600,60,32,MINT,CENTER,true)
	label("Warte auf die anderen Spieler …",340,360,600,40,20,MUTED,CENTER)

func lock_turn():
	if locked: return
	locked=true
	var deals=league.s.deals.filter(func(d): return d.buyer==my_id)
	tx(1,"submit",[league.s.week,league.s.teams[my_id],deals])
	waiting()

func resume_game():
	menu()

func next_week():
	locked=true
	tx(1,"ready_next")
	clear("wait",true)
	label("Warte auf die anderen Spieler …",340,330,600,50,24,WHITE,CENTER,true)

func confirm_season():
	next_week()

# Mitspieler sitzen nicht am selben PC: ab Marktwert wird verkauft.
func negotiate():
	var d=league.talk(league.current(),deal_entry.p)
	if d.fee==0 and is_human_deal():
		if bid>=league.value(deal_entry.p):
			d.fee=bid
			reply="Angenommen. Jetzt das Gehalt."
		else: reply="Mitspieler verkaufen erst ab Marktwert."
		talk_view()
		return
	super()

func _process(delta):
	if server and stage!="lobby":
		s_left-=delta
		if stage=="turn" and s_left< -5.0: kickoff()
		elif stage=="results" and s_left<0.0: following()
	super(delta)
	if my_id<0:
		clock_label.text=""
		return
	left=maxf(0.0,left-delta)
	var sec=ceili(left)
	clock_label.text="%d:%02d" % [sec/60,sec%60]
	if left<=0.0 and not locked and league.s.phase!="results": lock_turn()

# ---------- Server ----------
func host_id():
	return me

func show_lobby():
	for p in online: tx(p,"lobby",[online.values(),p==host_id()])

func join(who):
	var p=from
	who=str(who).strip_edges().left(16)
	if stage!="lobby":
		for q in online.keys():
			if online[q]==who and who!=online.get(me): online.erase(q)
	if who.length()<2 or who in online.values():
		tx(p,"rejected",["Name ist vergeben oder zu kurz."])
		return
	if stage!="lobby" and not seats.has(who):
		tx(p,"rejected",["Die Liga läuft schon."])
		return
	if stage=="lobby" and online.size()>=32:
		tx(p,"rejected",["Die Liga ist voll."])
		return
	online[p]=who
	if stage=="lobby": show_lobby()
	else: send_to(p)

func send_to(p):
	var id=seats[online[p]]
	var done=sent.has(id) if stage=="turn" else ready_ids.has(id)
	tx(p,"sync",[room.s,id,stage,maxf(0.0,s_left),done])

func broadcast():
	for p in online: send_to(p)

func begin():
	if stage!="lobby" or from!=host_id(): return
	var picks=[]
	for who in online.values():
		seats[who]=picks.size()
		picks.append({"id":picks.size(),"boss":who})
	room.start(maxi(8,picks.size()+picks.size()%2),picks)
	new_turn()

func new_turn():
	stage="turn"
	s_left=TURN_TIME
	sent={}
	room.s.turn=0
	broadcast()

func all_sent():
	for p in online:
		if not sent.has(seats[online[p]]): return false
	return true

func submit(week,team_data,deals):
	var p=from
	if stage!="turn" or week!=room.s.week or not online.has(p): return
	var id=seats[online[p]]
	if not team_data is Dictionary or team_data.get("id")!=id or sent.has(id): return
	sent[id]=[team_data,deals]
	if all_sent(): kickoff()

func kickoff():
	for id in sent: room.s.teams[id]=sent[id][0]
	for d in room.s.deals: mark(d)
	for id in sent:
		for d in sent[id][1]:
			if mark(d):
				room.s.deals.append(d)
				if d.owner>=0: room.report(room.s.teams[d.owner],"Ein Spieler wechselt nach dem Spieltag.")
			else:
				# Ein anderer war schneller: Geld zurück.
				var t=room.s.teams[id]
				room.book(t,"Ablöse zurück",d.fee)
				t.signed=""
	room.s.phase="kick"
	room.play()
	stage="results"
	s_left=TURN_TIME
	ready_ids={}
	broadcast()

func mark(d):
	var pool=room.s.teams[d.owner].squad if d.owner>=0 else room.s.market[d.role]
	for pl in pool:
		if pl.uid==d.uid and pl.listed>=0 and (not pl.reserved or d in room.s.deals):
			pl.reserved=true
			return true
	return false

func ready_next():
	var p=from
	if stage!="results" or not online.has(p): return
	ready_ids[seats[online[p]]]=true
	for q in online:
		if not ready_ids.has(seats[online[q]]): return
	following()

func following():
	if room.s.week+1<room.rounds(): room.advance()
	elif not room.next_season():
		s_left=TURN_TIME
		return
	new_turn()
