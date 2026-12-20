-- title:  HeartSlayer
-- author: Isabelle Garrard & Persephone Moon
-- desc:   A fantasy dating sim with four romanceable monsters (CS 86 final project)
-- script: lua

--------------------------------------------------
-- PALETTE
-- 0-8 are shared by every scene (black + MC +
-- pendant blue + blush pink). 9-15 belong to the
-- current scene or route and are swapped in when
-- that scene loads, so no two routes ever clash.
--------------------------------------------------
SCENE_PAL={
 -- sunset: deep violet, plum, rose, moon-white, orange, peach, hill shadow
 title ={0x1c1032,0x481e4e,0x943460,0xfce8c8,0xec7642,0xfcb86c,0x261228},
 -- night forest: moonlit greens and slate
 forest={0x080c18,0x222638,0x464e64,0x102428,0x1a3e38,0x3c6850,0x96aac8},
 white ={0xffffff,0xffffff,0xffffff,0xffffff,0xffffff,0xffffff,0xffffff},
}
C={black=0,cream=1,skin=2,skin2=3,brown=4,hair=5,hair2=6,blue=7,pink=8}

function setPal(name)
 for i,rgb in ipairs(SCENE_PAL[name]) do
  local a=0x3FC0+(8+i)*3
  poke(a,  (rgb>>16)&255)
  poke(a+1,(rgb>>8)&255)
  poke(a+2, rgb&255)
 end
end

--------------------------------------------------
-- FLYWEIGHT: one shared record per character.
-- Portrait expressions are stored as small tile
-- patches over one base portrait (EXPR, generated
-- from the art), not as whole copies.
--------------------------------------------------
-- (EXPR is inserted here by the build script)
EXPR={
 shock={{3,3,14},{4,3,15},{5,3,30},{4,5,31},{5,5,46}},
 cry={{4,3,47},{3,4,62},{5,4,63},{4,5,78},{5,5,79}},
 blush={{3,3,94},{4,3,95},{5,3,110},{3,4,111},{4,4,126},{5,4,127}},
 angry={{3,3,104},{5,3,105},{4,5,106},{5,5,107}},
}

CHARS={
 mc={name="???",portrait=0,expr=EXPR,back=12},
 -- the guard borrows the love interests' shared
 -- portrait slot, with no expressions of his own
 guard={name="Guard",portrait=264,ow=262},
 keeper={name="Tavernkeep",portrait=384,ow=304},
 -- minor characters: name tag only, no portrait
 villager={name="Villager",ow=306},
 worker={name="Dock Worker",ow=308},
 fisher={name="Fisherman",ow=310},
 fisher2={name="Fisherman",ow=308},
 oldman={name="Old Man",ow=392},
 -- Each love interest shares the same portrait and
 -- sprite slots; LoadRoute fills them with that
 -- route's art once the player commits to it.
 -- A "side" view faces left and is flipped to face
 -- right, unless the character has its own "right".
 -- Scylla's route
 dragon={name="Dragon"},
 villager2={name="Villager",ow=392},
 scylla={name="Scylla",portrait=264,ow=394},
 -- Kayasa's route
 kayasa={name="???",portrait=264,ow=394,back=306,side=308,hover=true},
 -- Renna's route
 statue={name="Statue"},
 renna={name="???",portrait=264,ow=394,back=306,side=308,right=310},
 -- Meda's route
 meda={name="???",portrait=264,ow=394},
}

function drawPortrait(c,expr,x,y)
 if not c.portrait then return end
 spr(c.portrait,x,y,0,1,0,0,8,8)
 local patches=c.expr and c.expr[expr] or {}
 for _,p in ipairs(patches) do
  spr(p[3],x+p[1]*8,y+p[2]*8,0)
 end
end

--------------------------------------------------
-- SINGLETON: Game is the one global that outlives
-- scenes (affection, route, flags).
--------------------------------------------------
Game={love={},route=nil,flags={}}

--------------------------------------------------
-- UPDATE METHOD: everything that moves on its own
-- (the MC, NPCs, fireflies) gets one update per
-- frame through the same interface.
--------------------------------------------------
-- overworld sprites (2x3 tiles) by facing
OW={down=258,up=260,left=256,right=256}
MC={x=0,y=0,dir="down",walking=false,t=0}
function MC.update(m) m.t=m.t+1 end
function MC.draw(m)
 if m.rabbit then                       -- a very small, very white rabbit
  local x,y=m.x-Cam.x+4,m.y-Cam.y+14
  rect(x+1,y+4,7,5,C.cream) rect(x+6,y+2,3,4,C.cream)
  rect(x+6,y-2,1,4,C.cream) rect(x+8,y-2,1,4,C.cream)
  pix(x+8,y+3,C.black) pix(x,y+5,C.cream) pix(x+9,y+4,C.pink)
  return
 end
 local bob=(m.walking and (m.t//8)%2) or 0
 local flip=(m.dir=="right") and 1 or 0
 spr(OW[m.dir],m.x-Cam.x,m.y-Cam.y-bob,0,1,flip,0,2,3)
end

-- fireflies drift and blink, each on its own clock
Fireflies={}
function spawnFirefly()
 return {x=math.random(0,240),y=math.random(0,136),
  ph=math.random()*6,sp=0.02+math.random()*0.03,
  blink=math.random(0,120)}
end
function fireflyUpdate(l)
 l.ph=l.ph+l.sp
 l.x=(l.x+math.cos(l.ph)*0.25)%240
 l.y=(l.y+math.sin(l.ph*1.3)*0.2)%136
 l.blink=(l.blink+1)%120
end
function fireflyDraw(l)
 if l.blink<70 then
  pix(l.x,l.y,C.cream)
  if l.blink>20 and l.blink<50 then pix(l.x+1,l.y,15) end
 end
end

--------------------------------------------------
-- WORLD: the map is a FLYWEIGHT grid -- each cell
-- is one byte pointing at a shared 8x8 tile.
-- Solidity is per tile type, not per cell.
--------------------------------------------------
SOLID={[134]=true,[135]=true,[136]=true,[137]=true,[138]=true,[139]=true,[140]=true,[141]=true,[142]=true,[143]=true,[144]=true,[145]=true,[148]=true,[149]=true,[150]=true,[151]=true,[152]=true,[153]=true,[156]=true,[157]=true,[158]=true,[159]=true,[160]=true,[161]=true,[170]=true,[165]=true,[166]=true,[167]=true,[168]=true,[169]=true,[171]=true,[175]=true,[176]=true,[177]=true,[178]=true,[179]=true,[180]=true,[181]=true,[213]=true,[197]=true,[198]=true,[193]=true,[194]=true,[195]=true,[196]=true,[206]=true,[209]=true,[210]=true,[211]=true,[212]=true,[205]=true,[217]=true,[220]=true,[221]=true,[222]=true,[224]=true,[225]=true,[227]=true,[230]=true,[233]=true}
WORLD={w=60,h=34,start={10,7},exitx=58,sign={50,27}}
ROUTEPACK={farm={addr=0x8000+60*240,dest={264,265,266,267,268,269,270,271,280,281,282,283,284,285,286,287,296,297,298,299,300,301,302,303,312,313,314,315,316,317,318,319,328,329,330,331,332,333,334,335,344,345,346,347,348,349,350,351,360,361,362,363,364,365,366,367,376,377,378,379,380,381,382,383,480,481,496,497,392,393,408,409,424,425,394,395,410,411,426,427,482,483,484,485,486,487,498,499,500,501,502,503,396,397,398,399,412}},
 apoth={addr=0x8000+60*240+3104,dest={264,265,266,267,268,269,270,271,280,281,282,283,284,285,286,287,296,297,298,299,300,301,302,303,312,313,314,315,316,317,318,319,328,329,330,331,332,333,334,335,344,345,346,347,348,349,350,351,360,361,362,363,364,365,366,367,376,377,378,379,380,381,382,383,394,395,410,411,426,427,306,307,322,323,338,339,308,309,324,325,340,341,480,481,482,483,484,485,486,487,496,497,498,499,500,501,502,503,396,397,398}}}
ROUTEPACK.library={addr=0x8000+60*240+6336,dest={264,265,266,267,268,269,270,271,280,281,282,283,284,285,286,287,296,297,298,299,300,301,302,303,312,313,314,315,316,317,318,319,328,329,330,331,332,333,334,335,344,345,346,347,348,349,350,351,360,361,362,363,364,365,366,367,376,377,378,379,380,381,382,383,394,395,410,411,426,427,306,307,322,323,338,339,308,309,324,325,340,341,310,311,326,327,342,343,480,481,482,483,484,485,486,487,496,497,498,499,500,501,502,503,398}}
ROUTEPACK.ship={addr=0x8000+60*240+9696,dest={264,265,266,267,268,269,270,271,280,281,282,283,284,285,286,287,296,297,298,299,300,301,302,303,312,313,314,315,316,317,318,319,328,329,330,331,332,333,334,335,344,345,346,347,348,349,350,351,360,361,362,363,364,365,366,367,376,377,378,379,380,381,382,383,394,395,410,411,426,427,480,481,482,483,484,485,486,487,496,497,498,499,500,501,502,503,396,397,412,413,428}}
LEXPR={shock={{3,3,480},{4,3,481},{4,5,482}},cry={{3,3,483},{4,3,484},{3,4,485},{3,5,486},{4,5,487},{5,5,496},{3,6,497}},blush={{3,3,498},{4,3,499},{3,4,500},{4,5,501}},angry={{3,3,502},{4,3,503},{4,5,398}},}
MEXPR={shock={{4,3,480},{5,3,481},{4,5,482}},cry={{3,3,483},{4,3,484},{5,3,485},{3,4,486},{5,4,487},{3,5,496},{4,5,497},{5,5,498},{4,6,499}},blush={{4,3,500},{3,4,501},{4,4,502},{5,4,503}},angry={{3,3,396},{4,3,397},{5,3,412},{3,4,413},{4,5,428}},}
CAVET={pit=231,stream=232,shallow=234}
KEXPR={shock={{4,3,480},{5,3,481},{4,5,482}},cry={{3,3,483},{4,3,484},{3,4,485},{4,4,486},{5,4,487},{4,5,496},{3,6,497}},blush={{3,3,498},{4,3,499},{3,4,500},{4,4,501},{5,4,502}},angry={{3,3,503},{4,3,396},{5,3,397},{4,5,398}},}
SCYEXPR={shock={{3,3,482},{4,3,483},{5,3,484},{4,5,485}},cry={{3,3,486},{4,3,487},{5,3,498},{3,4,499},{5,4,500},{4,5,501}},blush={{3,3,502},{3,4,503},{4,4,396},{5,4,397}},angry={{4,3,398},{5,3,399},{4,5,412}},}
TAVPAL={0x120a0a,0x362018,0x603c26,0x3a363a,0xe28a36,0x928a86,0xfad68c}
SCENE_PAL.lavos={0x2c2834,0x746e74,0xb0a89e,0x3a683a,0x5c9646,0x9cc462,0xfae49c}
SCENE_PAL.farm={0x120c0c,0x3a302e,0x625650,0x26201e,0x423832,0x685a50,0xec6e28}
SCENE_PAL.glades={0x161824,0x564870,0x8474a6,0x28583e,0x468850,0x8ac46c,0xcea6f2}
SCENE_PAL.beach={0x0a0c1a,0x363242,0x525e7e,0x3c281c,0x64462c,0x988c78,0xd6e0ec}
SCENE_PAL.docks={0x141c30,0x284c76,0x4278a8,0x483020,0x7c5634,0xdec896,0xecf4f4}
SCENE_PAL.apoth={0x0c0e0a,0x2c281e,0x524632,0x303e30,0xf0a84e,0x808c76,0xffe4a6}
SCENE_PAL.library={0x0e0e16,0x30282a,0x56483e,0x484a54,0xb2aa8c,0x868488,0xe8debe}
SCENE_PAL.board={0x3e281a,0xb08654,0xdec08c,0x608448,0x547c98,0x847a6e,0xf6e4b8}
SCENE_PAL.mountain={0x120c0c,0x3a302e,0x625650,0x26201e,0x423832,0x685a50,0xec6e28}
SCENE_PAL.lair={0x260801,0x43062e,0x681427,0x992a1c,0xbb4531,0xca533d,0xee9c14}
SCENE_PAL.dragon={0x120406,0x341216,0x541e1e,0x962014,0xdc5416,0xfaac2c,0xffe060}
SCENE_PAL.farmnight={0x08060c,0x221e26,0x3e383e,0x141218,0x242024,0x3c3434,0xe26828}
SCENE_PAL.kglades={0x161824,0x564870,0x8474a6,0x28705c,0x44a888,0xb87ed4,0xdeaaf4}
SCENE_PAL.khut={0x1e1422,0x4a323a,0x785650,0x28705c,0x44a888,0xb87ed4,0xdeaaf4}
SCENE_PAL.kapoth={0x0c0e0a,0x2c281e,0x524632,0x28705c,0x44a888,0xb87ed4,0xdeaaf4}
SCENE_PAL.hill={0x080a1c,0x161c3e,0x303a6c,0x28705c,0x44a888,0xb87ed4,0xdeaaf4}
SCENE_PAL.llibrary={0x0e0e16,0x32241c,0x5c4230,0x3c3a3e,0xc4f47a,0xd6d4d8,0xf6f4f2}
SCENE_PAL.lhide={0x0e0e16,0x32241c,0x5c4230,0x3c3a3e,0xc4f47a,0xd6d4d8,0xf6f4f2}
SCENE_PAL.grotto={0x1e140c,0x3e0c08,0x621206,0x841e0a,0xaa2e10,0xee4816,0xff8454}
SCENE_PAL.seacave={0x04060a,0x28262e,0x46424a,0x122c42,0x286080,0xa8c8d2,0xccc6ba}
GATEPAL={0x080a16,0x2e2e3a,0x626474,0x0e1e1e,0x16322c,0x305642,0xeca848}

Cam={x=0,y=0}
SCENE_PAL.gate=GATEPAL
SCENE_PAL.tavern=TAVPAL
-- scenes with a fixed camera (one-screen maps)
SCENE_CAM={gate={x=60*8,y=0},tavern={x=90*8,y=0},
 lavos={x=120*8,y=0},farm={x=150*8,y=0},mountain={x=180*8,y=0},
 docks={x=210*8,y=0},apoth={x=60*8,y=20*8},library={x=150*8,y=20*8},
 lair={x=180*8,y=20*8},farmnight={x=150*8,y=0},
 khut={x=210*8,y=20*8},kapoth={x=60*8,y=20*8},hill={x=0,y=0},dragon={x=0,y=0},
 llibrary={x=150*8,y=20*8},lhide={x=0,y=0},grotto={x=0,y=0}}
-- scrolling scenes: {x,y,w,h} in tiles
SCENE_BOUNDS={forest={0,0,60,34},beach={0,40,60,17},glades={90,20,60,34},kglades={90,20,60,34},seacave={150,37,60,17}}
function camFollow()
 local lock=ctx and SCENE_CAM[ctx.bg]
 if lock then Cam.x,Cam.y=lock.x,lock.y return end
 local b=ctx and SCENE_BOUNDS[ctx.bg]
 if b then
  Cam.x=math.max(b[1]*8,math.min((b[1]+b[3])*8-240,MC.x+8-120))
  Cam.y=math.max(b[2]*8,math.min((b[2]+b[4])*8-136,MC.y+12-60))
  return
 end
 Cam.x=math.max(0,math.min(WORLD.w*8-240,MC.x+8-120))
 Cam.y=math.max(0,math.min(WORLD.h*8-136,MC.y+12-60))
end
function solidAt(px,py)
 if px<0 or py<0 or px>=240*8 or py>=136*8 then return true end
 return SOLID[mget(px//8,py//8)]
end
-- collision uses a small box at the MC's feet
function propBlocks(x,y)
 for _,p in ipairs(ctx.props or {}) do
  if p.solid and x+11>=p.x and x+4<p.x+p.w*8
     and y+23>=p.y+p.h*8-8 and y+18<p.y+p.h*8 then return true end
 end
end
function blocked(x,y)
 if propBlocks(x,y) then return true end
 return solidAt(x+4,y+18) or solidAt(x+11,y+18)
     or solidAt(x+4,y+23) or solidAt(x+11,y+23)
end
DIRV={down={0,1},up={0,-1},left={-1,0},right={1,0}}
function facingTile()
 local v=DIRV[MC.dir]
 return (MC.x+8+v[1]*8)//8,(MC.y+20+v[2]*8)//8
end

--------------------------------------------------
-- BACKGROUNDS (one per scene)
--------------------------------------------------
BG={}
function BG.black() cls(0) end
function BG.white() cls(9) end
function BG.gate()
 cls(9)
 map(Cam.x//8,Cam.y//8,31,18,-(Cam.x%8),-(Cam.y%8))
 -- torch flicker: a few flame pixels that change each frame
 for _,ty in ipairs({5,10}) do
  local x,y=21*8+3+(60*8-Cam.x),ty*8
  if math.random()<0.5 then pix(x,y-1,15) end
  if math.random()<0.5 then pix(x+1,y-1,C.cream) end
  if math.random()<0.3 then pix(x-1,y+1,15) end
 end
end
function BG.tavern()
 cls(9)
 map(Cam.x//8,Cam.y//8,31,18,-(Cam.x%8),-(Cam.y%8))
 -- lamp and hearth flicker
 for _,p in ipairs({{4*8+3,9},{24*8+3,9},{6*8+7,12*1+8}}) do
  if math.random()<0.5 then pix(p[1],p[2],15) end
  if math.random()<0.4 then pix(p[1]+1,p[2]-1,13) end
 end
 if math.random()<0.6 then pix(6*8+5+math.random(0,5),17+math.random(0,3),15) end
end
function drawMap()
 cls(9)
 -- one extra column/row only when scrolled mid-tile (never past the map edge)
 local w=(Cam.x%8==0) and 30 or 31
 local h=(Cam.y%8==0) and 17 or 18
 map(Cam.x//8,Cam.y//8,math.min(w,240-Cam.x//8),h,-(Cam.x%8),-(Cam.y%8))
end
setmetatable(BG,{__index=function() return drawMap end})

function BG.farm()
 drawMap()
 for i=0,12 do   -- embers drifting up
  local x=(i*37+time()//40)%240
  local y=136-((time()//20+i*29)%150)
  pix(x+math.sin(time()/300+i)*3,y,(i%3==0) and C.cream or 15)
 end
end
BG.mountain=BG.farm
BG.farmnight=BG.farm

-- Renna's scenes -------------------------------
BG.llibrary=function() BG.library() end
function BG.lhide()
 cls(9)
 for y=0,135,12 do line(0,y,239,y,12) end            -- flagstones
 for y=0,135,12 do for x=(y//12%2)*10,239,20 do line(x,y,x,y+11,12) end end
 rect(0,0,240,18,10) line(0,18,239,18,11)            -- back wall
 circb(120,66,44,14) circb(120,66,30,15) circb(120,66,29,14)   -- chalk circles
 for i=0,11 do local a=i*math.pi/6 pix(120+math.cos(a)*37,66+math.sin(a)*37,15) end
 if ctx.silver then                                    -- the final ritual's circle
  circb(120,66,54,15) circb(120,66,52,14)
  for i=0,23 do local a=i*math.pi/12 pix(120+math.cos(a)*53,66+math.sin(a)*53,13) end
 end
 for _,c in ipairs({{30,30},{210,30},{30,96},{210,96},{120,14}}) do   -- green candles
  rect(c[1]-1,c[2],3,6,14)
  local f=(time()//120+c[1])%3
  pix(c[1],c[2]-1-f%2,13) pix(c[1]+(f==2 and 1 or 0),c[2]-2,13)
 end
end
function BGPOST_lhide()
 if not ctx.spirits then return end
 for i=1,7 do                                           -- spirits circling the room
  local a=time()/900*(0.6+i*0.07)+i*0.9
  local r=50+math.sin(time()/700+i)*8
  local x,y=120+math.cos(a)*r,66+math.sin(a)*r*0.6
  elli(x,y,2,3,14) pix(x,y-4,15) pix(x-1,y+4,15) pix(x+1,y+5,14)
 end
end

-- Meda's scenes -----------------------------------
-- the sea cave: a current that surges and eases, and a shark in the pool
function caveFast() return (time()//1500)%2==1 end
function finPos()
 local t=time()/1000*0.9
 local x=(150+42+4*math.cos(t))*8
 local y=(37+8.5+5*math.sin(t))*8
 return x,y,math.sin(t*3)>-0.4
end
function BG.seacave()
 drawMap()
 local sp=caveFast() and 6 or 1                         -- water streaks show the current
 for i=0,40 do
  local x=(150+24)*8+(i*7)%24-Cam.x
  local y=(37+2)*8+((i*13+time()//(40/sp))%104)-Cam.y
  pix(x,y,14)
 end
 local fx,fy,vis=finPos()
 if vis then
  local sx,sy=fx-Cam.x,fy-Cam.y
  tri(sx-3,sy+2,sx+3,sy+2,sx+1,sy-5,11) line(sx+1,sy-5,sx+3,sy+2,15)
  line(sx-6,sy+3,sx+6,sy+3,14)
 end
end
function BGPOST_seacave()
 -- near-total darkness, except a small ring of light around Anka
 local cx,cy,r=MC.x+8-Cam.x,MC.y+14-Cam.y,28
 for y=0,135 do
  local dy=y-cy
  if math.abs(dy)>=r then rect(0,y,240,1,0)
  else
   local dx=math.floor(math.sqrt(r*r-dy*dy))
   rect(0,y,cx-dx,1,0) rect(cx+dx,y,240,1,0)
   if y%2==0 then pix(cx-dx,y,0) pix(cx+dx-1,y,0) end
  end
 end
end
BGPOST={lhide=BGPOST_lhide,seacave=BGPOST_seacave}
HAZARD={}
function HAZARD.seacave()
 local fx,fy=MC.x+8,MC.y+20
 local t=mget(fx//8,fy//8)
 if t==CAVET.pit then return "m_pit" end
 if t==CAVET.stream and caveFast() then return "m_fall" end
 local sx,sy,vis=finPos()
 if vis and math.abs(sx-fx)<10 and math.abs(sy-fy)<10 then return "m_shark" end
end

-- the grotto: moonlight on a still pool
function BG.grotto()
 cls(9)
 elli(40,40,60,50,10) elli(200,36,64,50,10) elli(120,8,120,30,10)
 elli(26,90,40,30,11) elli(214,92,40,30,11)
 elli(120,104,120,22,11)                                  -- near shore
 elli(120,58,100,20,7)                                     -- the pool
 for i=0,14 do
  local x=30+(i*47+time()//60)%180
  line(x,46+(i*7)%20,x+5,46+(i*7)%20,C.cream)
 end
 elli(120,46,16,7,11) elli(120,44,14,5,12)                  -- her rock
 for y=0,40,2 do                                            -- the moonbeam
  local x=108+y*0.12
  for k=0,12,3 do pix(x+k+(y//2)%2,y,C.cream) end
 end
 for i=0,8 do pix((i*61)%240,(i*17)%40,C.cream) end
 if ctx.beam then               -- a pool of moonlight on the shore
  for y=-6,6 do for x=-18,18 do
   local d=(x/18)^2+(y/6)^2
   if d<0.55 or (d<1 and (x+y)%2==0) then pix(120+x,87+y,C.cream) end
  end end
 end
end

-- props that draw themselves (fishing nets)
PROPFN={}
function PROPFN.net(x,y)
 for i=0,15,3 do line(x+i,y,x+i,y+9,C.brown) end
 for j=0,9,3 do line(x,y+j,x+15,y+j,C.brown) end
 pix(x+4,y+4,C.cream) pix(x+10,y+5,C.blue) pix(x+7,y+2,C.cream) pix(x+12,y+7,C.cream)
end

-- Kayasa's scenes
-- Kayasa's glade: draw the map with the grass and hedge greens swapped
-- (TIC-80's palette map), so her teal gown stands out against the grass
function BG.kglades()
 poke4(0x3FF0*2+12,13) poke4(0x3FF0*2+13,12)
 BG.glades()
 poke4(0x3FF0*2+12,12) poke4(0x3FF0*2+13,13)
end
BG.kapoth=function() BG.apoth() end
function BG.khut()
 drawMap()
 for _,p in ipairs({{2,4},{27,5},{3,12},{26,11},{9,10},{20,4}}) do   -- glowing mushrooms
  if (time()//300+p[1])%3>0 then
   local x,y=(210+p[1])*8-Cam.x+2,(20+p[2])*8-Cam.y+1
   pix(x,y-1,15) pix(x+3,y+2,C.cream)
  end
 end
end
function BG.hill()
 cls(9)
 for y=0,70 do                                   -- night sky, lighter toward the horizon
  local c=(y>52) and 11 or ((y>30) and 10 or 9)
  if (y==30 or y==52) then c=c-1 end
  line(0,y,239,y,c)
 end
 for i=0,45 do                                    -- stars like spilled sugar
  local x,y=(i*53)%240,(i*37)%64
  local tw=(time()//(250+i*7)+i)%4
  if tw>0 then pix(x,y,(tw==3) and 15 or C.cream) end
 end
 circ(196,18,7,C.cream) circ(199,16,6,10)       -- crescent moon
 for x=0,239,6 do pix(x+(x%5),66,C.pink) end     -- lights of Lavos far below
 rect(20,64,8,4,9) rect(30,62,6,6,9) pix(24,65,15) pix(32,64,15)
 elli(120,150,170,68,12)                          -- the hill
 elli(120,152,166,64,13)
 for x=10,230,7 do pix(x,96-math.floor(16*math.cos((x-120)/90)),14) end
end

-- the dragon's true form: a red screen, smoke and
-- fire, and two great eyes in the dark
SMOKE={}
for i=1,14 do
 SMOKE[i]={x=math.random(-20,260),y=math.random(0,110),
  r=math.random(18,34),sp=0.1+math.random()*0.25,ph=math.random()*6,
  c=(i%3==0) and 11 or 10}
end
-- a filled polygon from a fan of triangles
function poly(pts,c)
 for i=2,#pts-1 do
  tri(pts[1][1],pts[1][2],pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2],c)
 end
end
function outlinePoly(pts,c)
 for i=1,#pts do
  local p,q=pts[i],pts[i%#pts+1]
  line(p[1],p[2],q[1],q[2],c)
 end
end

-- the head: a dark wedge with horns, brow ridges and a long snout
HEAD={{120,40},{58,0},{182,0},{214,22},{200,44},{160,62},{136,82},{120,88},{104,82},{80,62},{40,44},{26,22}}
function dragonHead(t)
 local rim=(math.floor(t*8)%3==0) and 13 or 12
 -- horns sweeping up and back
 poly({{60,14},{22,-6},{10,-30},{40,4}},10)
 poly({{180,14},{218,-6},{230,-30},{200,4}},10)
 line(22,-6,60,14,rim) line(218,-6,180,14,rim)
 -- cheek spines
 poly({{40,44},{4,50},{30,32}},10)
 poly({{200,44},{236,50},{210,32}},10)
 poly(HEAD,9)
 -- close the fan: HEAD[1] is the centre, so join the last edge to the first
 tri(HEAD[1][1],HEAD[1][2],HEAD[#HEAD][1],HEAD[#HEAD][2],HEAD[2][1],HEAD[2][2],9)
 outlinePoly({table.unpack(HEAD,2)},rim)   -- perimeter only, not the centre
 -- scale ridges down the snout
 for i=0,4 do
  local y=36+i*9
  line(120-(12-i*2),y,120,y+4,10) line(120,y+4,120+(12-i*2),y,10)
 end
 -- brow ridges, angled down toward the snout
 poly({{44,22},{108,30},{106,36},{50,30}},10)
 poly({{196,22},{132,30},{134,36},{190,30}},10)
 line(44,22,108,30,rim) line(196,22,132,30,rim)
 -- nostrils, glowing faintly with each breath
 local n=(math.sin(t*2)>0.6) and 14 or 13
 line(108,78,113,81,n) line(132,78,127,81,n)
 pix(110,79,15) pix(130,79,15)
end

-- a reptile's eye: pointed almond, no white, needle pupil
function dragonEye(cx,cy,open,dir)
 local h=math.max(1,math.floor(9*open))
 local outer={cx-24*dir,cy-5}     -- outer corner sits higher
 local inner={cx+22*dir,cy+4}     -- inner corner dips toward the snout
 if open<0.15 then
  line(outer[1],outer[2],inner[1],inner[2],14)
  line(outer[1],outer[2]+1,inner[1],inner[2]+1,13)
  return
 end
 local top={cx,cy-h} local bot={cx,cy+h-2}
 poly({outer,top,inner,bot},13)                      -- orange rim
 local s=0.72
 local o2={cx+(outer[1]-cx)*s,cy+(outer[2]-cy)*s}
 local i2={cx+(inner[1]-cx)*s,cy+(inner[2]-cy)*s}
 poly({o2,{cx,cy-h*s},i2,{cx,cy+(h-2)*s}},14)          -- amber iris
 poly({{cx-8,cy},{cx,cy-h*0.45},{cx+8,cy},{cx,cy+h*0.35}},15)  -- gold core
 rect(cx-1,cy-h+1,2,h*2-2,C.black)                   -- needle pupil
 pix(cx-4*dir,cy-math.floor(h/2),C.cream)            -- glint
 line(outer[1],outer[2],top[1],top[2],9)              -- dark upper lid
 line(top[1],top[2],inner[1],inner[2],9)
end
function BG.dragon()
 cls(9)
 -- heat glow rising from below, banded and dithered
 for y=30,95 do
  local c=(y>82) and 12 or ((y>62) and 11 or 10)
  if y<=40 and y%2==0 then c=9 end
  if (y>60 and y<=64 and y%2==0) or (y>80 and y<=84 and y%2==0) then c=c-1 end
  line(0,y,239,y,c)
 end
 local t=time()/1000
 for _,s in ipairs(SMOKE) do                          -- slow, heavy smoke
  local x=(s.x+t*s.sp*30)%300-30
  local y=s.y*0.7+math.sin(t*s.sp*3+s.ph)*6
  circ(x,y,s.r,s.c)
 end
 for x=0,239,2 do                                     -- flames licking up from the dark
  local h=8+math.floor(7*math.sin(t*6+x*0.3)+5*math.sin(t*3.7+x*0.11))
  if h>0 then
   line(x,96-h,x,95,12) line(x+1,96-h,x+1,95,12)
   line(x,96-h*2//3,x,95,13)
   line(x,96-h//3,x,95,14)
  end
  if (x//2+math.floor(t*12))%11==0 then pix(x,96-h-3-(math.floor(t*40)%6),14) end
 end
 -- eyes: closed until the script opens them; an occasional slow blink
 local want=(ctx.eyes=="open") and 1 or 0
 ctx.eyeOpen=(ctx.eyeOpen or 0)+(want-(ctx.eyeOpen or 0))*0.06
 local o=ctx.eyeOpen
 if want==1 and (time()//60)%240<6 then o=0.05 end
 dragonHead(t)
 dragonEye(80,42,o,1)
 dragonEye(160,42,o,-1)
 for _,s in ipairs(SMOKE) do                          -- wisps drifting across the eyes
  if s.c==11 then
   local x=(s.x*1.7+t*s.sp*45)%300-30
   local y=30+(s.r*3)%30
   for k=0,40,2 do pix(x+k,y+math.floor(math.sin((x+k)/7)*2),11) end
  end
 end
end
function BG.lair()
 drawMap()
 for i=0,10 do   -- heat shimmer: sparks rising off the floor
  local x=(i*41+time()//60)%240
  local y=120-((time()//25+i*23)%110)
  if (i+time()//200)%3>0 then pix(x,y,15) end
 end
end

function BG.library()
 drawMap()
 for i=0,16 do   -- dust in the light
  local x=(i*53+time()//90)%240
  local y=(i*31+time()//130)%96+16
  if (time()//300+i)%4>0 then pix(x,y,15) end
 end
end

function BG.apoth()
 drawMap()
 for _,p in ipairs({{8*8+3,9},{21*8+3,9}}) do
  if math.random()<0.5 then pix(p[1],p[2],15) end
  if math.random()<0.4 then pix(p[1]+1,p[2]-1,13) end
 end
end

-- the will-o'-wisps that lead to the hut
function wispPos(i)
 local x=4+i*3
 local cy=math.floor(24-((x-4)/48)*14+3*math.sin(x/5))
 return (90+x)*8+4,(20+cy)*8
end
function BG.glades()
 drawMap()
 if Game.flags.wisps then
  for i=1,15 do
   local wx,wy=wispPos(i)
   local bob=math.sin(time()/250+i)*3
   local sx,sy=wx-Cam.x,wy-Cam.y+bob
   if (time()//200+i)%5>0 then
    pix(sx,sy,15) pix(sx+1,sy,C.cream) pix(sx,sy+1,15)
   end
  end
 end
end

-- the job-board map: parchment, trails and four postings
BOARD={
 {key="farm",name="Farmlands",x=52,y=34},
 {key="apoth",name="Apothecary",x=188,y=34},
 {key="library",name="Abandoned Library",x=52,y=100},
 {key="ship",name="Shipyard",x=188,y=100},
}
function boardIcon(k,x,y)
 if k=="farm" then
  for i=0,2 do rect(x-8+i*6,y-4,5,8,12) end
  line(x-8,y-1,x+8,y-1,9) pix(x+2,y-6,8) pix(x+3,y-7,8) pix(x-3,y-6,8)
 elseif k=="ship" then
  elli(x,y+2,12,6,13) rect(x-4,y-1,9,3,C.brown) line(x,y-8,x,y-1,9)
  tri(x+1,y-8,x+1,y-2,x+6,y-2,C.cream)
 elseif k=="apoth" then
  circ(x-5,y-2,5,12) circ(x+5,y-3,6,12) rect(x-3,y+1,7,5,C.brown) pix(x,y+3,9)
 else
  rect(x-4,y-8,9,15,14) rect(x-6,y-10,13,3,9) rect(x-1,y+2,3,5,9) pix(x-2,y-4,9) pix(x+2,y-4,9)
 end
end
function BG.board()
 cls(11)
 rectb(2,2,236,132,10) rectb(4,4,232,128,9)
 -- dotted red trails from Lavos
 for _,b in ipairs(BOARD) do
  local n=24
  for i=2,n-3 do
   if i%2==0 then
    local px=120+(b.x-120)*i/n
    local py=66+(b.y-66)*i/n+math.sin(i/3)*2
    rect(px,py,2,2,C.pink)
   end
  end
 end
 -- Lavos: a walled circle of roofs
 circ(120,66,9,14) circb(120,66,9,9)
 rect(116,62,4,4,C.brown) rect(121,63,4,4,C.brown) rect(118,67,5,4,C.brown)
 print("You are here",92,80,9,false,1,true)
 for _,b in ipairs(BOARD) do
  boardIcon(b.key,b.x,b.y)
  if Game.flags["read_"..b.key] then   -- check mark once read
   line(b.x+10,b.y-6,b.x+12,b.y-4,12) line(b.x+12,b.y-4,b.x+16,b.y-10,12)
  end
 end
end

function BG.forest()
 cls(12)
 map(Cam.x//8,Cam.y//8,31,18,-(Cam.x%8),-(Cam.y%8))
end

--------------------------------------------------
-- COMMAND: the script is a list of commands.
-- exec() returns an undo closure; that is what
-- powers rewind (X). Blocking commands pause the
-- script; "checkpoint" ones clear rewind history
-- so you can't rewind back through a walk.
--------------------------------------------------
-- changing scene also clears that scene's NPCs
function Bg(name) return {exec=function(ctx)
 local prev,prevN,prevP,prevS=ctx.bg,ctx.npcs,ctx.props,ctx.showMC
 ctx.bg=name ctx.npcs={} ctx.props={} ctx.showMC=false ctx.sparkle=nil
 ctx.spirits=nil ctx.silver=nil ctx.heart=nil ctx.beam=nil
 if SCENE_PAL[name] then setPal(name) end
 return function()
  ctx.bg=prev ctx.npcs=prevN ctx.props=prevP ctx.showMC=prevS
  if SCENE_PAL[prev] then setPal(prev) end
 end
end} end

local function sayCmd(who,text,expr,thought) return {block=true,
 exec=function(ctx)
  local prev=ctx.line
  ctx.line={who=who,full=text,expr=expr or "neutral",
            thought=thought,shown=0}
  ctx.line.pages=paginate(ctx.line)
  ctx.line.page=1
  ctx.line.text=ctx.line.pages[1]
  return function() ctx.line=prev end
 end} end
function Say(who,text,expr) return sayCmd(who,text,expr,false) end
function Narrate(text) return sayCmd(nil,text,nil,false) end
function Think(text,expr) return sayCmd("mc",text,expr,true) end

function Wait(frames) return {block=true,auto=true,
 exec=function(ctx)
  ctx.line=nil
  local t=0
  ctx.wait=function() t=t+1 return t>=frames end
 end} end

function MCPlace(x,y,dir) return {exec=function(ctx)
 MC.rabbit=false
 MC.x=x MC.y=y MC.dir=dir or "down" ctx.showMC=true camFollow()
end} end

-- auto-walk to a pixel position, one axis at a time
function MCWalk(x,y) return {block=true,auto=true,checkpoint=true,
 exec=function(ctx)
  ctx.line=nil
  ctx.wait=function()
   local dx,dy=x-MC.x,y-MC.y
   if dx~=0 then
    MC.dir=(dx>0) and "right" or "left"
    MC.x=MC.x+((dx>0) and 1 or -1)*math.min(0.75,math.abs(dx))
   elseif dy~=0 then
    MC.dir=(dy>0) and "down" or "up"
    MC.y=MC.y+((dy>0) and 1 or -1)*math.min(0.75,math.abs(dy))
   end
   MC.walking=(dx~=0 or dy~=0)
   camFollow()
   return not MC.walking
  end
 end} end

-- hand control to the player until they trigger
-- something; the trigger jumps the script
function Control() return {block=true,checkpoint=true,
 exec=function(ctx) ctx.line=nil ctx.control=true end} end

-- NPCs share the MC's draw path (UPDATE METHOD)
function NPCPlace(id,x,y,dir) return {exec=function(ctx)
 ctx.npcs[id]={x=x,y=y,c=CHARS[id],dir=dir or "down",t=0,hover=CHARS[id].hover}
 return function() ctx.npcs[id]=nil end
end} end

function NPCWalk(id,x,y) return {block=true,auto=true,checkpoint=true,
 exec=function(ctx)
  ctx.line=nil
  local n=ctx.npcs[id]
  ctx.wait=function()
   local dx,dy=x-n.x,y-n.y
   if dx~=0 then
    n.x=n.x+((dx>0) and 1 or -1)*math.min(0.6,math.abs(dx))
    n.dir=(dx>0) and "right" or "left"
   elseif dy~=0 then
    n.y=n.y+((dy>0) and 1 or -1)*math.min(0.6,math.abs(dy))
    n.dir=(dy>0) and "down" or "up"
   end
   n.t=n.t+1 n.walking=(dx~=0 or dy~=0)
   return not n.walking
  end
 end} end

function SetName(who,name) return {exec=function()
 local prev=CHARS[who].name
 CHARS[who].name=name
 return function() CHARS[who].name=prev end
end} end

-- where the player can interact while exploring:
--  {face={tx,ty},label=..}  press A while facing a tile
--  {x=tx,label=..}          walk past a column
--  {rect={x0,y0,x1,y1},label=..} step onto an area
function Triggers(list) return {exec=function(ctx)
 local prev=ctx.triggers ctx.triggers=list
 return function() ctx.triggers=prev end
end} end

-- fade every color toward white
function FadeWhite(frames) return {block=true,auto=true,checkpoint=true,
 exec=function(ctx)
  ctx.line=nil
  local start={} for i=0,47 do start[i]=peek(0x3FC0+i) end
  local t=0
  ctx.wait=function()
   t=t+1
   local k=math.min(1,t/frames)
   for i=0,47 do poke(0x3FC0+i,math.floor(start[i]+(255-start[i])*k)) end
   return t>=frames
  end
 end} end

-- put the shared colors (0-8) back after a fade
function RestoreBase() return {exec=function()
 for i=0,26 do poke(0x3FC0+i,BASEPAL[i]) end
end} end

-- a centred title card that waits for A
function Card(title,sub,retry) return {block=true,
 exec=function(ctx) ctx.line=nil ctx.card={title,sub,retry=retry}
  return function() ctx.card=nil end end} end

-- a set piece drawn as a sprite (hut, statue, bonfire...)
function Prop(sprid,x,y,w,h,opts) return {exec=function(ctx)
 opts=opts or {}
 local p={spr=sprid,x=x,y=y,w=w,h=h,solid=opts.solid,
          frames=opts.frames,flip=opts.flip,fn=opts.fn,tag=opts.tag}
 table.insert(ctx.props,p)
 return function()
  for i,q in ipairs(ctx.props) do if q==p then table.remove(ctx.props,i) end end
 end
end} end

function MCFace(dir) return {exec=function()
 local prev=MC.dir MC.dir=dir
 return function() MC.dir=prev end
end} end

-- story flags on the Game singleton
function SetFlag(name) return {exec=function()
 local prev=Game.flags[name] Game.flags[name]=true
 return function() Game.flags[name]=prev end
end} end
function IfFlag(name,label) return {exec=function(ctx)
 if Game.flags[name] then ctx.pc=ctx.labels[label] end
end} end

function SetRoute(name) return {exec=function()
 local prev=Game.route Game.route=name
 return function() Game.route=prev end
end} end

-- open the job-board map and wait for a pick
function Board() return {block=true,checkpoint=true,
 exec=function(ctx) ctx.line=nil ctx.board=true end} end

-- LAZY LOADING: a route's art lives in spare map
-- memory and is copied into sprite memory only
-- once the player commits to that route.
function LoadRoute(name) return {exec=function()
 local p=ROUTEPACK[name]
 for i,d in ipairs(p.dest) do
  memcpy(0x6000+(d-256)*32,p.addr+(i-1)*32,32)
 end
 if name=="farm" then CHARS.scylla.expr=SCYEXPR end
 if name=="apoth" then CHARS.kayasa.expr=KEXPR end
 if name=="library" then CHARS.renna.expr=LEXPR end
 if name=="ship" then CHARS.meda.expr=MEXPR end
end} end

-- fade every color toward an RGB color
function FadeTo(r,g,b,frames) return {block=true,auto=true,checkpoint=true,
 exec=function(ctx)
  ctx.line=nil
  local start={} for i=0,47 do start[i]=peek(0x3FC0+i) end
  local goal={r,g,b}
  local t=0
  ctx.wait=function()
   t=t+1
   local k=math.min(1,t/frames)
   for i=0,47 do
    poke(0x3FC0+i,math.floor(start[i]+(goal[i%3+1]-start[i])*k))
   end
   return t>=frames
  end
 end} end

-- a death: fade to red, then a card that sends the
-- player back to the choice that killed them
function Death(retry) return {
 FadeTo(150,20,10,50),
 Bg("black"),
 RestoreBase(),
 Card("You have perished.","Try again",retry),
} end

function Eyes(state) return {exec=function(ctx)
 local prev=ctx.eyes ctx.eyes=state
 return function() ctx.eyes=prev end
end} end

function MCRabbit() return {exec=function()
 local prev=MC.rabbit MC.rabbit=true
 return function() MC.rabbit=prev end
end} end

-- a shimmer of sparkles gathering at a point
function Sparkle(x,y,c) return {exec=function(ctx)
 ctx.sparkle={x=x,y=y,t=0,c=c}
end} end

-- Kayasa's deaths: a colored fade, then her own card
function Vanish(retry,r,g,b) return {
 FadeTo(r,g,b,50),
 Bg("black"),
 RestoreBase(),
 Card("You are no more.","Try again",retry),
} end

-- a death card with this route's wording and color
function DeathCard(retry,text,r,g,b) return {
 FadeTo(r,g,b,50),
 Bg("black"),
 RestoreBase(),
 Card(text,"Try again",retry),
} end

function Flag(name,val) return {exec=function(ctx)
 local prev=ctx[name] ctx[name]=val
 return function() ctx[name]=prev end
end} end

function NPCHide(id) return {exec=function(ctx)
 local n=ctx.npcs[id] ctx.npcs[id]=nil
 return function() ctx.npcs[id]=n end
end} end

function Heart(x,y) return {exec=function(ctx)
 ctx.heart={x,y} return function() ctx.heart=nil end
end} end

function RemoveProp(tag) return {exec=function(ctx)
 for i,p in ipairs(ctx.props) do if p.tag==tag then table.remove(ctx.props,i) break end end
end} end

function ClearProps() return {exec=function(ctx)
 local prev=ctx.props ctx.props={}
 return function() ctx.props=prev end
end} end

-- restore the shared colors and a scene's palette after a fade
function ScenePal(name) return {exec=function()
 for i=0,26 do poke(0x3FC0+i,BASEPAL[i]) end
 setPal(name)
end} end

function HideMC() return {exec=function(ctx) ctx.showMC=false end} end

function Love(who,n) return {exec=function()
 Game.love[who]=(Game.love[who] or 0)+n
 return function() Game.love[who]=Game.love[who]-n end
end} end

function Goto(label) return {exec=function(ctx)
 ctx.pc=ctx.labels[label] end} end

function Choice(options) return {block=true,
 exec=function(ctx)
  ctx.choice=options
  return function() ctx.choice=nil end
 end} end

function End() return {block=true,
 exec=function(ctx) ctx.finished=true end} end

function Label(name) return {label=name} end

--------------------------------------------------
-- Script interpreter (the command invoker)
--------------------------------------------------
VN={}
function flatten(list,out)
 out=out or {}
 for _,c in ipairs(list) do
  if c.exec or c.label then out[#out+1]=c else flatten(c,out) end
 end
 return out
end

function VN.load(script)
 script=flatten(script)
 ctx={script=script,pc=1,labels={},history={},
      bg="black",line=nil,showMC=false,npcs={}}
 for i,c in ipairs(script) do
  if c.label then ctx.labels[c.label]=i end
 end
end

function VN.step()
 local beat={pc=ctx.pc,undos={}}
 table.insert(ctx.history,beat)
 while ctx.pc<=#ctx.script do
  local c=ctx.script[ctx.pc]
  ctx.pc=ctx.pc+1
  if c.exec then
   if c.checkpoint then ctx.history={beat} end
   local u=c.exec(ctx)
   if u then table.insert(beat.undos,u) end
   if c.block then return end
  end
 end
end

local function undoBeat()
 local b=table.remove(ctx.history)
 for i=#b.undos,1,-1 do b.undos[i]() end
 ctx.pc=b.pc
end

function VN.rewind()
 if #ctx.history<2 then return end
 undoBeat() undoBeat() VN.step()
end

--------------------------------------------------
-- STATE: a stack of screens (pushdown automaton)
--------------------------------------------------
States={}
function push(s) table.insert(States,s) if s.enter then s:enter() end end
function pop() local s=table.remove(States) if s.exit then s:exit() end end
function change(s) pop() push(s) end
function top() return States[#States] end

function textW(s) return print(s,0,-100) end

-- wrap by measured pixel width (TIC-80's font is
-- proportional). widths[i] is the limit for line
-- i; the last entry applies to any further lines.
function wrap(s,widths)
 local lines,cur={},""
 for word in s:gmatch("%S+") do
  local try=(#cur>0) and (cur.." "..word) or word
  local lim=widths[math.min(#lines+1,#widths)]
  if #cur>0 and textW(try)>lim then
   table.insert(lines,cur) cur=word
  else cur=try end
 end
 if #cur>0 then table.insert(lines,cur) end
 return lines
end

-- gamepad button prompt: a letter in a little box
function btnBox(label,x,y)
 rect(x,y,11,9,0)
 rectb(x,y,11,9,C.cream)
 print(label,x+3,y+2,C.cream)
end

-- INPUT ----------------------------------------------
-- Keyboard: Z confirms, X goes back (TIC-80's defaults).
-- Gamepads number their buttons differently, so the pad's
-- confirm and back buttons are set here (TIC-80 button ids 4-7).
KEY_Z,KEY_X=26,24
PAD_OK,PAD_BACK=7,5
function pressA() return keyp(KEY_Z) or (btnp(PAD_OK) and not key(KEY_X) and not key(KEY_Z)) end
function pressB() return keyp(KEY_X) or (btnp(PAD_BACK) and not key(KEY_Z) and not key(KEY_X)) end

-- TITLE -----------------------------------------
Title={}
function Title:enter()
 for i=0,26 do poke(0x3FC0+i,BASEPAL[i]) end
 setPal("title") self.t=0
 Stars={}
 for i=1,40 do
  Stars[i]={x=math.random(0,239),y=math.random(0,90),
            p=math.random(0,60)}
 end
end
function Title:update()
 self.t=self.t+1
 if pressA() then change(Play) end
end
-- the HeartSlayer crest: a shield with crossed swords and a dragon-winged heart
function drawCrest(ox,oy)
 local function sword(x0,y0,x1,y1)
  for d=-1,1 do line(ox+x0+d,oy+y0,ox+x1+d,oy+y1,12) end
  line(ox+x0,oy+y0,ox+x1,oy+y1,14)
 end
 sword(3,3,40,46) sword(40,3,3,46)
 line(ox+33,oy+45,ox+39,oy+39,C.skin2) line(ox+34,oy+45,ox+39,oy+40,C.skin2)
 line(ox+4,oy+39,ox+10,oy+45,C.skin2) line(ox+4,oy+40,ox+9,oy+45,C.skin2)
 line(ox+36,oy+42,ox+40,oy+46,C.brown) line(ox+37,oy+42,ox+41,oy+46,C.brown)
 line(ox+7,oy+42,ox+3,oy+46,C.brown) line(ox+6,oy+42,ox+2,oy+46,C.brown)
 pix(ox+42,oy+48,C.skin2) pix(ox+1,oy+48,C.skin2)
 local function P(t) local o={} for i,p in ipairs(t) do o[i]={ox+p[1],oy+p[2]} end return o end
 poly(P({{22,26},{8,6},{36,6},{36,24},{33,34},{22,45},{11,34},{8,24},{8,6}}),C.cream)
 poly(P({{22,26},{10,8},{34,8},{34,24},{31,33},{22,42},{13,33},{10,24},{10,8}}),C.pink)
 for _,r in ipairs({{12,10},{22,10},{32,10},{12,22},{32,22},{22,39}}) do pix(ox+r[1],oy+r[2],C.brown) end
 for _,s in ipairs({-1,1}) do
  local cx=22+s*6
  poly(P({{cx,21},{cx+s*8,13},{cx+s*9,18},{cx+s*7,19},{cx+s*7,23},{cx+s*4,22},{cx+s*3,25}}),C.hair)
  line(ox+cx,oy+21,ox+cx+s*8,oy+13,C.brown)
 end
 poly(P({{22,32},{16,25},{16,21},{18,19},{20,19},{22,21},{24,19},{26,19},{28,21},{28,25}}),12)
 pix(ox+22,oy+24,C.pink)
end

function Title:draw()
 -- sunset sky in bands, softened with a dithered line where they meet
 local bands={{0,9},{24,10},{44,11},{62,13},{76,14}}
 for i,bd in ipairs(bands) do
  local y1=(bands[i+1] and bands[i+1][1] or 100)
  rect(0,bd[1],240,y1-bd[1],bd[2])
  if i>1 then for x=0,239,2 do pix(x+(bd[1]%2),bd[1],bands[i-1][2]) end end
 end
 for _,st in ipairs(Stars) do                    -- stars only in the darker sky
  if st.y<40 then
   local on=((self.t+st.p)//30)%3>0
   if on then pix(st.x,st.y,(st.y<24) and 12 or 14) end
  end
 end
 circ(204,16,9,12) circ(208,12,8,9)             -- crescent moon, shifted right
 elli(120,152,176,54,15)                         -- the hill, in silhouette
 spr(CHARS.mc.back,184,57,0,1,0,0,2,6)            -- Anka beneath the moon
 -- title, centred, with the crest behind it and to the left
 local w=print("HeartSlayer",0,-100,0,false,2)
 local tx=(240-w)//2
 drawCrest(tx-30,8)
 print("HeartSlayer",tx+1,25,15,false,2)
 print("HeartSlayer",tx,24,12,false,2)
 if (self.t//30)%2==0 then                       -- prompt at the bottom
  local w1=print("press ",0,-100) local w2=print(" to begin",0,-100)
  local px=(240-(w1+11+w2))//2
  print("press ",px,106,12) btnBox("A",px+w1,104) print(" to begin",px+w1+11,106,12)
 end
 -- credits, small, bottom right
 local c1="Developed by Isabelle Garrard & Persephone Moon"
 local c2="Art by Maude Roseberry Verreault"
 print(c1,236-print(c1,0,-100,0,false,1,true),121,14,false,1,true)
 print(c2,236-print(c2,0,-100,0,false,1,true),128,14,false,1,true)
end

-- END MENU (after an ending) -------------------
EndMenu={}
function EndMenu:enter() self.sel=1 end
function EndMenu:update()
 if btnp(0) or btnp(1) then self.sel=3-self.sel end
 if pressA() then
  -- reset() reloads the whole cart (undoing the route's art swap);
  -- persistent memory tells the fresh cart where to start
  pmem(0,(self.sel==1) and 1 or 0)
  reset()
 end
end
function EndMenu:draw()
 local opts={"Route Select","Main Menu"}
 rect(70,40,100,36,0) rectb(70,40,100,36,C.cream)
 for i,o in ipairs(opts) do
  local on=(i==self.sel)
  if on then print(">",78,48+(i-1)*12,C.cream) end
  print(o,86,48+(i-1)*12,on and C.cream or C.skin2)
 end
end

-- PLAY ------------------------------------------
Play={}
function Play:enter()
 VN.load(SCRIPT)
 Game.love={} Game.flags={}
 CHARS.mc.name="???"
 if self.startLabel then             -- "Route Select": straight back to the job board
  ctx.pc=ctx.labels[self.startLabel]
  CHARS.mc.name="Anka"
  self.startLabel=nil
 end
 Fireflies={}
 for i=1,18 do Fireflies[i]=spawnFirefly() end
 VN.step()
end
function Play:update()
 MC.update(MC)
 if ctx.bg=="forest" then
  for _,l in ipairs(Fireflies) do fireflyUpdate(l) end
 end
 if ctx.finished then
  if Game.route then push(EndMenu) else change(Title) end
  return
 end
 if ctx.control then push(Explore) return end
 if ctx.choice then push(ChoiceMenu) return end
 if ctx.board then push(MapBoard) return end
 if ctx.wait then
  if ctx.wait() then ctx.wait=nil MC.walking=false VN.step() end
  return
 end
 if ctx.card then
  if pressA() then
   local retry=ctx.card.retry
   ctx.card=nil
   if retry then ctx.pc=ctx.labels[retry] end
   VN.step()
  end
  return
 end
 local l=ctx.line
 if l then l.shown=math.min(l.shown+0.7,#l.text) end
 if pressA() then
  if l and l.shown<#l.text then l.shown=#l.text
  elseif l and l.page<#l.pages then
   l.page=l.page+1 l.text=l.pages[l.page] l.shown=0
  else VN.step() end
 elseif pressB() then
  VN.rewind()
 end
end

function barLayout(l)
 local tx=(l.who and CHARS[l.who].portrait) and 70 or 8
 return tx,{234-tx,234-tx,234-tx,220-tx}
end
-- break a long line into pages of four wrapped lines
function paginate(l)
 local tx,ws=barLayout(l)
 local lines=wrap(l.full,ws)
 local pages={}
 for i=1,#lines,4 do
  local p={}
  for j=i,math.min(i+3,#lines) do p[#p+1]=lines[j] end
  pages[#pages+1]=table.concat(p," ")
 end
 return pages
end

function drawBar(l)
 rect(0,96,240,40,0)
 line(0,96,239,96,C.cream)
 local tx=8
 if l.who then
  local c=CHARS[l.who]
  drawPortrait(c,l.expr,2,72)
  tx=barLayout(l)
  local nw=textW(c.name)
  rect(tx-2,88,nw+5,8,0)
  print(c.name,tx,89,C.skin)
 end
 -- lines 1-3 run to the right edge; line 4 stops
 -- short of the [A] prompt
 local full,short=234-tx,220-tx
 local col=l.thought and C.skin or C.cream
 local left=math.floor(l.shown)
 for i,s in ipairs(wrap(l.text,{full,full,full,short})) do
  if left<=0 then break end
  print(s:sub(1,left),tx,92+i*9,col)
  left=left-#s-1
 end
 if l.shown>=#l.text and (time()//500)%2==0 then
  btnBox("A",226,125)
 end
end

function propDraw(p)
 if p.fn then PROPFN[p.fn](p.x-Cam.x,p.y-Cam.y) return end
 local id=p.frames and p.frames[(time()//250)%#p.frames+1] or p.spr
 spr(id,p.x-Cam.x,p.y-Cam.y,0,1,p.flip or 0,0,p.w,p.h)
end

function npcDraw(n)
 local bob=(n.walking and (n.t//8)%2) or 0
 if n.hover then bob=math.floor(math.sin(time()/300)*2+2) end
 -- pick a view by facing when the character has more than one
 local c,id,flip=n.c,n.c.ow,0
 if n.dir=="up" and c.back then id=c.back
 elseif (n.dir=="left" or n.dir=="right") and c.side then
  id=c.side flip=(n.dir=="right") and 1 or 0
  if n.dir=="right" and c.right then id=c.right flip=0 end
 end
 local h=c.h or 3
 spr(id,n.x-Cam.x,n.y-Cam.y-bob-(h-3)*8,0,1,flip,0,2,h)
end

function NPCFace(id,dir) return {exec=function(ctx)
 local n=ctx.npcs[id] local prev=n.dir n.dir=dir
 return function() n.dir=prev end
end} end

function Play:draw()
 BG[ctx.bg](self)
 -- draw people back-to-front by their feet
 local list={}
 if ctx.bg=="board" then
  if ctx.line then drawBar(ctx.line) end
  return
 end
 if ctx.showMC then list[1]={y=MC.y+24,f=function() MC.draw(MC) end} end
 for _,n in pairs(ctx.npcs) do
  list[#list+1]={y=n.y+24,f=function() npcDraw(n) end}
 end
 for _,p in ipairs(ctx.props or {}) do
  list[#list+1]={y=p.y+p.h*8,f=function() propDraw(p) end}
 end
 table.sort(list,function(a,b) return a.y<b.y end)
 for _,e in ipairs(list) do e.f() end
 if ctx.bg=="forest" then
  for _,l in ipairs(Fireflies) do fireflyDraw(l) end
 end
 if BGPOST[ctx.bg] then BGPOST[ctx.bg]() end
 if ctx.heart then
  local x,y=ctx.heart[1]-Cam.x,ctx.heart[2]-Cam.y+math.floor(math.sin(time()/250)*2)
  circ(x-2,y,2,C.pink) circ(x+2,y,2,C.pink) tri(x-4,y+1,x+4,y+1,x,y+6,C.pink)
  pix(x-2,y-1,C.cream)
 end
 if ctx.sparkle then
  local s=ctx.sparkle
  s.t=s.t+1
  for i=1,24 do
   local a=i*0.9+s.t*0.05
   local r=math.max(0,40-s.t*0.6)+(i%5)*2
   pix(s.x-Cam.x+math.cos(a)*r,s.y-Cam.y+math.sin(a)*r*0.6,(i%3==0) and C.cream or (s.c or 15))
  end
  if s.t>90 then ctx.sparkle=nil end
 end
 if ctx.line then drawBar(ctx.line) end
 if ctx.card then
  local t,sub=ctx.card[1],ctx.card[2]
  local sc=3
  if print(t,0,-100,0,false,3)>210 then sc=2 end
  if print(t,0,-100,0,false,2)>210 then sc=1 end
  local w=print(t,0,-100,0,false,sc)
  local w2=textW(sub)
  local tc,sc2=C.hair,C.brown
  if ctx.bg~="white" then   -- dark panel so the card reads over a scene
   rect(10,34,220,64,0) rectb(10,34,220,64,C.cream)
   tc,sc2=C.cream,C.skin
  end
  if sc==1 then
   print(t,(240-w)//2,52,tc)       -- long death lines read better small
  else
   print(t,(240-w)//2,44,tc,false,sc)
  end
  print(sub,(240-w2)//2,68,sc2)
  if (time()//500)%2==0 then btnBox("A",114,82) end
 end
end

-- CHOICE MENU (overlay) ------------------------
ChoiceMenu={}
function ChoiceMenu:enter() self.sel=1 end
function ChoiceMenu:update()
 local n=#ctx.choice
 if btnp(0) then self.sel=(self.sel-2)%n+1 end
 if btnp(1) then self.sel=self.sel%n+1 end
 if pressA() then
  local opt=ctx.choice[self.sel]
  ctx.choice=nil
  ctx.pc=ctx.labels[opt[2]]
  pop() VN.step()
 elseif pressB() then
  ctx.choice=nil pop() VN.rewind()
 end
end
function ChoiceMenu:draw()
 local n=#ctx.choice
 local w=0
 for _,o in ipairs(ctx.choice) do w=math.max(w,textW(o[1])) end
 local bw,bh=w+26,n*12+8
 local x,y=(240-bw)//2,(96-bh)//2
 rect(x,y,bw,bh,0) rectb(x,y,bw,bh,C.cream)
 for i,o in ipairs(ctx.choice) do
  local on=(i==self.sel)
  if on then print(">",x+6,y+6+(i-1)*12,C.cream) end
  print(o[1],x+14,y+6+(i-1)*12,on and C.cream or C.skin2)
 end
end

-- MAP BOARD (overlay) --------------------------
MapBoard={}
function MapBoard:enter() self.sel=self.sel or 1 end
function MapBoard:update()
 -- 1 farm (top-left) 2 apoth (top-right) 3 library (bottom-left) 4 ship (bottom-right)
 local col,row=(self.sel-1)%2,(self.sel-1)//2
 if btnp(2) then col=0 elseif btnp(3) then col=1 end
 if btnp(0) then row=0 elseif btnp(1) then row=1 end
 self.sel=row*2+col+1
 if pressA() then
  local b=BOARD[self.sel]
  Game.flags["read_"..b.key]=true
  ctx.board=nil
  ctx.pc=ctx.labels["post_"..b.key]
  pop() VN.step()
 end
end
function MapBoard:draw()
 local b=BOARD[self.sel]
 if (time()//300)%2==0 then circb(b.x,b.y,14,C.pink) end
 local w=textW(b.name)
 rect(120-w//2-6,112,w+12,11,0) rectb(120-w//2-6,112,w+12,11,C.cream)
 print(b.name,120-w//2,115,C.cream)
 btnBox("A",120+w//2+10,113)
end

-- EXPLORE (overlay: player walks, script paused)-
Explore={}
function Explore:trigger(label)
 ctx.control=nil MC.walking=false
 ctx.pc=ctx.labels[label]
 pop() VN.step()
end
function Explore:update()
 local dx,dy=0,0
 if btn(0) then dy=-1 MC.dir="up"
 elseif btn(1) then dy=1 MC.dir="down"
 elseif btn(2) then dx=-1 MC.dir="left"
 elseif btn(3) then dx=1 MC.dir="right" end
 MC.walking=(dx~=0 or dy~=0)
 if not blocked(MC.x+dx,MC.y+dy) then
  MC.x=MC.x+dx MC.y=MC.y+dy
 end
 camFollow()
 MC.update(MC)
 for _,l in ipairs(Fireflies) do fireflyUpdate(l) end
 -- hazards (the sea cave)
 if HAZARD[ctx.bg] then
  local lab=HAZARD[ctx.bg]()
  if lab then self:trigger(lab) return end
 end
 -- triggers
 local fx,fy=facingTile()
 local ftx,fty=(MC.x+8)//8,(MC.y+21)//8
 self.canTalk=false
 for _,tr in ipairs(ctx.triggers or {}) do
  if tr.face and fx==tr.face[1] and fy==tr.face[2] then
   self.canTalk=true
   if pressA() then self:trigger(tr.label) return end
  elseif tr.x and ftx>=tr.x then
   self:trigger(tr.label) return
  elseif tr.rect and ftx>=tr.rect[1] and ftx<=tr.rect[3]
         and fty>=tr.rect[2] and fty<=tr.rect[4] then
   self:trigger(tr.label) return
  end
 end
end
function Explore:draw()
 if self.canTalk then
  btnBox("A",MC.x-Cam.x+3,MC.y-Cam.y-12)
 end
end

--------------------------------------------------
-- THE SCRIPT: the whole story as one list of
-- commands, opening first, then each route with
-- its retry points at the end.
--------------------------------------------------
SCRIPT={
 Bg("black"),
 Narrate("The stifling darkness of the cavern finally wavers, a glimmer of natural light peeking through the haze ahead."),
 Say("mc","Oh! Could it be...?","shock"),
 Bg("white"),
 Wait(45),
 Bg("forest"),
 MCPlace(80,40,"down"),
 Wait(30),
 MCWalk(80,72),
 Narrate("Even the moonlight feels bright after such a long trek in the darkness."),
 Say("mc","I feel like a vampire.","cry"),
 Say("mc","Surely there has to be better ways to make money than this...","cry"),
 Narrate("You shake your head vigorously."),
 Say("mc","No, no, I can't be thinking like this already. One month. I have one month to prove myself!","angry"),
 Narrate("You take a deep breath, plastering on an unshakable smile, ready to tackle the road ahead."),

 Triggers({{face={50,27},label="sign"},{x=58,label="exit"}}),
 Label("explore"),
 Control(),

 Label("sign"),
 Narrate("The sign reads: LAVOS - 3 leagues."),
 Say("mc","That damn old man made it seem like it was just a quick jog up the path.","angry"),
 Say("mc","Oh, if I ever return to Cornelia... *sigh*","angry"),
 Say("mc","Let's just get this journey over with!","neutral"),
 Goto("explore"),

 Label("exit"),
 HideMC(),
 Bg("black"),
 Narrate("Despite your body feeling like it's at its limit, you trudge on, determined to bring the journey to an end this night."),

 -- the gates of Lavos
 Bg("gate"),
 NPCPlace("guard",60*8+168,48),
 MCPlace(60*8+6,48,"right"),
 Say("mc","Ugh... Is it finally over?","cry"),
 MCWalk(60*8+146,48),
 Say("guard","What business do you have in Lavos?"),
 Narrate("You fish through your satchel, almost dropping the worn scroll. It reads something about a recommendation from the adventuring guild in Cornelia."),
 Say("guard","..."),
 Narrate("The guard's eyes flit over the scrawled lines. He huffs, seeming more weary than irritated."),
 NPCWalk("guard",60*8+168,30),
 Say("guard","Very well. Cause any trouble this time of night and you'll regret it."),
 Think("This guy is really getting on my nerves...","angry"),

 Say("mc","I wasn't planning on it, sir. I hope your watch is peaceful.","neutral"),
 Narrate("Despite your thoughts hinting otherwise, you graciously accept the guard's permission to enter."),

 Label("enter"),
 MCWalk(60*8+250,48),
 HideMC(),
 Bg("black"),
 Wait(30),

 -- the tavern
 Bg("tavern"),
 NPCPlace("keeper",90*8+120,24),
 MCPlace(90*8+120,72,"up"),
 Narrate("Despite it being the dead of night, the tavern offers a comforting glow from within. You trudge to the counter like a moth to a flame."),
 MCWalk(90*8+120,50),
 Say("keeper","Oh, dearie, you look absolutely ragged."),

 Say("mc","It's been a long journey. Could I please get a room key?","neutral"),
 Say("keeper","Why of course you can, sweetie. But first, what's your name?"),

 Label("checkin"),
 SetName("mc","Anka"),
 Say("mc","It's Anka, ma'am.","neutral"),
 Say("keeper","Anka... very good."),
 Narrate("The tavernkeeper scribbles on a dusty notepad, before reaching into a drawer and handing you a key. You drop a small pouch of coin in return."),
 Say("keeper","Rest well now, dearie."),
 Triggers({{rect={115,3,117,8},label="stairs"}}),
 Label("explore_tavern"),
 Control(),

 Label("stairs"),
 HideMC(),
 Bg("black"),
 Say("mc","At long last...","cry"),
 Narrate("You can barely get a sentence out before you crumple onto the bed, still fully clothed."),
 FadeWhite(60),
 Bg("white"),
 RestoreBase(),
 Card("LAVOS","The journey begins"),
 -- next morning in Lavos ---------------------------------------
 Bg("black"),
 Wait(30),
 Bg("lavos"),
 MCPlace(960+112,32,"down"),
 Say("mc","I've never slept so good in my life.","neutral"),
 Narrate("You glance around, noticing a job board nearby."),
 MCWalk(960+112,50),
 MCWalk(960+168,50),
 MCFace("up"),
 Narrate("There's a worn out map pinned to the wood."),

 Label("board"),
 Bg("board"),
 Board(),

 -- the four postings -------------------------------------------
 Label("post_farm"),
 Narrate("A charred note reads, \"Last attempt. Almost everything's gone. SOS. Please send help\""),
 Say("mc","Gods, that's morbid... Am I really cut out to take a job like this?","shock"),
 Narrate("Will you travel to the Farmlands?"),
 Choice({{"Yes","go_farm"},{"No","board"}}),

 Label("post_ship"),
 Narrate("A note written on a reed scroll reads, \"The fishers are due to return from a long voyage! Requesting additional hands. We'll pay our way in food and supplies.\""),
 Say("mc","Hmm... I'd love to help them, but taking a job for no cash isn't exactly smart... At least I'd be well fed.","neutral"),
 Narrate("Will you travel to the Shipyard?"),
 Choice({{"Yes","go_ship"},{"No","board"}}),

 Label("post_apoth"),
 Narrate("A curt message reads, \"Need herbs from the glades nearby.\""),
 Say("mc","Huh... Straight to the point, aren't we? It's not exciting, but it's honest work.","neutral"),
 Narrate("Will you travel to the Apothecary?"),
 Choice({{"Yes","go_apoth"},{"No","board"}}),

 Label("post_library"),
 Say("mc","This looks like a job from the Granny at the tavern.","neutral"),
 Narrate("The note, torn from the ledger, reads, \"The old library's all neglected now that I'm too old to keep it fit. Lend me a hand for a night's stay.\""),
 Say("mc","I would like some actual money, but she was so nice... Gotta watch out for my karma, right?","neutral"),
 Narrate("Will you travel to the Abandoned Library?"),
 Choice({{"Yes","go_library"},{"No","board"}}),

 -- FARMLANDS ---------------------------------------------------
 Label("go_farm"),
 IfFlag("seen_farm","ud_farm"),
 SetFlag("seen_farm"),
 Bg("black"),
 Narrate("As you approach, the smell of burnt crops stings your nostrils. The land has been razed to the ground, and the once prosperous fields that fed the local village are now nothing but ash."),
 Bg("farm"),
 NPCPlace("villager",1200+152,40),
 MCPlace(1200,48,"right"),
 MCWalk(1200+118,48),
 Say("mc","Sir! Are you alright?","shock"),
 Say("villager","Do I look alright to you?"),
 Say("mc","What happened here?","shock"),
 Say("villager","That accursed beast..."),
 Narrate("He coughs harshly and you move to help him. After a moment, he hands you a large, red scale. He looks utterly defeated."),
 MCWalk(1200+134,48),
 Say("villager","I don't know what it is, but it's relentless. The town guards won't step foot over here, and the citizens are clueless. I'm lucky I got most of the ones here to abandon the crops before the fire caught them."),
 Say("mc","That's horrible... You should leave right away. I'll see if there's anything I can do.","cry"),
 Say("villager","Don't be stupid, child. This isn't any battle a human could fight."),
 Narrate("He hobbles away, returning back towards the town."),
 NPCWalk("villager",1200+152,66),
 NPCWalk("villager",1200-24,66),
 Say("mc","It's even worse than I thought.","cry"),
 Narrate("You turn the scale over in your hand. It feels ancient, studded with bits of calcified stone and crystal. Your eyes turn towards the mountain looming in the horizon."),
 Say("mc","Am I really going to do this? I could still turn back...","neutral"),
 Narrate("Will you make your way to the Mountain? After this point, there is no turning back."),
 Choice({{"Yes","lock_farm"},{"No","rd_farm"}}),

 Label("ud_farm"),
 Narrate("Are you sure you want to follow this lead? There is no turning back."),
 Choice({{"Yes","udyes_farm"},{"No","rd_farm"}}),
 Label("udyes_farm"),
 Say("mc","I have to find out what happened so those poor people can return to their home.","angry"),
 Goto("lock_farm"),

 Label("rd_farm"),
 Say("mc","As much as I feel for them, I don't want to die out here...","cry"),
 Goto("board"),

 Label("lock_farm"),
 SetRoute("farm"),
 LoadRoute("farm"),
 Bg("black"),
 Wait(30),
 Bg("mountain"),
 MCPlace(1440+112,104,"up"),
 MCWalk(1440+112,72),

 -- SCYLLA: the lair ----------------------------------------------
 Bg("black"),
 Narrate("The air inside the mountain is thick and dry, each breath tasting of smoke. You follow a faint orange glow deeper into the tunnel, the walls glittering with veins of crystal."),
 Bg("lair"),
 MCPlace(1552,264,"up"),
 MCWalk(1552,232),
 Bg("dragon"),
 Eyes("closed"),
 Narrate("The tunnel opens into a vast cavern. Coiled atop a bed of scorched stone lies a dragon, her crimson scales rising and falling with each slow, rumbling breath."),
 Say("mc","Gods... it's real...","shock"),
 Eyes("open"),
 Narrate("One great eye slides open, molten gold. The dragon lifts her head, and the cavern grows hotter in an instant."),
 Say("dragon","Another one. You humans never learn."),
 Say("dragon","Speak quickly, little thief. I have not yet decided whether you are worth the trouble of burning."),
 Label("c1"),
 Choice({{"Draw blade","c1_fight"},{"Run for the tunnel","c1_run"},{"Hold out the scale","c1_scale"}}),

 Label("c1_fight"),
 Say("mc","I won't let you hurt anyone else!","angry"),
 Narrate("Your hand barely finds the hilt before the cavern floods with light. There is no pain, only heat, and then nothing at all."),
 Death("r1"),

 Label("c1_run"),
 Say("mc","Nope. Absolutely not.","shock"),
 Narrate("You bolt for the tunnel, but the mountain itself seems to roar behind you. The last thing you see is your own shadow, stretched long and black by the fire at your back."),
 Death("r1"),

 Label("c1_scale"),
 Say("mc","I... I think this belongs to you.","shock"),
 Narrate("With trembling hands, you hold out the scale. The dragon stares at it for a long, terrible moment, then lets out a low rumble. It takes you a moment to realize you're laughing."),
 Say("dragon","You walked into my mountain to return a scale. Not to steal. Not to slay. To return it."),
 Say("dragon","How very foolish. ...I am amused."),
 Narrate("Heat ripples through the cavern. The dragon's form folds in on itself, scales sinking into skin, until a woman stands where the beast once lay, horns curling from a mane of violet hair."),
 FadeTo(255,190,110,20),
 Bg("lair"),
 RestoreBase(),
 NPCPlace("scylla",1552,192),
 MCPlace(1552,232,"up"),
 Say("scylla","Sit, little thief. You've earned a few more minutes of breathing. I am Scylla.","neutral"),
 Say("mc","A-Anka. My name's Anka.","shock"),
 Say("scylla","Well, Anka? You came all this way. Surely you have something to say.","neutral"),
 Label("c2"),
 Choice({{"Compliment her","c2_flirt"},{"Beg her to spare the village","c2_beg"},{"Ask why she's so angry","c2_ask"}}),

 Label("c2_flirt"),
 Say("mc","I have to say... you're a lot prettier up close.","blush"),
 Say("scylla","...Is that so?","shock"),
 Narrate("Scylla tilts her head, and for one dizzying moment, you think it might have worked."),
 Say("scylla","And how close would you like to be, little thief?","blush"),
 Say("mc","I-I mean, I wouldn't say no to-","blush"),
 Say("scylla","Of course you wouldn't. The last one who crept into my mountain wore that same smile. He called me beautiful while his friends carried my egg out the back.","angry"),
 Say("mc","Wait, that's not what I-","shock"),
 Say("scylla","Flattery is a thief's favorite knife.","angry"),
 Narrate("Scylla's hand comes to rest gently against your cheek. It is warm, then hot, then unbearable. By the time you think to pull away, the heat has already wrapped around you like a lover's embrace, and it does not let go."),
 Death("r2"),

 Label("c2_beg"),
 Say("mc","Please, those people have lost everything! Their homes, their crops...","cry"),
 Say("scylla","Everything?","angry"),
 Say("mc","There was a man down there wrapped in bandages, barely standing! He could've died!","cry"),
 Say("scylla","And do you know what I have lost? Do you even care?","angry"),
 Say("mc","That's not... I only meant...","shock"),
 Say("scylla","No. You meant them. It is always them.","angry"),
 Narrate("Scylla turns away, and the air begins to shimmer. You back toward the tunnel, but the stone beneath your boots has already begun to glow. You make it three steps before the floor itself gives way to fire."),
 Death("r2"),

 Label("c2_ask"),
 Say("mc","Why are you doing this? The farms, the fires... what did they do to you?","neutral"),
 Say("scylla","...No one has ever asked me that.","shock"),
 Say("scylla","They took my egg.","cry"),
 Narrate("For a moment, the fire in her eyes dims."),
 Say("scylla","Dragons are not like you. We do not breed like rabbits in a field. An egg comes perhaps once in a century, if the stars are kind. There are so few of us left that most of your kind believe we are only stories.","neutral"),
 Say("scylla","The egg is not mine. It belonged to a dear friend, the last of her line. She fell defending it, and I swore I would see it hatch.","cry"),
 Say("scylla","Then those villagers crept into my mountain while I hunted and carried it off like a sack of grain. I will burn every field from here to the sea before I let it go.","angry"),
 Label("c3"),
 Choice({{"Offer to find the egg","c3_help"},{"Say it isn't your problem","c3_leave"}}),

 Label("c3_leave"),
 Say("mc","I'm sorry, but this really isn't my business. I'll just be going...","shock"),
 Say("scylla","Going?","neutral"),
 Say("mc","Back to town? To... not be here?","shock"),
 Say("scylla","You have seen my face. You know my name, and you know where I sleep.","angry"),
 Say("mc","I won't tell anyone, I swear!","cry"),
 Say("scylla","Humans always swear. And then they always tell.","angry"),
 Narrate("You run. Behind you, a slow and patient rumble fills the tunnel, and the glow on the walls grows brighter and brighter, until there is nowhere left in the mountain for your shadow to fall."),
 Death("r3"),

 Label("c3_help"),
 Say("mc","Let me find it. I'll go back to the village and bring it to you. No one else has to get hurt.","angry"),
 Say("scylla","You would do that? For a dragon?","shock"),
 Say("scylla","Very well, Anka. But if you run... I will know.","neutral"),

 -- SCYLLA: the burnt village at night ----------------------------
 Bg("black"),
 Narrate("You slip back down the mountain under the cover of night, the scale tucked safely in your satchel."),
 Bg("farmnight"),
 MCPlace(1200,48,"right"),
 Triggers({{face={164,4},label="house1"},{face={165,4},label="house1"},
           {face={169,4},label="house2"},{face={170,4},label="house2"},
           {face={174,4},label="house3"},{face={175,4},label="house3"}}),
 Label("farm_explore"),
 Control(),

 Label("house1"),
 Narrate("Only ash and broken pottery. Whatever lived here is long gone."),
 Goto("farm_explore"),
 Label("house2"),
 Narrate("A scorched cradle sits in the corner, thankfully empty. You swallow hard and move on."),
 Goto("farm_explore"),

 Label("house3"),
 MCFace("up"),
 Narrate("Beneath a collapsed beam, half-buried in ash, something glows faintly. An egg as large as a melon, its shell warm and shimmering like banked coals."),
 Prop(480,1394,26,2,2),
 Say("mc","There you are...","shock"),
 Narrate("Footsteps crunch behind you. Two villagers stand at the edge of the ruins, one gripping a pitchfork, the other a lantern."),
 NPCPlace("villager",1200-20,40),
 NPCPlace("villager2",1200-40,52),
 NPCWalk("villager",1350,40),
 NPCWalk("villager2",1330,52),
 MCFace("left"),
 Say("villager","Put that down, girl! That thing's the only reason we've got anything left to bargain with."),
 Say("villager2","A dragon's egg is worth more than this whole village. We're selling it in the capital."),
 Label("c4"),
 Choice({{"Defend the dragon","c4_defend"},{"Negotiate","c4_talk"}}),

 Label("c4_defend"),
 Say("mc","You stole from her! All of this is your own fault!","angry"),
 Say("villager","Our fault? She burned my brother's house to the ground!"),
 Say("mc","Because you took her egg! What did you think was going to happen?","angry"),
 Say("villager2","Listen to her. She's been up that mountain. She's one of its own now."),
 Say("villager","Is that true, girl? You working for the beast now?"),
 Say("mc","No, I- that's not-","shock"),
 Narrate("The pitchfork lowers, slow and deliberate. You step back, clutching the egg to your chest, and your heel catches on a charred beam. As you fall, the lantern swings high, and the dry husk of the house around you catches like kindling."),
 Death("r4"),

 Label("c4_talk"),
 Say("mc","Listen to me. She won't stop until this egg goes home. If I bring it back, I'll make sure she leaves Lavos alone. Nobody else has to lose anything.","neutral"),
 Say("villager2","And why should we trust you?"),
 Say("mc","Because I've already talked to her, and I'm still standing.","angry"),
 Narrate("The villagers exchange a long look. Finally, the one with the lantern lowers it."),
 Say("villager","...Fine. But if she burns one more barn, it's on your head."),

 -- SCYLLA: back at the lair --------------------------------------
 Bg("black"),
 Wait(20),
 Bg("lair"),
 NPCPlace("scylla",1552,192),
 MCPlace(1552,264,"up"),
 Narrate("Scylla is waiting at the mouth of the cavern when you return, and her eyes go wide at the sight of what you carry."),
 MCWalk(1552,232),
 Say("scylla","You... you actually...","shock"),
 Say("scylla","Give it here. Gently, gently!","blush"),
 NPCWalk("scylla",1524,196),
 Prop(480,1544,206,2,2),
 MCWalk(1584,232),
 MCFace("left"),
 Narrate("Scylla curls around the egg. Heat pours off her in waves, and the shell begins to glow a soft, contented orange."),
 Narrate("Hours pass. You watch from a warm patch of stone, the crackle of heat strangely soothing after so many days on the road."),
 Say("mc","It's kind of beautiful, actually.","blush"),
 Say("scylla","Of course it is. It's a dragon.","neutral"),
 Say("mc","So... about the village.","neutral"),
 Say("scylla","What about it?","angry"),
 Label("c5"),
 Choice({{"Warn her about the guards","c5_warn"},{"Suggest they live in peace","c5_peace"}}),

 Label("c5_warn"),
 Say("mc","If you don't leave them be, Lavos will send its guards. Maybe more.","angry"),
 Say("scylla","Will they.","neutral"),
 Say("mc","They have to eventually! You can't just keep burning things and expect nobody to-","angry"),
 Say("scylla","Is that a warning, Anka? Or a threat?","angry"),
 Say("mc","It's... I'm just saying what's going to happen!","shock"),
 Say("scylla","Then let me tell you what is going to happen.","angry"),
 Narrate("Scylla rises from the egg, slowly, and her shadow climbs the cavern wall, growing and growing until it no longer looks like a woman at all. You barely have time to wonder how many guards it would take before the answer no longer matters."),
 Death("r5"),

 Label("c5_peace"),
 Say("mc","You have your egg back. They have their lives. Nobody has to be afraid of anyone anymore... that's better for everyone, isn't it?","neutral"),
 Say("scylla","Better for everyone. Ha.","neutral"),
 Say("scylla","...Perhaps. I am tired of fire, Anka.","cry"),
 Narrate("Still, her gaze lingers on you, sharp and searching."),
 Say("scylla","And yet I wonder. Once you walk down this mountain, what stops you from returning with an army at your back?","angry"),
 Label("c6"),
 Choice({{"Insist you can't keep her here","c6_insist"},{"Swear to keep her secret","c6_friends"},{"Admit you're curious about her","c6_love"}}),

 Label("c6_insist"),
 Say("mc","You can't keep me here forever!","angry"),
 Say("scylla","Can't I?","neutral"),
 Say("mc","I helped you! I brought it back! Doesn't that count for anything?","angry"),
 Say("scylla","It counts for a great deal. That is exactly why I cannot let you go.","cry"),
 Say("mc","That doesn't make any sense!","shock"),
 Say("scylla","You are kind, Anka. Kind people talk. And talk brings swords.","cry"),
 Narrate("Scylla curls tighter around the egg, her expression almost sorrowful. The cavern grows warm, then warmer, the crystals in the walls glowing like a sunset. You sink down against the stone, too tired to fight it, and let the heat lull you into a sleep you won't wake from."),
 Death("r6"),

 Label("c6_friends"),
 Say("mc","I won't tell a soul where you are. I promise. You've got enough to worry about.","neutral"),
 Say("scylla","Hm. A human's promise.","neutral"),
 Narrate("Scylla studies you for a long while, then plucks a scale from her own shoulder and presses it into your palm."),
 Say("scylla","Keep it. If you ever break your word, I'll know. And if you ever need a dragon... well. You know where I live.","blush"),
 Narrate("You descend the mountain at dawn, the scale warm in your pocket. The two of you were never meant to be more than an unlikely pair, but it's a friendship you'll carry for the rest of your days."),
 Card("Scylla","Friends"),
 End(),

 Label("c6_love"),
 Say("mc","Honestly? I don't know if I want to go back. I came here for a job, but... I think I'd rather stay and learn more about you.","blush"),
 Say("scylla","...","shock"),
 Say("scylla","Careful, little thief. Say things like that and I might decide to keep you.","blush"),
 Say("mc","Is that a threat?","blush"),
 Say("scylla","A promise. You're stuck with me now, Anka.","blush"),
 Narrate("Before you can answer, a sharp crack echoes through the cavern. Both of you turn as a thin line of light splits across the shell."),
 Say("scylla","It's hatching...!","shock"),
 Card("Scylla","The End"),
 End(),

 -- retry points: rebuild the scene, repeat the last line, re-offer the choice
 Label("r1"),
 Bg("dragon"), Eyes("open"),
 Say("dragon","Speak quickly, little thief. I have not yet decided whether you are worth the trouble of burning."),
 Goto("c1"),
 Label("r2"),
 Bg("lair"), NPCPlace("scylla",1552,192), MCPlace(1552,232,"up"),
 Say("scylla","Well, Anka? You came all this way. Surely you have something to say.","neutral"),
 Goto("c2"),
 Label("r3"),
 Bg("lair"), NPCPlace("scylla",1552,192), MCPlace(1552,232,"up"),
 Say("scylla","Then those villagers crept into my mountain while I hunted and carried it off like a sack of grain. I will burn every field from here to the sea before I let it go.","angry"),
 Goto("c3"),
 Label("r4"),
 Bg("farmnight"), Prop(480,1394,26,2,2), NPCPlace("villager",1350,40), NPCPlace("villager2",1330,52),
 MCPlace(1392,24,"left"),
 Say("villager2","A dragon's egg is worth more than this whole village. We're selling it in the capital."),
 Goto("c4"),
 Label("r5"),
 Bg("lair"), NPCPlace("scylla",1524,196), Prop(480,1544,206,2,2), MCPlace(1584,232,"left"),
 Say("scylla","What about it?","angry"),
 Goto("c5"),
 Label("r6"),
 Bg("lair"), NPCPlace("scylla",1524,196), Prop(480,1544,206,2,2), MCPlace(1584,232,"left"),
 Say("scylla","And yet I wonder. Once you walk down this mountain, what stops you from returning with an army at your back?","angry"),
 Goto("c6"),

 -- SHIPYARD ----------------------------------------------------
 Label("go_ship"),
 IfFlag("seen_ship","ud_ship"),
 SetFlag("seen_ship"),
 Bg("black"),
 Narrate("The smell of salt and fish is pungent as you make your way down the winding path towards the docks. While it likely wouldn't be the most lucrative job, free food is hard to turn down. The blare of a foghorn in the distance draws your gaze to the fleet emerging from the distant horizon."),
 Bg("docks"),
 Prop(460,1680+60,10,4,2),
 Prop(460,1680+170,14,4,2),
 NPCPlace("worker",1680+160,32),
 MCPlace(1680,40,"right"),
 Say("mc","Wow! I always wanted to see something like this. I better see if I can help out!","blush"),
 MCWalk(1680+140,40),
 Say("mc","Hello, sir! I saw your request in town. What can I help with?","neutral"),
 Say("worker","Ay, you're just in time. The lads are sailin' in with their haul. Get ready to drag the nets to the fishery!"),
 Bg("black"),
 Narrate("There's little time for talking, with the next few hours taking all your strength and focus. You fall into a familiar rhythm with the fishermen, helping them clean out their ships."),
 Say("mc","Phew... this was way more intense than I expected.","shock"),
 Bg("beach"),
 Prop(398,80,380,2,2,{solid=true,frames={398,430}}),
 NPCPlace("fisher",54,372),
 NPCPlace("fisher2",106,374),
 MCPlace(126,384,"left"),
 Narrate("Thankfully, you're rewarded for your efforts with more fish than you know what to do with."),
 Say("mc","I'm wiped... I should take a walk. The smell of fish is making me a little sick.","cry"),
 Triggers({{x=42,label="cliff"}}),
 Control(),

 Label("cliff"),
 Narrate("The sound of distant, yet undeniably beautiful, singing catches your ear."),
 Say("mc","Huh? Who could be out there at this hour?","shock"),
 Narrate("You begin to walk closer, but feel an ominous chill down your spine."),
 Say("mc","Uh... maybe it's not the smartest idea to wander off... but I can't help but be curious.","neutral"),
 Narrate("Will you investigate the music? After this point, there is no turning back."),
 Choice({{"Yes","lock_ship"},{"No","rd_ship"}}),

 Label("ud_ship"),
 Narrate("Are you sure you want to follow this lead? There is no turning back."),
 Choice({{"Yes","udyes_ship"},{"No","rd_ship"}}),
 Label("udyes_ship"),
 Say("mc","I can't get that song out of my head...","blush"),
 Goto("lock_ship"),

 Label("rd_ship"),
 Say("mc","This just has \"bad idea\" written all over it.","angry"),
 Goto("board"),

 Label("lock_ship"),
 SetRoute("ship"),
 LoadRoute("ship"),
 Bg("black"),
 Wait(30),
 Bg("beach"),
 MCPlace(352,400,"right"),
 MCWalk(400,400),
 MCWalk(400,392),
 Bg("black"),
 Narrate("The melody drifts up from somewhere deep within the cave, soft and aching. Before you quite realize it, you're following it into the dark."),

 -- MEDA: the sea cave (dying anywhere sends Anka back to its mouth) --
 Label("m_cave"),
 Bg("seacave"),
 MCPlace(1204,344,"right"),
 Say("mc","Okay... careful, careful...","shock"),
 Triggers({{x=172,label="m_sec2"},{x=182,label="m_sec3"},{x=208,label="m_exit"}}),
 Control(),

 Label("m_sec2"),
 IfFlag("m_saw2","m_sec2_go"),
 SetFlag("m_saw2"),
 Say("mc","That current comes and goes... I'll have to time this.","neutral"),
 Label("m_sec2_go"),
 Triggers({{x=182,label="m_sec3"},{x=208,label="m_exit"}}),
 Control(),

 Label("m_sec3"),
 IfFlag("m_saw3","m_sec3_go"),
 SetFlag("m_saw3"),
 Say("mc","Is that... a fin? Nope. Nope nope nope.","shock"),
 Label("m_sec3_go"),
 Triggers({{x=208,label="m_exit"}}),
 Control(),

 Label("m_pit"),
 Narrate("The ground simply isn't there. You have just enough time to see the stalagmites waiting below."),
 DeathCard("m_cave","You have perished.",150,20,10),
 Label("m_fall"),
 Narrate("The current sweeps your legs out from under you, and the black water carries you down into the depths of the mountain."),
 DeathCard("m_cave","You have perished.",150,20,10),
 Label("m_shark"),
 Narrate("A fin breaks the surface beside you. Then it doesn't."),
 DeathCard("m_cave","You have become fish food.",150,20,10),

 -- MEDA: the grotto ----------------------------------------------
 Label("m_exit"),
 Bg("black"),
 Wait(20),
 Label("m_grotto"),
 Bg("grotto"),
 NPCPlace("meda",112,24,"down"),
 MCPlace(40,70,"right"),
 Narrate("At last, the tunnel opens into a vast grotto. Moonlight pours through a crack high above, scattering across a pool so still and clear it might be glass. And in the middle of it, perched on a rock, sits the source of the song."),
 Narrate("Her hair is the deep red of coral, and her tail glows like embers beneath the water. She is beautiful in a way that almost hurts to look at."),
 Say("meda","Come closer, sailor... come closer, and rest...","neutral"),
 Narrate("The voice wraps around your thoughts like warm water."),
 Label("m_s1"),
 Choice({{"Obey","m_s1_obey"},{"Resist","m_s1_resist"},{"Resist","m_s1_resist"}}),

 Label("m_s1_obey"),
 Say("mc","...Okay...","blush"),
 Narrate("You wade into the pool, smiling. The siren smiles back, and her smile has far too many teeth."),
 DeathCard("m_r1","You have become fish food.",150,20,10),

 Label("m_s1_resist"),
 Say("mc","N-no... I shouldn't...","shock"),
 Narrate("But your feet carry you a step closer anyway."),
 MCWalk(76,70),
 Say("meda","Closer... you must be so tired... let the water hold you...","neutral"),
 Label("m_s2"),
 Choice({{"Obey","m_s2_obey"},{"Obey","m_s2_obey"},{"Resist","m_s2_resist"}}),

 Label("m_s2_obey"),
 Narrate("You sigh dreamily and step off the edge. The water is warm, and the hands that guide you down are gentle, right up until they aren't."),
 DeathCard("m_r2","You have become fish food.",150,20,10),

 Label("m_s2_resist"),
 Say("mc","I... can't...","cry"),
 Narrate("Another step. The water laps at your boots."),
 MCWalk(112,70),
 Say("meda","Closer... closer...","neutral"),
 Choice({{"Obey","m_s3"},{"Obey","m_s3"},{"Obey","m_s3"}}),

 Label("m_s3"),
 Flag("beam",true),
 Narrate("You step forward, straight into the shaft of moonlight. The song falters mid-note."),
 MCWalk(112,62),
 Say("meda","Wait. You're... a girl?","shock"),
 Narrate("The siren leans forward, squinting. The spell shatters like a dropped glass, and you stagger back, gasping."),
 MCWalk(112,70),
 Say("meda","That's impossible. My song has never worked on a woman before!","shock"),
 Say("mc","Wh-what did you just do to me?!","shock"),
 Label("m_c4"),
 Choice({{"Draw blade","m_c4_blade"},{"Back away","m_c4_back"},{"Tease her","m_c4_tease"}}),

 Label("m_c4_blade"),
 Say("mc","You were trying to drown me!","angry"),
 Say("meda","And you've seen me. You know where I sleep.","angry"),
 Say("mc","Then come out of the water and fight me!","angry"),
 Say("meda","Why would I do that, when you've come so close to mine?","angry"),
 Narrate("The pool surges over the rocks like a living thing, wraps around your ankles, and pulls. The moonlight is the last thing you see, rippling far above you."),
 DeathCard("m_r4","You have perished.",150,20,10),

 Label("m_c4_back"),
 Say("mc","Please, I'm sorry, I'll go, I won't tell anyone-","shock"),
 MCWalk(112,78),
 Say("meda","That's what the last one said. And then he came back with forty men and a net.","cry"),
 Say("mc","I'm not like them, I swear!","shock"),
 Say("meda","I can't take that chance. I'm sorry.","cry"),
 Narrate("The song begins again, softer now, almost a lullaby. Your feet carry you to the water's edge, and this time you don't fight it."),
 DeathCard("m_r4","You have perished.",150,20,10),

 Label("m_c4_tease"),
 Say("mc","So let me get this straight. You've been singing your heart out at me, and now you're upset that I'm a girl? Is that really so wrong?","blush"),
 Say("meda","I- that's not- it isn't wrong, it's just-","shock"),
 Say("meda","...Unexpected.","blush"),
 Narrate("The siren's cheeks flush as red as her hair. She sinks until only her eyes peek over the surface, then rises again with whatever dignity she can muster."),
 Say("meda","Well. You're clearly not one of those wretched fishermen. So I suppose you can't be all bad.","neutral"),
 Say("mc","I'm Anka.","neutral"),
 Say("meda","Andromeda.","neutral"),
 SetName("meda","Meda"),
 Say("meda","...But you can call me Meda.","blush"),
 Say("mc","So, Meda... what do you have against the fishermen?","neutral"),
 Say("meda","What don't I have against them? They've stripped the reefs bare. Every season they cast their nets wider and deeper, and whatever they don't want, they throw back dead, along with their rotten rope and broken crates.","angry"),
 Say("meda","My sisters are starving.","cry"),
 Label("m_c5"),
 Choice({{"Defend the fishermen","m_c5_defend"},{"Sympathize","m_c5_sym"}}),

 Label("m_c5_defend"),
 Say("mc","They're just trying to feed their families, though.","neutral"),
 Say("meda","And what about my family?","angry"),
 Say("mc","I didn't mean it like-","shock"),
 Say("meda","You're all the same. You only ever think of your own.","angry"),
 NPCHide("meda"),
 Narrate("Meda slips beneath the surface without a ripple. You lean over the edge, searching the water, and that is exactly what Meda was waiting for."),
 DeathCard("m_r5","You have become fish food.",150,20,10),

 Label("m_c5_sym"),
 Say("mc","That's awful... I had no idea. Is there anything I can do to help?","cry"),
 Say("meda","You'd... help us?","shock"),
 Say("meda","This season has been the worst I can remember. If you could bring us food... anything at all...","cry"),
 Label("m_c6"),
 Choice({{"Say you can't","m_c6_cant"},{"Agree","m_c6_agree"}}),

 Label("m_c6_cant"),
 Say("mc","I'm sorry, Meda. I can't steal from them. Not after they fed me.","cry"),
 Say("meda","...I see.","cry"),
 Say("meda","Then go. You were kind to me, and that's more than I can say for most of your kind.","neutral"),
 Bg("black"),
 Narrate("You climb back toward the shore. Sometimes, on quiet nights, you still hear the song drifting in from the sea. It never calls your name again."),
 Card("Andromeda","Passing Ships"),
 End(),

 Label("m_c6_agree"),
 Say("mc","Leave it to me.","angry"),

 -- MEDA: the beach, and back --------------------------------------
 Bg("black"),
 Wait(20),
 Bg("beach"),
 Prop(398,80,380,2,2,{solid=true,frames={398,430}}),
 Prop(0,128,384,2,2,{fn="net",tag="net"}),
 Prop(0,148,388,2,2,{fn="net",tag="net2"}),
 NPCPlace("fisher",54,372),
 NPCPlace("fisher2",106,374),
 MCPlace(184,392,"left"),
 Narrate("You creep back down the beach under cover of darkness. The bonfire has burned low, and the fishermen are snoring beside it."),
 Triggers({{face={16,48},label="m_take"},{face={17,48},label="m_take"},
           {face={16,49},label="m_take"},{face={17,49},label="m_take"}}),
 Control(),

 Label("m_take"),
 RemoveProp("net"),
 Narrate("You haul one of the bulging nets over your shoulder and slip away into the night."),
 Bg("black"),
 Wait(20),
 Bg("grotto"),
 NPCPlace("meda",112,24,"down"),
 MCPlace(112,70,"up"),
 Say("meda","You came back! And you brought- oh, look at it all!","blush"),
 Narrate("But Meda's joy is cut short by the scrape of boots on stone. Two lantern lights bob down the tunnel behind you."),
 NPCPlace("fisher",-20,66,"right"),
 NPCPlace("fisher2",-20,78,"right"),
 NPCWalk("fisher",40,66),
 NPCWalk("fisher2",52,78),
 MCFace("left"),
 Say("fisher","I knew it! The girl's been feeding the beast!"),
 Say("fisher2","Step aside, lass. That monster's drowned three of our crew."),
 Say("meda","And you've starved half my sisters!","angry"),
 Label("m_c7"),
 Choice({{"Side with the fishermen","m_c7_fish"},{"Side with Meda","m_c7_meda"},{"Stand your ground","m_c7_stand"}}),

 Label("m_c7_fish"),
 Say("mc","She- she's right, she's dangerous, she nearly drowned me-","shock"),
 Say("meda","Traitor.","angry"),
 Say("fisher","Good lass. Now step back and let us-"),
 Narrate("The water explodes upward before he can finish. In the chaos of lanterns and spray, nobody notices you slip beneath the surface."),
 DeathCard("m_r7","You have become fish food.",150,20,10),

 Label("m_c7_meda"),
 Say("mc","Stay back! I won't let you hurt her!","angry"),
 Say("fisher2","Then you've chosen your side."),
 Say("mc","Wait, I didn't mean-","shock"),
 Narrate("The harpoon was meant for Meda. You step in front of it anyway."),
 DeathCard("m_r7","You have perished.",150,20,10),

 Label("m_c7_stand"),
 Say("mc","ENOUGH!","angry"),
 Narrate("Your voice echoes off the cavern walls, and for a moment, everyone falls silent."),
 Say("mc","Why does everything have to end in blood? You two are stripping the sea bare and dumping your garbage back into it like it's nothing!","angry"),
 MCFace("up"),
 Say("mc","And you! You've been drowning anyone who wanders too close, whether they've ever touched a net or not!","angry"),
 Say("mc","Don't you see? You need each other. If the fish vanish, the village starves. If the sirens vanish, the reefs die, and the fish go with them.","neutral"),
 Say("mc","So stop. Let me speak for both of you. We'll work out what can be taken, and where, and when. Together.","neutral"),
 Narrate("The fishermen exchange a long, uneasy look."),
 Say("fisher2","...We'll take it to the harbormaster. No promises."),
 NPCWalk("fisher",-24,66),
 NPCWalk("fisher2",-24,78),
 Narrate("They back slowly up the tunnel, lanterns swaying, until the dark swallows them."),
 Say("meda","Anka... thank you.","cry"),
 Say("meda","But are you sure about this? Standing between sirens and fishermen? It won't be easy.","neutral"),
 Label("m_c8"),
 Choice({{"Admit your doubts","m_c8_doubt"},{"Double down","m_c8_sure"}}),

 Label("m_c8_doubt"),
 Say("mc","Honestly? I have no idea what I'm doing.","shock"),
 Narrate("Meda doesn't laugh. She only nods, slowly, as if she expected nothing else."),
 Say("meda","Neither do I. My sisters won't trust this. Half of them will leave for colder water before the harbormaster even answers.","cry"),
 Say("mc","And you?","cry"),
 Say("meda","I don't know. The sea doesn't wait for treaties. If the fish keep thinning, I'll have to follow them, wherever they go.","cry"),
 Say("mc","So I might stand up for you in front of the whole town, and you won't even be here to see it.","cry"),
 Say("meda","...Maybe. Maybe not.","neutral"),
 Narrate("The moonlight slides slowly off the pool. Somewhere in the dark, water drips onto stone, steady as a heartbeat."),
 Say("mc","Will I see you again?","cry"),
 Say("meda","When the tide is out and the moon is full, come down to the rocks and listen. If you hear me singing, I'm close.","neutral"),
 Say("mc","And if I don't hear anything?","cry"),
 Say("meda","Then I'm somewhere far away, thinking about the girl who walked into my moonlight and asked if it was really so wrong.","blush"),
 Say("mc","...I'll come every full moon, then. Just in case.","cry"),
 Say("meda","I know you will. As friends, Anka. Whatever happens.","cry"),
 NPCHide("meda"),
 Narrate("Meda slips back beneath the surface. The ripples spread across the pool, smaller and smaller, until the water is as still as glass."),
 Bg("black"),
 Narrate("The fishing boats still sail out every morning, and you still argue their case, one meeting at a time. On full moons you go down to the rocks and listen."),
 Narrate("Some nights, you hear a song far out over the water. Most nights, you hear only the waves. You go anyway."),
 Card("Andromeda","Friends"),
 End(),

 Label("m_c8_sure"),
 Say("mc","I'm sure. Someone has to do it, and I'd like it to be me.","angry"),
 Say("meda","...","blush"),
 Narrate("Meda drifts closer, until she is resting against the edge of the pool right at your feet. Neither of you says anything for a long, lingering moment."),
 NPCWalk("meda",112,46),
 Choice({{"Keep it professional","m_c9_pro"},{"Admit your curiosity about sirens","m_c9_love"}}),

 Label("m_c9_pro"),
 Say("mc","So! We should, um, discuss terms. For the treaty.","shock"),
 Say("meda","...Of course. Terms.","neutral"),
 Narrate("If Meda sounds a little disappointed, you're too busy drafting proposals to notice. Within a year, you're known up and down the coast as the first envoy between Lavos and the sea."),
 Card("Andromeda","Diplomat"),
 End(),

 Label("m_c9_love"),
 Say("mc","Actually... I think I'm more curious about sirens than I've let on. One in particular.","blush"),
 Say("meda","...Oh?","shock"),
 Say("meda","Then I suppose I'll have to teach you everything.","blush"),
 Narrate("Meda rises from the water and closes the distance between you."),
 Heart(120,40),
 Wait(90),
 Card("Andromeda","The End"),
 End(),

 -- retry points
 Label("m_r1"),
 Bg("grotto"), NPCPlace("meda",112,24,"down"), MCPlace(40,70,"right"),
 Say("meda","Come closer, sailor... come closer, and rest...","neutral"),
 Goto("m_s1"),
 Label("m_r2"),
 Bg("grotto"), NPCPlace("meda",112,24,"down"), MCPlace(76,70,"right"),
 Say("meda","Closer... you must be so tired... let the water hold you...","neutral"),
 Goto("m_s2"),
 Label("m_r4"),
 Bg("grotto"), NPCPlace("meda",112,24,"down"), MCPlace(112,70,"up"), Flag("beam",true),
 Say("mc","Wh-what did you just do to me?!","shock"),
 Goto("m_c4"),
 Label("m_r5"),
 Bg("grotto"), NPCPlace("meda",112,24,"down"), MCPlace(112,70,"up"),
 Say("meda","My sisters are starving.","cry"),
 Goto("m_c5"),
 Label("m_r7"),
 Bg("grotto"), NPCPlace("meda",112,24,"down"), MCPlace(112,70,"left"),
 NPCPlace("fisher",40,66,"right"), NPCPlace("fisher2",52,78,"right"),
 Say("meda","And you've starved half my sisters!","angry"),
 Goto("m_c7"),

 -- APOTHECARY --------------------------------------------------
 Label("go_apoth"),
 IfFlag("seen_apoth","ud_apoth"),
 SetFlag("seen_apoth"),
 Bg("apoth"),
 NPCPlace("oldman",480+116,160+24),
 MCPlace(480+116,160+72,"up"),
 Narrate("You push open the heavy oak door of the town's apothecary. The shop is dimly lit, save for the warm glow of flickering candles scattered throughout the room. The air is thick with the fragrant scent of wildflowers, earthy herbs, and something faintly sweet that you don't recognize. Behind the counter sits an elderly man, hunched over a small trinket with a loupe pressed to his eye. You linger uncertainly, unsure if he's realized you've entered."),
 Say("oldman","You gonna stand there all day, lass?"),
 MCWalk(480+116,160+50),
 Say("mc","Ah, sorry, sir! You just seemed so focused... I came because I heard you might have a job for me.","shock"),
 Narrate("The old man finally looks up, appraising you briefly before grunting and tossing a sack onto the counter."),
 Say("oldman","Right. Running low on wisteria. Go fetch me some more."),
 Say("mc","Uh...","shock"),
 Say("oldman","Oh, I'll pay you for it. Haven't I made that clear? Now run along."),
 Bg("black"),
 Narrate("He shoos you out of his sight. You pause outside, perturbed."),
 Say("mc","Not nearly as nice as Granny... but a job's a job.","angry"),
 Bg("glades"),
 Prop(440,1112,224,4,4,{solid=true}),
 MCPlace(760,336,"right"),
 Say("mc","Hm... wisteria, wisteria...","neutral"),
 MCWalk(768,328), MCFace("up"), Wait(20),
 MCWalk(784,344), MCFace("right"), Wait(20),
 MCWalk(816,320), MCFace("up"), Wait(20),
 Narrate("Absorbed in your task, it takes you a surprisingly long time to notice the flickering lights that seemingly have no physical source."),
 SetFlag("wisps"),
 Say("mc","Fireflies...? No... What is that?","shock"),
 Triggers({{rect={139,32,142,34},label="hut"}}),
 Control(),

 Label("hut"),
 MCFace("up"),
 Say("mc","How beautiful...! But who could be living here?","blush"),
 Narrate("You reach your hand forward, knuckles hovering just before the gnarled, wooden door... but then you hesitate."),
 Say("mc","I feel like they live all alone out here for a reason... should I really disturb them?","neutral"),
 Narrate("Will you knock on the door? After this point, there is no turning back."),
 Choice({{"Yes","lock_apoth"},{"No","rd_apoth"}}),

 Label("ud_apoth"),
 Narrate("Are you sure you want to follow this lead? There is no turning back."),
 Choice({{"Yes","udyes_apoth"},{"No","rd_apoth"}}),
 Label("udyes_apoth"),
 Say("mc","I'm just so curious... maybe I'll make a new friend!","blush"),
 Goto("lock_apoth"),

 Label("rd_apoth"),
 Say("mc","I'll just go back with my wisteria.","neutral"),
 Goto("board"),

 Label("lock_apoth"),
 SetRoute("apoth"),
 LoadRoute("apoth"),
 SetFlag("wisps"),
 Bg("black"),
 Wait(30),
 Bg("kglades"),
 Prop(440,1112,224,4,4,{solid=true}),
 MCPlace(1120,248,"up"),

 -- KAYASA: the hut ----------------------------------------------
 Narrate("You rap your knuckles against the gnarled door. Once. Twice. Nothing answers but the rustle of leaves."),
 Say("mc","Hello? Is anyone home? I don't mean any trouble...","neutral"),
 Narrate("Silence. You lower your hand, half relieved, half disappointed. Then the air behind you begins to shimmer, warm and sweet as honey."),
 Sparkle(1128,288),
 Wait(50),
 NPCPlace("kayasa",1120,276,"up"),
 Say("kayasa","Knocking on a stranger's door in the middle of the glades? How bold."),
 MCFace("down"),
 Say("mc","Gah!","shock"),
 Say("kayasa","Oh, don't look so frightened, dear heart. I only bite when asked nicely.","blush"),
 Narrate("A woman hovers just above the grass, gossamer wings humming softly. Her lilac hair tumbles past her shoulders, and her eyes glitter with something between delight and mischief."),
 SetName("kayasa","Kayasa"),
 Say("kayasa","Kayasa, at your service. And you are...?","neutral"),
 Say("mc","A-Anka. I was just gathering wisteria, and then the lights...","shock"),
 Say("kayasa","My little lights led you all the way here? How very obedient of them. Well, it would be rude to send a guest away empty-handed. Come in, come in! I'll put the kettle on.","blush"),

 -- KAYASA: tea for two ------------------------------------------
 Bg("khut"),
 NPCPlace("kayasa",1810,200,"left"),
 MCPlace(1784,248,"up"),
 Narrate("The inside of the hut is far larger than it looks. Flowers spill from every shelf, mushrooms glow softly in the corners, and a tiny table has already been set for two."),
 MCWalk(1768,200),
 MCFace("right"),
 Say("kayasa","Sit, sit! I so rarely have company.","neutral"),
 NPCWalk("kayasa",1856,184),
 Narrate("Kayasa flutters about the room, pulling down teacups painted with violets and humming a tune you don't recognize."),
 NPCWalk("kayasa",1810,200),
 NPCFace("kayasa","left"),
 Say("kayasa","The people in town never visit, you know. They whisper about me, as if I can't hear. \"Don't follow the lights,\" they say. \"Don't eat what the fairy offers.\"","cry"),
 Say("kayasa","The apothecary used to come by, now and then. A grumpy old thing, but he always stayed for tea. I haven't seen him in ages.","neutral"),
 Say("mc","The old man in town? He's the one who sent me out here.","neutral"),
 Say("kayasa","Did he, now?","shock"),
 Narrate("For the briefest moment, something sharp crosses Kayasa's face. Then it's gone, and a steaming cup appears in front of you. It smells of honey and something faintly sweet... the same scent that lingered in the apothecary's shop."),
 Say("kayasa","Drink up, darling. It's my own special blend.","blush"),
 Label("kc1"),
 Choice({{"Drink the tea","kc1_drink"},{"Distract her","kc1_distract"}}),

 Label("kc1_drink"),
 Say("mc","Thank you! It smells amazing.","blush"),
 Narrate("The tea is warm and sweet, and goes down far too easily. You set the cup down, and the room seems to tilt."),
 Say("mc","Huh... is it just me, or did the table get... bigger?","shock"),
 Say("kayasa","Oh, it's not the table, dear heart.","blush"),
 Narrate("Kayasa's laughter rings like little bells. Your hands shrink before your eyes, your fingers curling into soft white paws."),
 MCRabbit(),
 Say("kayasa","The old man stopped drinking my tea, you know. He grew far too smart. But you... you'll make a lovely little companion.","cry"),
 Narrate("The last thing you hear, before the world becomes a blur of grass stalks and enormous flowers, is Kayasa cooing over her new pet rabbit."),
 Vanish("kr1",255,200,220),

 Label("kc1_distract"),
 Say("mc","You know, I've been on the road for weeks, and this is the prettiest thing I've seen the whole time. And I don't mean the teacups.","blush"),
 Say("kayasa","...Oh!","shock"),
 Say("kayasa","Well! Aren't you a charmer.","blush"),
 Narrate("Kayasa flutters in a dizzy little circle, cheeks flushed, her attention wandering entirely from the table. You lift the cup, tip it just enough to wet your lips, and set it down again."),
 Say("mc","Mm. Lovely.","neutral"),
 Say("kayasa","Isn't it?","blush"),
 Narrate("Kayasa never seems to sit still for long. She drifts from shelf to shelf, chattering about the wildflowers, the moon, and the frogs who refuse to sing in tune, barely pausing for you to answer."),
 NPCWalk("kayasa",1720,184),
 Say("kayasa","...and the bluebells this year were simply dreadful, but that's what happens when the rain won't listen...","neutral"),
 NPCWalk("kayasa",1810,200),
 NPCFace("kayasa","left"),
 Narrate("Then, quite suddenly, she stops. Her wings fall still."),
 Say("kayasa","Anka? Do you think... I'm unlikable?","cry"),
 Label("kc2"),
 Choice({{"Say she's perfect","kc2_perfect"},{"Change the subject","kc2_subject"},{"Tell her the truth","kc2_truth"}}),

 Label("kc2_perfect"),
 Say("mc","What? No! You're wonderful. Perfect, even.","blush"),
 Say("kayasa","Perfect?","neutral"),
 Say("mc","Absolutely. I can't imagine why anyone wouldn't adore you.","blush"),
 Say("kayasa","That's what they all say. Right before they stop visiting.","angry"),
 Say("kayasa","You haven't touched your tea, you know. I noticed.","angry"),
 Say("mc","I-I have, I just-","shock"),
 Say("kayasa","Here. Let me help.","blush"),
 Narrate("Kayasa tips the cup to your lips herself, gentle as a mother with a child. You try to turn away, but the sweet warmth is already sliding down your throat. Your ears begin to tingle, then stretch, then twitch."),
 MCRabbit(),
 Say("kayasa","Don't worry. I'll take very good care of you.","cry"),
 Vanish("kr2",255,200,220),

 Label("kc2_subject"),
 Say("mc","So, uh... about that wisteria...","neutral"),
 Say("kayasa","Wisteria.","angry"),
 Say("mc","For the apothecary? I really should be getting back-","shock"),
 Say("kayasa","Ah. Of course. Everyone always has somewhere better to be.","angry"),
 Narrate("Kayasa snaps her fingers. The door swings shut on its own, and every flower on the shelves turns its head toward you at once."),
 Say("kayasa","Stay a while longer, darling. Stay forever, if you like. You'll be so much easier to love with long ears and a fluffy tail.","blush"),
 MCRabbit(),
 Narrate("You open your mouth to scream, but it comes out as a tiny, frightened squeak."),
 Vanish("kr2",255,200,220),

 Label("kc2_truth"),
 Say("mc","Honestly? I don't think you're unlikable. But I think the tricks probably aren't helping.","neutral"),
 Say("kayasa","Tricks?","shock"),
 Say("mc","The lights. The tea. Luring people out here and hoping they'll stay... If folks are afraid of you, that might be why.","neutral"),
 Narrate("Kayasa opens her mouth to protest, then closes it again. She sinks slowly onto the edge of the table, wings drooping."),
 Say("kayasa","...I suppose that's fair.","cry"),
 Say("kayasa","Then perhaps you could help me! You could be my emissary. Go to town on my behalf, tell them I mean well, and bring them back to visit. We could make a bargain of it.","neutral"),
 Label("kc3"),
 Choice({{"Agree to be her emissary","kc3_agree"},{"Tell her she needs a friend","kc3_friend"}}),

 Label("kc3_agree"),
 Say("mc","Sure! I'd be happy to help.","blush"),
 Say("kayasa","Wonderful! Then we'll seal it properly, the fairy way. Give me your hand.","blush"),
 Say("mc","My... hand?","shock"),
 Say("kayasa","A bargain needs a price, dear heart. Just a little piece of you, so I'll always know you're coming back.","neutral"),
 Say("mc","Wait, what kind of piece-","shock"),
 Narrate("Kayasa's fingers close around yours, cool as morning dew. Something tugs deep beneath your ribs and slips free, like a thread pulled from a seam. A faint, glowing light now rests cupped in Kayasa's palms."),
 Say("kayasa","There. Now you're mine to keep.","blush"),
 Narrate("Your body still smiles, still nods, still walks back toward town to deliver Kayasa's messages. But you're no longer inside to notice."),
 Vanish("kr3",200,180,255),

 Label("kc3_friend"),
 Say("mc","You don't need an emissary, Kayasa. You don't need bargains, or tricks, or tea. You just need a friend.","neutral"),
 Say("kayasa","A... friend?","shock"),
 Say("mc","Someone who visits because they want to. Not because they're lost, or enchanted, or afraid.","neutral"),
 Narrate("Kayasa stares at you for a long, long moment. Then her lip trembles."),
 Say("kayasa","I don't... I don't know how to do that.","cry"),
 Say("mc","Then let's start small. Come with me back to town. I know someone who's missed your tea... even if he'll never admit it.","blush"),

 -- KAYASA: the apothecary ---------------------------------------
 Bg("black"),
 Wait(20),
 Bg("kapoth"),
 NPCPlace("oldman",480+116,160+24),
 MCPlace(596,232,"up"),
 NPCPlace("kayasa",620,228,"up"),
 Narrate("The bell above the apothecary's door jingles as you step inside, a sack of wisteria in one hand and a very nervous fairy hovering at your shoulder."),
 MCWalk(596,210),
 NPCWalk("kayasa",620,206),
 Say("oldman","Took you long enough. Did you get the-"),
 Narrate("The old man freezes, loupe halfway to his eye."),
 Say("oldman","...Kayasa."),
 Say("kayasa","Hello, old friend.","cry"),
 Say("oldman","You've got some nerve, showing your face here. Last time I drank your tea, I spent three days eating clover."),
 Say("kayasa","I know. I'm sorry. I truly am.","cry"),
 Narrate("The old man looks between the two of you, and for a long moment, you're certain he'll throw you both out. Then he sighs, and the corner of his mouth twitches."),
 Say("oldman","...Kettle's on in the back. Your tea always was better than mine."),
 Say("kayasa","Really?!","blush"),
 Say("oldman","Don't push it."),
 Narrate("He drops a small pouch of coin onto the counter in front of you."),
 Say("oldman","For the wisteria. And... for bringing her back."),

 -- KAYASA: the hill ---------------------------------------------
 Bg("black"),
 Wait(30),
 Bg("hill"),
 MCPlace(104,60,"up"),
 NPCPlace("kayasa",122,58,"up"),
 Narrate("Later, you sit together atop a grassy hill just outside of town, stars scattered across the sky like spilled sugar."),
 Say("kayasa","Anka?","neutral"),
 Say("mc","Hm?","neutral"),
 Say("kayasa","Do you think someone like me can really change? Fairies aren't exactly known for being good.","cry"),
 Label("kc4"),
 Choice({{"\"A fairy's a fairy.\"","kc4_mean"},{"\"Anyone can try.\"","kc4_friends"},{"Praise how far she's come","kc4_love"}}),

 Label("kc4_mean"),
 Say("mc","Honestly? Probably not. A fairy's a fairy.","angry"),
 Say("kayasa","...Oh.","shock"),
 Say("mc","I mean, you were about to turn me into a rabbit a few hours ago.","angry"),
 Say("kayasa","I suppose I was.","cry"),
 Say("kayasa","And I suppose this was all a cruel little joke, then. Bringing me to town, letting me hope. Very clever, Anka. Very human.","angry"),
 Say("mc","That's not what I meant, I-","shock"),
 Narrate("Kayasa leans in, close enough that her breath stirs your hair, and presses a soft kiss to your forehead. Something inside you goes very, very quiet."),
 Say("kayasa","Goodnight, dear heart. I'll keep the best part of you somewhere safe.","angry"),
 Narrate("The stars look down on two figures atop the hill. Only one of you is still truly there."),
 Vanish("kr4",200,180,255),

 Label("kc4_friends"),
 Say("mc","I think anyone can try. And you already did something hard today.","neutral"),
 Say("kayasa","I did, didn't I?","neutral"),
 Say("mc","Just maybe lay off the rabbit tea for a while.","blush"),
 Say("kayasa","No promises.","blush"),
 Narrate("You stay until the stars begin to fade, trading stories and laughter. In the morning, Kayasa returns to her glades, but the path between her hut and Lavos grows a little more worn with each passing week."),
 Card("Kayasa","Friends"),
 End(),

 Label("kc4_love"),
 Say("mc","I don't think you need to become someone new, Kayasa. You're already changing. Today you walked into town and apologized to someone you hurt. That's braver than most people ever manage.","blush"),
 Say("kayasa","...","shock"),
 Say("kayasa","You really think so?","blush"),
 Say("mc","I really do.","blush"),
 Narrate("Kayasa ducks her head, her wings fluttering in a nervous, shimmering blur."),
 Say("kayasa","Then... would you help me? To keep growing? To learn how to be around people... properly?","blush"),
 Say("mc","I'd like that. A lot.","blush"),
 Narrate("Kayasa doesn't answer. Instead, she shifts a little closer, until her shoulder rests against yours. You shift closer too. Above you, the stars keep their quiet watch."),
 NPCWalk("kayasa",118,58),
 MCWalk(108,60),
 MCFace("up"),
 Card("Kayasa","The End"),
 End(),

 -- retry points
 Label("kr1"),
 Bg("khut"), NPCPlace("kayasa",1810,200,"left"), MCPlace(1768,200,"right"),
 Say("kayasa","Drink up, darling. It's my own special blend.","blush"),
 Goto("kc1"),
 Label("kr2"),
 Bg("khut"), NPCPlace("kayasa",1810,200,"left"), MCPlace(1768,200,"right"),
 Say("kayasa","Anka? Do you think... I'm unlikable?","cry"),
 Goto("kc2"),
 Label("kr3"),
 Bg("khut"), NPCPlace("kayasa",1810,200,"left"), MCPlace(1768,200,"right"),
 Say("kayasa","Then perhaps you could help me! You could be my emissary. Go to town on my behalf, tell them I mean well, and bring them back to visit. We could make a bargain of it.","neutral"),
 Goto("kc3"),
 Label("kr4"),
 Bg("hill"), MCPlace(104,60,"up"), NPCPlace("kayasa",122,58,"up"),
 Say("kayasa","Do you think someone like me can really change? Fairies aren't exactly known for being good.","cry"),
 Goto("kc4"),

 -- ABANDONED LIBRARY -------------------------------------------
 Label("go_library"),
 IfFlag("seen_library","ud_library"),
 SetFlag("seen_library"),
 Bg("library"),
 Prop(396,1200+40,160+56,2,4,{solid=true}),
 Prop(396,1200+184,160+56,2,4,{solid=true,flip=1}),
 MCPlace(1200+112,160+72,"up"),
 Narrate("You walk up the cobbled steps, weathered and overgrown with moss, to the arched entrance of the town's old library. Its heavy wooden doors creak slightly as you push your way inside, the doors thudding behind you. The air is cold and stale, carrying the unmistakable scent of aging paper and leather. Faint beams of sunlight filter through the tall, arched windows, illuminating the specks of dust drifting lazily through the air."),
 Say("mc","Gods... Creepy, much? Granny hasn't been down here in a while, it seems.","shock"),
 Narrate("Two grand spiral staircases curl around opposite sides of the room, their wooden banisters worn with age. They lead to an upper floor, where even more towering bookshelves stretch toward the ceiling. At the base of each staircase stands a stone statue, each depicting a cloaked figure with its hands clasped around an ancient tome. Despite the library's apparent abandonment, you get the peculiar feeling that you're not entirely alone."),
 Say("mc","My goodness... where do I even start cleaning up?","shock"),
 Triggers({{face={155,30},label="statue"},{face={156,30},label="statue"},
           {face={173,30},label="statue"},{face={174,30},label="statue"}}),
 Control(),

 Label("statue"),
 Narrate("You stop before the statues, regarding them for a few moments. You reach out slowly, fingers hovering near the pendant, before an unmistakably heavy sense of dread fills your chest. You glance around frantically, pulling your hand away."),
 Say("mc","I feel like I shouldn't be here...","shock"),
 Narrate("Will you touch the statue? After this point, there is no turning back."),
 Choice({{"Yes","lock_library"},{"No","rd_library"}}),

 Label("ud_library"),
 Narrate("Are you sure you want to follow this lead? There is no turning back."),
 Choice({{"Yes","udyes_library"},{"No","rd_library"}}),
 Label("udyes_library"),
 Say("mc","Gods... here goes nothing.","angry"),
 Goto("lock_library"),

 Label("rd_library"),
 Say("mc","This can't be worth a single night's stay.","angry"),
 Goto("board"),

 Label("lock_library"),
 SetRoute("library"),
 LoadRoute("library"),
 Bg("black"),
 Wait(20),
 Bg("llibrary"),
 Prop(396,1200+40,160+56,2,4,{solid=true}),
 Prop(396,1200+184,160+56,2,4,{solid=true,flip=1}),
 MCPlace(1240,232,"up"),

 -- RENNA: the statue ---------------------------------------------
 Narrate("You reach out, curiosity getting the better of you. Your fingertips brush the cold stone of the pendant."),
 Narrate("Nothing happens."),
 Say("mc","...Huh. Well, that's-","neutral"),
 Narrate("As you draw your hand back, the statue's fingers snap shut around your wrist with a crack of grinding stone."),
 Say("mc","Ow-! Hey! Let go!","shock"),
 Narrate("You pull, but the grip is unyielding, the cold of the stone seeping into your skin like winter water."),
 Label("l_c1"),
 Choice({{"Strike it with your sword","l_c1_strike"},{"Wrench your arm free","l_c1_wrench"},{"Talk to it","l_c1_talk"}}),

 Label("l_c1_strike"),
 Say("mc","Fine. Have it your way!","angry"),
 Narrate("Your blade rings against the stone and snaps clean in half. Slowly, the statue raises its ancient tome high above your head. The library falls quiet again."),
 DeathCard("l_r1","You have perished.",150,20,10),

 Label("l_c1_wrench"),
 Say("mc","Come... on...!","angry"),
 Narrate("You brace your boot against the pedestal and pull with everything you have. Something gives, but it isn't the statue. The cold races up your arm and into your chest, and the last thing you see is your own breath frosting in the dusty air."),
 DeathCard("l_r1","You have perished.",150,20,10),

 Label("l_c1_talk"),
 Say("mc","W-wait, wait! I'm not a thief! The tavernkeep sent me! Granny! She asked me to clean this place up!","shock"),
 Narrate("The statue goes still. Then, slowly, its hooded head turns toward you with the sound of a millstone."),
 Say("statue","THE KEEPER'S HELP. UNVERIFIED."),
 Say("statue","THE MASTER WILL DECIDE."),
 Say("mc","The master? Who's the... hello?","shock"),
 Narrate("The statue says nothing more. Its grip does not loosen."),
 Bg("black"),
 Narrate("Minutes pass. Then an hour, maybe more. The beams of light crawl slowly across the floor."),
 Say("mc","I can't feel my fingers anymore... I'm going to lose this arm, aren't I...","cry"),
 Say("mc","\"Lend me a hand,\" she said. Very funny, Granny.","angry"),
 Bg("llibrary"),
 Prop(396,1200+40,160+56,2,4,{solid=true}),
 Prop(396,1200+184,160+56,2,4,{solid=true,flip=1}),
 MCPlace(1240,232,"up"),
 Narrate("A chill sweeps through the library. Green light flares at the base of the far staircase, and a figure steps out of it as if through a doorway."),
 Sparkle(1304,252,13),
 Wait(50),
 NPCPlace("renna",1296,228,"right"),
 Say("renna","Another false alarm, I suppose. Honestly, if one more rat sets you off-","neutral"),
 Narrate("She stoops to inspect the far statue, then straightens with a sigh and turns around."),
 NPCFace("renna","left"),
 Say("renna","...Oh.","shock"),
 Narrate("For a long moment, the woman simply stares. Pale hair streaked with black, a coat the color of old leather, and one eye burning with a sickly green flame."),
 Say("renna","You're... a person.","shock"),
 Say("mc","Hi...?","shock"),
 Say("renna","Release her.","angry"),
 Narrate("The statue's fingers spring open. You stumble back, clutching your numb wrist."),
 MCWalk(1256,232),
 MCFace("right"),
 Say("renna","You need to leave. Now.","angry"),
 Label("l_c2"),
 Choice({{"Attack her","l_c2_attack"},{"Leave quietly","l_c2_leave"},{"Ask her to teach you","l_c2_teach"}}),

 Label("l_c2_attack"),
 Say("mc","Not before you explain what that thing was!","angry"),
 Narrate("You lunge. The woman doesn't even flinch. She lifts a single finger, the green flame in her eye flares, and your legs fold beneath you like a puppet with its strings cut."),
 Say("renna","Pity.","neutral"),
 DeathCard("l_r2","You have perished.",150,20,10),

 Label("l_c2_leave"),
 Say("mc","R-right. Leaving. I didn't see anything. I'll just-","shock"),
 Say("renna","...Wait.","neutral"),
 Say("renna","You'll walk out that door and tell the whole town what lives in the old library.","angry"),
 Say("mc","No! I swear, I won't say a word-","shock"),
 Say("renna","I'm sorry. I truly am. But I've worked too long to be found now.","cry"),
 Narrate("Green light floods the room. You feel yourself coming loose at the edges, drifting apart like dust in a sunbeam, until you settle quietly among the books with everything else that has been forgotten here."),
 DeathCard("l_r2","You have perished.",150,20,10),

 Label("l_c2_teach"),
 Say("mc","Wait! Can you... teach me? Whatever that was, the light, the statues... I want to learn!","shock"),
 Say("renna","...You want to be my student?","shock"),
 Narrate("A dry, rusty laugh escapes her, as if she hasn't used it in years."),
 Say("renna","You're either very brave or very stupid. Who sent you here?","blush"),
 Say("mc","The tavernkeep. Granny. She said the library needed tending.","neutral"),
 Narrate("The woman's laughter fades. Something softer settles over her face."),
 Say("renna","...She was always kind to me. Back when I was still... well. Back when I was still human.","cry"),
 SetName("renna","Renna"),
 Say("renna","My name is Renna. And you are?","neutral"),
 Say("mc","Anka.","neutral"),
 Say("renna","Well, Anka, the answer is no. I won't teach you. Go home.","neutral"),
 Choice({{"Leave","l_c3_leave"},{"Insist","l_c3_insist"}}),

 Label("l_c3_leave"),
 Say("mc","...Yeah. You're right. Sorry for intruding.","cry"),
 Narrate("You hurry out of the library and don't look back. The cold in your wrist lingers for days."),
 Narrate("Not long after, you hang up your sword for good. You decide adventuring is for people braver than you, and there's no shame in a quiet life."),
 Card("Renna","Coward"),
 End(),

 Label("l_c3_insist"),
 Say("mc","No. I came all this way, I've lost all feeling in my arm, and I'm not leaving until I've at least seen what you do.","angry"),
 Say("renna","...","shock"),
 Say("renna","Stubborn. Fine. Watch, then. But you'll do exactly as I say.","neutral"),
 Narrate("Renna presses a hand to the bookshelf behind her. With a low groan, it swings inward, revealing a narrow stair spiraling down into the dark."),

 -- RENNA: the hideout --------------------------------------------
 Bg("black"),
 Wait(30),
 Bg("lhide"),
 NPCPlace("renna",112,46,"down"),
 MCPlace(80,80,"up"),
 Narrate("The stairs open into a hidden chamber lit by green candles. Chalk circles cover the floor, and the air hums faintly, like a held breath."),
 Say("renna","Stand there, inside the outer ring. Whatever you hear, whatever you see, do not step out. And do not speak to them.","neutral"),
 Say("mc","Them?","shock"),
 Flag("spirits",true),
 Narrate("Renna kneels at the center of the circle and begins to chant. The candles gutter. One by one, pale shapes rise from the floor and drift in slow circles around the room, whispering in voices just too faint to understand."),
 Label("l_c4"),
 Choice({{"Reach toward the spirits","l_c4_reach"},{"Answer the whispers","l_c4_answer"},{"Stay still and silent","l_c4_still"}}),

 Label("l_c4_reach"),
 Say("mc","They're... beautiful...","blush"),
 Narrate("One of the shapes drifts close, close enough to touch. You lift your hand before you can think better of it."),
 Say("renna","Anka, don't-!","shock"),
 Narrate("The moment your fingers cross the chalk, the spirit turns to you with a face that is almost a smile. Cold floods your chest, and suddenly you are looking down at the chamber from above, drifting in slow, endless circles with the others."),
 DeathCard("l_r4","You have been consumed.",120,230,120),

 Label("l_c4_answer"),
 Say("mc","...Hello? Who's there?","shock"),
 Say("renna","Quiet!","angry"),
 Narrate("The whispers stop all at once. Every pale face in the room turns toward you."),
 Narrate("Come closer, they breathe. Your feet move on their own. Somewhere far away, Renna is shouting your name, but the voice grows fainter with every step, until there is nothing left to hear it."),
 DeathCard("l_r4","You have been consumed.",120,230,120),

 Label("l_c4_still"),
 Narrate("You clench your jaw and don't move a muscle, even when the whispers brush past your ear. At last Renna lowers her hands. The spirits sink back into the floor, and the candles steady."),
 Flag("spirits",nil),
 Say("renna","...You listened. That's more than most.","neutral"),
 Say("mc","What... was that?","neutral"),
 Say("renna","Communion. The dead remember things the living forget.","neutral"),
 Say("mc","How did you even get into this kind of magic?","neutral"),
 Narrate("Renna hesitates, her fingers curling into the edge of her coat."),
 Choice({{"Let it go","l_c5_letgo"},{"Press gently","l_c5_press"}}),

 Label("l_c5_letgo"),
 Say("mc","...You don't have to tell me. Sorry. That was nosy.","neutral"),
 Say("renna","...Thank you.","neutral"),
 Narrate("You keep the library's secret. You come by now and then to dust the shelves, and Renna pretends not to notice the fresh flowers left at the feet of the statues."),
 Card("Renna","Friends"),
 End(),

 Label("l_c5_press"),
 Say("mc","I'm not trying to judge you. I just want to understand.","neutral"),
 Say("renna","...My family. There was an accident, years ago. I wasn't there.","cry"),
 Say("renna","I read everything. Every book in this library, and then the ones that had been locked away. I thought if I learned enough, I could bring them back.","cry"),
 Say("renna","And I'm close now. Closer than I've ever been.","angry"),
 Narrate("She crosses the chamber and pulls back a heavy cloth. Beneath it, a great circle has been etched into the stone in silver, wider and stranger than any of the others."),
 Flag("silver",true),
 Say("renna","My final ritual. With two of us, it could finally work. Will you help me?","blush"),
 Label("l_c6"),
 Choice({{"Agree to help","l_c6_agree"},{"Tell her about your own loss","l_c6_grief"}}),

 Label("l_c6_agree"),
 Say("mc","...If it means that much to you, I'll help.","neutral"),
 Say("renna","You... you will?","shock"),
 Narrate("Renna's hands tremble as she guides you into the circle."),
 Bg("black"),
 Narrate("You chant together, and the silver lines begin to blaze."),
 Say("renna","It's working... it's-","shock"),
 Narrate("The circle opens. On the other side, something vast opens its eyes."),
 Say("renna","No... that's not them. That's not-","shock"),
 Narrate("The light swallows you both. When the townspeople finally work up the courage to check on the old library, they find only dust, and a silver circle burned black into the stone."),
 DeathCard("l_r6","You have been consumed.",120,230,120),

 Label("l_c6_grief"),
 Say("mc","I lost someone too. My best friend, back home. For a long time, I would have done anything to undo it.","cry"),
 Say("mc","But I think... death is part of living. The people we lose don't need us to bring them back. They need us to keep going.","neutral"),
 Narrate("Renna's composure cracks. Before you can say another word, the Lich crosses the room and throws her arms around you."),
 NPCWalk("renna",96,70),
 Say("renna","I'm so tired of being alone.","cry"),
 Say("renna","Ever since I started down this path, the town won't come near me. They cross the street when they see me. Only Granny still leaves bread at the door.","cry"),
 Say("mc","Will you stop? The rituals?","neutral"),
 Say("renna","...No. I don't think I can. But I'll try to let go of the sorrow, at least. I owe them that much.","neutral"),
 Choice({{"Promise to be there for her","l_c7_love"},{"Offer her friendship","l_c7_friends"}}),

 Label("l_c7_love"),
 Say("mc","Well, you won't be alone anymore. You've got a very stubborn apprentice now, remember?","blush"),
 Say("renna","I never agreed to-","shock"),
 Say("mc","And I'll be right here. Whenever you need me.","blush"),
 Say("renna","...You're impossible.","blush"),
 Narrate("But she doesn't let go. In the candlelight, the flame in her eye softens to the color of new leaves."),
 Card("Renna","The End"),
 End(),

 Label("l_c7_friends"),
 Say("mc","Your secret's safe with me. And if you ever want company, you know where to find me.","neutral"),
 Say("renna","...I'd like that.","blush"),
 Narrate("From then on, you and Renna tend the old library, and the town slowly stops crossing the street."),
 Card("Renna","Friends"),
 End(),

 -- retry points
 Label("l_r1"),
 Bg("llibrary"), Prop(396,1200+40,160+56,2,4,{solid=true}), Prop(396,1200+184,160+56,2,4,{solid=true,flip=1}), MCPlace(1240,232,"up"),
 Narrate("You pull, but the grip is unyielding, the cold of the stone seeping into your skin like winter water."),
 Goto("l_c1"),
 Label("l_r2"),
 Bg("llibrary"), Prop(396,1200+40,160+56,2,4,{solid=true}), Prop(396,1200+184,160+56,2,4,{solid=true,flip=1}),
 NPCPlace("renna",1296,228,"left"), MCPlace(1256,232,"right"),
 Say("renna","You need to leave. Now.","angry"),
 Goto("l_c2"),
 Label("l_r4"),
 Bg("lhide"), NPCPlace("renna",112,46,"down"), MCPlace(80,80,"up"), Flag("spirits",true),
 Narrate("Pale shapes drift in slow circles around the room, whispering in voices just too faint to understand."),
 Goto("l_c4"),
 Label("l_r6"),
 Bg("lhide"), NPCPlace("renna",112,46,"down"), MCPlace(80,80,"up"), Flag("silver",true),
 Say("renna","My final ritual. With two of us, it could finally work. Will you help me?","blush"),
 Goto("l_c6"),
}


--------------------------------------------------
-- GAME LOOP: TIC-80 calls TIC() at a fixed 60fps.
--------------------------------------------------
BASEPAL={} for i=0,26 do BASEPAL[i]=peek(0x3FC0+i) end
if pmem(0)==1 then
 pmem(0,0)
 Play.startLabel="board"
 push(Play)
else
 push(Title)
end
function TIC()
 top():update()
 for _,s in ipairs(States) do s:draw() end
end

-- <TILES>
-- 008:0000000000000000000000000000000000000000000055550005556500055556
-- 009:0000000000000000000000000000000000000000550000005550000055500000
-- 010:0000000000000000000000000000000000000000000000550000055500005555
-- 011:0000000000000000000000000000000000000000655000006555000055555000
-- 012:0000000000000000000000000000000000000000000000550000055500000555
-- 013:0000000000000000000000000000000000000000655000006555000065550000
-- 014:5355555553555555533322265322222253222222532223335225355552235143
-- 015:5565555666355555222333222222222222222222222222236622222344622223
-- 018:0000000000000000000000000000000000000055000055560005555600555556
-- 019:0000000000000000000000000666666666666666666666666666666666666666
-- 020:0000000000000000000000006666666066666655666666656666666666666666
-- 021:0000000000000000000000000000000000000000500000006660000065600000
-- 024:0005555600002655000324150002222500022225000022250000663500006645
-- 025:5555000055550000555500005555000055550000555500005555000055550000
-- 026:0000555500005662000051420000522200005222000056220000566300005114
-- 027:5555500022665000224150002222500032225000222650003366500044115000
-- 028:0000555500005555000055550000555500005555000055550000555500005555
-- 029:5555500055555000555550005555500055555000555550005555500055555000
-- 030:5553556066533550226335502222355033323550332235503662355064152550
-- 031:2222222222223332222311322223663224222222222222222222222222222223
-- 033:0000000000000000000000000000000000000005000000050000000500000055
-- 034:0055555505555555555555555555555555555555555555555555555555555555
-- 035:5565666656555656565556556555655555556555555565555536555553555555
-- 036:6666666666565566555565555555655555555555555555555555555555365555
-- 037:6556000065560000555650005555560055555600555555605555556055555560
-- 040:0000672100002221000052110001211100011111000111110001111100011111
-- 041:1155000011550000115500001165000011660000116600001100600011100000
-- 042:0000112400011122000111220001111600011161000111110001111600111111
-- 043:2421100042211100722111005611110021611100111111005611110011111110
-- 044:0000155500011555000115550001165500011666000116660001661100111111
-- 045:5555100055551100555511005556110066661100666611001116610011111110
-- 046:2222366022226660222366602226666022366660236666603666666066666660
-- 047:5535555555355555226333266622222222222222222222236622222344622223
-- 049:0000005500000055000005550000055500000555000005550000055500000555
-- 050:5555555555555555555555555555555555555555555555555555555555555555
-- 051:5355555553555555533322225322225553222222532223335225355552235143
-- 052:5535555555355555222333226622222222622226222222236622222344622223
-- 053:5553556055533550222335506652355033323550332235503662355064152550
-- 056:0001111100011111000111110001111100001112000055620000556600005556
-- 057:1110000011100000111000001110000022000000220000002300000060000000
-- 058:0011111100111111001111110001111100022111000025550000355500005556
-- 059:1111111011111110111111101111110011112200555520005555300066555000
-- 060:0011111100111111001111110001111100022111000025550000355500005556
-- 061:1111111011111110111111101111110011112200555520005555300066555000
-- 062:5255514452227732522227335222222255222722552222225522222255222222
-- 063:4415255023272650233226502222265022223650222236502222365022223650
-- 065:0000055500000555000005550000055500000555000005560000056600000566
-- 066:5555555555555555555555555555655555556555655565556655655566656666
-- 067:5255514452222232522222335222222255222222552222225522222255222222
-- 068:4422222332222232322222322222223222222332222233232222333322222332
-- 069:4415255023222650233226502222265022223650222236502222365022223650
-- 072:0000555500005555000055550000655500000655000006660000004400000054
-- 073:6000000060000000500000005000000050000000500000004000000040000000
-- 074:0000555500005555000055550000055500000555000005550000044400000564
-- 075:6555500065555000655550006555000065550000655500000444000004650000
-- 076:0000555500005555000055550000055500000555000005550000044400000444
-- 077:6555500065555000655550006555000065550000655500000444000004440000
-- 078:2222222222233333223111132223333224222222222222222222222222222223
-- 079:2222366022226660222366602226666022366660236666603666666066666660
-- 081:0000066600000666000006660000066600000666000006660000066600000666
-- 082:6665666666656666666566666666666666666666666666666666666666666611
-- 083:6522222265222222652222226622222266622222666322226113332211113333
-- 084:2222222223222222223333332223333224222222222222222222222222222223
-- 085:2222366032226660222366602226666022366660236666603666666066666660
-- 088:0000004400000054000000440000054400004444000044440000000000000000
-- 089:4000000040000000400000004000000040000000500000000000000000000000
-- 090:0000044400000564000004440000564400004444000044450000000000000000
-- 091:0444000004650000044400000446500004444000054440000000000000000000
-- 092:0000044400000444000004440000444400004455000000000000000000000000
-- 093:0444000004440000044400000444400005544000000000000000000000000000
-- 094:5355555553555555533322225322225553222222532223335225355552235113
-- 095:5535555555355555226333266622222222222223222222236622222344622223
-- 096:0000000000000000000000000000000000000000000000000000000100000011
-- 097:0000066600000666000006660000666600066666011116611111116111111116
-- 098:6666661166666611666666116661661111116611111161111111611111161111
-- 099:1111233311111133111142231111244411144222112242221222244412222222
-- 100:3332223633333322333334214344432122222421222242413344224322222242
-- 101:6666666011666660111666601166666016666606116666061111111131111111
-- 102:0000000000000000000000000000000000000000000000000000000011100000
-- 104:5355555553555555533322555322222253222222532223335225355552235143
-- 105:5553556055533550225335506622355033323550332235503662355064152550
-- 106:2222222222233333223111132223333224222222222222222222222222222223
-- 107:2222366022226660222366602226666022366660236666603666666066666660
-- 110:5553556055533550222335506652355033323550332235503662355063452550
-- 111:5255511452222232522228385222828255222222552222225522222255222222
-- 112:0000001100000111000001110000011100000111000001110000021100000021
-- 113:1111111111111111111111111111111111111111111111111111111111111111
-- 114:6661111111111111111111111111111111111111111111111111111111111211
-- 115:1122222211422222114222221124422211222444112222271222222712222227
-- 116:2222224222222422222224222222422233442222772222221722222277222221
-- 117:2111111121111111211111112111111111111111111111111111111112111111
-- 118:1111000011110000111110001111100011111000111110001111200011122000
-- 126:4422222332222232382222328222223222222332222233232222333322222332
-- 127:1445255023222650283826508282265022223650222236502222365022223650
-- 128:dcdddddddddddddddedddddddddddddddedddddddddddddddddddddddddddddd
-- 129:ddddddddddddddcdddddddddddedcdddddddddddddddddddddddddddddcddddd
-- 130:dcddddddddedddddde8eddddddeddddddedddddddddddd1dddddd7dddddddddd
-- 131:ddddddddededededcdcdcdcdddddddddededededcdcdcdcdddddddddcdcdcdcd
-- 132:4444444544444443454444445444444434444544444444454444444444444444
-- 133:4444444445444444444444444444434444444444445444445444444444444444
-- 134:dcdddddddddddddddeddddddddddccccdedcceedddcceeeedcceceeedcdeeeee
-- 135:dcdddddddddddddddeddddddccccdddddddccddddcddccddeddddccdedddddcd
-- 136:dcdeeeeedcddeeeedcdddeeddcdddddddcddcddddccdddddddccdddddddccddd
-- 137:edddcdcdddddddcdddddddcdddddddcdddddddcdddcddccdddddccdddddccddd
-- 138:dcddccccdddddd99dedddd99dddddd45dedddd45dddddc44dddddddddddddddd
-- 139:ccccdddd99dddddd99dddddd44dddddd44dddddd44cddddddddddddddddddddd
-- 140:cccccc9cccdddccccdedddcccdddddcccdddddccccdddcccccccccccccccccc9
-- 141:bbbbbbfbbbbbbbbbbbbbbbbbbbbbbbbbbbabbbbbbbbbbbbbbbbbbbbbbbbbbabb
-- 142:bbbbbbbb9aaaaaaa9aaaaaaa9a9999aa9aaaaaaa9aaaaaaa9aaabbbb9aaaaaaa
-- 143:bbbbbbbbaaaaaaaaaaaaa999aaaaaaaaaaaaaaaabbbaaaaaaaaaaaaaaaaaaaaa
-- 144:bbbbbbbb9aaaaaaa9aaaabbb9a99b9999aab99999abb99999ab999999b999999
-- 145:bbbbbbbbaaaaaaaabbbaa999999baaaa9999baaa9999bbaa99999baa999999ba
-- 146:bb999999ab999999ab999999b9999999b9999999b9999999b9999999b9999999
-- 147:999999bb999999ba999999ba9999999b9999999b9999999b9999999b9999999b
-- 148:dcdddddddddddddddebbaadddbbbbaaddabbaaaddaaaaaadddaaaadddddddddd
-- 149:dcddddddddddcddddcdddccddddd8dcddcdddccddccdcccddccccccddddccddd
-- 150:bbbbbbbbbbbbbbbbbfffbbbbbbbbbbbbbbbbbbbbbbbbaaabbbbbbbbbbbbbbbbb
-- 151:bbbbbbbbbbbbaaabbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbffbbbbbbbbbbbbb
-- 152:dcddddddd333333dd455554dd445544dd444444dddd55dddddd55dddddd55ddd
-- 153:dcddddddddddddddde4444dddd4334ddde4334dddd4444dddd9999dddddddddd
-- 154:999999999aaabaaa9aabaaaa9abaaaab99999999baaa9baaaaaa9aaaaaab9aaa
-- 155:999999999aaab9aa9abbaaaa9abaaaab99999999baaa9baaaaaa9abaaaab9aaa
-- 156:babbbbbbbabbbbbbbabbbbbbaaaaaaaabbbbbabbbbbbbabbbbbbbabbaaaaaaaa
-- 157:9abbbbbb9abbbbbb9abbbbbb9aaaaaaa9abbbabb9abbbabb9abbbabb9aaaaaaa
-- 158:babffbbbbaffffbbbab55bbbaaa44aaabbb44abbbbb44abbbbb44abbaaaaaaaa
-- 159:3444344434443444555555554434443444344434555555553444344434443444
-- 160:aaaaaaaaaaaaaaaaaaf4faaaaa444aaaaaf4faaaaaaaaaaaaaaaaaaa99999999
-- 161:aaaaaaaaaaaaaabaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa99999999
-- 162:dcddddccddddddccdeddddccddddddccdeddddccddddddccddddddccddddddcc
-- 163:abbbbbbbabbbbbbbabbbbbbbabbbabbbabbbbbbbabbbbbbbababbbbbabbbbbbb
-- 164:bbbbabbbbabbabbbbbbbabbbbbbbabbbbbbbabbbbbbbab9bbbbbabbbbbbbabbb
-- 165:9aaa9aaa9aaa9aaa9aba9aaa9aaa9aaa9aaa9aaa9aaa9aba9aaa9aaa9aaa9aaa
-- 166:9999999999999999999999999999999999999999bbbbbbbbaaaaaaaaaaaaaaaa
-- 167:9aaa9aaa9a5555aa9abddaaa9aaffaaa9aaddaaa9aaddaba9aa55aaa9aaa9aaa
-- 168:aeaeaeeaa7a8a17aa7a8a17abbbbbbbbeaeaeaae8afa7aa88afa7aa8bbbbbbbb
-- 169:ffffffffbbbbbbbbbbbbbbbbbbabbbbbbbbbbbbbbbbbbbbbbbbbbbbbaaaaaaaa
-- 170:fbbbbbbafbbbbbbafbbabbbafbbbbbbafbbbbbbafbbbbbbafbbbbbbafbbbbbba
-- 171:99999999aaa9aaa9aaa9aaa9aaa9aaa9aaa9aaa9aaa9aaa9aaa9aaa999999999
-- 172:9feeeeee9aeeeeee9acccccc9a9999999feeeeee9aeeeeee9acccccc9a999999
-- 173:e188881ee188881ec188881c95555559e188881ee188881ec188881c95555559
-- 174:eeeeeef9eeeeeea9cccccca9999999a9eeeeeef9eeeeeea9cccccca9999999a9
-- 175:ccc9ccccccc9ccccccc9cccc999999999ccccc9c9ccccc9c9cc9999999999999
-- 176:c9ccccc9c9ccccc9c9ccccc999999999cccc9ccccccc9ccc99999ccc99999999
-- 177:ccc99999ccc999d9ccc9dddd9999dddd9cc9dfff9cc9dfff9cc9dfff99966666
-- 178:d9999cc999999cc9dddd9cc9dfdd9999fffd9cccfffd9cccfffd9ccc66666999
-- 179:abbbbbbbaaffff9baabbbb9baab1db9baabbbb9baabbbb9baa99999babbbbbbb
-- 180:abbbbbbbabbbbbbbabbbbbbbabaaaabbabaaaabbabaaaabbaba99bbbabbbbbbb
-- 181:abbbbbbba9aaaaaba9cccccba9abbaaba9abbaaba9cccccba9aaaaababbbbbbb
-- 182:1111111115555555188888881888888818888888188888881888888818888888
-- 183:1111111155555555888888888888888888888888888888888888888888888888
-- 184:1111111155555551888888818888888188888881888888818888888188888881
-- 185:1588888815888888158888881588888815888888158888881588888815888888
-- 186:8888888888888888888888888881188888111188888888888888888888888888
-- 187:8888885188888851888888518888885188888851888888518888885188888851
-- 188:1888888818888888188888881888888818888888188888881555555511111111
-- 189:8888888888888888888888888888888888888888888888885555555511111111
-- 190:8888888188888881888888818888888188888881888888815555555111111111
-- 191:8888888888888888888888888888888888888888888888888888888888888888
-- 192:5555555554455445544554455445544554455f45544554455445544554455445
-- 193:9533333395444444954181149541111495411114b5441811a5441111a5441111
-- 194:333333594444445a1811445a1111445b111144594181145a4111145a4111145a
-- 195:95444444955555559aa55aaa9ab55aab99955999baa55baaaaa55aaaaa9999aa
-- 196:444444595555555a9aa55aaa9ab55aab99955999baa55baaaaa55aaaaa9999aa
-- 197:a9999a9999a9999a99f9a9999a9999a9999a9999a9999af994a9999a9999a999
-- 198:9aaaaaaa9aaaaaaa9aa999aa9999f9999aa999aa9aaaaaaa9aaaaaaa99999999
-- 199:ccccccccccccccccccccccccccbccccccaaaccfccaaac999caaac999cccccccc
-- 200:cdddcdddcdddcdddcdcdcdddcdddcdddcdddcdddcdddcdddcdddcdcdcdddcddd
-- 201:ddcdddcdddcdddcdddcdddcdddcdddcdcdcdddcdddcdddcdddcdddcdddcdddcd
-- 202:eeeeeeeeeedeeeeeeeeeeeeeeeeeeefeeeeeeeeeeeeeedeeeeeeeeeeeeeeeeee
-- 203:eeeeeeeeeeeeeeeeeeeeedeeeeeeeeeeeeeeeeeeeeeeeeeeedeeeeeeeeeeeeee
-- 204:bbbbbbbbbbbbbbbbbffffffbffeeefffeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee
-- 205:cdddcdddcdddddddcdccccddcdccccddcdccccddcdccccddcdcccccdcdddcddd
-- 206:555555559cae9c8a9cae9c8a9cae9c8a9cae9c8a9cae9c9a9aaa9aaa9aaa9aaa
-- 207:dddddddddcfccfcddcbfccfddcfcfccddcccbfcddcccfccddccbcccddddddddd
-- 208:ddddfddddcfccfcddfccfbcddccfcfcddcfbcccddccfcccddcccbccddddddddd
-- 209:78a1ca757841c8757841c875bbbbbbbb1ca75a841c8757841c875784bbbbbbbb
-- 210:57ac1a87578c1487578c1487bbbbbbbb48a57ac1487578c1487578c1bbbbbbbb
-- 211:99999999cccefcccccfeffccccfeffcccceeeeccccfeffccccfeffccccfeffcc
-- 212:ccfeffccccfeffccccfeffccccfeffccccfeffccccfeffccceeeeeecaaaaaaaa
-- 213:aaaaaaaaaa9aaaaaaaaaaaeaaaaaaaaaaaaaa9aaaaaeaaaaa9aaaaaaaaaaaaaa
-- 214:ccccccccccdcccccccccccccccccbcccccccccccccccccdccbcccccccccccccc
-- 215:cccbcccccccccccccccccbcccccccccccdccccccccccccccccccccdccccccccc
-- 216:ccccccccccdcccccccfcccccccccbccccccccccccccccedccbfccccccccccccc
-- 217:9aaaaaaa9aaafaaa9aaefaaa9aa1faaa9afeeaaa9aaeeaaa9aaeeaaa99999999
-- 218:5444444454444444544444445444544454444444544444445434444454444444
-- 219:4444544443445444444454444444544444445444444454544444544444445444
-- 220:abbbbbbbbbbbbbbabcbbbbabbbcfbabbbbdbabbbbbbabbbbbbabbbebbabbbbbb
-- 221:999999999999999999999999999999999999999999999999caacaacaaaaaaaaa
-- 222:a1a1a11aadafa71aadafa71a444444441a1a1aa1ea1adaafea1adaaf44444444
-- 223:54444444544444445f1f44445fff5444541441e454144ee45414414454444144
-- 224:444444444eeeeeee41111111411f7f11411fff11411111114eeeeeee55555555
-- 225:44444444eeeeeee41111111411d3d11411ddd11411111114eeeeeee455555555
-- 226:ffffffffeeeeeeeeeeeeeeeeeeeffeeeeeeffeeeeeeeeeeeeeeeeeeeffffffff
-- 227:544444445ccfccc45cddddc45cddddc45cccccc4544444445433334454333344
-- 228:bbbbbbbbbbabbbbbbbbbbbbbbbbbbcbbbbbbbbbbbbbbbbabbbbbbbbbbbbbbbbb
-- 229:bbbbbbbbbbbbbbbbbbbbbabbbbbbbbbbbbbbbbbbbbbbbbbbbabbbbbbbbbbbbbb
-- 230:bbbbbbbbaaaaaaaaa999aaaaaaaaaaaaaaaaaaaaaaaa999aaaaaaaaaaaaaaaaa
-- 231:aaaaaaaa999999999999999999999999999999999b99b9b99f99f9f99f99f9f9
-- 232:dddddddddeeeddddddddddddddddddddddddeeedddddddddeedddddddddddddd
-- 233:ccccccccccccccccccdccccccccccccccccccccccccccdcccccccccccccccccc
-- 234:ddddddddddddddcddddddddddedddddddddddddddddddddddddddedddddddddd
-- </TILES>

-- <PALETTE>
-- 000:000000d2b395c68359b369437f42202810040000003c8cb9c22f4c0c0a1e1e1a46463c82e8e2c4fff4be967cc8302864
-- </PALETTE>

-- <SPRITES>
-- 000:0000005500000556000005550000032100000222000000250000006400000022
-- 001:5500000055000000555000005550000055500000555000005550000011500000
-- 002:0000005500000055000005550000051200000522000005620000051400000114
-- 003:6500000055500000555000002150000022500000265000004150000022100000
-- 004:0000005500000055000005550000055500000555000005550000055500000155
-- 005:6500000065000000555000005550000055500000555000005550000055100000
-- 006:00000006000066660006bbaa0006b1aa0006bbaa000066660006bba90006bba9
-- 007:8888860068888860aaa88600aaa66000aaa6000066600000aaa60000aaa60000
-- 011:0000000000000000000000000000000000000000000000000000000000000006
-- 012:0000000000000000000000000000000000000666000668880668888868888888
-- 013:0000000000000000000000006666666688888888888888888888888888888888
-- 014:0000000000000000000000000000000066000000886600008888600088888660
-- 016:0000012100000111000001110000011100000111000001110000001200000056
-- 017:1150000011600000116000001100000011000000110000002200000020000000
-- 018:0000011200000111000001160000111100001111000001110000021100000355
-- 019:7111000011110000511100001111000011110000111100001120000055300000
-- 020:0000015500000166000001610000111100001111000001110000021100000355
-- 021:5511000066110000116100001111000011110000111100001120000055300000
-- 022:0066bbaa06bbbbbb06baaaaa006aaa55006aaa88006aaa88006aaa8800644441
-- 023:aaa66000bbbbb600aaaab6005aaa64608aaa55568aaa6b608aaa6b6044446b60
-- 026:0000000000000000000000000000000000000000000000060000000600000061
-- 027:0000006800000068000006880600666b6166aaab111baaab111baaab1111aaab
-- 028:888888888888888888888888b9888886b9aaa860b9aaaaa6b9aaaaaab9aaaaaa
-- 029:88888888886666668600000060000000000000000000000060000000a6000000
-- 030:8888888668888888068888880066888800006888000006880000006600000000
-- 031:0000000060000000860000008600000088600000888600008860000066000000
-- 032:0000005500000055000000650000000600000005000000060000000600000066
-- 033:6000000050000000500000005000000060000000600000006000000060000000
-- 034:0000055500000555000000550000005500000056000000660000006600000666
-- 035:6550000065500000650000006500000066000000660000006650000066600000
-- 036:0000055500000555000000550000005500000066000000660000006600000065
-- 037:6550000065500000650000006500000066000000660000006660000005600000
-- 038:006aaa880006aa880006aa880006aa880006aa88006999660069996000699960
-- 039:8aaa6b608aa66b608aa66b608aa66b608aa66b6069996b606999660069996000
-- 042:0000006b000006bb000006bb00006bbb00006bbb0006bbbb0006bbbb0006bbbb
-- 043:111baaab111baaabb1bbaaabbbbbaaabbbbbaaabbbbbaaabbbbbaaabbbbbaaab
-- 044:b9aaaaaab9aaaaaab9aaaaaab9aaaaaab9aaaaaab9aaaaaab9aaaaaab9aaaaaa
-- 045:aa600000aaa60000aaa60000aaaa6000aaaa6000aaaaa600aaaaa600aaaaa600
-- 048:000006e1000006ee000066ee0006e1110006eeee0006eeee0006e222000062cc
-- 049:1e600000ee600000ee660000eeee6000eeee6000eeee6000222e6000cc260000
-- 050:000066660006eeee0006eeee00061111000611130006e2220000626200006222
-- 051:66660000eeee6000eeee60001111600011116000222e60002626000022260000
-- 052:0000666600068888000688880068888800065222000652220000626200006222
-- 053:6666000088886000888860008888860022256000222560002626000022260000
-- 054:006eeeee006eeeee006eeeee06eeeeee00664222000642220000626200006222
-- 055:eeeee600eeeee600eeeee600eeeeee6022246600222460002626000022260000
-- 058:000699990006966600069999006bbbbb0006bbbb0006bbbb0006bbbb0006bbbb
-- 059:999999996666666699999999bbbbbbbbbbbbaaabbbbbaaabbbbbaaabbb9ba9ab
-- 060:999999996666666699999999bbbbbbbbbaaaaaaabaaaaaaabaaaaaaabaa9aa9a
-- 061:999996006666960099999600bbbbba60aaaaa600aaaaa600aaaaa600aaaaa600
-- 064:0000628200066222006bbbbb006aaeee006aa111062aa111062aa111006aa111
-- 065:2826000022266000bbbbb600eeeaa600111aa600111aa260111aa260111aa600
-- 066:0006622200644444006555550615555506111111061111110615555506155555
-- 067:2226600044444600555556005555526011111260111112605555526095555260
-- 068:0006622200611111006bbbbb062bbbbb062bbbbb062dddbb062dddbb062dddbb
-- 069:2226600011111600bbbbb600bbbbb260bbbbb260bbddd260bbddd260bbddd260
-- 070:00066222006fffff006ddddd062ddddd062ddddd062ddddd062ddddd062ddddd
-- 071:22266000fffff600ddddd600ddddd260ddddd260ddddd260ddddd260ddddd260
-- 073:0000000000000000000000000000000000000000000000000000000000006000
-- 074:0006bbbb0006bbbb00006bbb00006bbb000006bb000006bb0000006b00000006
-- 075:bb9ba9abbb9ba9abbb9ba9abbb9ba9abbb9ba9abbb9ba9abbbbbaaabbbbbaaab
-- 076:baa9aa9abaa9aa9abaa9aa9abaa9aa9abaa9aa9abaa9aa9abaaaaaaabaaaaaaa
-- 077:aaaaa600aaaaa600aaaa6000aaaa6000aaa60000aaa60000aa600000a6000000
-- 078:0000000000000000000000000000000000000000000000000000000000006000
-- 080:006aa111006aa111006aa111006aa111006aaaaa006aaaaa0006666600006660
-- 081:111aa600111aa600111aa600111aa600aaaaa600aaaaa6006666600006660000
-- 082:06155555006555550006aaa6000611160006aaa60006aaa60000666000006660
-- 083:55555260555556006aaa60006aaa60006aaa60006aaa60000666000006660000
-- 084:062bbbbb006bbbbb0006ccc60006ccc60006ccc60006ccc60000666000006660
-- 085:bbbbb260bbbbb6006ccc60006ccc60006ccc60006ccc60000666000006660000
-- 086:062ddddd006ddddd0006aaa60006aaa60006aaa60006aaa60000666000006660
-- 087:ddddd260ddddd6006aaa60006aaa60006aaa60006aaa60000666000006660000
-- 088:000000060000066a00006aab0006abbb006abbb106abbb116aabbbb16abbbbbb
-- 089:6666a666aaaabaaabbbbbbbbbb1bbbbb111111bb1111111b111111bbbb1bbbbb
-- 090:66000000aa660000bbaa6066bbbba6bbbbbbbabbbbbbbbbabbbbbbbbbbbbbbbb
-- 091:6bbbaaab66bbaaaabbbbaaaabbbbbbbbbbbbbbbbaaaaaaaabbbbbbbbaaaaaaaa
-- 092:baaaaaaaaaaaaaa6aaaaabbbbbbbbbbbbbbbbbbbaaaaaaaabbbbbbbbaaaaaaaa
-- 093:600000066000066ab6606aabbbb6abbbbbbabbb1aabbbb11bbbbbbb1abbbbbbb
-- 094:6666a666aaaabaaabbbbbbbbbb1bbbbb111111bb1111111b8888888888888888
-- 095:66000000aa660000bbaa6000bbbba600bbbbba60bbbbbba68bbbbbaa8bbbbbba
-- 104:6aabbbbbaaabbbbb6aaabbbb6aaaabbb6a99999906aaaaaa006aaaaa0006aaaa
-- 105:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb99999999aaaabaaaaaaaaaaaaaaaaaaa
-- 106:bbbbbbaabbbbbbaabbbbbaaabbbbaaaa9999999aaaaaaaaaaaaaaaaaaaaaaaaa
-- 107:bbbbbbbbaabbbbbbaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa58888
-- 108:bbbbbbbbbbbbbbbabaaaaaaabaaaaaaabaaaaaaabaaaaaaabaaaaaaa888885aa
-- 109:baabbbbbaaabbbbbaaaabbbbaaaaabbbaa999999aaaaaaaaaaaaaaaaaaaaaaaa
-- 110:8888888888881888888181888818881891888881aa88888aaaa888aaaaaa8aaa
-- 111:8bbbbbaa8bbbbbaa8bbbbaaa8bbbaaaa9999999aaaaaaaa6aaaaaa60aaaaa600
-- 120:00006aaa00006aaa0006aaaa0006aaaa006aaaaa006aaaaa006aaaaa006aaaaa
-- 121:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
-- 122:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
-- 123:aaa58888aaa58888aaa58888aaa58888aaa58888aaa58888aaa58888aaa58888
-- 124:888885aa888885aa888885aa888885aa888885aa888885aa888885aa888885aa
-- 125:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
-- 126:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
-- 127:aaaa6000aaaa6000aaaaa600aaaaa600aaaaaa60aaaaaa60aaaaaa60aaaaaa60
-- 131:000000000000000000000000000000000000066600066eee006ee1ee06e11111
-- 132:00000000000000000000000060000000e6660000eeee6600eeeeee60eeeeeee6
-- 136:000066660006eeee0006eeee0006eeee0006e2220006e222000062b200006111
-- 137:66660000eeee6000eeee6000eeee6000222e6000222e60002b26000011160000
-- 140:000000060000006e000006ee00006eee00006eee0006eeee0006ee990006ee99
-- 141:66000000ee600000eee60000eeee6000eeee6000eeeee60099eee60099eee600
-- 142:0000000000000000000000000000000000000000000006660000688800068882
-- 143:0000000000000000000000000000000060000000866600008888600018888600
-- 146:0000000000000000000000000000000000000000000000000000000000000006
-- 147:0611111106e111116eeee1ee06eeeeee06eeeeee06eeeeee66eccccceeeeeeee
-- 148:1eeeeee6eeeeeee6eeeeeeeeeeeeeee6eeeeeee6eeeeeee6cccccce6eeeeeeee
-- 149:00000000000000006000000000000000000000000000000060000000e6000000
-- 152:00066111006ccccc006ccccc062ccccc06244444062ccccc062ccccc062ccccc
-- 153:11166000ccccc600ccccc600ccccc26044444260ccccc260ccccc260ccccc260
-- 156:00006e9900006eec00006eec00006eec00006ee70006bbbb0006aaa90006aaa9
-- 157:99ee6000cccc6000cccc60001ccc60007ccc6000bbbbc600aaaac600aaaac600
-- 158:0068822100682211068222210068222206555555644444440655555500666666
-- 159:1188886011188860112288861228886055555560444444465555556066666600
-- 162:0000066e00006e110006e1110006ee11006eeeee006eeeee006eeeee06eeeeee
-- 163:1eeeeeee111eeeee1111eeee111eeeee1eeeeeeeeeeeeeeeeeeeeeeeeeeeeeee
-- 164:eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee
-- 165:ee660000eeee6000eeeee600eeeee600eeeeee60eeeeee60eeeeee60eeeeeee6
-- 168:062ccccc006ccccc0006aaa60006aaa60006aaa60006aaa60000666000006660
-- 169:ccccc260ccccc6006aaa60006aaa60006aaa60006aaa60000666000006660000
-- 172:0006aaa9006eaaa9006eaaa9006eeeec006eeeec06eeeeec06eeeeec06eeeeec
-- 173:aaaac600aaaacc60aaaacc60cccccc60cccccc60ccccccc6ccccccc6ccccccc6
-- 174:0000000000000000000000000000000000000006000066680006888100688811
-- 175:0000000000000000000000000000000000000000666000008886000018886000
-- 178:006eeeee006eeeee006eeeee0006ee2c0006eecc0006eec10006ec220006eec2
-- 179:eeeeeeeeeeeeeeeeeeeeeeeecc2ccc2212222cc2112222c21555222c522252c2
-- 180:eeeeeeeeeeeeeeeeeeeeeeee222ccc2c22cc222322c22223cc22255522c25223
-- 181:eeeeee60eeeeee60eeeeee60cc3ee6003ccee60033cee600333ce60053cee600
-- 184:0000000000000000000000000000000000000066000006450000645400064544
-- 185:0000000000000000000666666663333333333333444544454454445445444b44
-- 186:0000006c0000006c6666666c3333336c3333333c4445444c4454445445444544
-- 187:cccccc60dddddc60ddfddc60dddddc60cccccc60c55ccc604554660045544600
-- 188:06eeeeec6eeeeeec6eeeeeee06cccccc06cccccc0699999906cccccc06cccccc
-- 189:ccccccc6cccccccceeeeeecccccccc66cccccc6099999960cccccc60cccccc60
-- 190:0688811106888211688822210688822206555555644444440655555500666666
-- 191:1128860012228600222228602222860055555560444444465555556066666600
-- 194:0006eecc0006ee2c0006ee320000632200006222000062220000062200000622
-- 195:22222cc2cc2ccc22828222222822222222222222222222222222432222222244
-- 196:22cc2223222ccc2c222222832222222822222223222222232223422344422223
-- 197:3ccee600cc3ee600833ee6003333600033336000333360003336000033360000
-- 200:006454440645444506544454654445b4644454fc644544456454433365444333
-- 201:54445fc44b4544454fc4445b4544454f54445444444544454333433343334333
-- 202:544454b4444544fc44544454c544454454445444444544454333433343334333
-- 203:5554546045554446455444564554454454b4544444fc44454334445443344544
-- 204:0000000000000000000000000000000000000000000000000000000006666666
-- 205:0666666563111115638111156311111563111115631111156311111566666665
-- 206:6000000060000000600000006000000060000000600000006000000066666666
-- 207:0000000000000000000000000000000000000000000000000000000066666660
-- 210:000000620000000600000000000000000000000000000000000066660006bbbb
-- 211:22222222222222226222222206222222006322220063333366633333bbb33333
-- 212:22222223222222232222222322222226222223602333336033333366333333bb
-- 213:33600000360000006000000000000000000000000000000066666000bbbbb600
-- 216:6444533306666339000063390000633900006339000063330000633300006333
-- 217:4333433399934333f99346669993455599934555433345554333455543334555
-- 218:4333433343334333666343335553433355534333555343335553433351534333
-- 219:4334544443366666433600004336000043360000433600004336000043360000
-- 220:6333333306444444064444440644444406445555006666650000000600000000
-- 221:3333333344444444444444444444444455555555555555556666666600000000
-- 222:3333333344444444444444444444444455555555555555556666666600000000
-- 223:3333333644444460444444604444446055554460566666006000000000000000
-- 225:000000000000000000000000000000060000066a00006aaa0066aaaa06aaaaaa
-- 226:006bbbbb06bbbbbb066bbbbb6aaabbbbaaaaaaabaaaaaaaaaaaaaaaaaaaaaaaa
-- 227:bbb33333bbbbbbbdbbbbbbddbbbbbbbdbbbbbbbbe1111111e1111111e1111111
-- 228:333333bbddbbbbbbdddbbbbbddbbbbbbdbbbbbbbb11111111111111111111111
-- 229:bbbbbb60bbbbbbb6bbbbbb66bbbbbaaabbaaaaaaeaaaaaaaeaaaaaaaeaaaaaaa
-- 230:00000000000000000000000066000000aa660000aaaa6000aaaaa660aaaaaaa6
-- 232:00006333000063330006b3330006fc3300006666000000000000000000000000
-- 233:43334555b3334555fc3345554333455566666666000000000000000000000000
-- 234:5553433355534333555343335553433366666666000000000000000000000000
-- 235:43360000b3360000fc3b6000433fc60066666000000000000000000000000000
-- 240:00000000000000060000006a0000006a000006aa000006aa00006aaa00006aaa
-- 241:6aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
-- 242:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
-- 243:e1111111e1111111e1111111e1111111e1111111e1111111e1111111e1111111
-- 244:1111111111111111111111111111111111111111111111111111111111111111
-- 245:eaaaaaaaeaaaaaaaeaaaaaaaeaaaaaaaeaaaaaaaeaaaaaaaeaaaaaaaeaaaaaaa
-- 246:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
-- 247:60000000a6000000aa600000aa600000aaa60000aaa60000aaaa6000aaaa6000
-- </SPRITES>

-- <MAP>
-- 000:c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8180808080818080808081808080808180808080818d9c9c9f9f9f9f9f9f95a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a5af9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9181808081808080808080808080808181808080808080808081808080808d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8796969796969796969796969796969796969796969796969796969796969
-- 001:c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8081808080808180808280818080808081808080808d9c9c9f9f9f9f9f9f95a5a5a5a7a5afa0b5a5a5a5a8a8a8a8a8a8a8a5a5a5a5a5a7a5a5a5a5a5af9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9080808180808180808186878081818080808080808180818081818687818d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8696979696979696979696979696979696979696979696979696979696979
-- 002:c8c8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d80808080818080818080808080818180808080808080808081818181818080808c8c8080859080808081808080808180808080838080808d9c9c91a0a1a1a0a1a5a5a5a5a5a5a1b2b5a5a5a5a8a8a8a8a8a8a8a5a5a5a5a5a5a5a5a5a5a5af9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9080868780808180818088898080808080808081808081808180808889808d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8697969697969697969697969697969697969697969697969697969697969
-- 003:c8c8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d80808081818080818080808081818081818080808080818080818081818080808c8c8080808180838080818080808081859080808180808d9c9c90a1a1a0a1a1a5a3a3a4a3a3a4a3a3a4aaa3a4a3a3a4a3a3a4a3aaa4a3a3a4acadaea3a5a0a1a1a0a1a1a0a1a1a0a1a1a0a1a1a1a1a1a0a1a1a0a1a1a0a1a1a0a1a1a08188898180808180808a8b808085c5c0808085c5c0808085c5c18a8b808d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8796969796969796969796969796969796969796969796969796969796969
-- 004:c8c8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d80808080808080808180808080808080808180818180808181808080808080808c8c8080808081808080808180808080818080808081808d9c9c9f9f9f9f9f9f95a3a5b3a3a4a3a3a4a3aaa4a3a3a4a3a3a4a3a3aaa3a3a4a3acadaea3a5a1a1a0a1a1a0a1a1a0a1a1a0a1a1a0c0c1a0a1a1a0a1a1a0a1a1a0a1a1a0a0808a8b8080808687808180808086c0a0808186c0a0808086c0a08080808d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8696979696979696979696979696979696979696979696979696979696979
-- 005:c8c8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8f8f80818081808080808080808181808081808080808080808180818081808180808c8c8180808080818990808081808080808180808080818e9c9c9f9f9f9f9f9f95a4a5b3a4a3a4b3b4b3aaa3a3a4a3a3a4a3a3a4aaa3a4a3a3acadaea4a5aa9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a91c2ca9a9b9a9a9b9a908080808080808889818080808087c180808087c080808087c0808080808d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8697969697969697969697969697969697969697969697969697969697969
-- 006:c8c8f8e8f8e8f8e8f8e80919f8e8f8e8f8e8f8e8f8e8f8e818080818080808180818080808080808080808080818180808080808080808181808c8c8081808080808180808080818080808081808080808b9a9a9b9a9a9b9a9a95a3a3a4a3a3a4a3a3a4a9a9a9a9a9a9a9a9a9a9a9a4a3a3a4acadaea3a5ab9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a93c4ca9b9a9a9b9a9a908080808081818a8b80808087c0808081899081808081808080808081808d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d89c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c
-- 007:c8c8e8f8e8f8e8f8e8f82939e8f8e8f8e8f8e8f8e8f8e8f818080808081818080818080808181818081808080808080808180808080808080808c8c8a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b95a3a4a3a3a4a3a3a4a3abababababababababababa3a3a4a3acadaea3a5aa9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9080808080808080808180808080808080808080808180818080808080808d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d88c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c
-- 008:c8c83808080808080838484808080899080808080808380808080808080808280808180899180808181808086878080808081808180818080818c8c8a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a95a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3acadaea4a5aa9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9584848485848484858484848584848485848484858484848584848485848d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d89c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c
-- 009:c8c80868780808180808484818081838086878080808080808180818080808089918181808181808080808088898080818086878280818280808c8c8080808081808080808180808080818080808081808b9a9a9b9a9a9b9a9a95a3a3a4b3b4b4a3a3a4a3a3a6b7b7b7b7b7b8b3a3a4a3a3a4a3a3a4a3a5ab9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9484848584848485848484858484848584848485848484858484848584848f8e8f8e8f8e8f8e8f8e8f8e8f8e80919f8e8f8e8f8e8f8e8f8e8f8e8f8e88c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c8c9c
-- 010:c8c8088898081899089958480808080808889808080808080808180808081808086878081818180808081808a8b8081818188898080808081899c8c8180808080818080808081808590808180808080818e9c9c91a1a0a1a1a0a5a3a4a3a4b4a3a3a4a3a3a4a9bfbfbabfbfbbb3a4a3a4b3b4b3a4a3a3a5aa9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9081808081808080808180808080818080808081808180818080818180818080808080849080818080818081848581808080808080808081808080818dc69796969dc69697969dc79696979dc69796969dc69697969dc79696979
-- 011:c8c808a8b8180808080848580808080808a8b808687818081868780868780808088898080899086878080828080808081808a8b8080808180808c8c8081808490808180808080818080808081808280808d9c9c91a0a1a1a0a1a5a4a3a3a4a3a3a4a3a3a4a3acbdbdbdbdbdbeb4a3a3a4a3a3a4a3a5b5b5aa9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9a9b9a9080808687818080808080808081808080818080808087c0808086878080808080808080808080808087c180848580808080808081808080849080808cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
-- 012:c8c808080818380808084848081818080818080888980808088898088898180808a8b80808080888980818080868783828081808496878081808c8c8080818080808081838080808180808080818080808d9c9c9f9f9f9f9f9f95a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a5a2a0808081818082a1808080808082a0808080808082a1808080808082a080808088898080808990808081808080808180808080818081808889808080808084908080818080808180808485808087c0808080818080808181808bcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacac
-- 013:c8c8080818081868780848480808080818082808a8b8080808a8b808a8b8080808080818181808a8b80808080888980868780808188898080808c8c8080808180808080818080808081808080808180808d9c9c9f9f9f9f9f9f95a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a5a080828080808080808081818080808080818080818080818082808081818180808a8b8180808080808080818087c08080808080808081818a8b81808080818080818080808080818180848580808181808184908080808180808acacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbc
-- 014:c8c808082818598898084848081818180808080818081808180808081808590808080838080808080808080808a8b8088898080808a8b8080808c8c8080808081808080808180808080818080808081808d9c9c91a0a1a1a0a1a5a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a5a180808080808590808080808080808181808081818080818080808181808080808080808080818080818081818080818080818180818080808080808080808080808080818490808080848581808180808080808081808081808acbcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbcac
-- 015:c8c80868781808a8b8085848484848584848484858484848485848484848584848484858484848481868780818080808a8b81808993808080808c8c8180808080818080808081808080808180808080818d9c9c90a1a1a0a1a1a5a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a5a180808080818180808083808080808080808080818080808080808080818180808180818080808081818080808081808080808081808080808080808080808080808080808080818080848580808080808080808080808080808bcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacac
-- 016:c8c82888980808080808485848484848584848484858484848485848484848584848484858484848188898180818081808181808083808687808c8c8081808080808180808080818080808081808080808d9c9c9f9f9f9f9f9f95a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a5a180808180808080808180808081808180808080808080808080808080808080808080808080818080808081808080808180808080818080808181818080818080808080808080808081848580808080808080808180808080808acacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbcacacbc
-- 017:c8c808a8b8089908080808180818080808080808180808180818080808081808080808080899484808a8b8080808086878086878990808889808c8c8000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 018:c8c80808080808180808080818080838080808080808180808186878080808590828180808085848180828080818088898998898082808a8b808c8c8000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 019:c8c8080808083808590818086878080808596969796969180808889808180899080828080808485808080818687808a8b808a8b8080849181818c8c8000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 020:c8c8080868781818081808088898080808696979696979691808a8b8086878380808080818084848080808188898080808080818081808080808c8c85a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a5ac8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c81d6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a6a2dd8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8cdddddddddddddddddddddddddddddddddddddddddddddddddddddddddcd
-- 021:c8c808088898080868781808a8b8490869697969697969697908081808889808086878081808484808180808a8b8490808081808081808081808c8c85a5a5aec5a5aec5a7a5a8a8a8a8a8a8a8a8a8a8a5a7a5aec5a5aec5a5a5ac8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c81d1d2d1d2d1d2d1d2d3d2d1d2d1d3d3d2d1d2d1d3d1d2d1d2d1d2d1d2d2dd8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8cdcdcdcdedededededcdcdcdcdcdcdcdcdcdcdcdcdedededededcdcdcdcd
-- 022:c8c80808a8b80808889808080808080869796969796969796908180808a8b8080888980808084848080808183808080808180808080818687808c8c85a5a5aec5a5aec5a5a5a8a8a8a8a8a8a8a8a8a8a5a5a5aec5a5aec5a5a5ac8c81808080808080818080808080808380808080808180808081808080808080808080808080808080808180818081818080808180808080808c8c81d2d1d2d1d2d1d2d1d4d1d2d1d2d4d4d1d2d1d2d4d2d1d2d1d2d1d2d1d2dd8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8d8cdcdcdcdedededededcdcdcdcdcdcdcdcdcdcdcdcdedededededcdcdcdcd
-- 023:c8c8180808180808a8b80859080808087969697969697969690808180808080818a8b80808185848181808380808180818687859687808889808c8c85a3a3a4a3a3a4a3a3a4aaa3a4a3a3a4a3a3a4aaa3a4a3a3a4a3a3a4a3a5ac8c80808080828180818080868780808080808080808080808080808086878180818181808080808080868781818080808086878080808080818c8c81d3acadaea3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4acadaea3a2dd8d89de8f8e8f89df8e8f8e89de8f8e8f89df8e8f8e89de8f8e8f89dd8d8cdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadcd
-- 024:c8c80808181838181808081808080818086979696979696918080818080808180818080808084858080868780868780808889818889808a8b818c8c85a3a4a3a3a4a3a3a4a3aaa4a3a3a4a3a3a4a3aaa4a3a3a4a3a3a4a3a3a5ac8c80818080808080818180888981868780808080868781808086878388898080808080808080808080888980818080808088898081808180808c8c81d3acadaea4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3acadaea3a2dd8d86d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6dd8d8cdadfdadadbdadadbdadadbdadadbdadadbdadadfdadadbdadadbdadadcd
-- 025:c8c80808080808180818080868780808081808080808080849081808180808080818687808084848080888981888980808a8b808a8b818080808c8c85a4a3a3a4a3a3a4a3a3aaa3a3a4a3a3a4a3a3aaa3a3a4a3a3a4a3a3a4a5ac8c808180808687818180808a8b8088898080808088898080808889818a8b80808080808080808080808a8b8080808080808a8b8080808081818c8c81d4acadaea3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3acadaea4a2dd8d86d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6dd8d8cdbdadadbdadadbdadadbd2e2e2e2e2e2e2e2ebdadadbdadadbdadfdbdcd
-- 026:c8c808380808082808185908889828080808080808380808590818081808080808188898080848480808a8b808a8b81808080808080838080818c8c85a3a3a4a3b3a4a3a3a4a9a9a9a9a9a9a9a9a9a9a3a4a3a3a4a3b3a4a3a5ac8c818687808889818180808180838a8b818080818a8b8180808a8b8080808080808180868780808080808180818080818080808081808281808c8c81d3acadaea3a4a3a3a4a1d1d1d1d3a4a1d1d1d1d3a4a3a3a4acadaea3a2dd8d87d6d6d8d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6dd8d8cdadadbdadadbdadadbdad2e2e2e2e2e2e2e2eadadbdadadbdadadbdadcd
-- 027:c8c808183818089908082808a8b80818590808080808280808080808080868780808a8b808184848181838080838080808188908080808081818c8c85a3a4a3a3a4a3a3a4a3ababababababababababa4a3a3a4a3a3a4a3a3a5ac8c808889808a8b80868780868780808180808081808080808080818080808082808081888980868780818080818081808080808080808181808c8c81d3acadaea4a3a3a4a3a2d2d2d2d4a3a2d2d2d2d4a3a3a4a3acadaea3a2dd8d86d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d8d6d6d7dd8d8cdadbdadadbdadadbdadad2e2e2e0e1e2e2e2eadbdadadbdadadbdadadcd
-- 028:c8c8080828687818080808083808180808080868780808080818687808188898080828082808584848484858484848485848484848584848484848485a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a5ac8c818a8b808080808889808889818181808080808080808080808687818687808081808a8b80888980808080808080808080808080808080808c8c81d4acadaea3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3acadaea4a2dd8d86d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6dd8d8cdbd3eadbdad3ebdadadbd2e2e2e2e2e2e2e2ebdadadbdadadbdadadbdcd
-- 029:c8c818082888980808080808081808181808088898180838081888980808a8b8080808081838485848484848584848484858484848485848484848485a3a3a4b3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a5ac8c808280808687808a8b818a8b808080868781808687818687818889808889808280818080808a8b8080808180808fc08080808fc0808180808c8c81d3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a2dd8d86d8d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6dd8d8cdadadbdadadbdadadbdad2e2e2e2e2e2e2e2eadadbdad3ebdadadbdadcd
-- 030:c8c8080808a8b8181818280899183808082818a8b80808080808a8b8080808081808080899180818081808080808080808181818080818080808c8c85a3a4a3a3a5b3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a5b3a4a3a3a5ac8c808080808889808081808080808080888980808889808889818a8b808a8b80808687808080808080808081808080838080808180828080808c8c81d3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a2dd8d87d6d6d6d7d6d6d6d7d6d8d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6dd8d8cdadbdadadbdadadbdfdadbdadadbdadadbdadadbdadadbdadadbdadadcd
-- 031:c8c80808180808081808080808080808082859080808083838080808080808081808181808081808180808180808080808084908080818180828c8c85a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a5ac8c808080818a8b8080808180868781808a8b80808a8b808a8b81808080808180808889808186878080818080808080808280808080818080818c8c81d4a3a3a4a3a3a4b3b3a4a3a3a4a3a3a4a3a3a4a3a3b4b3a3a4a3a3a4a2dd8d86d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d8d6d7d6d6d6d7dd8d8cdbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdfdadbdcd
-- 032:c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c85a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a5ac8c80808083808080808080808889808180808080808080838080808180808280808a8b818088898080808080808fc080818180808fc08080808c8c81d3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a2dd8d86d6d7d6d6d6d8d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d8d6dd8d8cdadadfdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadcd
-- 033:c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c85a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a5ac8c80808380868780808080808a8b80868780808080808381808081808080808080808080808a8b8080818181808080808fc1808080808080808c8c81d3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a2dd8d86d6d8d7d6d6d6d7d6d6d6d7d6d6d6d7d8d6d6d7d6d6d6d7d6d6dd8d8cdadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadcd
-- 034:0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000005a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a5ac8c80868781888980818687808080818889808080808180808080808180808080818080808080808080808081808080818081808080808080808c8c81d4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a2dd8d87d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6d6d6d7d6dd8d8cdbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdcd
-- 035:0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000005a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a5ac8c808889808a8b80808889808080808a8b808083808080808080808080818080808081808082808080808080808081818080808080818080818c8c81d3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a2dd8d8d8d8d8d8d8d8d8d8d8d8d8d86d7dd8d8d8d8d8d8d8d8d8d8d8d8d8d8cdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadcd
-- 036:0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000005a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a5ac8c808a8b81808080808a8b808080818081808080808081808080808281808080818080808080808180808180808080808080868780808080808c8c81d3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a4a3a3a2dd8d8d8d8d8d8d8d8d8d8d8d8d8d86d6dd8d8d8d8d8d8d8d8d8d8d8d8d8d8cdadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadbdadadcd
-- 037:000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000c8c81808082868780808080808380808081828080808081818181818080818080818081808080838280818086878180808181888980808081808c8c86e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e000000000000000000000000000000000000000000000000000000000000
-- 038:000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000c8c808687808889808687808081808080808080808181818180808180808180828080808081808081808280888980808080808a8b80808080808c8c86e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e000000000000000000000000000000000000000000000000000000000000
-- 039:000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000c8c808889808a8b8088898080808080808080808080868780808180818081808180808080808180808687818a8b8080808081818080868780808c8c86e5e4e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e5e4e8e8e8e4e5e4e4e5e4e4e5e4e4e5eaeaeaeaeaeaeaeaeae4e4e5e4e4e5e4e4e5e4e4e5e6e000000000000000000000000000000000000000000000000000000000000
-- 040:796969796969796969796969796969796969796969796969796969796969796969796969796969796969796969795d5d5d5d5d5d5d5d5d5d5d5d5d5d000000000000000000000000000000000000000000000000000000000000c8c808a8b808080808a8b80818081808080808080808889808086878080808081818181808080808088898080818080808080818180888982818c8c86e4e4e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e4e4e8e8e8e5e4e4e5e4e4e5e4e4e5e4eaeaeaeaeaeaeaeaeae4e5e4e4e5e4e4e5e4e4e5e4e6e000000000000000000000000000000000000000000000000000000000000
-- 041:696979696979696979696979696979696979696979696979696979696979696979696979696979696979696979695d5d5d5d5d5d5d5d5d5d5d5d5d5d000000000000000000000000000000000000000000000000000000000000c8c818080808080818081808fc281808081808080828a8b80808889808080808080818180808080808a8b80808086878186878080808a8b80808c8c86e4e5e7e7e7e7e4e5e4e4e5e7e7e7e7e7e7e7e7e7e7e4e5e8e8e8e4e4e5e4e4e5e4e4e5e4e4eaeaeaeaeaeaeaeaeae5e4e4e5e4e4e5e4e4e5e4e4e6e000000000000000000000000000000000000000000000000000000000000
-- 042:697969697969697969697969697969697969697969697969697969697969697969697969697969697969697969695d5d5d5d5d5d5d5d5d5d5d5d5d5d000000000000000000000000000000000000000000000000000000000000c8c8180808080d08080808080808081808080808080808082838a8b8080808080808687808086878180808180808889818889808080808080818c8c86e5e4e7e7e7e7e5e4e4e5e4e7e7e7e4e5e4e4e5e4e7e5e4e8e8e8e4e5e4e4e5e4e4e5e4e4e5eaeaeaeaeaeaeaeaeae4e4e5e4e4e5e4e4e5e4e4e5e6e000000000000000000000000000000000000000000000000000000000000
-- 043:796969796969796969796969796969796969796969796969796969796969796969796969796969796969796969795d5d5d5d5d5d5d5d5d5d5d5d5d5d000000000000000000000000000000000000000000000000000000000000c8c80808080808080808183818180808180808687818081808080808080808381808889808088898181808080808a8b808a8b808080808080808c8c86e4e4e7e7e7e7e4e4e5e4e4e7e7e7e5e4e4e5e4e4e7e4e4e8e8e8e5e4e4e5e4e4e5e4e4e5e4eaeaeaeaeaeaeaeaeae4e5e4e4e5e4e4e5e4e4e5e4e4e000000000000000000000000000000000000000000000000000000000000
-- 044:cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc5d5d5d5d5d5d5d5d5d5d5d5d5d5d000000000000000000000000000000000000000000000000000000000000c8c81808080818080808083808081808180818889818687808081808080808080808a8b80808a8b8080818080808180818181808180808080808c8c86e4e5e4e4e5e4e4e7e7e7e5e7e7e7e4e4e5e4e4e5e4e4e5e8e8e8e4e4e5e4e4e5e4e4e5e4e4eaeaeaeaeaeaeaeaeae5e4e4e5e4e4e5e4e4e5e4e4e5e000000000000000000000000000000000000000000000000000000000000
-- 045:bcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbc5d5d5d5d5d5d5d5d5d5d5d5d5d5d000000000000000000000000000000000000000000000000000000000000c8c8080808080808180d080808180808180818a8b808889808081808082808081808080808081808080808080808080808687808080808081818c8c86e5e4e4e5e4e4e5e7e7e7e4e7e7e7e4e7e7e7e7e4e4e5e4e8e8e8e4e5e4e4e5e4e4e5e4e4e5eaeaeaeaeaeaeaeaeae4e4e5e4e4e5e4e4e5e4e4e5e4e000000000000000000000000000000000000000000000000000000000000
-- 046:acacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacac5d5d5d5d5d5d5d5d5d5d5d5d5d5d000000000000000000000000000000000000000000000000000000000000c8c81808080808080808081808180d08080808081808a8b818080868780808080808080808080808687808080808080808889818080808081808c8c86e4e4e5e4e4e5e4e7e7e7e4e7e7e7e5e7e7e7e7e4e5e4e4e8e8e8e5e4e4e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e5e4e4e000000000000000000000000000000000000000000000000000000000000
-- 047:acacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcac5d5d5d5d5d5d5d5d5d5d5d5d5d5d000000000000000000000000000000000000000000000000000000000000c8c808080838080d2808080868780808687838180808080808081888980808080808081828687808889808086878080838a8b808086878080808c8c86e4e5e7e7e7e7e7e7e7e7e5e4e4e5e4e7e7e7e7e7e7e4e5e8e8e8e4e4e5e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e4e4e6e000000000000000000000000000000000000000000000000000000000000
-- 048:acbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacac49ac5d5d5d5d5d5d5d5d5d5d5d5d5d5d000000000000000000000000000000000000000000000000000000000000c8c808080808080808180808889838188898080808082808180808a8b80808080868780808889818a8b808088898080818080818188898080808c8c86e5e4e7e7e7e7e7e7e7e7e4e4e5e4e4e7e7e7e7e7e7e5e4e8e8e8e4e5e4e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e4e5e6e000000000000000000000000000000000000000000000000000000000000
-- 049:acacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacac5d5d5d5d5d5d5d5d5d5d5d5d5d5d000000000000000000000000000000000000000000000000000000000000c8c818080808080808080808a8b80818a8b818081808080818082808080808181888980808a8b80808081808a8b808080808080808a8b8080808c8c86e4e4e7e7e7e7e7e7e7e7e4e5e4e4e5e7e7e7e7e7e7e4e4e8e8e8e5e4e4e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e5e4e6e000000000000000000000000000000000000000000000000000000000000
-- 050:bcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcf8e8f8e80919f8e8f8e85d5d5d5d000000000000000000000000000000000000000000000000000000000000c8c808080808080808080808080818080808081808181808080808080808181808a8b81808180808080808080808081808080808081808180808c8c86e4e5e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e4e5e8e8e8e4e4e5e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e4e4e6e000000000000000000000000000000000000000000000000000000000000
-- 051:acacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacac2939bcacacace85d5d5d000000000000000000000000000000000000000000000000000000000000c8c80818080818180808081808080808180818080818080808080808080818080818080808280818080808081808081808080808080808080808c8c86e5e4e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e7e5e4e8e8e8e4e5e4e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e4e5e6e000000000000000000000000000000000000000000000000000000000000
-- 052:acacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacac49bcacacacacbcacacacacbcace85d5d5d000000000000000000000000000000000000000000000000000000000000c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c86e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e000000000000000000000000000000000000000000000000000000000000
-- 053:acbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacac49ace85d5d5d000000000000000000000000000000000000000000000000000000000000c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c8c86e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e000000000000000000000000000000000000000000000000000000000000
-- 054:acacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacac49acacacacbcacacacacbcacacacacbcacace85d5d5d000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 055:bcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbce85d5d5d000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 056:acacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacacacbcacacace85d5d5d000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 057:000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 058:000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 059:000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 060:0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000b00000000baa0000000abbb000000aa0000000a000000000000000000000000000000000000000000000000a0000000aab00000bbbb0000000000000000000000000000000000000a00000000ba0000000ab0000000ba000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 061:0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000a000000aa00000aaa0000abaa0aaaa0000aaabb0000abbba000aaaaaaaaaaaabbaaaabbbbaaaaaaaaaaaaaaaa00000ab0000000ab000000aaaaaaaa0aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa0000000000000000a0000000aa000000bba00000aaab0000aabb0000aabb00000000000000000000000000000000000000000000000000000000000000000000
-- 062:00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000a000abaaa00aabaaa0aaaaaaa0aaaaaaaaaaaaaaaaaaaaaabaaaaaabaaaaaaaaaaaaaabbbaaaaaaaaaaaabaaaaaaaabbbaaaaaaaaaaabbaaaaaccccbbabccccccaaaaaaaaaaaaaaaabaaaaaaaaaaaaaaaaaaaaaaabaaaaaaabccaaaaaccccaaacaaaaa000abaab000aabba000aaaabb00aaaacb00accccb00cccccb00cccccb0000000000000000000000000000000000
-- 063:00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000a0000000a0000000a0000000a0000000a0000000a0000000a0000000aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaabbbaaaabcccccaaabcbccbcccccccbcccbccccccccaaccccbaaaaccbdeeeecdddeeaecdddaaaacdbaa11fcccccacccccccccccccccfccccccdffcaaccdffceeaccdcaaedccccd1addcccdcccccb00cccccb00cccacb00ccaab000aaeee000dddad000ddaad000da11ab00
-- 064:0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000a0000000a0000000a0000000000000000000000000000000000000000aaaaccccaaaabcccaaaaabccaaaaaabcaaaaaaacaaaaaaaaaaaaaaaaaaaaaaadcdddda1fcdedddddcceeddceccceecdcddcceeeddddddeeedddddeeeedbdddee11adcccdddddcccdcddddcccdddddcccddddeccceeeedcebeeeedccbeeeeddbdaf1ad000ddddd000ddcec000dcdcd000
-- 065:edddc000eeddc000eeeec000eeeec0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000a0000000a0000000a0000a0aa00000aaa0000000a0000000a0000a0aaaaaaaaadaaaaaaadaaaaaaacaaaaaaacaaaaaaaeaaaaaaacaaaaaaccaaaaaaffedbdeddeedcdeeededcdeeeeccccdeeeddccceeeeedccdeeccddcceefdcddccceeeeedddeeeeeeeeeeeecccceeeccccceeeb1ddeeeeeddeeeeeeeeeeeeedddec
-- 066:eeeec000eeee0000eeec0000eee00000eec00000eca00000caa00000aaa0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000aaa0000000a0000000a000a00aa0000aac60000ccee00ccddeeccdddeeaaaaaaa99aaaaaa99aaaaaa99aaaaaa996699aa996699aa99699aa999699a99999fdccccc99fddddc999feedd9999fced99999fcc99999ffc999999fd9999999fccddddcaccccccaadccccaa0dddffaa0
-- 067:ccf99a0adff99990ef999999f9999999aaa00000a0a00000a00a0000a0000000000000000000000099c0000099ec0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000c00000cce0000cded000cdddd00ccdddd00cccddd00cddccc0cccdddddddddeecdddddeeedddddcccddddedddddddcccddddcddc9cccdee99deecc999aaa99999c99999999999999999999999999999999999999999999999999999999999999999995bb9999955b9999955b9999999999999999f9999999f999999f9
-- 068:f99999999f9999999f9999999f999999f999999999999999999999999999999999eecccc999eeddd999eeedd9999eeed99999eed999999ee9999999c9999999900000000cc000000ddc00000ddec0000dddec000dddddc00eeddcc00cccccc000000000000000000000000000000000000000000000000000000000000000000000000000000000000000066000006380000633800063338000633ff006333ff0000000060000000866000008886000088886000f1888600fff88600fff8886000633f1f00633fff00633fff006333ff000633ff000633310000633800000638ffff8860ffff8860ffff8860ff188860
-- 069:fff88600f888860088886000888600000000666600064444000644440006444400064333000643330000636300006333666600004444600044446000444460003334600033346000363600003336000000066333006bbbbb006aaaaa063aaaaa063aaaaa063aaaaa063aaaaa063aaaaa33366000bbbbb600aaaaa600aaaaa360aaaaa346aaaaa3f6aaaaa3f1aaaaa3f6063aaaaa006aaaaa0006ccc60006ccc60006ccc60006ccc60000666000006660aaaaa3f6aaaaa6606ccc60006ccc60006ccc60006ccc600006660000066600000000000a0000000a000000aa000000ac000000aa00000cdd000000ae0000000a
-- 070:0a0000000a000000aaa00000cca00000faa00000dfd00000eda00000ca00000000000dd900000ee900000e9900000d9900000c9d00000edd00000dec00000e9ffdd00000bfd0000099900000f9900000d9900000cdd00000ecf00000ff90000000000099000000990000009900000099000000f9000000dd000000dd000000cc9990000099900000999000009990000099f000009de00000ddd00000ccc00000bcccccccbcccbccccccccaaacccbaaacccbdeeeecdddeeaecdddaaaacdbaa11fcccccacccaaccccaaacccfccccccdffcccccdffceecccdccaedccccd1addcccdcccccb00accccb00caaacb00cccab000
-- 071:cceee000dddad000ddaad000da11ab00eeeeedddeeeeeeeeeeeecccceeec111ceeebdddeeeeeddeeeeeeeeeeeeedddecbcccccccbcccbccccccccaaacccbaaacccbdeeeecdddeeaecdddaaaacdbaa1f1cccccacccaaccccaaacccfccccccdffcccccdffceecccdccaedccccd1addcccdcccccb00accccb00caaacb00cccab000cceee000dddad000ddaad000da11ab00cddddaf1cdedd77dcceeddceccceecdcddcceeeddddddeeedddddeeeedbdddeeaf1ad000ddd7d000ddcec000dcdcd000edddc000eeddc000eeeec000eeeec000eeeeedddeeeeeeeeeeeecccceeecbbbceeebdddbeeeeddeeeeeeeeeeeeedddec
-- 072:bcccccccbcccbccccccccaaccccbaaaaccbdeeeecdddeeaecdddaaaacdbaa1f1cddddaf1cdedddddcceedd8ecccee8d8ddcceeeddddddeeedddddeeeedbdddee11adcccdddddcccd8d8ddcccd8dddcccddddeccceeeedcebeeeedccbeeeeddbdaf1ad000ddddd000dd8e8000d8d8d000edddc000eeddc000eeeec000eeeec000cccccacccccccccccccccfccccccdffcaaccdffceacccdccaedccccd1addcccdcccccb00cccccb00cccacb00ccaab000aaeee000addad000ddaad000da11ab00eeeeedddeeeeeeeeeeeccccceec1111ceeecccceeeeeddeeeeeeeeeeeeedddec00000000000000000000000000000000
-- 073:000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 074:00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000fff000fffff00ffffff0fffffff0fffffffffffffff00effeeeffffffffffffeeeefefffffffffffffffffffffffffffffeffffefefeeeee000eeeeeee0efeeeeeefeeeeeeefffeeeeefffeeeeeeeeffeeefffffefe0000000000000000e0000000ff000000fff00000efff0000eeeff000eeeef000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 075:00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000e0000000e0000000e0000000e000000ef000000efffffffffffefffffffffffffffeffffffefffffffefffffefffffffffefffffeffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeffefffefffeffeeffe3feffff32ffffff32fffff222ffff2222fff222223efef00033eff00023efff0022effff0222ffff02222ffff2222ffff2222ffff0000000000000000000000000000000000000000000000000000000000000000
-- 076:00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000ef000000ee0333333e0322222300322222000322230000332200000032fefffffeffeffffeeeeffffe322effef2222ffef322f2ffe23f222ee22ffeeeffffffffffffffffffffeffffffefffe2ffefe222ffee2222fe33eeeefe3e77f7ff222222f22222222e22222222e2222e22e2222ee222222222222222e222222222222fff222222ffeee222ff222223e0222223e0222e23002ee22e0fef7e2e0000000000000000000000000000000000
-- 077:000000000000000000000000f00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000fe20000ffee0000fffe000fffff000fffff000fffff00efffff00efffff2223ffff22222232e2222223e1222222fe222222ffee3322fffeffd3fffefdddf32f777722222222222222222222222222222222222222222222222222222222f222222222222232222222322222223222222213222222232222222322222232777f2ef022222fff22222fff22222ef0222230002222300022223d0022223d00
-- 078:f0000000f00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000ffffff00ffffff000fffff000fffff0000eeff00000eee0000efff000ffffffffeddddffffddddfffeddddfffefdddffefefdefffefffffffeeffffffffeffd2222222d2222222d2222222fe222222ee222222ffe22222fffe3322fffe2333222222222322222222777777222772722222222222222222222222222222222222223d002222d0002222d000222efe00
-- 079:222ffe0022effe002eefffe0eeffffe0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000fffff000effff000effff000effff000effff0000efff00033eef0332222efffffefffffffeffffffffefffffffefffffffffffffffeffffffefeeeffffffffff2222ffff2222ffff2222fffe2222fff22222fee22222eeffe222fffffee23332223e222333ef222223ef222223ff272223ff222223ff2722223e77722222
-- 080:efffffe0fffffff0ffffff00fffff000ffff0000ee000000e000000033300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000003000000320000003200000322000003220000003200000032322222222222222222222222222222222222222222222222222222222222222222effffe2effffffeeffffffefffffffefffffff2fffffff2effffffddefffffeefffffefeeffffeffeffffffffefffffffeffffffffffffffffffffffffefff72772233e7722322e7222222e2222222
-- 081:f2222222f72222d2f772dd227277dddd2222333022222223222222222222d222222d222222dd2222dddd2222ddddddd200000000300000002300000022300000223000002220000022230000222300000000000000000000000000000000000000000000000000000000000000000000000000ff000000ff00000fff000002f700000f2200000ff2000000f200000222ee000000fef000002ef0000027220000222f0000d2ff00002ef0000072200000000002d2000002dd000002dd000002dd000002dd000002dd000002dd000002dd2d200000dd200000dd200000dd200000dd200000dd200000dd200000dd200000
-- 082:00000ddd00000ddd00000ddd00000ddd00000ddd00000ddd00000ddd0000ddddddd00000ddd00000ddd00000ddd00000ddd00000ddd00000dddd0000dddd00000000000e000000fe00000fff000002ff00000fff00000fff000000ff0000022fff000000ef000000eff00000eff20000fff00000fff00000ef000000f22000000000022f00000222000002d2000002df000002dd000002dd000002dd000002ddff200000f22000007d200000fd200000dd200000dd200000dd200000dd20000000000ddd00000ddd00000ddd00000ddd00000ddd00000ddd00000ddd0000ddddddd00000ddd00000ddd00000ddd00000
-- 083:ddd00000ddd00000dddd0000dddd0000000000ef00000eef00000e2f0000027200000222000000220000002200000022f0000000f0000000fe000000220000002f000000ff000000ef0000002f000000000002d200000dd200000dd200000dd200000dd200000dd200000dd200000ddd2f0000002e0000002f0000002ff00000200000002d0000002d0000002d00000000000ddd00000ddd00000ddd00000ddd00000ddd00000ddd00000ddd0000dddddd000000dd000000dd000000dd000000dd000000dd000000ddd00000dddd0000ffe2222ef2222222222222222222222222222222e222222222222222e2222222
-- 084:e2222fff2e2222ff22e222ff222223e0222223e0222e23002ee22e0fef7e2e0022222222222277722227ff722227727222222222222222222222222222222222fffffffffffffffffffeffffffefffe2ffefe222ffee2222fe33eeeefe3e17f7ffe2222ef2e2222e2e2222222222222222222222e222222222222222e2222222f32ff777222ef2222222222222222222222222222222e22222222222222222227222222222222232222222322222223222222213222222232222222322222232f7772ef022e22fff22222fff22222ef0222230002222300022223d0022223d0022222222222222222277777723277272
-- 085:22222222222222222222222222222222ffff22efffff2222ffff22e2fffe2222fff22222fee22222eeffe222fffffee2fffffffffffffffffffeffffffefffe2ffefe222ffee2222fe33eeeefe3e7f71ffe2222ef2e2222e2e2222222222222222222222e222222222222222e2222222f327777f22222222222282822228282822222222222222222222222222222222f222222222222232822222322222223222222213222222232222222322222232777f2ef022222fff22828fff28282ef0222230002222300022223d0022223d00fffffffffffffffffffeffffffefffeeffefe222ffee2222fe33eeeefe3e77f7
-- 086:ff222222f222222222222222eee222ee22222222e222222222222222e222222222222fff222222ff222222ffeee223e0222223e0222e23002ee22e0fef7e2e002222222222277777223ffff72227727222222222222222222222222222222222000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 087:00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000e0000eeee000e000e0000ffff000fffff0000000000000000e000000000eeefffeeeeeeeeeeeeeeffeeeeefffffeeeffe
-- 088:00000000000000000000000ffffffff0eeffffffffffffffffffffffefffffff00000000000000000000000000000000ff000000fff00000fff00000ffff0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000f000000ff000000ff000000ff00ffffff00ffffff0ffffffefffffffeffffffffffffffffffffffffffffffffffeeeeeeffeeeeefeeeeeeffffeeeeef
-- 089:ffffeceeffffeeccffffefccfffeff3cfeeeffffffffefffffffffffffffffffffffffffefffffffefffffffcfffffffffff0000ffffff00ffffff00fffffff0fffffff0fffffff0ffffffffffffffff00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000fff00000fff00000fff0d0ddddd00000ffd0000ffff0000ffff0000fffffffffffffffffffffffffffdddffffddddfffddddddfddddfdddddddfddddddd
-- 090:fffff22cffff2222dfff2112ddd21111ddddccccddddd223ddccccccdddcfd1dccffffffcccfffffcccfffff2ccfffffccccffff31ccffffc31ccffffc1cccffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000f000fffff000fffff000fffff00ffffff0ffffffff0ffffff00ffffff00fffffffdddddddffddd22dfffff111fffff111
-- 091:ffffff11fffffff3fffffff3fffffff2ddddcd1ddddcdcccdddd12c31dd32322112323211113221111131111f1111111c2111eef311111ec2111112c1111112111111121111112121111112311111131fffffffffffffff0cffffff0ccfffff0cccefff01ccfff0012ccff0011cccf0000000000f0000000f00000000f000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000ffffff00ffffff00ffffff00ffffff00ffffff0effffff0effffff0effffff
-- 092:fffffff2fffffff2fffffff3ffffffffffffffffffefffffffffffffffeffffff1111111ff111111fff11111fff11111ffff1111ffff2111ffff3311ffff2232111111111111111111333333132222211111111111111111111111111111111311cccf00112ccf00111cc000111cc00011cc000011c000001cc00000ccc0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000aa0000000a0effffff0effffff0effffffe0efffef
-- 093:000fffff00000fffaaaaaffaaaaaaafaffefffffffefffffffffffffffffefffeffffeffeeffffeeaaeefeeeaabbbbbbfffff222fffffa22ffeffaaefffefaaafffefeaaeffefffeeeefeeffeeeeeeff2231113f222333efeeeeaeffaabbaeefaabbfeefaaafffeffaafffefffeefebbfcc00000f0c00000f00c0000f0000000ff00000ffffffffeffffffe0bbbeee00000000000000000000000000f00000000000000000000000000000000aaa000000000000000000000000000000000000000000000000000000000000000000000000000a00000000000000000000000000000000000000000000000000000000
-- 094:aaabaaafaabbbbaaaabbbbbaaabbbbba0aabbbba0aaaabaa0aaaaaaa00aaaaaaaaaabbbbaaaaabbbaaaaaaaaaaaaaabbaaaaaabbaaaaaaabaaaaaabaaaaaaabbbeffeeffbeffffefaefffffebffffffebfffffefbbffffefaaffffefbbfffeeefeeffeeffeeeefffeefefffffefffffffeffeffffeffffffffffffefeeeeefeebbbaaaaafabbaaaafbaaaaaaffbbaaaaffbbaaaaffabbaaafffaaaaaeffbbbaaaaa00000baa00000bba00000abb00000aaa00000aaa00000aaaa0000aaaa00000000000000000000000000000000000000000000000000000000000000000000000000ee0000ddfe00000dc100000df1
-- 095:00000211000000e100000fe100000aa1ee000000eff000001ff000001ef0000011f000001c0000001ef000001aaa000000000aa100000aa200000aab00000aaa00000aab000002a2000001a50000015511aa00001aaa0000baaa0000abaa0000baaa00001222000055110000551d000000000a5500000a55000002a5000000a50000002b000000bb000000bb00000bba55ad000055ad0000552000005a000000b2000000bb000000bb200000abb00000000000ee000000ee00000efe00000fff00000fff000000ff00000eee00000aafee000000eedd0000efe00000effd0000eff00000ef000000ffe00000feaa0000
-- 096:00000aae00000aaa00000aaa00000aaa00000aaa00000aaa000001aa0000ddaaaaaa0000aaaa0000aaaa0000aaaa0000aaaa0000aaaa0000aa100000aa1000000000ddaa0000daaa0000012200000055000000bb000000bb000000bb00000baaaaa00000aaa000002210000055000000bb000000bb000000bb000000aab00000000000ee000000fd00000ffd00000ffd00000ff1000000e1000000ee000000eaee000000ee000000d1000000fd00000011000000110000001e00000011000000000000aa000000aa000000aa000000aa000000aa00000012000000110000001aa1000000a1000000aa000000ab000000
-- 097:aa000000a2000000a500000055000000000000aa0000012200000005000000050000000b0000000b0000000b0000000a55000000550000005a0000005000000020000000b0000000b0000000bb000000000000ee000000ef00000e1e0000011e0000011100000011000000e10000001aff000000ff000000ff000000ff000000ee0000001e000000ce000000aa0000000000011a0000011a000000ba000000ba000000ba0000002a000000510000005daa000000aa000000aa000000aa000000aa0000002100000011000000110000000000005d000000a5000000a500000005000000020000000b0000000b000000bb
-- 098:da0000002d000000d000000050000000b0000000b0000000b0000000a0000000fffff22cffff222cdfff2cc2ddd2c111dddd1111dddddcccddcccfdfdddcfd1dccffffffcccfffffcccfffff2ccfffff2cccffff11ccffffc31ccffffc1cccff11111111111133311113ff311111221111111111111111111111111111111113fffff22cffff2222dfff2112ddd2111cddddccc3ddddd223ddccccccdddcfd1dccffffffcccfffffcccfffff3ccfffff3cccffff31ccffffc31ccffffc1cccffddddcd1ddddcdcccdddd17c31dd32722112323211113271111131111f1111111f1111171ff111111fff11111fff11111
-- 099:ffff1111ffff2111ffff3311ffff2232111111111111111111133333113222211111111111111111111111111111111311cccf00117ccf00117cc000111cc00011cc000011c0000017c00000ccc00000fffff227fffffa22ffeffaaefffefaaafffefeaaeffefffeeeefeeffeeeeeefffffff22cffff2222dfff2112ddd21111ddddccccddddd223ddccccccdddcd1dfccffffffcccfffffcccfffffcccfffff3cccffff31ccffffc31ccffffc1cccffddddc1dfdddcdcccdddd12c31dd82828118383811113221111131111f11111111111111111111111113333331112222111111111111111111111111111111113
-- 100:fffff22cffff2222dfff21c2ddd2111cdddd1111ddddd223ddccccccdddcfd1dccffffffcccfffffcccfffff2ccfffffccccffff3cccffffc3cccffffc1cccff1111111111133333113ffff31112222111111111111111111111111111111113000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- 101:00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000b00000bbb0000bbbb000bbbbb00bbbbbb00000000000000000bbbbaaabbbabbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
-- 102:0000000000000000abbb0000bbbbbbb0bbbbbbbbbbbbbbbbbbbbbbbabbbbbbab00000000000000000000000000000000ab000000aab00000babb0000babb00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000c0000000c000000cc000000cc000000cc0bbbbbbbbbbbbbbbbbccccbbcccbbbbbccbbbbbbccccbcbbcccccbbbcccbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
-- 103:bbbbbbbbbbbbbbbbbbbbabbbbbbbbbbbbbbbaabbbbababbbbbbbbbbbbbbbbbbbbbbbbbb5bbbbbbb5bb5bbb55b5552555babbb000babbb000ababb0005bbbbb0055bbbb00555bbb005555bbb05555bbb0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000cd000000cc000000cc000000cc00000cec0000bbce0000bbce0000bbbbcbbccccccbccccbccbcccccccbcccccccbccccccdbccccccebbcdcdceebbcccc
-- 104:ccbbbbbbcbbbbbbbbbb55555cb555551b2511111b511ccccb52c1d1db55d1eeeb555555552555155551155551dc11555111c155a11511555c155155511555555555bbbb0555bbbb0555bbbb0ab55bbb05555bbb055aabb005ad1bb005ee1b0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000bbbe0000bbbb0000bbbb0000bbbb0000b0bb0000b0bb00000b0b000000bbeedbcccceeedbcccbeedbcccbfebbccc
-- 105:bebbbcccbbbbbccbbbbbbccbbbbbccbbb552deeeb5552111bbb51155ccb55555cccc5555cccc5555bccc5555bcc511551115555511155155551155152551555555111555551525a551115559511599955eeb9000555a9b0055559bb055559bb0555d9bb055e25bb0515d9bbb55e25b0000000000000000000000000000000000000000000000000000000000b0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000b000000bb000000bb0000aabb000aabbb
-- 106:bbbbcbbbbbbbbbbbbbbbbbbbbbbbbbabbbbbbbaabbbbbbbbbbbbbbbbbbbbbbbbbc551155b5555515bb255551bbb55555bbbb5511bbbb5211bbbbb921bbbbb59911555555191999955599999555595955555555551555555515555555155555555e1d5bb055e2bbb05e2dbbbb55dbbbbb555bbbbb55abbbb05abbbb00babbb000b0000000b0000000b0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000abbbb00aabbbb00aabbbb0aaaabbb
-- 107:0a0aaabb0a00555b00a5555505555555bbabbbbbbabbbbbbabbbbbbbabbbbbbbabbbbbbbaabbbbbbbabbbbbb5aabbbbbbbbbbd55bbbbb2e5bbbb2e55bbb2e1e5bd2d2e5155d5e555555555e5555555559955555b559555ab55555bab55555aab55555abb55555bbb555555bb555555bbbabbbbb0bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb000000000000000000000000b0000000b0000000b0000000b000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000050000005500000092000000550000009d000000920000009d
-- 108:5a555555a55555555555555551555555e55555552e5555e5e1e5e5552d1d1d5d5bbabbbb55bbaabb5555baab555555ab5555555b555555bbe5555abb2e55aaabb5555555bb555555bbb55555bbbb5555bbb5b555bbb5a555bba5a555baaaa5555555555b55555555555555555555555555555555555555e5555555555555555ebbbbb550bbbbbb5555bbbb55555bbb55555bbb555555bbb5d55bb5b52dbbb5b500000000500000005500000059500000559000005590000055590000555900000000000000000000000000000000000000000000000000000000000000000000000000bb000000bb00000ec50000ee11
-- 109:00000e15000000b5000000be00000bb1bb0000005bb000005abe00005ece000055ce00005b0000005b0000005bb00000000005550000055b000005550000055b0000055500000555000005ee000000ee555500005b5500005b55000055550000555500005e550000ee500000ee500000000000ee000000ee00000dee000000de000000ee000000ee0000000e0000000de1000000e1000000eed00000eed00000ee000000ee000000e0000000d0000000b5555555525c515a55c155551d1115551111155511511555c155155511555555555bbbb0555bbbb0a55bbbb05b55bbb05555bbb055aabb005ad1bb005ee1b000
-- 110:1155555515159995555911955555995555555555155555551555555515555555ccbbbbbbcbbbbbbbbbb55555cb555551b2511111b511ccccb52c1111b55d1eeeb5555555525c515a551c555a1dc115551111155511511555c155155511555555555bbbb0555bbbb0555bbbb0ab55bbb05555bbb055aabb005a11bb005ee1b000b552deeeb5557717bbb51155ccb55555cccc5575cccc5555bccc5555bcc511555eeb700055579b0055559bb057559bb0555d9bb055e25bb0515d9bbb55e25b00bc551155b5557515bb255551bbb55555bbbb5511bbbb5211bbbbb921bbbbb59911555555151999955599119559595955
-- 111:555555551555555515555555155555555e1d5bb055e2bbb05e2dbbbb55dbbbbb555bbbbb55abbbb057bbbb007abbb0009955555b579555ab55555bab55555aab55555abb55555bbb555555bb555555bbb555555552555155551c555a1dc115551111155511511555c155155511555555b552deeeb5552111bbb51858ccb58585cccc5555cccc5555bccc5555bcc511551115555511155155551185852558585555111555551525a551115559511599955eeb9000555a9b0058589bb085859bb0555d9bb055e25bb0515d9bbb55e25b00ccbbbbbbcbbbbbbbbbb55555cb555551b2511111b511ccccb52cd1d1b55deee1
-- 112:b5555555525551555d11555511c11555111c155a11511555c155155511555555555bbbb0555bbbb05b5bbbb0a555bbb05555bbb055aabb005ad1bb005ee1b000b552dee1b5552111bbb51155ccb55555cccc5555cccc5555bccc5555bcc51155115555551519999555999995595959555555555515555555155555551555555500000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
-- </MAP>
