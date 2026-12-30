extends RefCounted

const CLUBS = ["Hafen 04","Rotfels FC","Blitz 09","SV Waldtal","Polar 96","Eisenstadt","FC Komet","Adler West","Lila Linde","Union Tor","Neon 07","FC Deich","SV Kronen","Fortuna Ost","Nordwind","LSV Berg"]
const COLORS = ["3cbeff","ff535b","ffcf39","44de86","c7e9fc","ff853d","d98aff","ff79b2","9e84ff","59eedf","c5f552","6d91ff"]
const FORMS=[[4,3,3],[4,4,2],[3,5,2],[5,3,2],[3,4,3]]
const FORM_NAMES=["4-3-3","4-4-2","3-5-2","5-3-2","3-4-3"]
const FIRST = ["Sam","Alex","José","Luca","Emil","Kian","Rico","Luis","Jan","Mika","Nico","Theo","Rafa","Tom","Ivo","Mo","Leo","Eli","Lian","Toni","Pablo","Arda","David","Omar","Mats","Nils","Rami","Sven","Max","Ari"]
const LAST = ["Hahn","Schulz","Silva","Yilmaz","de Jong","Costa","Weber","Wolf","Haas","Ali","Koch","Seo","Tanaka","Kaya","Morel","Berg","Diop","Klein","Kovac","Sturm","Lopes","Winter","Park","Gomez","Lenz","Fink","Maier","Santos","Roth","Sato","Bauer","Diallo","Frey","Richter","Stein","Silber","Leroy"]
const LINES = ["Abwehr","Passspiel","Abschluss","Dribbling","Flanken","Ecken"]
const ABBR = ["ABW","PAS","ABS","DRI","FLA","ECK"]
const NATIONS = ["GER","FRA","ESP","ITA","BRA","ENG","NED","POR","ARG","JPN","AUT","SUI","SEN","TUR","POL","DEN","USA","CRO","KOR","BEL"]
const POS = ["Tor","Abwehr","Mittelfeld","Sturm"]
const SHORT = ["TW","AB","MF","ST"]
const ROLE = [0,1,1,1,1,2,2,2,3,3,3]
const MAIN = [0,0,1,2]
const TACTICS = ["Pressing","Ballbesitz","Konter"]
const BONUSES = [[-4,0,6],[0,5,0],[5,0,0]]
const LEGACY="user://liga_v1.save"
const SAVE="user://liga_v5.save"
const PARTNERS=["Nordlicht","Torwerk","Burgfels"]
const MONTHLY=[4,3,3]
var s={}
var save_path=SAVE
var warning=""

func club(id):
	if not s.is_empty() and id<s.n and s.teams[id].has("title"): return s.teams[id].title
	var suffix="" if id<CLUBS.size() else " "+str(1+id/CLUBS.size())
	return CLUBS[id%CLUBS.size()]+suffix

func color(id):
	if not s.is_empty() and id<s.n and s.teams[id].has("tint"): return Color(COLORS[s.teams[id].tint])
	return Color(COLORS[id%COLORS.size()])

func footballer(rng):
	return FIRST[rng.randi_range(0,FIRST.size()-1)]+" "+LAST[rng.randi_range(0,LAST.size()-1)]

func make_player(rng,role,quality):
	var attr=[]
	for k in 6:
		if k==MAIN[role]: attr.append(quality)
		else: attr.append(clampi(quality-rng.randi_range(5,23)-(18 if role==0 else 0),15,99))
	return {"name":footballer(rng),"role":role,"age":rng.randi_range(18,34),"skill":attr,"nation":NATIONS[rng.randi_range(0,NATIONS.size()-1)],"weeks":0,"xp":[0,0,0,0,0,0]}

func unique_player(rng,role,quality,used):
	var p=make_player(rng,role,quality)
	for attempt in 30:
		if not used.has(p.name): break
		p.name=footballer(rng)
	used[p.name]=true
	return p

func make_club(id,rng,used):
	var t={"id":id,"boss":"","cash":18,"tac":1,"training":"","signed":"","squad":[],"w":0,"d":0,"l":0,"gf":0,"ga":0,"pts":0,"form":[],"shape":0}
	# Equal line average (70), but different tactical profiles and individual players.
	var strengths=[]
	while strengths.is_empty() or strengths[2]<66 or strengths[2]>74:
		var one=rng.randi_range(66,74)
		var two=rng.randi_range(66,74)
		strengths=[one,two,210-one-two]
	var root=rng.randi_range(0,NATIONS.size()-1)
	var spread=rng.randi_range(2,4)
	var offsets=[0,-spread,spread,-1,1,-3,0,3,-3,0,3,0,0,0,0]
	for i in 15:
		var r=ROLE[i] if i<11 else i-11
		var strength=strengths[MAIN[r]]+offsets[i] if i<11 else 65
		var p=unique_player(rng,r,strength,used)
		# Translate the entire skill set so the real match rating, including
		# secondary attributes, hits the target without erasing differences.
		var adjustment=strength-position_score(p,r)
		for k in 6: p.skill[k]+=adjustment
		p.weeks=7 if i%2==0 else 8
		p.nation=NATIONS[(root+(i if i<5 else rng.randi_range(0,4)))%NATIONS.size()]
		t.squad.append(p)
	init_sponsor(t)
	return t

func stars(t):
	return clampi(roundi((base(t,0)+base(t,1)+base(t,2))/15.0)-7,1,10)

func init_sponsor(t):
	t.partner=-1
	t.month=0
	t.month_goals=0
	t.month_against=0
	t.payments=[]

func sign_sponsor(t,choice):
	if t.partner!=-1 or choice<0 or choice>=PARTNERS.size() or s.phase=="results": return false
	if rounds()-s.week<4: return false
	t.partner=choice
	return true

func pay_sponsor(t,f,a):
	if t.partner<0: return
	t.month+=1
	t.month_goals+=f
	t.month_against+=a
	if t.month<4: return
	var payout=MONTHLY[t.partner]
	if t.partner==1 and t.month_goals>=6: payout+=2
	if t.partner==2 and t.month_against<=5: payout+=2
	book(t,"Sponsor · "+PARTNERS[t.partner],payout)
	t.payments.append([s.week+1,payout,t.month_goals,t.month_against])
	t.month=0
	t.month_goals=0
	t.month_against=0

func prepare(n):
	s={"version":5,"n":n,"people":[],"turn":0,"week":0,"phase":"pass","teams":[],"seed":randi(),"games":[],"market":[]}
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed
	var used={}
	var profiles={}
	for id in n:
		if used.size()>780: used.clear()
		var t
		for attempt in 15:
			t=make_club(id,rng,used)
			var key=str(profile(t))
			if not profiles.has(key) or id>=60:
				profiles[key]=true
				break
		s.teams.append(t)

func profile(t):
	return [roundi(base(t,0)),roundi(base(t,1)),roundi(base(t,2))]

func launch(people):
	s.people=people.duplicate(true)
	for p in people: s.teams[p.id].boss=p.boss
	initialize()
	refresh_market()
	save()

func start(n,people):
	prepare(n)
	launch(people)

func position(t,i):
	if i==0: return 0
	var shape=FORMS[t.shape]
	if i<=shape[0]: return 1
	if i<=shape[0]+shape[1]: return 2
	return 3

func has_center(t):
	return t.squad[9].role==3 or (FORMS[t.shape][2]==2 and t.squad[10].role==3)

func position_score(p,r):
	var k=MAIN[r]
	var result=(74*p.skill[k]+16*p.skill[1]+10*p.skill[3])/100.0
	if r==0: result=(90*p.skill[0]+10*p.skill[1])/100.0
	if p.role!=r: result-=23 if 0 in [r,p.role] else (11 if r==3 else 7)
	return clampi(roundi(result),1,99)

func arrange(t,shape):
	t.shape=shape
	var pool=t.squad.duplicate()
	var lineup=[]
	for i in 11:
		var r=position(t,i)
		var best=-1
		var choice=0
		for j in pool.size():
			var p=pool[j]
			if p.get("hurt",0)>0: continue
			var score=position_score(p,r)+(25 if p.role==r else 0)
			if i>0 and p.role==0: score=-1
			if score>best:
				best=score
				choice=j
		lineup.append(pool.pop_at(choice))
	t.squad=lineup+pool

func swap(t,i,j):
	if i<0 or j<0 or i==j or maxi(i,j)>=t.squad.size(): return false
	var a=t.squad[i]
	var b=t.squad[j]
	if a.hurt>0 or b.hurt>0: return false
	if (i==0 and b.role!=0) or (j==0 and a.role!=0): return false
	if (i>0 and i<11 and b.role==0) or (j>0 and j<11 and a.role==0): return false
	t.squad[i]=b
	t.squad[j]=a
	return true

func base(t,k):
	var total=0.0
	var count=0
	for i in 11:
		var r=position(t,i)
		# Only the back line affects chance creation. The keeper faces the shot separately.
		if i==0 or MAIN[r]!=k: continue
		total+=position_score(t.squad[i],r)
		count+=1
	return total/count+(FORMS[t.shape][k]-[4,3,3][k])*2.4

func rounds():
	return 2*(s.n-1)

func current():
	return s.teams[s.people[s.turn].id]

# Circle method. One fixed club, with home ground reversed in the second leg.
func fixtures():
	var pairs=[]
	var m=s.n-1
	var r=s.week%m
	for i in s.n/2:
		var a=m if i==0 else (r+i)%m
		var b=posmod(r-i,m)
		if (s.week>=m) != ((r if i==0 else i)%2==1):
			pairs.append([b,a])
		else: pairs.append([a,b])
	return pairs

func opponent(id):
	for pair in fixtures():
		if pair[0]==id: return [pair[1],true]
		if pair[1]==id: return [pair[0],false]
	return []

func overall(p):
	var main=MAIN[p.role]
	var total=0
	for k in 6: total+=p.skill[k]*(15 if k==main else 1)
	return roundi(total/20.0)

func chemistry(t,slot=-1,replacement=null):
	var origins={}
	var settling=0
	for i in 11:
		var p=replacement if i==slot else t.squad[i]
		origins[p.nation]=true
		var tenure=0 if i==slot else p.weeks
		settling+=maxi(0,8-tenure)+(3 if tenure==0 else 0)
	return maxi(5,100-(origins.size()-1)*2-settling)

func morale(t):
	var result=70
	for letter in t.form:
		result+=6 if letter=="S" else (-6 if letter=="N" else 0)
	return result

func rating(t,k):
	return base(t,k)+BONUSES[t.tac][k]+(chemistry(t)-80)*0.20+(morale(t)-70)*0.10

func can_train(t,index,k):
	if t.training!="" or index< -1 or index>=t.squad.size() or k<0 or k>=6: return false
	for i in t.squad.size():
		if (index==-1 and i<11) or i==index:
			if t.squad[i].hurt==0 and t.squad[i].skill[k]<99 and t.squad[i].get("trained",-1)!=s.week: return true
	return false

func train(t,index,selected):
	if selected is int: selected=[selected]
	if selected.size()<1 or selected.size()>3: return false
	for k in selected:
		if selected.count(k)!=1 or not can_train(t,index,k): return false
	var report=[]
	t.session=[]
	if index==-1: t.plan=selected.duplicate()
	var trained=[]
	for i in t.squad.size():
		if (index==-1 and i>=11) or (index!=-1 and i!=index): continue
		var p=t.squad[i]
		if p.hurt>0 or p.get("trained",-1)==s.week: continue
		trained.append(p)
		p.trained=s.week
	for k in selected:
		var count=0
		var most=0
		var least=4
		for p in trained:
			if p.skill[k]>=99: continue
			p.xp[k]+=1
			if p.xp[k]==4:
				p.skill[k]+=1
				p.xp[k]=0
				count+=1
			most=maxi(most,p.xp[k])
			least=mini(least,p.xp[k])
		t.session.append([k,count,least,most])
		if count>0:
			report.append(ABBR[k]+(" +1" if index!=-1 else " +1×"+str(count)))
		else: report.append("%s %d/4" % [ABBR[k],most])
	t.training=("Startelf" if index==-1 else t.squad[index].name)+"  ·  "+"  ".join(report)
	return true

const EXTERNAL=["SC Sonnenau","Union Linden","Borussia Tal","FC Albatros","SV Donau","Athletik Süd","Fortuna Park","AC Monti"]
const BUILD_COST=[1.0,1.5,2.0,2.5]
const MIN_ROSTER=14
const MAX_ROSTER=18

func wage(p):
	return p.get("salary",asking_wage(p))

func asking_wage(p):
	return roundi(12+pow(maxi(0,overall(p)-50),2)*0.043+0.9*maxi(0,overall(p)-78))

func value(p):
	var age_factor=clampf(1.0+(26-p.age)*0.014,0.89,1.11)
	return maxi(1,roundi(7.5*pow(1.135,overall(p)-70)*age_factor))

func money(amount):
	var rounded=roundi(amount*1000)
	if rounded==0: return "0 €"
	if absi(rounded)<1000: return str(rounded)+".000 €"
	var result=("%.3f" % (rounded/1000.0)).replace(".",",")
	while result.ends_with("0"): result=result.left(-1)
	return result.trim_suffix(",")+" Mio."

func book(t,title,amount):
	t.cash=snappedf(t.cash+amount,0.001)
	t.ledger.push_front([s.week+1,title,amount])
	if t.ledger.size()>160: t.ledger.pop_back()

func stadium_income(t):
	return 0.5+t.stadium*0.25

func upgrade(t):
	if t.stadium>=BUILD_COST.size() or t.cash<BUILD_COST[t.stadium]: return false
	book(t,"Tribünenausbau",-BUILD_COST[t.stadium])
	t.stadium+=1
	return true

func payroll(t):
	var total=0
	for p in t.squad: total+=wage(p)
	return total/1000.0

func hurt_count(t):
	var count=0
	for p in t.squad:
		if p.hurt>0: count+=1
	return count

func statement(t,home):
	var lines=[["Medienrechte",0.65]]
	if home: lines.append(["Tickets",stadium_income(t)])
	lines.append(["Gehälter",-payroll(t)])
	lines.append(["Stadionbetrieb",-0.04-0.015*t.stadium])
	lines.append(["Trainerstab",-0.08])
	if not home: lines.append(["Auswärtsfahrt",-0.06])
	if hurt_count(t)>0: lines.append(["Reha",-0.025*hurt_count(t)])
	return lines

func report(t,message):
	t.news_id=t.get("news_id",0)+1
	t.news.push_front([s.week+1,message])
	if t.news.size()>30: t.news.pop_back()

func register(p):
	if not p.has("uid"):
		s.serial+=1
		p.uid=s.serial
		p.hurt=0
		p.listed=-1
		p.salary=asking_wage(p)
		p.reserved=false

func initialize():
	if not s.has("season"): s.season=1
	if s.has("serial"): return
	s.serial=0
	s.deals=[]
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed+717
	for t in s.teams:
		t.stadium=0
		t.ledger=[]
		t.news=[]
		t.talks={}
		t.history=[]
		# Older saves could have fewer than three substitutes.
		var count_gk=0
		for p in t.squad:
			if p.role==0: count_gk+=1
		while t.squad.size()<15:
			var r=0 if count_gk<2 else 1+(t.squad.size()%3)
			if r==0: count_gk+=1
			var academy=make_player(rng,r,62)
			academy.age=18
			academy.weeks=7
			t.squad.append(academy)
		for p in t.squad: register(p)
		if t.boss=="": t.squad[12+t.id%3].listed=s.week
	for group in s.market:
		for p in group:
			register(p)
			p.external=EXTERNAL[rng.randi_range(0,EXTERNAL.size()-1)]
			p.listed=s.week

func new_offer(rng,r,n):
	var quality=mini(99,[71,75,80,87,93,98][n]+rng.randi_range(-2,2))
	var p=make_player(rng,r,quality)
	if quality>=88:
		for k in 6: p.skill[k]=maxi(p.skill[k],quality-rng.randi_range(5,14))
	register(p)
	p.external=EXTERNAL[rng.randi_range(0,EXTERNAL.size()-1)]
	p.listed=s.week
	s.market[r].append(p)

func refresh_market():
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed+s.week*9991
	if s.market.size()!=4: s.market=[[],[],[],[]]
	for r in 4:
		var group=s.market[r]
		for p in group.duplicate():
			if not p.reserved and (rng.randf()<0.18 or s.week-p.listed>=5): group.erase(p)
		for n in 6:
			if group.size()>=6: break
			var present=false
			for p in group:
				if absi(overall(p)-[67,72,77,83,90,95][n])<=2: present=true
			if not present: new_offer(rng,r,n)
		while group.size()<6: new_offer(rng,r,rng.randi_range(0,5))
		group.sort_custom(func(a,b):return overall(a)<overall(b))

func listed(t):
	var n=0
	for p in t.squad:
		if p.listed>=0: n+=1
	return n

# A pending move may not strand the club without a legal eleven or fit substitutes.
func releasable(t,p):
	if p.hurt>0 or p.reserved: return false
	var keepers=0
	var outfield=0
	var size=0
	for other in t.squad:
		if other.uid==p.uid or other.listed>=0: continue
		size+=1
		if other.hurt>0: continue
		if other.role==0: keepers+=1
		else: outfield+=1
	return size>=MIN_ROSTER and keepers>=1 and outfield>=11 and keepers+outfield>=13

func toggle_listing(t,i):
	var p=t.squad[i]
	if p.reserved: return false
	if p.listed>=0:
		p.listed=-1
		return true
	if not releasable(t,p) or s.week+1>=rounds(): return false
	p.listed=s.week
	return true

func marketplace(buyer,r):
	var entries=[]
	for t in s.teams:
		if t.id==buyer.id: continue
		for p in t.squad:
			if p.listed>=0 and not p.reserved and p.hurt==0 and p.role==r:
				entries.append({"p":p,"owner":t.id,"source":club(t.id)})
	entries.sort_custom(func(a,b):return s.teams[a.owner].boss!="" and s.teams[b.owner].boss=="")
	for p in s.market[r]:
		if not p.reserved: entries.append({"p":p,"owner":-1,"source":p.external})
	return entries

func talk(t,p):
	var key=str(p.uid)
	if not t.talks.has(key):
		t.talks[key]={"fee":0,"tried":0,"salary_attempts":0,"floor":0,"wage_floor":0}
	return t.talks[key]

func chance(bid,reference):
	var ratio=float(bid)/reference
	if ratio<0.5: return 0
	if ratio<1.0: return maxi(1,roundi(65.0*pow((ratio-0.45)/0.55,1.8)))
	return mini(100,roundi(65+170*(ratio-1)))

func roll(t,p,personal):
	var rng=RandomNumberGenerator.new()
	var d=talk(t,p)
	var attempt=d.salary_attempts if personal else d.tried
	rng.seed=s.seed+127*s.week+23587*p.uid+t.id*967+(543 if personal else 0)+attempt*19891
	return rng.randi_range(1,100)

func offer_club(t,p,amount):
	var d=talk(t,p)
	if d.tried>=3 or amount<=d.floor or amount>t.cash or d.fee>0 or chance(amount,value(p))==0: return false
	d.tried+=1
	d.floor=amount
	if roll(t,p,false)<=chance(amount,value(p)):
		d.fee=amount
		return true
	return false

func reserve(t,entry,salary):
	var p=entry.p
	var d=talk(t,p)
	if p.reserved or t.signed!="" or p.hurt>0 or p.listed<0 or d.fee<=0 or d.fee>t.cash or t.squad.size()>=MAX_ROSTER or s.week+1>=rounds(): return false
	if entry.owner>=0:
		if entry.owner==t.id or not releasable(s.teams[entry.owner],p): return false
	if d.salary_attempts>=3 or salary<=d.wage_floor or chance(salary,asking_wage(p))==0: return false
	d.salary_attempts+=1
	d.wage_floor=salary
	if roll(t,p,true)>chance(salary,asking_wage(p)): return false
	queue_move(t,p,entry.owner,d.fee,salary)
	return true

func queue_move(buyer,p,source,amount,salary):
	p.reserved=true
	if buyer!=null:
		buyer.signed=p.name
		book(buyer,"Ablöse reserviert · "+p.name,-amount)
	s.deals.append({"uid":p.uid,"owner":source,"buyer":buyer.id if buyer!=null else -1,"fee":amount,"wage":salary,"role":p.role})
	if source>=0:
		var target=club(buyer.id) if buyer!=null else "Ausland"
		report(s.teams[source],p.name+" wechselt nach dem Spieltag zu "+target+".")

func substitute(t,i):
	if i>=11: return i
	var best=-100
	var index=-1
	for j in range(11,t.squad.size()):
		var p=t.squad[j]
		if p.hurt>0 or (p.role==0)!=(i==0): continue
		var score=position_score(p,position(t,i))-(40 if p.reserved else 0)
		if score>best:
			index=j
			best=score
	return index

func settle():
	for deal in s.deals:
		var seller=s.teams[deal.owner] if deal.owner>=0 else null
		var buyer=s.teams[deal.buyer] if deal.buyer>=0 else null
		var pool=seller.squad if seller!=null else s.market[deal.role]
		var i=-1
		for j in pool.size():
			if pool[j].uid==deal.uid: i=j
		var sub=substitute(seller,i) if seller!=null and i>=0 else i
		if sub<0 or (buyer!=null and buyer.squad.size()>=MAX_ROSTER):
			if i>=0: pool[i].reserved=false
			if buyer!=null:
				book(buyer,"Ablöse zurück",deal.fee)
				report(buyer,"Transfer geplatzt. Ablöse erstattet.")
			continue
		var p=pool[i]
		if sub!=i: pool[i]=pool[sub]
		pool.remove_at(sub)
		if seller!=null:
			book(seller,"Verkauf · "+p.name,deal.fee)
			report(seller,p.name+" verkauft · +"+money(deal.fee))
		if buyer!=null:
			p.listed=-1
			p.reserved=false
			p.weeks=0
			p.salary=deal.wage
			buyer.squad.append(p)
			report(buyer,p.name+" ist da. Du findest ihn auf der Bank.")
			if buyer.boss=="": arrange(buyer,buyer.shape)
	s.deals.clear()

func injury(t,index,weeks):
	var p=t.squad[index]
	if p.hurt>0 or p.reserved: return false
	var fit=0
	var outfield=0
	var goalies=0
	for other in t.squad:
		if other.uid==p.uid or other.hurt>0 or other.listed>=0: continue
		fit+=1
		if other.role==0: goalies+=1
		else: outfield+=1
	if fit<13 or goalies<1 or outfield<11: return false
	var j=substitute(t,index)
	if j<0: return false
	if index!=j: swap(t,index,j)
	p.hurt=weeks
	p.listed=-1
	p.knock=["Prellung","Zerrung","Bänderverletzung"][weeks-1]
	report(t,"%s · %s · %d Woche(n) Pause. %s rückt nach." % [p.name,p.knock,weeks,t.squad[index].name])
	return true

func weekly_market(rng):
	# League bids are settled first. Remaining listings may attract outside offers.
	for t in s.teams:
		for p in t.squad:
			if p.listed<0 or p.reserved: continue
			if rng.randf()<0.22 and releasable(t,p):
				queue_move(null,p,t.id,value(p),0)
	settle()
	for t in s.teams:
		for p in t.squad:
			if p.hurt>0:
				p.hurt-=1
				if p.hurt==0: report(t,p.name+" ist wieder fit.")
		if rng.randf()<0.24: injury(t,rng.randi_range(0,10),rng.randi_range(1,3))
		if t.boss=="" and listed(t)==0 and t.squad.size()>MIN_ROSTER:
			for i in range(t.squad.size()-1,10,-1):
				if toggle_listing(t,i): break
		t.talks={}

func cpu(t,rng):
	if t.partner==-1: sign_sponsor(t,0)
	var other=s.teams[t.opponent_id]
	t.tac=2 if base(t,2)<base(other,0)-3 else (0 if base(t,1)>base(other,1)+2 else 1)
	if s.week+1<rounds() and t.signed=="" and t.squad.size()<MAX_ROSTER and rng.randf()<0.36:
		var r=rng.randi_range(0,3)
		var entries=marketplace(t,r)
		var best=null
		var required=100
		for i in 11:
			if position(t,i)==r: required=mini(required,overall(t.squad[i])+2)
		for entry in entries:
			if entry.owner>=0 and s.teams[entry.owner].boss!="": continue
			if overall(entry.p)>required and value(entry.p)<=t.cash-1.0:
				best=entry
				required=overall(entry.p)
		if best!=null:
			var p=best.p
			if offer_club(t,p,value(p)): reserve(t,best,asking_wage(p))
	var plan=[]
	for k in [0,1,2,3,4,5]:
		if can_train(t,-1,k): plan.append(k)
		if plan.size()==3: break
	train(t,-1,plan)

func lock():
	s.turn+=1
	if s.turn==s.people.size():
		s.turn=0
		s.phase="kick"
	else: s.phase="pass"
	save()

func finish(t,f,a,home):
	for i in 11: t.squad[i].weeks+=1
	t.gf+=f
	t.ga+=a
	for item in statement(t,home): book(t,item[0],item[1])
	pay_sponsor(t,f,a)
	if f>a:
		t.w+=1
		t.pts+=3
		t.form.append("S")
	elif f==a:
		t.d+=1
		t.pts+=1
		t.form.append("U")
	else:
		t.l+=1
		t.form.append("N")
	if t.form.size()>5: t.form.pop_front()
	t.training=""
	t.signed=""

func play():
	if s.phase!="kick": return
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed+s.week*101
	for pair in fixtures():
		s.teams[pair[0]].opponent_id=pair[1]
		s.teams[pair[1]].opponent_id=pair[0]
	for t in s.teams:
		if t.boss=="": cpu(t,rng)
	s.games=[]
	for pair in fixtures():
		var a=s.teams[pair[0]]
		var b=s.teams[pair[1]]
		var g=preload("res://engine.gd").new().simulate(self,a,b)
		s.games.append(g)
		if a.boss!="" or b.boss!="":
			var archive=g.duplicate()
			archive.erase("plays")
			archive.week=s.week+1
			if a.boss!="": a.history.push_front(archive)
			if b.boss!="": b.history.push_front(archive)
		a.last_result=[g.x,g.y,b.id]
		b.last_result=[g.y,g.x,a.id]
		finish(a,g.x,g.y,true)
		finish(b,g.y,g.x,false)
	s.phase="results"
	save()

func advance():
	if s.phase!="results" or s.week+1>=rounds(): return
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed+8131*s.week+513
	weekly_market(rng)
	s.week+=1
	s.phase="pass"
	refresh_market()
	s.games=[]
	save()

func next_season():
	if s.phase!="results" or s.week+1!=rounds() or not s.deals.is_empty(): return false
	var champion=ranking()[0]
	champion.titles=champion.get("titles",0)+1
	s.season+=1
	s.seed=randi()
	s.week=0
	s.turn=0
	s.phase="pass"
	s.games=[]
	s.market=[[],[],[],[]]
	for t in s.teams:
		t.ledger=[]
		t.news=[]
		t.read_count=t.get("news_id",0)
		t.talks={}
		t.form=[]
		for k in ["gf","ga","w","d","l","pts"]: t[k]=0
		for k in ["last_result","seen_week","opponent_id"]: t.erase(k)
		t.history=[]
		init_sponsor(t)
		for p in t.squad:
			p.listed=-1
			p.hurt=0
			p.erase("trained")
		if t.boss=="":
			arrange(t,t.shape)
			if t.squad.size()>MIN_ROSTER:
				for i in range(t.squad.size()-1,10,-1):
					if toggle_listing(t,i): break
		report(t,"Saison %d · Titelverteidiger %s · Deine Meistertitel %d" % [s.season,club(champion.id),t.get("titles",0)])
	refresh_market()
	save()
	return true

func ranking():
	var table=s.teams.duplicate()
	table.sort_custom(func(a,b):
		if a.pts!=b.pts: return a.pts>b.pts
		if a.gf-a.ga!=b.gf-b.ga: return a.gf-a.ga>b.gf-b.ga
		if a.gf!=b.gf: return a.gf>b.gf
		return a.id<b.id)
	return table

func save():
	var f=FileAccess.open(save_path+".tmp",FileAccess.WRITE)
	warning="Speichern fehlgeschlagen"
	if f==null: return
	f.store_var(s)
	f.flush()
	if f.get_error()!=OK: return
	f.close()
	var dest=ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(save_path):
		if DirAccess.rename_absolute(dest,dest+".bak")!=OK: return
	if DirAccess.rename_absolute(dest+".tmp",dest)==OK: warning=""

func migrate():
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed+1704
	for t in s.teams:
		for p in t.squad:
			if p.has("weeks"): continue
			p.weeks=0 if t.signed.begins_with(p.name+" für ") else 7
			p.nation=NATIONS[(t.id+rng.randi_range(0,5))%NATIONS.size()]
			while p.skill.size()<6: p.skill.append(clampi(p.skill[MAIN[p.role]]-rng.randi_range(5,23),15,99))
	for group in s.market:
		for p in group:
			if p.has("weeks"): continue
			p.weeks=0
			p.nation=NATIONS[rng.randi_range(0,NATIONS.size()-1)]
			while p.skill.size()<6: p.skill.append(clampi(p.skill[MAIN[p.role]]-rng.randi_range(5,23),15,99))
	if s.phase=="results" and not s.has("version"):
		for g in s.games:
			s.teams[g.a].last_result=[g.x,g.y,g.b]
			s.teams[g.b].last_result=[g.y,g.x,g.a]
	if s.get("version",1)<3:
		for t in s.teams:
			t.shape=0
			for r in 4:
				var p=make_player(rng,r,rng.randi_range(63,71))
				p.weeks=7
				t.squad.append(p)
			for p in t.squad: p.xp=[0,0,0,0,0,0]
		for r in 4:
			var group=s.market[r]
			for p in group: p.xp=[0,0,0,0,0,0]
			for quality in [94,99]:
				var p=make_player(rng,r,quality)
				p.origin=-1
				group.append(p)
	for t in s.teams:
		if not t.has("partner"): init_sponsor(t)
		if not t.has("history"): t.history=[]
		t.erase("report")
	initialize()
	s.version=5

func restore():
	var paths=[save_path,save_path+".bak"]
	if save_path==SAVE: paths.append_array(["user://liga_v4.save","user://liga_v4.save.bak","user://liga_v3.save","user://liga_v3.save.bak","user://liga_v2.save","user://liga_v2.save.bak",LEGACY,LEGACY+".bak"])
	for path in paths:
		if not FileAccess.file_exists(path): continue
		var f=FileAccess.open(path,FileAccess.READ)
		if f==null: continue
		var data=f.get_var(false)
		if data is Dictionary and data.has_all(["n","people","teams","week","turn","phase","games","seed","market"]) and data.teams.size()==data.n:
			s=data
			migrate()
			return true
	return false
