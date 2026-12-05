"""Generate the Rush Mart 24/7 Phase 2 art kit with Python 3 and Pillow.

Run this file directly from any working directory. Pass --verify-only to
validate the deliverables without rewriting them. The Phase 1 drawing
primitives and preview sprites are read-only inputs.
"""
import argparse
import random
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
sys.dont_write_bytecode = True
from generate_art import (Art, CREAM, DARK, INK, MINT, WOOD, STEEL, star, glass,
                          grad, packet, can, coffee_maker)

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets_v2"
TOOLS = ROOT / "tools"
CORAL, GOLD, ORANGE = "#FF4D6D", "#FFB800", "#FF7A00"
WALNUT = ("#efbb8c", grad("#ac6e56", "#80515a"), grad("#90595a", "#5e3f50"))
TEAL = (grad("#74d7b9", "#489e93"), grad("#387d7c", "#2a4f61"), grad("#31696b", "#293b55"))
N = 480
LANCZOS = Image.Resampling.LANCZOS


def floor(a, kind):
    p = a.iso
    a.glow(540,a.origin[1]+323,529,222,"#180f2b",112)
    a.block(0,0,-21,N,N,21,("#e0bb98",grad("#b9806f","#714d60"),grad("#966a69","#523d54")),INK,4)
    even,odd,joint={
        "street": (("#b2a8aa","#bbb0aa","#c3b4ab"),("#a59ba5","#afa2a7"),"#917f8d"),
        "starter": (("#dbb08a","#d3a781","#d8a780"),("#c89676","#cc9b77"),"#a87868"),
        "upgraded": (("#fff0ce","#ffe6c6","#fff1d8"),("#e6a886","#efb796"),"#d09b84"),
        "cafe": (("#deaa78","#e5b683","#d7a075"),("#cd946c","#d5a076"),"#ab765e"),
        "backroom": (("#aaa4a6","#b5aeb0","#bbb1af"),("#9d99a5","#a9a1a6"),"#817986"),
    }[kind]
    rng=random.Random(247)
    wood=kind in ("starter","cafe")
    dv,du=(30,120) if wood else (48,48)
    for v in range(0,N,dv):
        bounds=[0]+list(range(du-(du//2 if wood and v//dv%2 else 0),N,du))+[N]
        for i,(u,end) in enumerate(zip(bounds,bounds[1:])):
            patch=kind=="starter" and (u,v) in ((360,180),(120,360),(0,450))
            c="#b58a72" if patch else rng.choice(odd if (i+v//dv)%2 else even)
            a.poly([p(u,v),p(end,v),p(end,v+dv),p(u,v+dv)],c,joint,1.4)
            a.line([p(u+4,v+dv-3),p(end-3,v+dv-3)],even[-1],1.15)
            for _ in range(3):
                x,y=rng.uniform(u+6,end-16),rng.uniform(v+5,v+dv-5)
                a.line([p(x,y),p(x+rng.uniform(3,14 if wood else 6),y)],joint,.8)
            if wood:
                for q in (u+6,end-7):
                    x,y=p(q,v+7)
                    a.oval(x,y,1.4,.9,joint,None)
            if patch:
                a.line([p(u+13,v+8),p(u+32,v+12),p(u+40,v+21),p(u+55,v+24)],"#8f6157",1.35)
    a.line([p(0,N),p(N,N),p(N,0)],even[-1],3)
    a.line([p(0,N,-12),p(N,N,-12),p(N,0,-12)],"#c19487",2)


def windows(a,w,h,old=False):
    a.box(-9,-8,w+18,h+21,6,grad("#efbc92","#945b5c"),INK,3.5)
    n=2 if w<240 else 3
    for j in range(n):
        x,ww=j*w/n,w/n
        glass(a,x,0,ww,h,old)
        a.box(x+4,h-35,ww-8,30,1,"#48778c",None)
        for k in range(4):
            xx=x+6+k*(ww-12)/4
            hh=7+(17*k+11*j)%23
            a.box(xx,h-6-hh,(ww-13)/4-1,hh,1,"#35566f",None)
            if k%2==0:
                a.box(xx+3,h-hh,3,3,1,"#ffcf8a",None)
                a.box(xx+3,h-hh+7,2,2,1,"#9ce0cd",None)
        a.line([(x+4,5),(x+ww-5,5)],"#c7f4ee",1.8)
        if old: a.line([(x+5,h-18),(x+ww-4,h-18)],"#c9d7ce",2.8)
    a.box(-13,h+6,w+26,12,3,grad("#fed2a5","#b87a6a"),INK,2.3)


def pendant(a,x,y,drop=40,paper=False):
    a.glow(x,y+drop+27,89,106,"#ffbd6a",117)
    a.line([(x,y),(x,y+drop)],"#503643",3)
    y+=drop
    if paper:
        a.oval(x,y+15,23,27,grad("#ffc179","#ee635c"),INK,3)
        for xx in (-13,-6,6,13):
            a.path(f"M {x+xx*.55} {y-10} Q {x+xx*1.6} {y+15} {x+xx*.55} {y+40}",
                   None,"#f7ad77",1.6)
        for yy in (y-12,y+38):
            a.box(x-12,yy,24,6,3,"#653c50",INK,1.6)
        a.line([(x,y+44),(x,y+55)],"#ff9e70",2.8)
        a.oval(x,y+13,5,12,"#ffd082",None)
    else:
        a.path(f"M {x-24} {y+17} Q {x-17} {y-6} {x} {y-6} Q {x+17} {y-6} {x+24} {y+17} Z",
               grad("#c68e79","#744659"),INK,2.8)
        a.oval(x,y+18,22,6,grad("#ffed9d","#ed9e5e"),INK,1.9)
        a.oval(x,y+19,11,4,"#fff2c4",None)
        a.line([(x-16,y+8),(x-6,y-1)],"#ffd19b",2)


def placard(a,title,subtitle,w=200,accent="#a7ffdb",neon=False):
    a.box(0,0,w,54,7,grad("#4b3c58","#292539"),INK,3.3)
    a.box(6,6,w-12,42,4,None,"#467d79" if neon else "#916776",1.5)
    a.letter(14,7,title,24,accent,glow=neon)
    a.letter(17,34,subtitle,9,CREAM,edge=0)


def mat(a,w,h,color,accent):
    a.box(0,0,w,h,7,grad(color,"#413f55"),INK,2)
    a.box(7,6,w-14,h-12,4,None,accent,1.4)
    for y in range(13,h-10,8):
        a.line([(12,y),(w-12,y)],color,1)
    for x in (w/2-12,w/2+6):
        a.line([(x-4,h/2+6),(x+3,h/2-5),(x+10,h/2+6)],accent,2)


def notice(a,w,h,count):
    a.box(0,0,w,h,6,grad("#c18b62","#976153"),INK,3)
    a.box(7,7,w-14,h-14,3,grad("#d9a47a","#ad765e"),"#855752",2)
    cols=min(count,4)
    step=(w-28)/cols
    for j in range(count):
        x,y=13+(j%cols)*step,15+(j//cols)*(h/2-1)+(j*7)%8
        pw,ph=min(49,step-6),min(44,h-24)
        a.box(x,y,pw,ph,2,("#ffe0ac","#f6a997","#c9e2b6","#c5dee1")[j%4],"#8e5e59",1)
        a.oval(x+pw/2,y+3,2,2,("#ba5862","#2c937e")[j%2],None)
        for k in range(3): a.line([(x+4,y+12+5*k),(x+pw-6-k,y+12+5*k)],"#a17c73",1)


def menu(a):
    a.box(0,0,180,78,5,grad("#5b414c","#392e40"),"#f0b68a",3)
    for j,(title,col) in enumerate((("BROTH","#ff9d8b"),("COFFEE","#9be0b8"),("BUNS","#ffcf80"))):
        a.letter(11,9+20*j,title,13,col)
        a.line([(83,20+20*j),(140,20+20*j)],"#af8590",1)
        a.oval(154,19+20*j,3,2,col,None)


def hazard(a,w,h,x=0,y=0):
    a.box(x,y,w,h,0,"#594f60",INK,1.6)
    rise=min(19,h)
    for j in range(2,int(w-rise-13),24):
        a.poly([(x+j+rise,y+2),(x+j+rise+10,y+2),(x+j+10,y+h-2),(x+j,y+h-2)],"#f0b95d",None)


def shutter(a):
    a.box(-13,-8,306,215,4,grad("#b0a8b4","#605d73"),INK,3.4)
    a.box(0,2,280,197,2,grad("#a8aeb9","#626b7f"),INK,3)
    for y in range(10,184,12):
        a.line([(2,y),(278,y)],"#53586e",2)
        a.line([(3,y+3),(277,y+3)],"#c0c2c7",1.4)
    a.box(110,159,61,14,2,"#5c576b",INK,1.5)
    a.line([(123,165),(159,165)],"#cdd7dc",2.5)
    hazard(a,278,13,2,184)


def room(kind):
    main=kind in ("starter","upgraded")
    height=1000 if main else 900
    a=Art((1080,height),(1080,height))
    a.origin=(540,height-548)
    p=a.iso
    floor(a,kind)
    if kind=="street":
        storefront(a)
        return a
    h=316 if main else 276
    left,right,trim,rim={
        "starter": (("#e9b795","#bc8d7f"),("#d1a38a","#a77373"),"#936965","#c68d77"),
        "upgraded": (("#ffca9f","#d99b87"),("#efb08b","#bd7777"),"#a36068","#ed9e82"),
        "cafe": (("#e4aa7f","#ae715f"),("#d09370","#99595b"),"#885154","#d38d70"),
        "backroom": (("#c5bec1","#a095a1"),("#afacb8","#878496"),"#686980","#9c9cae"),
    }[kind]
    for face,u,v,color,edge in (
        ("left_wall",0,N,left,(p(0,N,h),p(0,0,h),p(0,0),p(0,N))),
        ("front",0,0,right,(p(0,0,h),p(N,0,h),p(N,0),p(0,0))),
    ):
        a.poly(edge,color,INK,4)
        def finish_wall():
            a.box(2,h-77,N-4,75,0,grad(trim,"#675061"),None)
            a.box(2,h-82,N-4,7,0,grad(rim,trim),INK,1.4)
            a.box(2,h-17,N-4,16,0,grad(rim,trim),INK,1.4)
            for x in range(24,N,24 if kind=="cafe" else 48):
                a.line([(x,h-72),(x,h-18)],trim,2)
                a.line([(x+2,h-72),(x+2,h-19)],rim,1)
                if kind=="cafe":
                    a.line([(x,4),(x,h-83)],"#9f645c",1.8)
                    a.line([(x+2,4),(x+2,h-83)],"#e9a477",1.2)
            if kind=="backroom":
                for y in (70,141,199):
                    a.line([(3,y),(477,y)],"#93919d",1.5)
                    for x in range(28+(y%3)*28,N,86):
                        a.line([(x,y-58),(x,y)],"#9a96a4",1)
                        a.oval(x+8,y-7,1.4,1.1,"#776f83",None)
        a.face(face,u,v,h,finish_wall)
    a.poly([p(0,N,h),p(-12,N,h+5),p(-12,-12,h+5),p(N,-12,h+5),p(N,0,h),p(0,0,h)],
           grad(rim,trim),INK,3.2)
    a.line([p(0,N,h),p(0,0,h),p(N,0,h)],"#e0d9dd" if kind=="backroom" else "#ffe2ae",2.4)
    if main:
        new=kind=="upgraded"
        a.face("left_wall",0,423,h-67,lambda:windows(a,300 if new else 248,136,not new))
        a.face("front",165,0,h-64,lambda:windows(a,257 if new else 218,134,not new))
        a.face("front",24,0,h-88,lambda:placard(a,"24/7","OPEN DAILY",118,"#a7ffdb" if new else "#f1c390",new))
        if new:
            for plane,u,v in (("front",0,0),("left_wall",0,N)):
                a.face(plane,u,v,73,lambda:a.line([(14,55),(466,55)],MINT,3))
            for u,v in ((0,385),(0,131),(127,0),(390,0)):
                pendant(a,*p(u,v,h-6),62)
            for u,v,r in ((90,360,13),(295,300,10),(389,155,8),(230,420,7)):
                star(a,*p(u,v),r,"#fff9eb")
        else:
            pendant(a,*p(0,238,h-8))
            a.face("front",43,0,151,lambda:notice(a,68,68,1))
        a.face("top",118,398,1,lambda:mat(a,174,64,"#4f958a" if new else "#80756c",
                                            "#b2dfba" if new else "#c6ae99"))
    elif kind=="cafe":
        a.face("left_wall",0,437,h-49,lambda:windows(a,231,122))
        for v in (216,300,405): a.block(7,v,10,18,16,37,WALNUT)
        a.block(0,202,47,34,245,12,WALNUT)
        for v in (207,287,367):
            a.block(1,v,59,32,75,6,(grad("#a2ccb0","#679e90"),"#538375","#4e6768"),sw=1.7)
            a.line([p(3,v+73,65),p(30,v+73,65),p(30,v+3,65)],"#bfdbc0",1.5)
        a.face("front",75,0,h-59,lambda:placard(a,"RAMEN + COFFEE","HOT BOWLS  /  SLOW SIPS",270,"#ffd180"))
        a.face("front",185,0,h-127,lambda:menu(a))
        for u,v in ((0,412),(0,116),(92,0),(405,0)):
            pendant(a,*p(u,v,h-6),30,True)
        a.face("top",187,364,1,lambda:mat(a,184,81,"#805367","#d9a887"))
    else:
        a.face("left_wall",0,400,h-80,lambda:notice(a,280,134,8))
        a.face("front",104,0,204,lambda:shutter(a))
        a.face("front",124,0,h-14,lambda:placard(a,"DELIVERY DOCK","RECEIVING  /  BAY 01",263,"#ffcf80"))
        a.face("top",96,5,1,lambda:hazard(a,302,34))
        a.face("top",101,56,1,lambda:a.box(0,0,286,123,0,None,"#f3c477",3))
        pendant(a,*p(0,356,h-7),28)
        pendant(a,*p(409,0,h-7),22)
    return a


def store_glass(a):
    for x,w in ((3,109),(338,108)):
        m,n,q,r,j,k=a.mat
        a.in_plane((m,n,q,r,j+x*m+3*q,k+x*n+3*r),lambda:windows(a,w,100))
        a.box(x-5,116,w+10,13,3,grad("#eca481","#ad7076"),INK,2)
    a.box(126,-24,200,158,5,grad("#75627b","#493c58"),INK,3.4)
    for x in (133,225):
        glass(a,x,-16,92,146)
        for y in (91,98): a.line([(x+7,y),(x+85,y)],"#dbeee3",1.8)
        a.box(x+(78 if x==133 else 7),66,5,25,2,"#e2eee8","#535672",1.4)
    a.box(211,-23,31,8,3,"#3d425b",None)
    a.oval(225,-19,2.6,1.7,MINT,None)
    a.box(137,128,175,6,2,"#c8b3ba",INK,1.5)


def street_sign(a):
    a.box(0,0,422,62,9,grad("#49445f","#252337"),INK,4)
    a.box(8,7,406,48,6,None,"#498985",2.1)
    a.letter(24,7,"RUSH",40,"#ff9caf","#b13d6e",1.4,glow=True)
    a.letter(140,7,"MART",40,"#93ffcf","#287d78",1.4,glow=True)
    a.letter(283,12,"24/7",32,"#ffd681","#9d5345",1.4,glow=True)
    a.line([(15,51),(405,51)],MINT,2.4)
    a.line([(16,46),(118,46)],CORAL,1.5)
    a.line([(302,46),(362,46)],GOLD,1.6)
    a.line([(374,46),(402,46)],ORANGE,1.6)


def storefront(a):
    p=a.iso
    a.poly([p(0,451),p(N,451),p(N,N),p(0,N)],grad("#655d73","#514859"),INK,2)
    a.block(0,437,0,N,14,5,("#d1b4a7","#a58789","#7f6f82"),INK,1.7)
    for u in range(18,459,56): a.line([p(u,462),p(u+20,462)],"#d9b386",2.2)
    w,d,h=477,166,254
    a.block(0,0,0,w,d,h,(grad("#786a80","#54465e"),grad("#ac7a75","#7d5368"),
                          grad("#684e66","#4b3e58")),INK,4)
    a.block(-6,-5,h,w+12,d+10,18,(grad("#9d8291","#6a5c77"),"#805f75","#594963"),INK,3)
    a.face("top",9,12,h+19,lambda:a.box(0,0,458,139,5,None,"#ad8c96",2))
    a.block(310,28,h+20,92,48,20,DARK,sw=2.5)
    def vents():
        for y in range(6,42,6): a.line([(5,y),(75,y)],"#a398ad",1.4)
    a.face("top",318,31,h+41,vents)
    a.face("front",0,d,h,lambda:a.box(2,53,471,199,2,grad("#e7a282","#9f6972"),INK,2))
    a.face("front",12,d,135,lambda:store_glass(a))
    a.block(-3,d-3,171,483,21,13,(grad("#cd7892","#784d74"),"#e08485","#70495c"),INK,2.6)
    a.face("front",25,d+7,249,lambda:street_sign(a))
    a.face("side",477,8,h-35,lambda:notice(a,79,83,2))
    a.face("top",156,172,1,lambda:mat(a,167,56,"#4a958b","#b2dfba"))
    for x,y in (p(138,201),p(379,201)): a.glow(x,y+14,89,39,"#55f3c4",64)
    bench(a,324,353)
    x,y=p(58,356)
    a.glow(x+23,y,65,26,"#ffb95b",116)
    a.oval(x,y,17,8,grad("#9c8592","#5e4c66"),INK,2.5)
    a.box(x-5,y-164,10,163,3,grad("#79667e","#41374d"),INK,2.5)
    a.path(f"M {x} {y-160} Q {x} {y-204} {x+24} {y-207} Q {x+49} {y-210} {x+50} {y-183}",None,INK,6)
    a.line([(x-1,y-147),(x-1,y-17)],"#a6919c",1.8)
    a.glow(x+50,y-174,53,61,"#ffc975",136)
    a.path(f"M {x+32} {y-176} Q {x+36} {y-195} {x+50} {y-195} Q {x+63} {y-195} {x+69} {y-176} Z",
           grad("#a58a94","#55445d"),INK,2.7)
    a.oval(x+50,y-176,18,5,"#ffe8a2",INK,1.7)


def prop(size,w,d,pad=31):
    # Keep one unit scale across props, with enough border for filtering.
    vw,vh=[n*.625 for n in size]
    a=Art(size,(vw,vh))
    a.anchor=(vw/2,vh-max(pad,(w+d)/4+15))
    a.origin=(a.anchor[0]-(w-d)/2,a.anchor[1]-(w+d)/4)
    a.shadow(*a.anchor,(w+d)*.54,max(13,(w+d)*.26))
    return a


def bench(a,u,v):
    w,d=119,39
    for x in (u+10,u+103):
        for y in (v+4,v+32):
            a.block(x,y,0,6,6,33,DARK,sw=1.6)
        a.block(x,v+4,28,6,6,43,DARK,sw=1.7)
    for y in (v,v+13,v+26): a.block(u,y,31,w,12,5,WOOD,sw=1.6)
    for z in (50,65): a.block(u,v+2,z,w,7,11,WOOD,sw=1.9)
    for x in (u+11,u+105):
        a.block(x-1,v+3,44,5,27,5,DARK,sw=1.5)
    a.face("front",u,v+9,76,lambda:a.line([(4,3),(115,3)],"#f9d198",1.1))


def street_bench():
    a=prop((384,320),119,39)
    bench(a,0,0)
    return a


def vending():
    w,d=91,50
    a=prop((352,448),w,d)
    colors=(grad("#82dcc1","#4f9fa1"),grad("#559f9f","#3e566c"),grad("#478184","#3e4a63"))
    a.block(0,0,0,w,d,148,colors,sw=2.8)
    a.block(-2,-2,145,w+4,d+4,9,TEAL)
    def front():
        a.box(5,6,81,17,4,grad("#333d57","#22283d"),INK,1.8)
        a.letter(12,6,"COLD DRINKS",11,"#b9ffdc",glow=True)
        a.box(7,27,55,71,3,grad("#33425a","#77b7c3"),INK,2.1)
        for row in range(3):
            for j in range(4): can(a,10+j*12,30+row*22,9,15+(j+row)%3,j+row*2,j%2)
            a.box(8,48+row*22,53,3,0,"#cbebdf",None)
        a.poly([(10,29),(29,29),(11,52)],"#a7e0e6",None)
        a.line([(10,77),(39,29)],"#c3f1e9",1)
        a.box(67,33,15,32,3,DARK[1],INK,1.5)
        a.box(70,38,9,5,1,MINT,None)
        for y in (50,56):
            for x in (72,77): a.oval(x,y,1.25,1.25,"#f0b179",None)
        a.box(17,110,56,23,4,grad("#30314b","#53445e"),INK,1.8)
        a.box(24,117,38,5,2,"#a0d1b7",None)
        a.line([(7,140),(84,140)],MINT,2)
    a.face("front",0,d,148,front)
    def side():
        a.box(7,22,36,102,5,grad("#4b9691","#385c71"),"#367273",1.5)
        a.oval(25,62,13,15,"#77c9ad",None)
        star(a,25,62,11,"#ddffe3")
        for y in range(103,135,5): a.line([(12,y),(39,y)],"#335266",1.3)
    a.face("side",w,0,148,side)
    return a


def plant():
    a=prop((288,352),45,42)
    x,y=a.anchor
    a.path(f"M {x-26} {y-31} L {x+26} {y-31} L {x+17} {y-3} Q {x} {y+8} {x-18} {y-3} Z",
           grad("#eeaa80","#a1575b"),INK,2.7)
    a.path(f"M {x-21} {y-22} Q {x} {y-11} {x+21} {y-22}",None,"#fbc398",2)
    a.oval(x,y-32,27,13,grad("#ffc18b","#a7665e"),INK,2.4)
    a.oval(x,y-33,21,8,"#624652",None)
    for dx,dy,w,c in ((-31,-33,13,"#4ca97e"),(23,-49,15,"#5ebc84"),(-20,-66,15,"#54ba83"),
                      (18,-80,13,"#51a583"),(-4,-71,12,"#7bd494"),(34,-23,13,"#63c88b"),
                      (-30,-13,12,"#63b286"),(10,-43,12,"#91dc97")):
        leaf(a,x,y-33,dx,dy,w,c)
    return a


def leaf(a,x,y,dx,dy,w,c):
    mx,my=x+dx*.58,y+dy*.55
    a.path(f"M {x} {y} Q {mx-w} {my} {x+dx} {y+dy} Q {mx+w} {my-12} {x} {y} Z",
           grad("#a1e2a0",c), "#305f59",1.8)
    a.path(f"M {x+dx*.23} {y+dy*.24} Q {mx+3} {my-2} {x+dx*.84} {y+dy*.86}",None,"#b5e5a3",1)


def cat():
    a=Art((320,256),(160,128)); a.anchor=(80,101)
    a.shadow(79,100,58,18)
    a.path("M 54 89 C 24 94 11 78 20 65 C 26 56 32 65 28 70 C 23 78 42 84 50 78 Z",
           grad("#f7bf85","#c77759"),INK,2.7)
    a.oval(76,77,37,23,grad("#ffcf91","#ca7b61"),INK,2.6)
    a.path("M 49 73 Q 53 62 70 61 Q 59 67 59 76",None,"#a96757",2)
    a.path("M 54 81 Q 57 72 66 71",None,"#a96757",2)
    a.oval(76,95,17,7,grad("#ffe5b7","#dca67e"),INK,1.8)
    a.oval(107,93,18,8,grad("#ffe5b7","#dca67e"),INK,1.8)
    a.path("M 84 62 L 80 40 Q 81 36 99 46 Q 105 42 116 46 Q 132 30 134 38 L 133 61 Q 144 82 123 90 Q 99 95 85 80 Q 79 72 84 62 Z",
           grad("#ffda9b","#df966c"),INK,2.6)
    a.poly([(85,43),(94,51),(87,55)],"#ec9a92",None)
    a.poly([(122,49),(131,40),(129,56)],"#ec9a92",None)
    a.path("M 92 67 Q 98 73 103 67",None,INK,2)
    a.path("M 119 66 Q 124 71 128 65",None,INK,2)
    a.oval(111,75,15,8,"#ffe8c2",None)
    a.path("M 107 72 Q 111 70 116 72 L 111 76 Z","#a5595e",None)
    a.path("M 111 76 Q 109 80 106 77",None,INK,1)
    for x,y in ((103,49),(109,47),(115,47)): a.line([(x,y),(x+1,y+8)],"#b5725f",1.8)
    return a


def rack():
    w,d=122,48
    a=prop((416,416),w,d)
    a.block(0,2,7,w,9,108,grad_wood("#c49677","#946d65"),sw=2.2)
    for z in (10,45,79): a.block(0,1,z,w,d,6,WALNUT,sw=2)
    for z,row in ((81,0),(47,1),(12,2)):
        def goods():
            for j,x in enumerate((9,32,57,81,104)):
                if (j+row*2)%4 != 3:
                    packet(a,x,2+(j%2)*2,13,18+(j%2)*3,j+row*2,row==1)
            a.box(1,23,120,6,1,grad("#e6b58a","#b57e68"),INK,1.3)
            for x in (20,57,85): a.box(x,25,9,2,0,"#f3dcad",None)
        a.face("front",0,d+1,z+26,goods)
    for x in (0,w-6):
        for y in (2,d+1): a.block(x,y,0,6,5,116,WOOD,sw=1.7)
    a.block(0,1,113,w,d+4,7,WALNUT)
    a.face("front",0,d+5,120,lambda:a.line([(5,3),(117,3)],"#e5b085",1))
    return a


def grad_wood(a,b):
    return (grad("#e4b992",a),grad(a,b),grad(b,"#75535e"))


def cabinet(a,w,d,h,colors=WOOD,name=None):
    a.block(4,3,0,w-8,d-6,7,DARK,sw=1.8)
    a.block(0,0,7,w,d,h-7,colors)
    def panels():
        n=3 if w>135 else 2
        for j in range(n):
            x,pw=j*w/n+5,w/n-10
            a.box(x,9,pw,h-22,3,grad("#db9c77","#a26962"),"#76535b",1.4)
            a.box(x+3,12,pw-6,h-28,2,None,"#ecc197",1)
            a.line([(x+pw*.36,16),(x+pw*.64,16)],"#68465a",2)
        if name: a.letter(9,h-16,name,8,"#f5c987")
    a.face("front",0,d,h,panels)
    a.block(-3,-3,h,w+6,d+6,7,(grad("#ffe6b4","#dba575"),"#d3a080","#a87568"),sw=2.4)
    a.face("front",-2,d+3,h+7,lambda:a.line([(4,2),(w,2)],"#ffe5b0",1.3))


def register():
    a=prop((384,352),106,52)
    cabinet(a,106,52,54,WALNUT)
    a.block(45,11,61,44,32,11,(STEEL[0],DARK[1],DARK[2]),sw=1.9)
    a.block(51,11,72,33,13,17,STEEL,sw=1.9)
    a.face("front",51,24,89,lambda:a.box(3,2,27,9,2,grad("#256058","#27826e"),INK,1.2))
    a.face("front",51,24,89,lambda:a.letter(8,2,"24/7",6,"#c0ffd4",edge=0))
    def keys():
        for y in range(5,16,4):
            for x in range(4,38,6): a.box(x,y,4,2,0,"#aaa8bb",None)
    a.face("top",47,26,73,keys)
    a.face("top",9,19,62,lambda:a.box(0,0,22,18,2,grad("#8fb5a2","#547f78"),INK,1.2))
    return a


def cafe_stool():
    a=prop((256,288),48,39)
    for x,y in ((5,4),(37,4),(5,30),(37,30)):
        a.block(x,y,0,6,6,35,WALNUT,sw=1.5)
    a.block(6,31,14,33,5,4,DARK,sw=1.5)
    a.block(40,4,14,5,29,4,DARK,sw=1.5)
    x,y=a.iso(24,19,37)
    a.oval(x,y+3,31,16,grad("#c25661","#814653"),INK,2.4)
    a.oval(x,y-1,31,14,grad("#ffc28e","#df7269"),INK,2)
    a.path(f"M {x-23} {y-2} Q {x-16} {y-12} {x+5} {y-10}",None,"#ffe1ad",1.6)
    return a


def ramen_table():
    w,d=137,62
    a=prop((448,384),w,d)
    for x,y in ((7,4),(123,4),(7,48),(123,48)):
        a.block(x,y,0,7,8,68,WALNUT,sw=1.9)
    a.block(7,48,18,122,5,6,WALNUT,sw=1.8)
    a.block(0,0,60,w,d,9,WALNUT,sw=2)
    a.block(-3,-3,69,w+6,d+6,7,WOOD,sw=2.6)
    def top():
        a.box(5,6,127,49,4,None,"#ffe0a5",1.7)
        for x in (14,77):
            a.box(x,14,44,33,2,grad("#bb635f","#a34e57"),"#8b4b55",1)
            a.box(x+3,17,38,27,1,None,"#e99f79",1)
            for y in (22,39): a.line([(x+5,y),(x+38,y)],"#d6826b",1)
        a.box(60,5,13,13,2,grad("#e9d0b7","#b48877"),INK,1.2)
        a.oval(66,10,3,3,"#a05356",None)
    a.face("top",0,0,77,top)
    return a


def cup(a,x,y,s=1):
    def paint():
        a.path("M 2 4 L 22 4 L 19 26 Q 13 31 6 26 Z",grad("#ffe4aa","#bd896b"),INK,1.8)
        a.box(1,1,22,6,2,"#e8f3d8",INK,1.5)
        a.box(5,13,14,8,2,grad("#c88964","#975d53"),None)
    a.place(x,y,paint,s)


def coffee_bar():
    w,d=165,67
    a=prop((512,448),w,d,pad=75)
    cabinet(a,w,d,61)
    coffee_maker(a,12,20,68)
    a.block(78,9,68,78,43,8,WALNUT,sw=1.8)
    for u,v in ((86,25),(109,25),(131,25)):
        x,y=a.iso(u,v,99)
        cup(a,x,y,.74)
    a.face("front",12,d+3,62,lambda:placard(a,"COFFEE","FRESHLY BREWED",113,"#ffda98"))
    return a


def water():
    w,d=75,56
    a=prop((320,416),w,d)
    a.block(0,0,0,w,d,64,TEAL)
    a.block(-2,-2,64,w+4,d+4,8,STEEL)
    a.block(13,9,72,49,38,65,STEEL,sw=2)
    def controls():
        a.box(3,4,43,18,3,grad("#536584","#323851"),INK,1.5)
        a.letter(7,5,"HOT",10,"#fff0b6",edge=0)
        a.oval(37,11,2,2,CORAL,None)
        a.box(6,25,37,34,3,"#424057",INK,1.3)
        a.box(16,27,15,9,2,"#afb8c8",INK,1.4)
        a.box(21,36,5,9,1,"#cdd6dc",INK,1)
        a.line([(11,55),(38,55)],"#90a2b0",2)
    a.face("front",13,47,137,controls)
    def decal():
        a.box(7,8,61,34,4,grad("#395461","#2c384c"),INK,1.6)
        a.letter(12,11,"WATER",15,"#b7f5d4",edge=0)
        a.letter(14,28,"HOT ONLY",7,"#ffd092",edge=0)
        a.line([(13,38),(61,38)],MINT,1.4)
    a.face("front",0,d,61,decal)
    x,y=a.iso(31,48,97)
    cup(a,x,y,.64)
    return a


def carton(a,u,v,z,w,d,h,color=WALNUT,label=True):
    a.block(u,v,z,w,d,h,color,sw=2)
    a.face("top",u,v,z+h,lambda:a.box(w*.44,0,w*.14,d,0,grad("#f8c28a","#cc905c"),None))
    def front():
        a.box(w*.44,1,w*.14,h*.38,0,"#e9ab76",None)
        if label and w>25:
            a.box(4,h*.50,min(21,w*.42),h*.32,1,"#ffe2ac",None)
            for x in (7,9,11,14,17): a.line([(x,h*.56),(x,h*.75)],"#805a58",.7)
        a.line([(3,h-4),(w-4,h-4)],"#704b55",1)
    a.face("front",u,v+d,z+h,front)


def pallet():
    w,d=132,87
    a=prop((512,384),w,d)
    for y in (3,40,77): a.block(1,y,0,w,8,10,WALNUT,sw=1.8)
    for x in range(0,132,22): a.block(x,0,10,20,d,6,WOOD,sw=1.8)
    carton(a,10,5,16,50,48,40)
    carton(a,64,8,16,62,71,31)
    carton(a,11,7,56,42,37,22)
    carton(a,12,55,16,46,27,21)
    a.face("front",64,79,47,lambda:a.oval(52,22,4,4,MINT,None))
    return a


def crates():
    w,d=104,67
    a=prop((416,384),w,d)
    for u,v,z,c in ((0,1,0,TEAL),(14,3,31,TEAL),(59,26,0,WALNUT)):
        a.block(u,v,z,45,41,29,c,sw=2)
        for y in (8,17):
            a.face("front",u,v+41,z+29,lambda:a.box(5,y,35,3,1,"#394957",None))
        for x in (4,37):
            a.face("front",u,v+41,z+29,lambda:a.line([(x,5),(x,25)],"#9aab9a",1))
        a.face("top",u,v,z+29,lambda:a.box(5,5,35,31,2,grad("#5b6172","#364353"),None))
        for x in (8,20,32): a.face("top",u+x,v+9,z+29,lambda:a.box(0,0,7,23,2,"#c9ab7e",None))
    return a


def desk():
    w,d=147,61
    a=prop((448,416),w,d)
    cabinet(a,w,d,61,WALNUT)
    a.block(12,8,68,57,18,37,DARK,sw=2.1)
    def monitor():
        a.box(5,4,47,25,4,grad("#32635e","#1e3d4b"),"#8bc3a9",1.3)
        a.letter(9,6,"STOCK",9,"#caf5bd",edge=0)
        for y,w in ((18,22),(22,31)): a.line([(10,y),(10+w,y)],"#78d5ae",1)
    a.face("front",12,26,105,monitor)
    a.face("top",18,36,69,lambda:a.box(0,0,44,17,3,grad("#bbb8c5","#797891"),INK,1.6))
    def paper():
        a.box(1,1,37,26,2,"#fbe0b4","#9e7169",1)
        for y in (7,12,17,21): a.line([(6,y),(27,y)],"#bc9387",.8)
        a.line([(40,5),(39,25)],CORAL,2)
    a.face("top",76,20,69,paper)
    x,y=a.iso(122,14,91)
    cup(a,x,y,.8)
    return a


def character(kind):
    a=Art((384,448),(192,224))
    seated=kind.startswith("customer")
    a.anchor=(97,200)
    skin,shadow,hair,deep,shirt,hem=[
        ("#e6a77d","#b66f62","#74474d","#402c42","#ffd99b","#c4836a"),
        ("#f4c59d","#d38a68","#574458","#30283e","#8cced7","#4293a4"),
        ("#cc9271","#925c53","#52445b","#352c41","#69dcb2","#299887"),
        ("#ffd2ad","#de9678","#a65f50","#5e3b46","#ffa5a0","#cc656f"),
        ("#aa705d","#81484e","#66506a","#362b42","#c3b5f3","#8f79b8"),
    ][("staff_barista","staff_restocker","staff_greeter","customer_seated_1","customer_seated_2").index(kind)]
    sk,hr,cl=grad(skin,shadow),grad(hair,deep),grad(shirt,hem)
    a.shadow(100,201,48,14)
    if kind=="staff_barista":
        a.path("M 47 70 Q 40 52 51 44 Q 53 28 70 31 Q 83 21 88 41 L 70 85 Z",hr,INK,2.7)
    if kind=="customer_seated_2":
        for x,y in ((54,53),(53,66),(138,58),(139,74),(132,92)):
            a.oval(x,y,15,18,hr,INK,2.4)
    if seated:
        for x,y in ((104,173),(77,180)):
            a.path(f"M {x-9} {y-25} Q {x+21} {y-28} {x+26} {y-15} L {x+24} {y+11} Q {x+17} {y+18} {x+9} {y+10} L {x+6} {y-7} L {x-11} {y-8} Z",
                   grad("#7f829e","#504861"),INK,2.7)
            a.oval(x+20,y+13,14,7,grad("#af8785","#5a475f"),INK,2)
            a.line([(x+12,y+15),(x+27,y+16)],"#f1baa1",1.3)
    else:
        for x,y in ((105,0),(76,4)):
            a.path(f"M {x-8} 150 L {x+17} 154 L {x+15} {190+y} Q {x+4} {196+y} {x-1} {189+y} Z",
                   grad("#677993","#414359"),INK,2.5)
            a.oval(x+10,196+y,15,8,grad("#93787c","#4f3f54"),INK,2.2)
            a.line([(x+2,198+y),(x+19,199+y)],"#f3ba9a",1.35)
    a.path("M 113 115 Q 130 112 140 128 L 145 144 Q 142 157 132 155 L 118 144 Z",sk,INK,2.4)
    a.path("M 112 112 Q 131 113 139 130 L 143 137 Q 135 146 125 143 L 115 137 Z",cl,INK,2.5)
    a.path("M 77 112 Q 90 103 113 109 Q 128 116 128 139 L 127 160 Q 104 175 71 160 L 70 139 Q 68 122 77 112 Z",cl,INK,2.9)
    a.path("M 84 102 L 84 116 Q 96 127 109 115 L 108 102 Z",sk,INK,1.8)
    if kind=="staff_barista":
        a.path("M 77 113 L 83 114 L 88 128 L 111 128 L 118 114 L 124 116 L 116 136 L 124 159 Q 100 172 75 159 L 80 135 Z",
               grad("#547c74","#315f62"),INK,2)
        a.box(88,145,21,13,3,grad("#7fa887","#487b74"),"#37615f",1.3)
        a.oval(101,137,4,4,"#ffc987",None)
    elif kind=="staff_restocker":
        a.path("M 76 112 L 88 126 L 83 158 L 76 162 L 72 147 Z",grad("#a0dfe0","#467591"),INK,1.5)
        a.path("M 112 113 L 104 127 L 110 161 L 123 158 L 127 130 Z",grad("#a0dfe0","#467591"),INK,1.5)
        a.line([(74,142),(83,142)],"#fff2a5",3)
        a.line([(111,142),(124,141)],"#fff2a5",3)
    elif kind=="staff_greeter":
        a.path("M 83 112 L 98 123 L 110 112 L 118 122 L 106 134 L 98 127 L 90 136 L 78 124 Z",
               grad("#ffbf80","#eb765d"),INK,1.8)
        a.box(105,136,17,9,2,CREAM,INK,1)
        a.letter(107,135,"24/7",6,"#356857",edge=0)
        a.line([(99,134),(102,161)],"#8ce8bf",1.4)
    else:
        a.line([(83,131),(92,135),(108,134),(119,129)],"#ffd2af" if kind.endswith("1") else "#e9d4ff",2.3)
    if kind=="staff_greeter":
        a.path("M 73 128 Q 61 127 55 116 L 49 99 Q 46 98 43 93 L 41 81 Q 42 77 45 80 L 47 87 L 48 76 Q 49 73 52 77 L 52 86 Q 57 78 59 82 L 57 93 Q 64 87 65 91 Q 63 98 56 100 L 61 112 L 75 116 Z",sk,INK,2.3)
        a.path("M 77 113 Q 83 126 73 137 L 60 134 L 55 121 Q 63 116 72 114 Z",cl,INK,2.1)
    else:
        a.path("M 69 130 Q 76 129 77 138 L 83 146 L 97 147 Q 101 152 95 157 L 76 158 Q 64 156 60 145 Z",sk,INK,2.3)
        a.path("M 72 113 Q 83 115 80 129 L 77 140 Q 69 145 59 137 Q 59 120 72 113 Z",cl,INK,2.2)
    a.path("M 51 74 Q 55 43 81 37 C 112 29 136 46 137 70 Q 136 88 143 95 Q 147 104 135 108 Q 119 125 93 122 Q 62 121 52 104 Z",sk,INK,2.9)
    a.oval(55,96,9,10,sk,INK,2)
    a.path("M 51 98 Q 53 92 58 96",None,shadow,1.5)
    for x,y in ((84,96),(132,93)): a.oval(x,y,6,3.5,"#e88f82" if skin!="#aa705d" else "#bb676b",None)
    if seated:
        for x,y in ((90,82),(125,79)):
            a.path(f"M {x-5} {y} Q {x} {y-7} {x+5} {y}",None,INK,2.1)
        a.oval(109,96,3.7,3.1,"#733e51",INK,1)
    else:
        for x,y in ((91,83),(126,80)):
            a.oval(x,y,3.6,5.2,INK,None)
            a.oval(x+1,y-1.8,1.1,1.25,CREAM,None)
        a.path("M 100 95 Q 109 100 119 94 Q 117 108 109 108 Q 102 108 100 95 Z","#753f50",INK,1.3)
        a.path("M 104 104 Q 110 101 115 103 Q 111 107 107 107 Z","#fa9a91",None)
    a.path("M 47 89 Q 38 70 48 52 Q 52 38 71 32 Q 87 20 103 29 Q 126 26 138 48 Q 148 69 135 73 L 124 66 Q 112 73 100 60 Q 91 77 72 75 Q 68 92 59 93 L 60 85 Z",hr,INK,2.7)
    a.path("M 53 61 Q 62 43 81 41 Q 93 33 107 39",None,"#ab7a75" if not seated else "#bf8b83",2.2)
    if kind=="staff_barista":
        a.path("M 50 63 Q 65 38 103 36 L 120 40 Q 83 43 55 70 Z",grad("#fce1b0","#cd7b75"),INK,1.7)
        a.oval(72,55,4,4,"#f7ac78",INK,1)
        cup(a,91,139,.9)
    elif kind=="staff_restocker":
        a.path("M 43 62 Q 39 40 59 28 Q 82 13 112 25 Q 126 29 132 51 Q 104 47 80 53 Z",
               grad("#89d3db","#4584a7"),INK,2.4)
        a.path("M 79 53 Q 113 42 143 52 Q 157 58 146 64 Q 128 67 114 59 Q 97 57 79 60 Z",
               grad("#a8d2de","#5a8baa"),INK,2.2)
        a.box(82,29,23,11,3,"#f8e2a4","#557789",1)
        a.letter(85,29,"24/7",7,"#476677",edge=0)
        a.path("M 84 142 L 121 133 L 140 142 L 104 153 Z",grad("#fed09b","#d69363"),INK,1.8)
        a.path("M 84 142 L 104 153 L 104 172 L 84 162 Z",grad("#d09773","#947066"),INK,1.8)
        a.path("M 104 153 L 140 142 L 140 160 L 104 172 Z",grad("#e2a474","#b57d67"),INK,1.8)
        a.poly([(117,150),(125,147),(125,156),(117,159)],"#ffe1a8",None)
        a.oval(86,155,7,5,sk,INK,1.4)
    elif kind=="staff_greeter":
        a.path("M 48 57 Q 63 33 106 34 Q 130 35 141 51 L 139 62 Q 117 49 89 54 Q 63 55 47 68 Z",
               grad("#ffac87","#e46072"),INK,2.4)
        a.path("M 80 54 Q 111 45 145 54 Q 155 59 147 65 Q 130 69 114 63 Q 94 60 80 61 Z",
               grad("#ffcb94","#ed7a69"),INK,2)
        a.box(89,39,22,11,3,CREAM,INK,1)
        a.letter(92,39,"24/7",7,"#9b5260",edge=0)
    elif kind=="customer_seated_1":
        a.box(61,65,17,5,2,"#ffe6a2","#905f61",1)
        a.path("M 75 141 Q 79 130 96 132 L 116 131 Q 130 144 113 151 Q 88 157 75 141 Z",
               grad("#ffedbf","#d98971"),INK,2)
        a.oval(98,133,21,8,grad("#edaa6e","#a85b4c"),INK,1.7)
        a.path("M 87 133 Q 91 128 96 133 Q 101 137 108 131",None,"#ffe098",1.3)
        for x in (104,108): a.line([(x,132),(x+14,101)],"#79535c",1.8)
        a.path("M 94 121 Q 89 116 95 111 Q 99 107 95 103",None,"#ffdcab",1.3)
    else:
        a.oval(59,102,3.4,4.3,"#ffd980",INK,1)
        a.box(82,75,22,13,5,None,"#f1c08b",1.2)
        a.box(117,73,19,13,5,None,"#f1c08b",1.2)
        a.line([(104,79),(117,78)],"#f1c08b",1.1)
        a.path("M 120 139 Q 123 128 114 122 L 108 113 L 98 114 Q 94 133 108 145 Z",sk,INK,2)
        cup(a,98,99,.83)
    return a


def tokens(kind):
    a=Art((256,256),(128,128))
    a.shadow(64,106,48,15)
    if kind=="noodles":
        a.path("M 24 64 Q 28 92 54 99 Q 77 107 98 87 L 105 65 Z",grad("#fff1cd","#df926e"),INK,3)
        a.path("M 29 79 Q 65 100 100 79",None,CORAL,3)
        a.oval(64,62,42,20,grad("#fff2cb","#efa576"),INK,2.8)
        a.oval(64,62,35,14,grad("#df8f51","#a95a4a"),"#985b53",1.6)
        for x,y in ((39,61),(56,57),(72,62),(54,67),(76,67),(84,58)):
            a.path(f"M {x-7} {y} Q {x-4} {y-6} {x} {y} Q {x+5} {y+5} {x+9} {y-2}",None,"#ffe68c",2)
        for x,y in ((41,57),(68,54),(83,67),(64,69)): a.oval(x,y,2,1.2,"#8bce89",None)
        for x in (52,69):
            a.path(f"M {x} 43 Q {x-8} 36 {x} 29 Q {x+5} 24 {x} 19",None,"#ffc18d",2.5)
        star(a,100,45,6,"#ffe8ac")
    elif kind=="chili":
        a.path("M 92 45 C 88 63 79 86 54 93 Q 31 100 20 87 Q 39 89 48 73 Q 60 52 68 43 Q 81 32 92 45 Z",
               grad("#ff956e","#c83a58"),INK,3.1)
        a.path("M 74 44 Q 74 35 87 34 Q 87 23 99 19 Q 107 18 108 24 Q 96 27 97 39 Q 98 45 90 48 L 85 43 L 80 49 Z",
               grad("#a1e093","#479374"),INK,2.5)
        a.path("M 39 85 Q 58 77 64 62 Q 68 52 75 50",None,"#ffbf91",3)
        star(a,28,54,8,"#ffba83"); star(a,95,71,5,"#ffc980")
    elif kind=="ice":
        pts=[(24,50),(49,28),(90,33),(102,56),(96,91),(66,104),(29,93)]
        a.poly(pts,grad("#e0ffff","#67a9d8"),INK,3)
        a.poly([(24,50),(58,60),(66,104),(29,93)],grad("#b9f0f5","#6eb9dc"),"#4b7caa",2)
        a.poly([(58,60),(102,56),(96,91),(66,104)],grad("#94dff0","#5c87c0"),"#4b7caa",2)
        a.poly([(25,50),(49,29),(90,33),(101,55),(58,60)],grad("#f1fffa","#9ddde9"),"#5f9dbf",2)
        a.line([(32,54),(54,64),(61,94)],"#e8ffff",2.5)
        a.line([(68,98),(92,87),(97,61)],"#a9f6ff",2)
        a.path("M 71 68 L 83 64 L 79 73 L 88 77 L 78 80",None,"#d4fbff",2)
        a.oval(41,74,2.3,3,"#e0fcff",None)
        a.oval(47,84,1.9,2.8,"#e0fcff",None)
        star(a,105,39,8,"#d6fff5"); star(a,19,76,5,"#c7fff8")
    elif kind=="berry":
        for x,y,r in ((46,55,23),(82,58,23),(62,79,24)):
            a.oval(x,y,r,r*.95,grad("#d5a0ed","#7453a6"),INK,2.7)
            a.oval(x-5,y-r*.48,6,3,"#f6d8f4",None)
            for dx,dy in ((-8,6),(3,10),(11,3)): a.oval(x+dx,y+dy,1.1,1.2,"#cbb3eb",None)
        a.path("M 61 48 Q 42 38 45 21 Q 60 22 66 39 Q 73 20 94 22 Q 89 42 64 49 Z",
               grad("#b3e79f","#48a08a"),INK,2.3)
        a.line([(63,45),(51,28)],"#dcf4b1",1.5)
        a.line([(67,43),(83,30)],"#dcf4b1",1.5)
        star(a,98,82,7,"#f9d5f5")
    elif kind=="bean":
        a.path("M 36 94 C 12 80 25 46 48 34 C 64 21 82 26 85 43 C 92 66 61 102 36 94 Z",
               grad("#d29a72","#7c4652"),INK,3)
        a.path("M 36 88 C 58 76 42 61 72 34",None,"#58394b",3.7)
        a.path("M 32 69 Q 35 52 53 43",None,"#ffd6a3",2.2)
        a.path("M 77 100 C 59 98 58 78 70 62 C 81 45 104 42 109 58 C 120 77 98 104 77 100 Z",
               grad("#daa47b","#89525a"),INK,3)
        a.path("M 77 94 Q 91 87 87 77 Q 85 64 101 55",None,"#603d4e",3.4)
        a.path("M 70 83 Q 70 69 83 61",None,"#ffd7a0",2.1)
        star(a,102,34,6,"#ffe3ad")
    elif kind=="milk":
        a.poly([(34,40),(47,26),(47,18),(79,18),(80,26),(95,43),(95,94),(70,108),(34,95)],
               grad("#fcf8de","#9dcfcb"),INK,3)
        a.poly([(34,43),(70,54),(70,108),(34,95)],grad("#fdf7d8","#bbdfd2"),"#617a86",1.7)
        a.poly([(70,54),(95,43),(95,94),(70,108)],grad("#9dd7ca","#459d9a"),"#617a86",1.7)
        a.poly([(34,43),(47,27),(80,27),(95,43),(70,54)],grad("#d4f9e5","#79c8b9"),"#577980",1.8)
        a.box(47,18,33,9,2,grad("#fbe9c4","#80c8b6"),INK,1.6)
        a.poly([(35,67),(70,78),(94,65),(94,83),(70,97),(35,85)],grad("#78cab8","#42a994"),None)
        a.path("M 50 58 Q 38 73 45 78 Q 52 84 59 77 Q 62 73 50 58 Z",grad("#f2ffe3","#c9e9ca"),"#618d87",1)
        star(a,101,39,8,"#c9ffe3")
    elif kind=="bun":
        a.path("M 24 78 C 22 63 32 56 38 50 Q 41 38 54 37 Q 61 26 73 36 Q 90 37 92 51 Q 106 59 107 76 Q 110 96 66 101 Q 26 99 24 78 Z",
               grad("#fff4d0","#e7ad76"),INK,3.1)
        a.path("M 28 81 Q 63 101 103 79",None,"#b78266",1.7)
        for x,y,q in ((41,59,60),(50,47,63),(60,42,67),(79,43,72),(90,55,77)):
            a.path(f"M {x} {y} Q {x} {y-8} {q} 39",None,"#c69370",1.8)
        a.path("M 38 74 Q 40 64 50 60",None,"#fffbe1",2.4)
        star(a,100,48,7,"#fff0bb")
    else:
        a.origin=(55,54)
        carton(a,0,0,0,54,42,38,WOOD)
        a.face("front",0,42,38,lambda:a.box(2,3,50,32,1,None,"#ffcd93",1.4))
        a.face("front",0,42,38,lambda:a.letter(23,19,"R&D",9,"#624451"))
        star(a,107,31,7,"#fff2a3")
    return a


ZONES={
    "zone1_street": "street",
    "zone2_main_starter": "starter",
    "zone2_main_upgraded": "upgraded",
    "zone3_ramen_cafe": "cafe",
    "zone4_backroom": "backroom",
}
PROPS={
    "vending_machine": (vending,(352,448)),
    "stray_cat": (cat,(320,256)),
    "street_bench": (street_bench,(384,320)),
    "potted_plant": (plant,(288,352)),
    "starter_rack": (rack,(416,416)),
    "starter_register": (register,(384,352)),
    "ramen_bar_table": (ramen_table,(448,384)),
    "hot_water_station": (water,(320,416)),
    "cafe_stool": (cafe_stool,(256,288)),
    "coffee_bar": (coffee_bar,(512,448)),
    "delivery_pallet": (pallet,(512,384)),
    "stock_crates": (crates,(416,384)),
    "manager_desk": (desk,(448,416)),
}
PEOPLE=("staff_barista","staff_restocker","staff_greeter","customer_seated_1","customer_seated_2")
TOKENS=("noodles","chili","ice","berry","bean","milk","bun","crate")
PREVIEWS={
    "preview_zone1_street":(1600,1130),
    "preview_zone2_upgrade_compare":(2320,1200),
    "preview_zone3_ramen_cafe":(1600,1130),
    "preview_zone4_backroom_merge":(1600,1440),
}
SIZES={
    **{f"zones/{key}":(1080,1000 if key.startswith("zone2") else 900) for key in ZONES},
    **{f"props/{key}":val[1] for key,val in PROPS.items()},
    **{f"characters/{key}":(384,448) for key in PEOPLE},
    **{f"merge_tokens/token_{key}":(256,256) for key in TOKENS},
}
LEGACY={
    "drink_cooler": (238,380,.81), "snack_shelf":(228,385,.80),
    "hot_food_bar":(272,346,.74), "slurpee_machine":(199,398,.76),
    "checkout_counter":(233,396,.71),
    "customer_1":(194,406,.59),"customer_2":(194,406,.60),
    "customer_3":(194,406,.58),
}
# Positions are floor-plane coordinates. Optional overrides handle interactions
# such as sitting on a stool or standing behind a deliberately occluding counter.
STAGING={
    "street": [
        ("vending_machine",441,190,.74),
        ("potted_plant",90,196,.75),
        ("staff_greeter",277,255,.54),
        ("customer_1",149,325,.80,False,None,True),
        ("customer_2",399,407,.77,True,None,True),
        ("customer_3",190,425,.76,False,None,True),
        ("stray_cat",74,383,.68),
    ],
    "starter": [
        ("starter_rack",47,183,.92),("potted_plant",59,350,.67),
        ("starter_rack",211,98,.88),("starter_register",362,140,.94),
        ("staff_greeter",324,111,.53),("customer_1",247,312,.85),
        ("customer_2",134,253,.79,True),
    ],
    "upgraded": [
        ("drink_cooler",112,34,.94),("slurpee_machine",310,42,.90),
        ("checkout_counter",389,154,.94),("staff_greeter",356,113,.54),
        ("hot_food_bar",62,234,.95),("snack_shelf",239,283,.95),
        ("potted_plant",56,371,.78),("potted_plant",408,321,.84),
        ("staff_restocker",99,330,.54),
        ("customer_1",287,200,.81,True),("customer_2",306,367,.86),
        ("customer_3",160,402,.85),
    ],
    "cafe": [
        ("potted_plant",53,132,.77),("hot_water_station",140,70,.88),
        ("coffee_bar",365,81,.94),("staff_barista",253,136,.57),
        ("potted_plant",423,218,.74),
        ("cafe_stool",143,343,.92),("customer_seated_1",143,343,.61,False,488),
        ("ramen_bar_table",162,279,.95),
        ("cafe_stool",412,290,.92),("customer_seated_2",412,290,.61,True,704),
        ("ramen_bar_table",343,325,.94),
        ("potted_plant",87,402,.73),
    ],
    "backroom": [
        ("manager_desk",94,146,.99),("staff_restocker",228,248,.59),
        ("stock_crates",390,175,.97),("delivery_pallet",296,99,.95),
        ("delivery_pallet",152,366,.97),("stock_crates",329,367,.94),
    ],
}

# The original Phase 1 sprites have a neutral stance. For the street still only,
# swing their separate shoe silhouettes about the hips to suggest a passing step.
def stride(image,phase):
    y0=344
    out=Image.new("RGBA",image.size)
    out.alpha_composite(image.crop((0,0,image.width,y0)),(0,0))
    for bounds,angle,offset in (((0,y0,202,438),phase*20,(-8,0)),
                                 ((202,y0,384,438),phase*-18,(8,-3))):
        limb=Image.new("RGBA",image.size)
        limb.paste(image.crop(bounds),(bounds[0],y0))
        hinge=(166 if bounds[0]==0 else 222,y0-2)
        limb=limb.rotate(angle,Image.Resampling.BICUBIC,center=hinge,translate=offset)
        out.alpha_composite(limb)
    return out


def scene(zone,anchors):
    with Image.open(OUT/"zones"/f"{zone}.png") as handle:
        image=handle.copy()
    kind=ZONES[zone]
    rows=[(*row,*(None,)*(7-len(row))) for row in STAGING[kind]]
    for key,u,v,scale,flip,override,walk in sorted(
        rows,key=lambda row: row[5] if row[5] is not None else row[1]+row[2]
    ):
        if key in LEGACY:
            ax,ay,base=LEGACY[key]
            src=ROOT/"assets"/("characters" if key.startswith("customer") else "props")/f"{key}.png"
            factor=scale*base
        else:
            ax,ay=anchors[key]
            src=OUT/("characters" if key in PEOPLE else "props")/f"{key}.png"
            factor=scale
        with Image.open(src) as handle:
            sprite=handle.convert("RGBA")
        if walk:
            sprite=stride(sprite,-1 if flip else 1)
        if flip:
            sprite=sprite.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            ax=sprite.width-1-ax
        sprite=sprite.resize(tuple(round(s*factor) for s in sprite.size),LANCZOS)
        x,y=540+u-v,image.height-548+(u+v)/2
        image.alpha_composite(sprite,(round(x-ax*factor),round(y-ay*factor)))
    return image


def font(size,face="bold"):
    import os
    win=Path(os.environ.get("WINDIR","C:/Windows"))/"Fonts"
    name={"bold":"segoeuib.ttf","normal":"segoeui.ttf","mono":"consola.ttf"}[face]
    fallback={"bold":"DejaVuSans-Bold.ttf","normal":"DejaVuSans.ttf","mono":"DejaVuSansMono.ttf"}[face]
    return ImageFont.truetype(str(win/name) if (win/name).exists() else fallback,size)


def sheet(size,tag,title,detail,accent):
    w,h=size
    art=Art(size,size)
    art.box(0,0,w,h,0,grad("#30283f","#201b2e"),None)
    art.glow(w*.63,h*.43,w*.54,h*.61,"#856279",48)
    image=art.result()
    d=ImageDraw.Draw(image)
    d.rounded_rectangle((40,35,w-40,h-35),radius=26,outline="#5d4e68",width=1)
    d.rounded_rectangle((78,67,89,89),radius=5,fill=accent)
    d.text((104,65),"RUSH MART 24/7  /  PHASE 02",font=font(20,"mono"),fill="#f4d5ba")
    d.text((w-82,67),tag,font=font(19,"mono"),fill=accent,anchor="ra")
    d.text((78,99),title,font=font(49),fill="#fff1d7")
    d.text((80,169),detail,font=font(22,"normal"),fill="#d2bdc7")
    d.line((79,212,w-79,212),fill="#72586d",width=1)
    return image


def scene_panel(image,scene_image,y,scale=1,x=None):
    w,h=scene_image.size
    scene_image=scene_image.resize((round(w*scale),round(h*scale)),LANCZOS)
    if x is None: x=(image.width-scene_image.width)//2
    image.alpha_composite(scene_image,(x,y))


def footer(image,left,right):
    d=ImageDraw.Draw(image)
    y=image.height-81
    d.line((80,y-18,image.width-80,y-18),fill="#72586d",width=1)
    d.text((80,y),left,font=font(18,"mono"),fill="#d5bcc6")
    d.text((image.width-80,y),right,font=font(18,"mono"),fill="#d5bcc6",anchor="ra")


def previews(anchors):
    pages=(
        ("preview_zone1_street","01  /  STREET","Outside the Mart",
         "The lights stay on. The neighborhood drops by.","#9fffd6","zone1_street"),
        ("preview_zone3_ramen_cafe","03  /  UNLOCKABLE","Ramen & Coffee Corner",
         "Hot broth at the bar and a quiet spot by the window.","#ffb293","zone3_ramen_cafe"),
        ("preview_zone4_backroom_merge","04  /  UNLOCKABLE","Backroom & Delivery Dock",
         "New deliveries feed the Product R&D merge bench.","#ffcf83","zone4_backroom"),
    )
    for key,tag,title,detail,accent,zone in pages:
        comp=sheet(PREVIEWS[key],tag,title,detail,accent)
        scene_panel(comp,scene(zone,anchors),181,.98)
        if zone=="zone4_backroom":
            d=ImageDraw.Draw(comp)
            d.line((79,1050,1521,1050),fill="#72586d",width=1)
            d.text((80,1073),"PRODUCT R&D  /  MERGE TOKENS",font=font(22,"mono"),fill=accent)
            for j,key_token in enumerate(TOKENS):
                x=80+j*182
                d.rounded_rectangle((x,1122,x+164,1324),radius=15,fill="#3e334c",outline="#67536d",width=1)
                with Image.open(OUT/"merge_tokens"/f"token_{key_token}.png") as tile:
                    comp.alpha_composite(tile.resize((142,142),LANCZOS),(x+11,1133))
                d.text((x+82,1295),key_token.upper(),font=font(17,"mono"),fill="#ffe4c7",anchor="mm")
        footer(comp,"ROOM PREVIEW" if zone!="zone4_backroom" else "ROOM PREVIEW + INVENTORY",
               "2:1 ISOMETRIC  /  PHASE 02")
        comp.convert("RGB").save(TOOLS/f"{key}.jpg",quality=94,subsampling=0,optimize=True)
    key="preview_zone2_upgrade_compare"
    comp=sheet(PREVIEWS[key],"02  /  MAIN MART","One room, two lives",
               "From a modest first shift to the neighborhood's bright all-night stop.","#9fffd6")
    d=ImageDraw.Draw(comp)
    for i,(zone,label,accent) in enumerate((
        ("zone2_main_starter","A   /   STARTER","#ffb68f"),
        ("zone2_main_upgraded","B   /   UPGRADED","#9fffd6"),
    )):
        x=80+i*1106
        d.rounded_rectangle((x,239,x+1054,1100),radius=19,fill="#372e46",outline="#5f4c66",width=1)
        d.text((x+27,263),label,font=font(23,"mono"),fill=accent)
        scene_panel(comp,scene(zone,anchors),237,.88,x+52)
    footer(comp,"SAME FOOTPRINT  /  TWO FIT-OUTS","2:1 ISOMETRIC  /  PHASE 02")
    comp.convert("RGB").save(TOOLS/f"{key}.jpg",quality=94,subsampling=0,optimize=True)


def save(key,a):
    path=OUT/f"{key}.png"
    path.parent.mkdir(parents=True,exist_ok=True)
    a.result().save(path,optimize=True)


def generate():
    anchors={}
    for key,kind in ZONES.items():
        save(f"zones/{key}",room(kind))
    for key,(factory,_) in PROPS.items():
        a=factory()
        anchors[key]=tuple(n/2 for n in a.xy(*a.anchor))
        save(f"props/{key}",a)
    for key in PEOPLE:
        a=character(key)
        anchors[key]=tuple(2*n for n in a.anchor)
        save(f"characters/{key}",a)
    for key in TOKENS:
        save(f"merge_tokens/token_{key}",tokens(key))
    previews(anchors)


def verify():
    for name,size in SIZES.items():
        path=OUT/f"{name}.png"
        with Image.open(path) as im:
            im.load()
            if (im.format,im.mode,im.size)!=("PNG","RGBA",size):
                raise ValueError(f"Wrong PNG format, pixel mode or size: {path}")
            alpha=im.getchannel("A")
            hist=alpha.histogram()
            if min(hist[0],hist[255],sum(hist[1:255]))<=0:
                raise ValueError(f"Missing opaque, antialiased or fully transparent pixels: {path}")
            w,h=size
            edges=((0,0,w,1),(0,h-1,w,h),(0,0,1,h),(w-1,0,w,h))
            if any(alpha.crop(edge).getextrema()[1] for edge in edges):
                raise ValueError(f"Artwork reaches outside border: {path}")
        print(f"{path.relative_to(ROOT).as_posix()} | {size[0]}x{size[1]} | RGBA")
    for name,size in PREVIEWS.items():
        path=TOOLS/f"{name}.jpg"
        with Image.open(path) as im:
            im.load()
            if (im.format,im.mode,im.size)!=("JPEG","RGB",size) or not all(lo<hi for lo,hi in im.getextrema()):
                raise ValueError(f"Bad composed preview: {path}")
        print(f"{path.relative_to(ROOT).as_posix()} | {size[0]}x{size[1]} | JPEG")
    print(f"Verified {len(SIZES)} RGBA PNGs and {len(PREVIEWS)} previews.")


def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--verify-only",action="store_true",help="check every deliverable without writing files")
    args=cli.parse_args()
    if not args.verify_only:
        generate()
    verify()


if __name__=="__main__":
    main()
