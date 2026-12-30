extends RefCounted

var im:Image
var rng=RandomNumberGenerator.new()
func box(x,y,w,h,c):
	var area=Rect2i(int(x),int(y),int(w),int(h)).intersection(Rect2i(0,0,im.get_width(),im.get_height()))
	if area.has_area(): im.fill_rect(area,Color(c))

func stadium():
	im=Image.create_empty(320,180,false,Image.FORMAT_RGBA8)
	rng.seed=42
	for y in 100:
		var color=Color("343278").lerp(Color("f87980"),min(1.0,floor(y/4)*4/70.0))
		if y>70: color=color.lerp(Color("ffce79"),(y-70)/30.0)
		box(0,y,320,1,color)
	for i in 42:
		var x=rng.randi_range(-20,320)
		var y=rng.randi_range(10,83)
		var c="ffab86" if y>54 else "995080"
		box(x,y,rng.randi_range(12,48),2,c)
		box(x+8,y-2,12,2,c)
	for y in range(-14,15):
		var r=int(sqrt(196-y*y))
		if y<3 or y%4!=0: box(246-r,77+y,2*r,1,"fff5aa")
	for i in 65:
		var x=i*5
		var y=rng.randi_range(80,98)
		box(x,y,7,24,"683d70")
		box(x+3,y-3,1,6,"683d70")
		for j in 3: box(x+1,y+2+j*4,2,1,"f29882")
	for x in [26,294]:
		box(x-2,39,5,70,"171835")
		box(x-1,39,1,70,"666395")
		for j in 4:
			box(x-6,52+j*11,12,1,"181a37")
		box(x-15,27,31,17,"1a2143")
		for j in 6:
			for k in 3:
				box(x-14+j*5,28+k*5,5,5,"918abc")
				box(x-14+j*5,28+k*5,4,4,"ffe4aa")
				box(x-14+j*5,28+k*5,4,3,"ffffff")
	for x in 320:
		var y=101-int(pow(abs(x-160)/160.0,2)*19)
		box(x,y,1,48,"121933")
		box(x,y,1,2,"34305b")
		box(x,y+3,1,1,"ffad82")
		for j in range(y+7,130,3):
			if rng.randf()<0.67: box(x,j+rng.randi_range(0,1),1,2,["384376","232a52","dd6575","55bfbc","fed490"][rng.randi_range(0,4)])
		box(x,y+15,1,2,"121933")
	for x in range(0,320,26):
		box(x,130,25,5,["4553ac","ee6266","faf6cf"][(x/26)%3])
		box(x+4,132,17,1,"212951")
	box(0,136,320,44,"107457")
	for y in 42:
		for x in range(-6,7,2):
			box(160+x*(24+y),138+y,24+y,1,"138360")
		box(159,138+y,2,1,"92db99")
		box(35-y*2,138+y,3,1,"92db99")
		box(282+y*2,138+y,3,1,"92db99")
	box(35,138,250,1,"92db99")
	for i in 360:
		box(160+54*cos(deg_to_rad(i)),168+13*sin(deg_to_rad(i)),2,1,"92db99")
	for i in 300: box(rng.randi_range(0,319),rng.randi_range(140,179),2,1,"1b9566")
	return ImageTexture.create_from_image(im)

func logo():
	im=Image.create_empty(183,28,false,Image.FORMAT_RGBA8)
	var letters=["11111/10000/11110/10000/10000/10000/10000","10000/10000/10000/10000/10000/10000/11111","10001/10001/10001/10001/10001/10001/01110","11111/00100/00100/00100/00100/00100/00100","10000/10000/10000/10000/10000/10000/11111","111/010/010/010/010/010/111","01111/10000/10000/10000/10000/10000/01111","10001/10001/10001/11111/10001/10001/10001","11111/00100/00100/00100/00100/00100/00100"]
	for layer in [2,1,0]:
		var start=16
		for letter in letters:
			var rows=letter.split("/")
			for y in 7:
				for x in rows[y].length():
					if rows[y][x]=="1":
						var u=start+3*x+(6-y)/2
						if layer==2: box(u-1,1+y*3,5,7,"101832")
						elif layer==1: box(u,4+y*3,3,3,"df593f")
						else: box(u,2+y*3,3,3,"fffad7" if y<4 else "ffcc54")
			start+=(rows[0].length()+1)*3
	return ImageTexture.create_from_image(im)

func crest(id,c):
	im=Image.create_empty(18,20,false,Image.FORMAT_RGBA8)
	for y in 20:
		var inset=max(0,y-11)
		box(inset,y,18-2*inset,1,"fff6ce")
		if y>0 and y<18:
			box(inset+1,y,16-2*inset,1,c)
			for x in range(inset+1,17-inset):
				if [x%5<2,(x+y)%8<3,y%6<2,x>8,abs(x-9)+y<10,(x/4+y/4)%2==0][id%6]: box(x,y,1,1,"202445")
	box(6,5,6,6,"fff6ce")
	box(8,7,2,2,c)
	return ImageTexture.create_from_image(im)

func sprite(rows,palette):
	im=Image.create_empty(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var ch=rows[y][x]
			if palette.has(ch): box(x,y,1,1,palette[ch])
	return ImageTexture.create_from_image(im)

func player(c,away):
	var palette={"x":"11132a","h":"43283c" if not away else "9b4838","H":"723c41" if not away else "ffc05c","s":"d07552" if not away else "964a3f","S":"ffbd80" if not away else "c77a4e","b":c.darkened(0.42),"c":c,"l":c.lightened(0.4),"w":"fff4ce","g":"9aa4c1","d":"272c50"}
	return sprite([
	".........xxxxxxxx.......",
	".......xxHHHHHhhhxx.....",
	"......xHHHhhhhhhhhhx....",
	".....xHHhhhhhhhhhhxxx...",
	".....xHhhhhhhxxxxhhx....",
	".....xhhhhxxxSSSSxx.....",
	".....xhhhxSSSSSSSSx.....",
	".....xhxxsSSSxxSSxx.....",
	".....xxSSsSSSSxSSSx.....",
	"......xsSsSSSSxSSSsx....",
	".......xxssSSSSSSSx.....",
	"........xsssSSSSSx......",
	".......xxssssxxxx.......",
	".....xxlccxssxclxx......",
	"....xlclllcxxcclccx.....",
	"...xlcccbccccccbcwx.....",
	"..xwwwbbccwccwcbwssx....",
	"..xSSwxbccwccwcbxSSSx...",
	".xSSsx.xbcwccwcbxxssx...",
	".xSSsx.xbccccccbxxsx....",
	"..xxx.xbbbbbbbbbx.x.....",
	"......xggwwwwwwgx.......",
	".....xggggwwggwwgx......",
	"....xggwwggxxxgwwx......",
	"....xwwwggx...xgggx.....",
	"..xxssssxx....xSSsx.....",
	".xdxssxx......xsssx.....",
	".xdxccx.......xwwcx.....",
	".xdccbx.......xccbx.....",
	"..xdxx........xccbx.....",
	"..xxx.........xxxxxx....",
	"..............xdddddx...",
	"..............xxxxxxx..."],palette)

func ball():
	return sprite(["...xxxx...","..xwwwwx..",".xggwgwxx.","xxwwxxwwgx","xwwwxxxwwx","xgwwxxwwwx","xxggwwggxx",".xxgwwgxx.","..xgxxgx..","...xxxx..."],{"x":"121832","g":"9caac5","w":"fffbe7"})

func shirt(c):
	return sprite(["..xx....xx..",".xlcxxxxccx.","xlccwccwcccx","xlbcwwwwcbcx","xwbccccccbwX",".xxccwwccxx.","..xccwwccx..","..xbccccbx..","..xbbbbbbx..","..xxxxxxxx.."],{"X":"10172d","x":"10172d","w":"fffbe1","l":c.lightened(0.5),"b":c.darkened(0.38),"c":c})

func pitch():
	im=Image.create_empty(160,94,false,Image.FORMAT_RGBA8)
	var chalk="94dfac"
	for x in 10: box(x*16,0,16,94,"15735a" if x%2==0 else "167f5d")
	for y in [4,89]: box(6,y,148,1,chalk)
	for x in [6,80,153]: box(x,4,1,86,chalk)
	for i in 360: box(80.5+14*cos(deg_to_rad(i)),47.5+14*sin(deg_to_rad(i)),1,1,chalk)
	for x in [6,129]:
		for y in [22,71]: box(x,y,25,1,chalk)
	for x in [30,129]: box(x,22,1,49,chalk)
	for x in [6,143]:
		for y in [34,59]: box(x,y,11,1,chalk)
	for x in [16,143]: box(x,34,1,25,chalk)
	for x in [2,154]: box(x,38,4,18,"def8eb")
	for x in [22,80,137]: box(x,46,2,2, chalk)
	return ImageTexture.create_from_image(im)

func trophy():
	return sprite([
	"..xxxxxxxxxxxx..",
	"..xllllllllllx..",
	"xxxlyyyyyyyybxxx",
	"xyllylyyyyybbyyx",
	"xyxlylyyyyybbxyx",
	"xyxlylyyyyybbxyx",
	"xyyxlyyyyybbxyyx",
	".xyyxlyyybbxyyx.",
	"..xxxxlybbxxxx..",
	".....xlybbx.....",
	"......xybx......",
	".....xlybbx.....",
	"....xllllbbx....",
	"...xxxxxxxxxx...",
	"...xddddddddx...",
	"..xxddyyyyddxx..",
	"..xddddddddddx..",
	"..xxxxxxxxxxxx.."],{"x":"0a1021","l":"fff5b4","y":"ffca3b","b":"da752d","d":"38517a"})


func runner(c,step):
	return sprite(["...xxx...","..xhhhx..","..xsssx..","..xsssx..",".xxxcxxx.","xlcccccxx","xsccwccsx",".xbcccbx.","..xwwwx..","..xx.xx..","..xs.sx.." if not step else ".xs..sx..","..xx.xx.." if not step else ".xx...xx."],
		{"x":"0b1331","h":"673632","s":"ffc182","l":c.lightened(0.6),"c":c,"b":c.darkened(0.36),"w":"ffffff"})


func icon(kind):
	var symbols={
		"train":["......oo......",".....oyyo.....",".....oyyo.....","....oyyyyo....","....owwwwo....","...owwwwwwo...","...oyyyyyyo...","..oyyyyyyyyo..","..owwwwwwwwo..",".owwwwwwwwwwo.",".oyyyyyyyyyyo.","oooooooooooooo","oyyyyyyyyyyyyo","oooooooooooooo"],
		"team":["..bbb....bbb..",".bbbwbbbbwbbb.","bbbbwbbbbwbbbb","bbbwwwwwwwwbbb","bbbwbbbbbbwbbb","wwwbwwbbwwbwww",".bbbbwbbwbbbb.","...bbwbbwbb...","...bbwbbwbb...","...bbbbbbbb...","...bbbbbbbb...","...wwwwwwww...","...bbbbbbbb...",".............."],
		"trade":[".........m....",".........mm...","..mmmmmmmmmm..","..mmmmmmmmmmm.","..mmmmmmmmmm..",".........mm...",".........m....","....y.........","...yy.........","..yyyyyyyyyy..",".yyyyyyyyyyy..","..yyyyyyyyyy..","...yy.........","....y........."],
		"finance":["....yyyyyy....","..yywwwwwwyy..",".yywwyyyyyyyy.",".ywwyyyyyyyyo.","ywwyyooooyyyyo","ywyyoyyyyyyyyo","ywyyyoooyyyyyo","yyyyyyyoyyyyyo","yyyyooooyyyyyo","yyyyyyyyyyyyyo",".yyyyyyyyyyoo.",".oyyyyyyyyooo.","..ooyyyyyooo..","....oooooo...."],
		"tactic":["wwwwwwwwwwwwww","wggggggggggggw","wggggggggggggw","wggyyggggbbggw","wggyyggggbbggw","wggggggggggggw","wggggggggggggw","wggbbggggyyggw","wggbbggggyyggw","wggggggggggggw","wwwwwwwwwwwwww","......ww......",".....w..w.....","....w....w...."],
		"table":[".....yyyy.....",".....yyyy.....",".....yyyy.....",".....yyyy.....",".....yyyy.....","bbbb.yyyy.....","bbbb.yyyy.....","bbbb.yyyy.mmmm","bbbb.yyyy.mmmm","bbbb.yyyy.mmmm","bbbb.yyyy.mmmm","bbbb.yyyy.mmmm","..............","wwwwwwwwwwwwww"],
		"check":["..............","............mm","...........mmm","..........mmmm",".........mmmm.","........mmmm..","m......mmmm...","mm....mmmm....","mmm..mmmm.....",".mmmmmmm......","..mmmmm.......","...mmm........","....m.........",".............."],
		"light":[".......yy.....","......yyy.....",".....yyy......","....yyyy......","...yyyy.......","..yyyyyyyyyy..",".yyyyyyyyyy...",".....yyyyy....",".....yyyy.....","....yyyy......","....yyy.......","...yyy........","...yy.........","..y..........."],
		"castle":["bbb..bbbb..bbb","bbb..bbbb..bbb","bbbbbbbbbbbbbb","bbbbbbbbbbbbbb",".bbbbbbbbbbbb.",".bbwwbbbbwwbb.",".bbwwbbbbwwbb.",".bbbbbbbbbbbb.",".bbbb....bbbb.",".bbb......bbb.",".bbb......bbb.",".bbb......bbb.","bbbb......bbbb","bbbb......bbbb"]
	}
	return sprite(symbols[kind],{"o":"ef8039","y":"ffcf54","w":"fffce5","m":"4bebb0","b":"63bcff","g":"18815c"})

func star(half):
	im=Image.create_empty(13,13,false,Image.FORMAT_RGBA8)
	var rows=["......1......",".....111.....",".....111.....","....11111....","1111111111111",".11111111111.","..111111111..","...1111111...","...1111111...","..111111111..","..111...111..","..11.....11..","............."]
	for y in 13:
		for x in 13:
			if rows[y][x]=="1": box(x,y,1,1,"ffcf54" if x<half*7 else "4a6284")
	return ImageTexture.create_from_image(im)
