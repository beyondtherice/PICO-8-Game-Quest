pico-8 cartridge // http://www.pico-8.com
version 43
__lua__

tile_floor=33
tile_wall=32
tile_shard=34
tile_enemy=35 
tile_exit =36

need_shards=6

echo_delay=12
dash_time=7
dash_speed=3.2
walk_acc=0.28
max_speed=1.35
fric=0.82


-- helpers --

function sgn(x)
 if x<0 then return -1
 elseif x>0 then return 1
 else return 0 end
end

sfx_ch=3

function play_sfx(n)
 sfx(n,sfx_ch)
end

function start_bgm()
 music(0)
end

function stop_bgm()
 music(-1)
end

function clamp(x,a,b)
 return mid(a,x,b)
end

function aabb(ax,ay,aw,ah,bx,by,bw,bh)
 return ax<bx+bw and bx<ax+aw and ay<by+bh and by<ay+ah
end

function solid_at(px,py,phase)
 local tx=flr(px/8)
 local ty=flr(py/8)
 local t=mget(tx,ty)
 if tx<0 or ty<0 or tx>127 or ty>31 then return true end
 return fget(t,phase)
end

function collides(x,y,phase)
 local w=7
 local h=7
 return solid_at(x,y,phase)
  or solid_at(x+w,y,phase)
  or solid_at(x,y+h,phase)
  or solid_at(x+w,y+h,phase)
end

function move_actor(a,phase)
 local nx=a.x+a.vx
 if not collides(nx,a.y,phase) then
  a.x=nx
 else
  local step=sgn(a.vx)
  for i=1,abs(flr(a.vx*4)) do
   if not collides(a.x+step*0.25,a.y,phase) then
    a.x+=step*0.25
   else
    a.vx=0
    break
   end
  end
 end

 local ny=a.y+a.vy
 if not collides(a.x,ny,phase) then
  a.y=ny
 else
  local step=sgn(a.vy)
  for i=1,abs(flr(a.vy*4)) do
   if not collides(a.x,a.y+step*0.25,phase) then
    a.y+=step*0.25
   else
    a.vy=0
    break
   end
  end
 end
end

-- entities --
player={}
echo={}
shards={}
enemies={}
exit_gate=nil

-- record of player positions (ring buffer) --
trail={}

function reset_game()
 player={
  x=16,y=16,
  vx=0,vy=0,
  spr=1,anim=0,
  phase=0,
  dash=0,
  dash_cd=0,
  inv=0
 }

 -- echo is opposite phase, delayed position --
 echo={
  x=player.x,y=player.y,
  spr=1,
  phase=1
 }

 trail={}
 for i=1,64 do
  trail[i]={x=player.x,y=player.y,phase=player.phase}
 end
 trail_i=1

 score=0
 shards_got=0
 game_over=false
 win=false

end

function load_level(n)
 shards={}
 enemies={}
 exit_gate=nil

 player.x=16
 player.y=16
 player.vx=0
 player.vy=0
 player.phase=0

 -- clear map
 for y=0,15 do
  for x=0,15 do
   mset(x,y,tile_floor)
  end
 end

 --border walls
 for i=0,15 do
  mset(i,0,tile_wall)
  mset(i,15,tile_wall)
  mset(0,i,tile_wall)
  mset(15,i,tile_wall)
 end


 if n==1 then
  for y=1,14 do
   mset(7,y,37)   -- phase A wall
   mset(10,y,38)  -- phase B wall
  end

  add(shards,{x=5*8,y=5*8,got=false,sync=0})
  add(shards,{x=12*8,y=10*8,got=false,sync=0})

 elseif n==2 then
  for x=1,14 do
   mset(x,8,37)
  end

  add(shards,{x=12*8,y=3*8,got=false,sync=0})
  add(shards,{x=3*8,y=12*8,got=false,sync=0})

  add(enemies,{x=56,y=48,vx=0.9,dir=1,phase=0,hurt_t=0})
  add(enemies,{x=88,y=96,vx=0.9,dir=-1,phase=0,hurt_t=0})
  add(enemies,{x=40,y=96,vx=0.9,dir=1,phase=1,hurt_t=0})
  add(enemies,{x=96,y=48,vx=0.9,dir=-1,phase=1,hurt_t=0})

 elseif n==3 then
  for y=1,14 do
   mset(5,y,37)
   mset(11,y,38)
  end

  add(shards,{x=8*8,y=4*8,got=false,sync=0})
  add(shards,{x=8*8,y=11*8,got=false,sync=0})
  add(shards,{x=13*8,y=8*8,got=false,sync=0})

  add(enemies,{x=72,y=40,vx=1.0,dir=1,phase=0,hurt_t=0})
  add(enemies,{x=40,y=72,vx=1.0,dir=-1,phase=1,hurt_t=0})
  add(enemies,{x=96,y=96,vx=1.1,dir=1,phase=0,hurt_t=0})

 elseif n==4 then
  for y=1,14 do
   mset(5,y,37)
   mset(10,y,38)
  end

  for x=1,14 do
   if x!=3 and x!=12 then
    mset(x,6,38)
    mset(x,9,37)
   end
  end

  add(shards,{x=2*8.5,y=2*8,got=false,sync=0})
  add(shards,{x=13*8,y=2*8,got=false,sync=0})
  add(shards,{x=2*8,y=13*8,got=false,sync=0})
  

  add(enemies,{x=64,y=24,vx=1.05,dir=1,phase=0,hurt_t=0})
  add(enemies,{x=64,y=104,vx=1.05,dir=-1,phase=0,hurt_t=0})
  add(enemies,{x=24,y=64,vx=1.05,dir=1,phase=1,hurt_t=0})
  add(enemies,{x=104,y=64,vx=1.05,dir=-1,phase=1,hurt_t=0})

 elseif n==5 then
  for y=1,14 do
   if y!=7 then mset(7,y,37) end
  end
  for x=1,14 do
   if x!=7 then mset(x,7,38) end
  end

  for x=2,4 do
   for y=2,4 do mset(x,y,37) end
  end
  for x=11,13 do
   for y=2,4 do mset(x,y,38) end
  end
  for x=2,4 do
   for y=11,13 do mset(x,y,38) end
  end
  for x=11,13 do
   for y=11,13 do mset(x,y,37) end
  end

  add(shards,{x=2*8,y=2*8,got=false,sync=0})
  add(shards,{x=13*8,y=2*8,got=false,sync=0})
  add(shards,{x=2*8,y=13*8,got=false,sync=0})
  add(shards,{x=7*8,y=7*8,got=false,sync=0})

  add(enemies,{x=40,y=32,vx=1.15,dir=1,phase=0,hurt_t=0})
  add(enemies,{x=88,y=32,vx=1.15,dir=-1,phase=0,hurt_t=0})
  add(enemies,{x=40,y=96,vx=1.15,dir=1,phase=1,hurt_t=0})
  add(enemies,{x=88,y=96,vx=1.15,dir=-1,phase=1,hurt_t=0})
  add(enemies,{x=64,y=56,vx=1.20,dir=1,phase=0,hurt_t=0})
  add(enemies,{x=64,y=72,vx=1.20,dir=-1,phase=1,hurt_t=0})

 elseif n==6 then
  for y=1,14 do
   local t=(y%2==0) and 37 or 38
   mset(3,y,t)
   mset(12,y,t)
  end

  for x=1,14 do
   if x!=2 and x!=13 then mset(x,5,37) end
   if x!=4 and x!=11 then mset(x,8,38) end
   if x!=6 and x!=9  then mset(x,11,37) end
  end

  add(shards,{x=2*8,y=3*8,got=false,sync=0})
  add(shards,{x=13*8,y=3*8,got=false,sync=0})
  add(shards,{x=2*8,y=7*8,got=false,sync=0})
  add(shards,{x=13*8,y=7*8,got=false,sync=0})
  add(shards,{x=2*8,y=12*8,got=false,sync=0})
  add(shards,{x=13*8,y=12*8,got=false,sync=0})
  add(shards,{x=7*8,y=2*8,got=false,sync=0})

  add(enemies,{x=32,y=16,vx=1.25,dir=1,phase=0,hurt_t=0})
  add(enemies,{x=96,y=16,vx=1.25,dir=-1,phase=0,hurt_t=0})
  add(enemies,{x=32,y=88,vx=1.25,dir=1,phase=1,hurt_t=0})
  add(enemies,{x=96,y=88,vx=1.25,dir=-1,phase=1,hurt_t=0})
  add(enemies,{x=64,y=56,vx=1.35,dir=1,phase=0,hurt_t=0})
  add(enemies,{x=64,y=72,vx=1.35,dir=-1,phase=1,hurt_t=0})
 end

 exit_gate={x=13*8,y=13*8,open=false,anim=0}

 shards_got=0
end



levels = {}
current_level = 1
max_levels = 6

function _init()
 current_level=1
 win=false
 game_over=false
 score=0
 reset_game()
 load_level(1)
 start_bgm()

 -- simple sfx slots:
 -- 0 shard
 -- 1 dash
 -- 2 hit
 -- 3 win
end

function update_anim()
 player.anim=(player.anim+1)%16
 local f=flr(player.anim/4)
 player.spr=1+f
end

function update_trail()
 trail[trail_i]={x=player.x,y=player.y,phase=player.phase}
 trail_i = (trail_i%#trail)+1

 local read_i = trail_i - echo_delay
 while read_i<1 do read_i+=#trail end
 local st=trail[read_i]
 echo.x=st.x
 echo.y=st.y
 echo.phase=1-st.phase
 echo.spr=player.spr
end

function handle_input()
 local ax=0
 local ay=0
 if btn(0) then ax-=1 end
 if btn(1) then ax+=1 end
 if btn(2) then ay-=1 end
 if btn(3) then ay+=1 end

 if btnp(5) and not game_over and not win then
  player.phase=1-player.phase
  sfx(1)
 end

 if player.dash_cd>0 then player.dash_cd-=1 end
 if player.dash>0 then
  player.dash-=1
 else
  if btnp(4) and player.dash_cd<=0 and not game_over and not win then
   player.dash=dash_time
   player.dash_cd=20
   local dx=ax
   local dy=ay
   if dx==0 and dy==0 then
    dx=sgn(player.vx)
    dy=sgn(player.vy)
    if dx==0 and dy==0 then dx=1 end
   end
   local mag=max(1,abs(dx)+abs(dy))
   player.vx = (dx/mag)*dash_speed
   player.vy = (dy/mag)*dash_speed
   play_sfx(0)
  end
 end

 if player.dash<=0 then
  player.vx = (player.vx + ax*walk_acc)
  player.vy = (player.vy + ay*walk_acc)
  player.vx = clamp(player.vx,-max_speed,max_speed)
  player.vy = clamp(player.vy,-max_speed,max_speed)
 end

 player.vx*=fric
 player.vy*=fric
end

function clamp_to_screen(a)
 a.x = mid(0, a.x, 120) -- 128-8
 a.y = mid(0, a.y, 120)
end

sync_window=10

function update_shards()
 for s in all(shards) do
  if not s.got then
   if s.sync>0 then s.sync-=1 end

   local p_touch=aabb(player.x,player.y,7,7,s.x,s.y,8,8)
   local e_touch=aabb(echo.x,echo.y,7,7,s.x,s.y,8,8)

   if p_touch or e_touch then
    s.sync=sync_window
   end

   if s.sync>0 and p_touch and e_touch then
    s.got=true
    shards_got+=1
    score+=100
    play_sfx(0)
   end
  end
 end
end

function update_enemies()
 for e in all(enemies) do
  if e.hurt_t>0 then e.hurt_t-=1 end

  if e.phase==player.phase then
   e.x += e.vx*e.dir

   if collides(e.x,e.y,player.phase) then
    e.x -= e.vx*e.dir
    e.dir*=-1
   end

   if player.inv<=0 and aabb(player.x,player.y,7,7,e.x,e.y,7,7) then
    player.inv=50
    score-=250
    play_sfx(0)

    -- knockback
    player.vx = -e.dir*2
    player.vy = -0.5

    -- lose if score goes negative
    if score<0 then
     game_over=true
    end
   end
  end
 end

 if player.inv>0 then player.inv-=1 end
end

function shards_left()
 local left=0
 for s in all(shards) do
  if not s.got then left+=1 end
 end
 return left
end

function update_exit()
 if exit_gate and (not exit_gate.open) and shards_left()==0 then
  exit_gate.open=true
  exit_gate.anim=0
 end

 if exit_gate and exit_gate.open then
  if exit_gate.anim!=nil then exit_gate.anim+=1 end

  if aabb(player.x,player.y,7,7,exit_gate.x,exit_gate.y,8,8) then
   current_level+=1
   if current_level>max_levels then
    win=true
    stop_bgm()
    play_sfx(0) -- win sound
   else
    load_level(current_level)
   end
  end
 end
end

function _update60()
 -- replay on win/lose
 if (win or game_over) then
  if btnp(4) or btnp(5) then
   win=false
   game_over=false
   score=0
   current_level=1
   load_level(1)
   start_bgm()
  end
  return
 end

 update_anim()
 handle_input()
 move_actor(player,player.phase)
 clamp_to_screen(player)
 update_trail()
 update_shards()
 update_enemies()
 update_exit()
end

-- draw --

function draw_world(phase)
 if phase==0 then
  pal(6,6)
 else
  pal(12,12)
 end
 map(0,0,0,0,16,16)
 pal()
end

function draw_shards()
 for s in all(shards) do
  if not s.got then
   local t=time()
   local bob=flr(sin(t*2)*1.5)
   spr(34, s.x, s.y+bob)
  end
 end
end

function draw_enemies()
 for e in all(enemies) do
  if e.phase==player.phase then
   spr(35, e.x, e.y)
  else
   pset(e.x+4,e.y+4,5)
  end
 end
end

function draw_exit()
 if not exit_gate then return end

 if exit_gate.open then
  local t=exit_gate.anim or 0
  local r=4 + flr(min(6, t/5)) -- grows radius over time
  circfill(exit_gate.x+4,exit_gate.y+4,r,11)
  circ(exit_gate.x+4,exit_gate.y+4,r,7)
 else
  rectfill(exit_gate.x,exit_gate.y,exit_gate.x+7,exit_gate.y+7,1)
  print("x",exit_gate.x+2,exit_gate.y+1,8)
 end
end

function draw_echo()
 pal(7,13)
 pal(6,12)
 spr(echo.spr, echo.x, echo.y)
 pal()
end

function draw_player()
 if player.inv>0 and (player.inv%6<3) then
 else
  spr(player.spr, player.x, player.y)
 end
end

function draw_ui()
 rectfill(0,0,127,6,0)

 local total=#shards
 local left=shards_left()
 local got=total-left

 print("sync "..got.."/"..total,2,1,7)
 print("score "..score,72,1,7)
 print("level "..current_level, 2, 120, 7)

 local ptxt = (player.phase==0) and "a" or "b"
 print("phase "..ptxt, 110, 1, (player.phase==0) and 11 or 8)

 if exit_gate and exit_gate.open then
  print("exit open!",45,118,11)
 else
  print("need "..left.." more",42,118,6)
 end
end

function draw_glitch()
 for y=0,127,6 do
  if (y/6 + flr(time()*2))%2==0 then
   line(0,y,127,y,1)
  end
 end
end

function _draw()
 cls(0)

 draw_world(player.phase)

 draw_shards()
 draw_exit()
 draw_enemies()

 draw_echo()
 draw_player()

 draw_glitch()
 draw_ui()

 if win then
  rectfill(18,44,110,84,0)
  rect(18,44,110,84,11)
  print("good job..",43,55,11)
  print("you are in sync now",25,66,7)
  print("final score "..score,33,76,7)
 end

 if game_over then
  rectfill(18,44,110,88,0)
  rect(18,44,110,88,8)
  print("you lose",48,54,8)
  print("score went negative",26,66,7)
  print("final score "..score,33,72,7)
  print("press z/x to replay",23,82,7)
 end
end
__gfx__
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000007777000077770000777700007777000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000070770700707707007077070070770700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000077777700777777007777770077777700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000007777000077770000777700007777000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000007007000700007000700700007000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000007007000770070000700700007007700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000077007700000077007700770077000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
66666666000000000000000000000000000000000000000088888888000000000000000000000000000000000000000000000000000000000000000000000000
65555556001000000000000000888800000000000bbbbbb082222228000000000000000000000000000000000000000000000000000000000000000000000000
65555556000000100009000008b88b80000000000bbbbbb082222228000000000000000000000000000000000000000000000000000000000000000000000000
6555555600000000009a900008888880000000000bbbbbb082222228000000000000000000000000000000000000000000000000000000000000000000000000
655555560100000000090000008aa800000000000bbbbbb082222228000000000000000000000000000000000000000000000000000000000000000000000000
65555556000000000000000000800800000000000bbbbbb082222228000000000000000000000000000000000000000000000000000000000000000000000000
65555556000010000000000000000000000000000bbbbbb082222228000000000000000000000000000000000000000000000000000000000000000000000000
66666666000000000000000000000000000000000000000088888888000000000000000000000000000000000000000000000000000000000000000000000000
__gff__
0000000000000000000000000000000000000000000000000000000000000000030000000001020000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
000100001e3441e351223112233521347223502235122315223402235022351223142234021350213512131421340213501c001003140014001c001c001008140014001c00101020000010f00003210031000000
