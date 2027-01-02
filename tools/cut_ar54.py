"""Cuts Mark's art of 1 January 2027 (docs/art/art_to_draw.md, 148 pictures on
52 sheets) into game pictures. What came, what fits and what was mended:
docs/art/art_check_in_1_jan.md. His originals: art/raw/raw_ar54_01.png to _52.

Run: python -I tools/cut_ar54.py            the pictures the game uses now, into art/final/
     python -I tools/cut_ar54.py <folder>   all of them, for M4 and the folded map
"""
import os
import shutil
import sys
import tempfile
from collections import Counter, deque

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import read_png, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = [""]
# What the game draws today; the rest waits for its own piece of work.
GAME = """building_patrol_hut_repaired building_siding_repaired building_tower4_repaired building_trapper_shack_repaired item_berry_start
item_ferry_winch item_hoist_chain item_iron_runners item_log_pole obj_berry_summer
obj_buffer_stop obj_cable_coil obj_cable_post obj_cave_door obj_creek_jam
obj_ferry_post obj_ferry_raft obj_freight_shed obj_handcar_shed obj_load_jack
obj_load_rails obj_load_wheels obj_peat_cut obj_quarry_derrick obj_register_box
obj_signal_dark obj_trestle_broken obj_water_gate_wheel vig_camp_gray vig_camp_rain
vig_camp_snow vig_night_gray vig_pet_hearts vig_cat_hearts
map_icon_bird_blind map_icon_hum_stones map_icon_picnic_terraces map_icon_trout_pool map_icon_cedar_knob
map_icon_charcoal_kiln map_icon_hollowpine_halt map_icon_sap_camp map_icon_star_tarn map_icon_fire_watch
map_icon_last_signal map_icon_quarry_pool map_icon_ridge_cutting map_icon_trestle map_icon_beaver_ponds
map_icon_logging_camp map_icon_scenic_outlook map_icon_static_tower map_mark_hut map_mark_lookout
map_mark_crossing map_mark_water map_mark_clearing map_tree_pine map_tree_round map_hill map_reeds
map_icon_humdrum map_area_skull_lake_south map_area_river_and_swamp""".split()


def path(name):
    return os.path.join(OUT[0], name + ".png")


def load(n):
    return read_png(os.path.join(ROOT, "art", "raw", "raw_ar54_%02d.png" % n))[:3]


def get(name):
    w, h, p = read_png(path(name))[:3]
    return w, h, bytearray(p)


def trim(w,h,p,b,thr=128):
    x0,y0,x1,y1=b; a=p[3::4]; X0,Y0,X1,Y1=x1,y1,x0,y0
    for y in range(y0,y1):
        r=a[y*w+x0:y*w+x1]
        xs=[i for i in range(0,len(r)) if r[i]>thr]
        if xs: X0=min(X0,x0+xs[0]);X1=max(X1,x0+xs[-1]+1);Y0=min(Y0,y);Y1=max(Y1,y+1)
    return X0,Y0,X1,Y1
def put(img,w,h,p,box,tw,th,ox,oy,ow,oh,sx,sy,sub=5,solid=.5):
    """box of the sheet to a spot of img, scaled; commonest colour"""
    for ty in range(oh):
        for tx in range(ow):
            c=Counter();n=0
            for j in range(sub):
                y=int(box[1]+(ty+(j+.5)/sub)*sy)
                if y>=h: continue
                for i in range(sub):
                    x=int(box[0]+(tx+(i+.5)/sub)*sx)
                    if 0<=x<box[2] and y<box[3] and x<w:
                        k=(y*w+x)*4
                        if p[k+3]>128: c[(p[k]&0xF0,p[k+1]&0xF0,p[k+2]&0xF0)]+=1;n+=1
            if n and n>=sub*sub*solid:
                r,g,b=c.most_common(1)[0][0]; k=((oy+ty)*tw+ox+tx)*4
                if 0<=oy+ty<th and 0<=ox+tx<tw: img[k:k+4]=bytes((r|8,g|8,b|8,255))
def halo(w,h,p):
    """clears the pale rim: light grey reached from the clear outside"""
    from collections import deque
    bg=lambda k:p[k+3]<=128 or (min(p[k:k+3])>=170 and max(p[k:k+3])-min(p[k:k+3])<=26)
    seen=bytearray(w*h);q=deque(i for i in list(range(w))+list(range((h-1)*w,w*h)) if p[i*4+3]<=128)
    for i in q: seen[i]=1
    while q:
        i=q.popleft(); p[i*4+3]=0; x=i%w
        for j in ((i-1) if x else -1,(i+1) if x<w-1 else -1,i-w,i+w):
            if 0<=j<w*h and not seen[j] and bg(j*4): seen[j]=1;q.append(j)
def mine(tw,th,img,keep):
    """drops specks left from the neighbours"""
    seen=set();parts=[]
    for i in range(tw*th):
        if img[i*4+3] and i not in seen:
            st=[i];seen.add(i);c=[]
            while st:
                k=st.pop();c.append(k);x,y=k%tw,k//tw
                for dx in(-1,0,1):
                    for dy in(-1,0,1):
                        a,b=x+dx,y+dy
                        if 0<=a<tw and 0<=b<th and img[(b*tw+a)*4+3] and b*tw+a not in seen: seen.add(b*tw+a);st.append(b*tw+a)
            parts.append(c)
    big=max(map(len,parts))
    for c in parts:
        if len(c)<big*keep:
            for k in c: img[k*4:k*4+4]=bytes(4)
def one(name,w,h,p,box,tw,th,frames=None,col=1,keep=0.0):
    """frames: list of boxes, one scale, col across"""
    bs=[trim(w,h,p,b) for b in (frames or [box])]
    rows=-(-len(bs)//col); img=bytearray(tw*th*4); fw,fh=tw//col,th//rows
    s=max(max((b[2]-b[0])/fw for b in bs),max((b[3]-b[1])/fh for b in bs))
    for i,b in enumerate(bs):
        ow=min(fw,max(1,round((b[2]-b[0])/s))); oh=min(fh,max(1,round((b[3]-b[1])/s)))
        put(img,w,h,p,b,tw,th,(i%col)*fw+(fw-ow)//2,(i//col)*fh+fh-oh,ow,oh,(b[2]-b[0])/ow,(b[3]-b[1])/oh)
    if keep: mine(tw,th,img,keep)
    write_png(path(name),tw,th,img)
def scene(name,n,tw,th,cy=.5,cx=.5):
    w,h,p=load(n); s=min(w/tw,h/th); bw,bh=tw*s,th*s; x0,y0=(w-bw)*cx,(h-bh)*cy
    img=bytearray(tw*th*4); put(img,w,h,p,(x0,y0,w,h),tw,th,0,0,tw,th,s,s,3,0)
    write_png(path(name),tw,th,img)


def undog(n,x0,x1,y0,y1,s0,L,keep=lambda x,y,c:False):
    w,h,p=get(n)
    for y in range(y0,y1):
        row=[bytes(p[(y*w+s0+i)*4:(y*w+s0+i)*4+4]) for i in range(L)]; good=[c for c in row if c[2]>=c[0]-2 and c[2]>190] or [bytes((216,216,248,255))]; row=[c if c in good else good[i%len(good)] for i,c in enumerate(row)]; ph=(y*5)%(2*L)
        for x in range(x0,x1):
            k=(y*w+x)*4
            if keep(x,y,p[k:k+3]): continue
            i=(x1-x+ph)%(2*L) if x<x1-3 else (x1-x)%(2*L); i=i if i<L else 2*L-1-i
            p[k:k+4]=row[i]
    write_png(path(n),w,h,p)


def small_things():
    w,h,p=load(1)
    B="bird_blind hum_stones picnic_terraces trout_pool cedar_knob charcoal_kiln hollowpine_halt sap_camp star_tarn fire_watch last_signal quarry_pool ridge_cutting trestle".split()
    bx=[(92,124,280,324),(384,184,604,316),(676,192,908,320),(988,156,1184,304),(1276,92,1484,332),(1572,156,1776,324),(1852,152,2100,324),(76,424,296,644),(368,472,612,640),(676,424,916,644),(1028,424,1148,644),(1244,460,1484,632),(1548,452,1800,640),(1852,472,2104,628)]
    for n,b in zip(B,bx): one('map_icon_'+n,w,h,p,b,16,16)
    w,h,p=load(2)
    for n,b in zip("beaver_ponds logging_camp scenic_outlook static_tower".split(),[(76,296,480,580),(664,324,984,524),(1156,216,1552,588),(1776,148,2024,564)]): one('map_icon_'+n,w,h,p,b,16,16)
    w,h,p=load(3); p=bytearray(p)
    for i in range(0,len(p),4):
        if min(p[i:i+3])>=222: p[i+3]=0      # the white paper; cream walls are darker in blue
    N=[('map_mark_hut',16,16),('map_mark_lookout',16,16),('map_mark_crossing',16,16),('map_mark_water',16,16),('map_mark_clearing',16,16),('map_tree_pine',10,14),('map_tree_round',10,14),('map_hill',24,14),('map_reeds',12,10),('map_icon_humdrum',24,16)]
    for i,(n,a,b) in enumerate(N):
        x=8+(i%5)*393; y=12+(i//5)*388; one(n,w,h,p,(x+14,y+14,x+372,y+360),a,b)
    w,h,p=load(4)
    one('map_area_skull_lake_south',w,h,p,(44,64,844,824),48,40); one('map_area_river_and_swamp',w,h,p,(932,64,1728,824),48,40)
    w,h,p=load(5)
    for n,b in zip("ferry_winch iron_runners hoist_chain log_pole berry_start".split(),[(20,208,484,564),(464,220,904,540),(936,168,1276,604),(1308,156,1752,604),(1780,124,2128,608)]): one('item_'+n,w,h,p,b,32,32,keep=.1)
    w,h,p=load(6)
    for n,b,a,c in zip(["station","station_two_rooms","station_shipshape","cabin","tower"],[(28,244,376,632),(400,256,896,636),(920,228,1424,632),(1448,280,1808,632),(1836,80,2144,636)],(162,221,159,79,73),(97,97,97,79,112)): one('building_%s_winter'%n,w,h,p,b,a,c)


def park_things():
    w,h,p=load(52)
    L=[('building_siding_repaired',96,80,(4,4,276,284)),('building_patrol_hut_repaired',96,80,(284,8,524,276)),('building_trapper_shack_repaired',80,64,(532,48,788,296)),('building_tower4_repaired',72,112,(796,4,1024,280)),('obj_handcar_shed',96,64,(1032,72,1296,280)),('obj_freight_shed',48,32,(1304,112,1536,272)),('obj_signal_dark',32,48,(36,292,180,548)),('obj_trestle_broken',32,48,(224,320,496,552)),('obj_buffer_stop',32,32,(484,372,768,548)),('obj_load_rails',32,16,(776,368,1048,540)),('obj_load_wheels',32,24,(1064,352,1316,536)),('obj_load_jack',24,32,(1336,296,1512,548)),('obj_ferry_post',26,37,(0,576,232,784)),('obj_ferry_raft',48,32,(236,616,524,788)),('obj_creek_jam',80,32,(536,588,780,768)),('obj_cable_post',26,37,(788,584,1024,788)),('obj_cable_coil',32,16,(1020,612,1256,772)),('obj_water_gate_wheel',32,40,(1264,568,1528,800)),('obj_quarry_derrick',32,64,(4,800,272,1020)),('obj_cave_door',48,48,(284,800,560,1016)),('obj_register_box',16,32,(584,812,736,1016)),('obj_berry_summer',56,36,(744,852,1020,1016)),('obj_peat_cut',16,16,(1032,840,1288,1008))]
    for n,a,b,c in L: one(n,w,h,p,c,a,b,keep=.04)
    w,h,p=load(51); p=bytearray(p); halo(w,h,p)
    for n,a,b,c in [('truss_middle',64,80,(24,96,676,612)),('obj_ruin_column',16,48,(690,24,956,616)),('obj_ruin_arch',64,64,(976,128,1520,604)),('obj_ruin_slab',32,24,(16,716,380,960)),('item_chainsaw',32,32,(400,716,832,960))]: one(n,w,h,p,c,a,b)


def folk():
    w,h,p=load(14)
    one('monster_head',w,h,p,0,128,96,[(16,16,336,364),(344,64,656,364)],2)
    one('sky_whale',w,h,p,0,320,256,[(784,12,1468,212),(784,216,1444,400)],1)
    X=[(20,118),(126,218),(230,322),(334,432)];Y=[(430,558),(574,706),(726,854),(866,1002)]
    one('npc_crow_witch',w,h,p,0,64,128,[(a,c,b,d) for c,d in Y for a,b in X],4)
    X=[(756,864),(866,970),(972,1076),(1078,1182)]
    one('npc_crow_folk_1',w,h,p,0,64,128,[(a,c,b,d) for c,d in Y for a,b in X],4)
    one('portrait_crow_witch',w,h,p,(448,452,740,804),64,64); one('portrait_crow_folk',w,h,p,(1204,444,1512,748),64,64)
    one('obj_crow_lantern',w,h,p,0,32,24,[(1204,804,1356,996),(1364,804,1506,992)],2)
    w,h,p=load(12)
    for n,b in zip("park railway canoe fire moose eye missing moon".split(),[(20,12,380,492),(400,12,756,492),(780,12,1136,492),(1156,12,1520,492),(20,516,380,1008),(400,516,756,1008),(780,516,1136,1008),(1156,516,1520,1008)]): one('poster_'+n,w,h,p,b,32,48)
    w,h,p=load(15)
    one('obj_ufo_crashed',w,h,p,(12,0,316,320),96,64)
    one('ghost_swing',w,h,p,0,64,48,[(396,16,604,320),(644,16,868,320)],2)
    one('npc_cat_witch_row',w,h,p,0,64,32,[(928,96,1112,292),(1140,96,1328,292),(1356,96,1540,292),(1572,96,1766,292)],4)
    one('tiny_hippo',w,h,p,0,96,24,[(12,424,200,560),(216,420,408,560),(424,420,612,560),(632,440,852,560)],4)
    one('ethernaut',w,h,p,0,64,48,[(928,336,1144,580),(1176,340,1340,580)],2)
    one('portrait_ethernaut',w,h,p,(1444,328,1720,584),64,64)
    one('obj_giant_mushroom_1',w,h,p,(36,592,364,864),48,64); one('obj_ghost_pumpkin_1',w,h,p,(432,656,788,860),24,24)
    one('small_ghost',w,h,p,0,32,24,[(868,692,1016,852),(1068,668,1208,848)],2); one('obj_crystal_rock_1',w,h,p,(1304,628,1692,864),16,24)


def scenes():
    A=[('vig_camp_gray',7),('vig_night_gray',8),('vig_camp_rain',9),('vig_camp_snow',10),('vig_pet_hearts',16),('scene_truss_bridge',17),('scene_first_town',18),('vig_magic_cooking',19),('scene_fire_tower_night',20),('vig_birdwatch_winter',21),('vig_walk_friend_winter',22,128,136),('vig_meadow_winter',23),('vig_porch_winter',24),('vig_campfire_winter',25,240,135,.7),('vig_porch_two_winter',26),('vig_pet_walk_winter',27,240,135,.75),('vig_town_green_winter',28),('vig_sketch_winter',29),('vig_lakeshore_winter',30),('vig_stargaze_winter',31),('vig_sit_quietly_winter',32),('vig_eat_takeaway_bench_winter',33),('vig_bird_blind_winter',34),('vig_slow_morning_winter',35,240,135,.6),('vig_gate_campfire_winter',36,163,135),('vig_slow_morning_cat_winter',37,202,135),('vig_pet_play_winter',38),('vig_stretch_winter',39,240,135,.4),('vig_cat_hearts',50)]+[('st_%d'%n,n,202 if n not in(44,45,47,49,40) else (240 if n==40 else 163),135) for n in range(40,50)]
    for a in A:
        n,k=a[:2]; tw,th=(a[2:4] if len(a)>2 else (240,135)); scene(n,k,tw,th,*(a[4:5]))


def mends():
    # constellations: a game pixel is lit if the drawn line crosses it enough, so lines hold
    w,h,p=load(11); N="moose canoe pine lantern bear owl boot whale".split(); q=w//4; hh=h//2
    lit=lambda k:p[k]+p[k+1]>230
    for i,n in enumerate(N):
        X,Y=(i%4)*q,(i//4)*hh
        xs=[];ys=[]
        for y in range(Y+4,Y+hh-4,2):
            for x in range(X+4,X+q-4,2):
                if lit((y*w+x)*4): xs.append(x);ys.append(y)
        x0,x1,y0,y1=min(xs),max(xs)+2,min(ys),max(ys)+2
        s=max((x1-x0)/58,(y1-y0)/42); ox=(64-(x1-x0)/s)/2; oy=(48-(y1-y0)/s)/2
        img=bytearray(bytes((8,8,56,255))*(64*48))
        for ty in range(48):
            for tx in range(64):
                c=Counter();k=0
                for j in range(6):
                    for a in range(6):
                        sx=int(x0+(tx+(a+.5)/6-ox)*s);sy=int(y0+(ty+(j+.5)/6-oy)*s)
                        if X<=sx<X+q and Y<=sy<Y+hh:
                            m=(sy*w+sx)*4
                            if lit(m): k+=1;c[(p[m]&0xF0,p[m+1]&0xF0,p[m+2]&0xF0)]+=1
                if k>=10: img[(ty*64+tx)*4:(ty*64+tx)*4+4]=bytes((*c.most_common(1)[0][0],255))
        write_png(path('stars_'+n),64,48,img)
    # the signal lamp: dark glass
    w,h,p=get('obj_signal_dark')
    for i in range(0,len(p),4):
        if p[i+3] and p[i]>150 and p[i]-p[i+1]>70: v=p[i]//5; p[i:i+3]=bytes((v+8,v+10,v+22))
    write_png(path('obj_signal_dark'),w,h,p)
    w,h,p=get('scene_first_town')
    cream=Counter(bytes(p[(y*w+x)*4:(y*w+x)*4+3]) for y in range(99,112) for x in range(207,229)).most_common(1)[0][0]
    for y in range(102,112):
        for x in range(207,229): p[(y*w+x)*4:(y*w+x)*4+3]=cream
    write_png(path('scene_first_town'),w,h,p)
    # the tunnel's mouth, bricked up with the colours of its own arch
    one('obj_cave_door',*load(52),(284,800,560,1016),48,48,keep=.04)
    w,h,p=get('obj_cave_door')
    for y in range(18,46):
        for x in range(14,33):
            k=(y*w+x)*4
            if p[k+3] and max(p[k:k+3])<64:
                m=(y%3==2) or ((x+(3 if (y//3)%2 else 0))%6==0)
                p[k:k+3]=bytes((104,64,56)) if m else bytes(((168,92,64),(152,82,60),(176,104,76))[(x//6+y//3)%3])
    write_png(path('obj_cave_door'),w,h,p)
    undog('vig_meadow_winter',153,197,74,113,197,8,lambda x,y,c: x<155 and y>=102)
    undog('vig_walk_friend_winter',80,97,75,108,97,7)


def main():
    OUT[0] = sys.argv[1] if len(sys.argv) > 1 else tempfile.mkdtemp()
    os.makedirs(OUT[0], exist_ok=True)
    for part in (small_things, park_things, folk, scenes, mends):
        part()
    if len(sys.argv) == 1:
        for name in GAME:
            shutil.copy(path(name), os.path.join(ROOT, "art", "final", name + ".png"))
        shutil.rmtree(OUT[0])


if __name__ == "__main__":
    main()
