"""Generate the Rush Mart Phase 1 PNGs using Pillow (no external art assets).
Run: python godot-rush-mart/tools/generate_art.py [--preview]
"""
from pathlib import Path
from math import sin, cos, pi, ceil, hypot
import argparse
import os
import random
import re
from PIL import Image, ImageDraw, ImageFont, ImageColor, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
INK = '#382639'
SOFT = '#68475a'
CREAM = '#fff3d9'
MINT = '#00e5a3'
ORANGE = '#ff7a00'
CORAL = '#ff4d6d'
METAL = '#4e4966'

def rgb(c):
    return ImageColor.getrgb(c) if isinstance(c, str) else c

def grad(a,b): return (a,b)

class Art:
    def __init__(self, size, view):
        self.size = size
        self.s = size[0]*2/view[0]
        assert abs(self.s-size[1]*2/view[1]) < .001
        self.im = Image.new('RGBA', (size[0]*2,size[1]*2))
        self.draw = ImageDraw.Draw(self.im)
        self.mat = (1,0,0,1,0,0)
        self.origin = (0,0)

    def xy(self,x,y):
        a,b,c,d,e,f = self.mat
        return ((a*x+c*y+e)*self.s,(b*x+d*y+f)*self.s)

    def glaze(self, pts, color):
        poly=[self.xy(x,y) for x,y in pts]
        x,y=int(min(p[0] for p in poly)),int(min(p[1] for p in poly))
        w,h=ceil(max(p[0] for p in poly))-x+1,ceil(max(p[1] for p in poly))-y+1
        layer=Image.new('RGBA',(w,h))
        ImageDraw.Draw(layer).polygon([(xx-x,yy-y) for xx,yy in poly],fill=color)
        self.im.alpha_composite(layer,(x,y))

    def in_plane(self, p, action):
        last = self.mat
        self.mat = p
        try: action()
        finally: self.mat = last

    def place(self,x,y,action,size=1):
        self.in_plane((size,0,0,size,x,y),action)

    def fill(self, pts, color):
        if not color: return
        if isinstance(color,str):
            self.draw.polygon(pts,fill=color)
            return
        if isinstance(color[0],int):
            self.draw.polygon(pts,fill=color)
            return
        lo=max(0,int(min(y for x,y in pts))); hi=min(self.im.height,ceil(max(y for x,y in pts))+1)
        le=max(0,int(min(x for x,y in pts))); ri=min(self.im.width,ceil(max(x for x,y in pts))+1)
        if hi<=lo or ri<=le: return
        w,h=ri-le,hi-lo
        mask=Image.new('L',(w,h))
        ImageDraw.Draw(mask).polygon([(x-le,y-lo) for x,y in pts],fill=255)
        a,b=map(rgb,color)
        strip=Image.new('RGB',(1,h))
        strip.putdata([tuple(round(v+(z-v)*i/max(1,h-1)) for v,z in zip(a,b)) for i in range(h)])
        self.im.paste(strip.resize((w,h)),(le,lo),mask)

    def poly(self, pts, fill, stroke=INK, width=2.6, closed=True):
        p=[self.xy(x,y) for x,y in pts]
        self.fill(p,fill)
        if stroke and width:
            w=max(1,round(width*self.s*hypot(self.mat[0],self.mat[1])))
            self.draw.line(p+([p[0]] if closed else []),fill=stroke,width=w,joint='curve')
            r=(w-1)/2
            if r:
                for x,y in (p if closed else (p[0],p[-1])):
                    self.draw.ellipse((x-r,y-r,x+r,y+r),fill=stroke)

    def line(self, pts, stroke=INK, w=2): self.poly(pts,None,stroke,w,False)
    def oval(self,x,y,rx,ry,fill,stroke=INK,w=2):
        p=[(x+cos(i*pi/32)*rx,y+sin(i*pi/32)*ry) for i in range(64)]
        self.poly(p,fill,stroke,w)

    def box(self,x,y,w,h,r,fill,stroke=INK,sw=2):
        if not r:
            self.poly([(x,y),(x+w,y),(x+w,y+h),(x,y+h)],fill,stroke,sw)
            return
        r=min(r,w/2,h/2)
        pts=[]
        for cx,cy,s in [(x+w-r,y+r,-90),(x+w-r,y+h-r,0),(x+r,y+h-r,90),(x+r,y+r,180)]:
            pts.extend((cx+r*cos((s+i)*pi/180),cy+r*sin((s+i)*pi/180)) for i in range(0,91,9))
        self.poly(pts,fill,stroke,sw)

    def path(self, path, fill=None, stroke=INK, w=2.5):
        t=iter(re.findall(r'[MLCQZ]|-?(?:\d*\.)?\d+',path))
        f=lambda:float(next(t))
        pts=[]
        for op in t:
            if op in ('M','L'): pts.append((f(),f()))
            elif op in ('Q','C'):
                a=pts[-1]; b=(f(),f()); c=(f(),f()); d=(f(),f()) if op=='C' else None
                for k in range(1,17):
                    q=k/16; p=1-q
                    if d: pts.append(tuple(p**3*a[j]+3*p*p*q*b[j]+3*p*q*q*c[j]+q**3*d[j] for j in (0,1)))
                    else: pts.append(tuple(p*p*a[j]+2*p*q*b[j]+q*q*c[j] for j in (0,1)))
            elif op=='Z':
                self.poly(pts,fill,stroke,w); return
            else: raise ValueError(op)
        self.poly(pts,fill,stroke,w,False)

    def glow(self,x,y,rx,ry,color,opacity=100):
        sx,sy=self.xy(x,y); rx=max(2,ceil(rx*self.s)); ry=max(2,ceil(ry*self.s))
        # A compact falloff, with transparent pixels beyond each effect.
        base=Image.new('L',(129,129))
        base.putdata([round(opacity*max(0,1-((xx-64)**2+(yy-64)**2)/4096)**2.6)
                      for yy in range(129) for xx in range(129)])
        patch=Image.new('RGBA',(rx*2,ry*2),rgb(color))
        patch.putalpha(base.resize(patch.size,Image.Resampling.BILINEAR))
        self.im.alpha_composite(patch,(round(sx-rx),round(sy-ry)))

    def shadow(self,x,y,rx,ry):
        self.glow(x+1,y+3,rx*1.18,ry*1.25,'#351b45',110)
        self.glow(x,y,rx*.92,ry*.68,'#2b193a',100)

    def letter(self,x,y,text,size,fill,outline=None,edge=1,font='segoeuib.ttf',glow=False):
        scale=4
        fonts=Path(os.environ.get('WINDIR','C:/Windows'))/'Fonts'
        fp=fonts/font
        typeface=ImageFont.truetype(str(fp) if fp.exists() else 'DejaVuSans-Bold.ttf', round(size*scale))
        l,t,r,b=typeface.getbbox(text,stroke_width=ceil(edge*scale))
        patch=Image.new('RGBA',(r-l+8,b-t+8))
        ImageDraw.Draw(patch).text((4-l,4-t),text,font=typeface,fill=fill,stroke_width=round(edge*scale) if outline else 0,stroke_fill=outline)
        a,b,c,d,e,f=self.mat
        px,py=self.xy(x,y)
        aa,bb,cc,dd=(q*self.s/scale for q in (a,b,c,d))
        w,h=patch.size
        points=[(px+aa*i+cc*j,py+bb*i+dd*j) for i,j in [(0,0),(w,0),(0,h),(w,h)]]
        left,top=[int(min(q[k] for q in points))-2 for k in (0,1)]
        right,bot=[ceil(max(q[k] for q in points))+2 for k in (0,1)]
        dx,dy=left-px,top-py
        det=aa*dd-bb*cc
        patch=patch.transform((right-left,bot-top),Image.Transform.AFFINE,
                             (dd/det,-cc/det,(dd*dx-cc*dy)/det,-bb/det,aa/det,(-bb*dx+aa*dy)/det),Image.Resampling.BICUBIC)
        if glow:
            light=Image.new('RGBA',patch.size,rgb(fill))
            light.putalpha(patch.getchannel('A').filter(ImageFilter.GaussianBlur(self.s*1.1)))
            self.im.alpha_composite(light,(left,top))
        self.im.alpha_composite(patch,(left,top))

    def iso(self,u,v,z=0):
        x,y=self.origin
        return (x+u-v,y+(u+v)/2-z)

    def face(self,plane,u,v,z,action):
        x,y=self.iso(u,v,z)
        matrices={'front':(1,.5,0,1,x,y),'side':(-1,.5,0,1,x,y),
                  'top':(1,.5,-1,.5,x,y),'left_wall':(1,-.5,0,1,x,y)}
        self.in_plane(matrices[plane], action)

    def block(self,u,v,z,w,d,h,colors,stroke=INK,sw=2.65):
        t,a,b=colors
        p=lambda x,y,l:self.iso(u+x,v+y,z+l)
        self.poly([p(0,d,h),p(w,d,h),p(w,d,0),p(0,d,0)],a,stroke,sw)
        self.poly([p(w,0,h),p(w,d,h),p(w,d,0),p(w,0,0)],b,stroke,sw)
        self.poly([p(0,0,h),p(w,0,h),p(w,d,h),p(0,d,h)],t,stroke,sw)

    def result(self): return self.im.resize(self.size,Image.Resampling.LANCZOS)

def star(a,x,y,r,fill=CREAM):
    a.path(f'M {x} {y-r} Q {x+1} {y-1} {x+r*.76} {y} Q {x+1} {y+1} {x} {y+r} Q {x-1} {y+1} {x-r*.76} {y} Q {x-1} {y-1} {x} {y-r} Z',fill,None)

def glass(a,x,y,w,h,pale=False):
    a.box(x,y,w,h,3,grad('#317d9e' if not pale else '#3776a0','#9cdef0'),INK,2)
    a.poly([(x+4,y+4),(x+w*.43,y+4),(x+4,y+h*.59)],'#a9edf4',None)
    a.poly([(x+w*.67,y+5),(x+w*.86,y+5),(x+7,y+h*.82),(x+5,y+h*.69)],'#72bbd6',None)
    a.line([(x+4,y+h-4),(x+w-4,y+h-4)],'#dbfbf5',1.5)

def room():
    a=Art((1080,1200),(1080,1200)); a.origin=(540,577)
    p=a.iso
    a.glow(542,906,535,280,'#331b49',112)
    a.glow(543,1043,463,155,'#351b45',90)
    n=480; ht=430
    # Foundation and beveled floor edge
    a.block(0,0,-25,n,n,25,('#eed4b6',grad('#bb7b6a','#785265'),grad('#a06468','#67445d')),INK,5)
    a.line([p(0,n,-7),p(n,n,-7),p(n,0,-7)],'#dda091',3)
    rng=random.Random(24)
    tile_light=['#ffe8c4','#fbe0ba','#ffedce','#fce4c3']
    tile_warm=['#e7b790','#edc39f','#e9bb99','#e7ac89']
    for u in range(0,n,48):
        for v in range(0,n,48):
            c=rng.choice(tile_warm if (u//48+v//48)%2 else tile_light)
            pts=[p(u,v),p(u+48,v),p(u+48,v+48),p(u,v+48)]
            a.poly(pts,c,'#c7917b',1.35)
            a.line([p(u+3,v+46),p(u+46,v+46)],'#f8d7b6',1)
            if rng.random()<.7:
                x,y=p(u+rng.randrange(8,36),v+rng.randrange(8,36))
                a.oval(x,y,1.8,.7,'#d2a38b',None)
                a.oval(x+5,y-1,.9,.6,'#d2a38b',None)
    a.line([p(0,n),p(n,n),p(n,0)],'#fff1ce',3)
    a.line([p(0,n,-3),p(n,n,-3),p(n,0,-3)],'#6d4857',2)
    # Back walls and wall caps.
    a.poly([p(0,0,ht),p(0,n,ht),p(0,n),p(0,0)],grad('#f8bd99','#c9887d'),INK,5)
    a.poly([p(0,0,ht),p(n,0,ht),p(n,0),p(0,0)],grad('#e5a183','#b16e70'),INK,5)
    for plane,u,v in [('left_wall',0,n),('front',0,0)]:
        def molding():
            a.box(1,14,478,15,0,grad('#ffdfaf','#d8997c'),None)
            a.box(1,314,478,81,0,grad('#b97172','#945b69'),None)
            a.box(1,315,478,8,0,'#734f60',None)
            a.line([(2,325),(478,325)],'#e9a38c',2)
            a.box(1,399,478,30,0,grad('#83586b','#664257'),None)
            a.line([(1,401),(479,401)],'#f1ad90',3)
            for x in range(36,480,48):
                a.line([(x,333),(x,394)],'#a9666b',2)
                a.line([(x+2,334),(x+2,394)],'#d38b7e',1)
        a.face(plane,u,v,ht,molding)
    a.poly([p(0,n,ht),p(-11,n,ht+4),p(-11,-11,ht+4),p(n,-11,ht+4),p(n,0,ht),p(0,0,ht)],grad('#a0666c','#f6b691'),INK,3.6)
    a.line([p(0,n,ht),p(0,0,ht),p(n,0,ht)],'#ffd4a5',2.4)
    # Left bank of windows. Mottled night skyline and warm interior reflections.
    def window(w,h,seed):
        a.box(-6,-7,w+12,h+17,5,grad('#8c505b','#df926e'),INK,3)
        for j in range(3):
            q=j*w/3
            glass(a,q,0,w/3,h)
            r=random.Random(seed+j)
            a.box(q+4,h-32,w/3-8,27,1,'#457b9a',None)
            for k in range(4):
                x=q+7+k*(w/3-11)/4; hh=r.randint(8,24)
                a.box(x,h-5-hh,(w/3-17)/4,hh,1,'#386382',None)
                if k%2==0:a.box(x+2,h-hh-1,2,2,0,'#f7c18d',None)
            a.line([(q+6,4),(q+w/3-6,4)],'#d5fff5',1)
        a.box(-9,h+3,w+18,8,2,'#f3b38a',INK,2)
    a.face('left_wall',0,436,324,lambda:window(366,188,8))
    a.face('front',123,0,326,lambda:window(322,190,52))
    # Right wall electrical trim and wall-mounted lights.
    a.face('front',21,0,340,lambda: a.box(0,0,67,91,7,grad('#fff0c3','#f1a06e'),INK,3))
    def decal():
        a.letter(9,11,'24/7',15,'#512f40')
        a.line([(13,40),(49,40)],'#b86b62',2)
        a.line([(13,49),(49,49)],'#b86b62',2)
        a.line([(13,58),(37,58)],'#b86b62',2)
        a.box(12,67,42,11,4,'#49bb9c',None)
    a.face('front',21,0,340,decal)
    for x,y in [(228,423),(449,305),(631,340),(866,461)]:
        a.glow(x,y+48,93,89,'#ffbb61',113)
        a.line([(x,y-20),(x,y+17)],'#654454',3)
        a.path(f'M {x-13} {y+21} Q {x-10} {y+8} {x} {y+8} Q {x+10} {y+8} {x+13} {y+21} Z',grad('#a26664','#533a4f'),INK,2)
        a.oval(x,y+23,9,5,'#fff1a5','#f89c64',2)
    # Entrance mat in front-left lane, under the freestanding steel/glass portal.
    def mat():
        a.box(0,0,193,89,8,grad('#5fc5bb','#328999'),'#4c5367',3)
        a.box(5,6,182,77,6,None,'#addfd0',2)
        for j in range(14,79,8): a.line([(11,j),(181,j)],'#549ca1',1)
        a.line([(85,43),(97,32),(109,43)],'#d3f0d7',3)
        a.line([(85,55),(97,44),(109,55)],'#d3f0d7',3)
    a.face('top',38,390,0,mat)
    u,v,w,hh=22,479,224,224
    a.block(u,v,0,w,12,hh,('#8c6780',grad('#6c4a67','#584057'),grad('#91677c','#5d425b')),INK,4)
    def door():
        a.box(3,3,218,218,4,grad('#8f657c','#58415c'),INK,3)
        glass(a,10,35,100,177)
        glass(a,113,35,101,177)
        for xx in (22,126):
            a.line([(xx,157),(xx+55,157)],'#ffeac8',2)
            a.line([(xx,164),(xx+55,164)],'#ffeac8',1)
        for xx in (95,120): a.box(xx,117,5,25,2,'#d7ece7','#554f6a',1.3)
        a.box(91,12,42,13,4,'#412f49',INK,1.5)
        a.box(108,16,9,4,2,MINT,None)
        a.line([(10,214),(214,214)],'#c99bad',2)
    a.face('front',u,v+12,hh,door)
    a.block(u-7,v-5,hh,w+14,23,54,(grad('#76526b','#573c57'),grad('#533a56','#302e48'),'#422f4c'),INK,4)
    def awning():
        a.box(6,5,225,45,6,'#27263e','#8d678d',2)
        a.box(10,8,217,37,4,None,'#326777',2)
        a.line([(20,43),(216,43)],MINT,2)
        a.letter(15,12,'RUSH',26,'#ff93a7','#a2336b',1,glow=True)
        a.letter(88,12,'MART',26,'#7dffd2','#287d78',1,glow=True)
        a.letter(171,16,'24/7',19,'#ffc46f','#a7534b',1,glow=True)
    a.face('front',u-7,v+18,hh+54,awning)
    for xx in (u-2,u+w+3):
        X,Y=p(xx,v+18,hh+28)
        a.glow(X,Y+8,26,22,'#0af0c7',75)
    return a
WOOD=(grad('#f5ba89','#df986b'),grad('#ce875f','#9d5e58'),grad('#a46656','#784956'))
STEEL=(grad('#e0ebec','#acbfd1'),grad('#a4b7ca','#7d8aa7'),grad('#8a9bb7','#596383'))
DARK=(grad('#6d6482','#514a67'),grad('#62566f','#3e3854'),grad('#514765','#34314d'))
PALETTE=[('#ff9a73','#dc575c'),('#ffcf65','#e4863e'),('#9be79b','#41ae8b'),
         ('#89e3ef','#469cbf'),('#dec4ff','#a078bf'),('#ffabc9','#d8608c')]

def can(a,x,y,w,h,idx,bottle=False):
    hi,lo=PALETTE[idx%6]
    if bottle:
        a.path(f'M {x+3} {y} L {x+w-3} {y} L {x+w-3} {y+5} Q {x+w} {y+8} {x+w} {y+11} L {x+w} {y+h-2} Q {x+w} {y+h} {x+w-2} {y+h} L {x+2} {y+h} Q {x} {y+h} {x} {y+h-2} L {x} {y+11} Q {x} {y+8} {x+3} {y+5} Z',grad(hi,lo),'#3e4965',.9)
        a.box(x+2,y-1,w-4,4,1,'#bce0da','#47546a',.75)
    else:
        a.box(x,y,w,h,2,grad(hi,lo),'#3e4965',.9)
        a.oval(x+w/2,y+1,w*.44,1.6,'#d4e6dc','#536379',.7)
    a.box(x+1,y+h*.48,w-2,h*.27,1,'#fff0cb',None)
    a.line([(x+2,y+h*.41),(x+2,y+h*.62)],hi,1.1)

def packet(a,x,y,w,h,idx,kind=0):
    hi,lo=PALETTE[idx%6]
    if kind==1:
        a.path(f'M {x} {y+3} L {x+w} {y+3} L {x+w-2} {y+h-2} Q {x+w/2} {y+h+2} {x+2} {y+h-2} Z',grad(hi,lo),INK,1.15)
        a.oval(x+w/2,y+3,w/2,3,'#ffe3a4',INK,1)
        a.oval(x+w/2,y+3,w*.33,1.2,lo,None)
        a.line([(x+3,y+8),(x+w-3,y+8)],CREAM,1)
    else:
        a.path(f'M {x+1} {y} L {x+w-1} {y} L {x+w-2} {y+4} Q {x+w+1} {y+h/2} {x+w-1} {y+h-4} L {x+w} {y+h} L {x} {y+h} L {x+1} {y+h-4} Q {x-1} {y+h/2} {x+2} {y+4} Z',grad(hi,lo),INK,1.05)
        a.line([(x+3,y+3),(x+w-3,y+3)],CREAM,1)
        a.oval(x+w/2,y+h*.53,w*.27,h*.14,'#ffdf97',None)
        a.line([(x+w*.28,y+h*.77),(x+w*.72,y+h*.77)],hi,1.2)
    if w>15:a.oval(x+w*.72,y+h*.34,1,1,CREAM,None)

def cooler():
    a=Art((512,512),(320,320)); a.origin=(106,182)
    a.shadow(146,261,119,47)
    a.block(1,1,0,150,66,12,DARK)
    a.block(0,0,9,153,68,187,(grad('#887a92','#56506a'),grad('#5a617d','#303b58'),grad('#685e7b','#403b5b')))
    def side():
        a.box(6,44,54,106,4,grad('#6e7c9c','#4b5071'),'#41364f',2)
        a.line([(12,51),(54,51)],'#9ac2d0',1.4)
        for y in range(152,172,5): a.line([(12,y),(52,y)],'#302b47',2)
        a.box(10,13,42,4,2,'#e5a28c',None)
        a.box(10,20,23,4,2,'#54bdaa',None)
    a.face('side',153,0,196,side)
    def front():
        a.box(5,4,143,26,5,grad('#56647b','#2a304d'),INK,2.3)
        a.box(10,8,133,17,4,'#32435e','#5e859e',1)
        a.letter(23,7,'COLD DRINKS',14,'#d0ffec','#35496c',.55)
        a.box(12,31,129,139,4,grad('#226780','#9fdae2'),'#283751',3)
        for row in range(4):
            y=48+row*29
            for j in range(10):
                h=16+(j*7+row*11)%7
                can(a,16+j*12.4,y+10-h,10,h,j+row*2,(j+row*2)%3==0)
            a.box(13,y+11,127,4,0,'#d3f8e9','#497286',1.2)
        for i in (0,1):
            x=10+i*66
            a.poly([(x+4,36),(x+25,36),(x+4,68)],'#aedfec',None)
            a.poly([(x+4,87),(x+44,38),(x+52,38),(x+4,99)],'#9fcedc',None)
            a.box(x,32,67,140,4,None,'#38455f',3)
            a.line([(x+4,37),(x+4,166)],'#c3fff7',2.5)
        a.box(64,85,6,30,2,'#d7dce7','#465372',1.4)
        a.box(82,85,6,30,2,'#d7dce7','#465372',1.4)
        a.box(9,176,136,8,3,'#302d49',None)
        for x in range(15,135,7): a.line([(x,178),(x+2,182)],'#686985',1.4)
    a.face('front',0,68,196,front)
    a.line([a.iso(2,66,197),a.iso(150,66,197),a.iso(150,2,197)],'#cdb2c6',1.45)
    a.glow(141,148,98,85,'#7ee9ff',33)
    star(a,179,128,8,'#e0fff4')
    star(a,125,189,5,'#e0fff4')
    return a

def shelf():
    a=Art((512,512),(320,320)); a.origin=(105,184)
    a.shadow(143,260,132,49)
    a.block(1,4,0,152,73,9,DARK)
    a.block(0,34,10,154,8,131,(grad('#deaa82','#e0a377'),'#9a615f','#885460'))
    # Far tier and the visible end of the opposite tier.
    a.block(0,1,68,154,40,8,WOOD)
    def back_stock():
        for j in range(7): packet(a,3+j*20,3+(j%2)*3,17,22,(j+3)%6)
    a.face('front',0,22,99,back_stock)
    a.block(0,0,110,154,39,8,WOOD)
    def top_stock():
        for j in range(8): packet(a,2+j*18.8,2+(j%3)*3,17,27,j+2,j in (1,6))
    a.face('front',0,24,146,top_stock)
    for z in (12,75,126):
        a.block(0,37,z,155,44,7,WOOD)
    def merchandise():
        for row,y in enumerate([3,54]):
            for j in range(7):
                k=(j+row*2)%6
                is_cup=(row==1 and j!=3) or (row==0 and j==5)
                packet(a,4+j*21.4,y+(k%2)*2,18.5,25,k,is_cup)
            a.box(1,y+26,153,8,2,grad('#ffd3a0','#c58161'),'#694955',1.5)
            for j in range(5):
                a.box(8+j*29,y+29,11,3,1,CREAM,None)
        a.box(2,89,150,51,5,grad('#a2635d','#744b56'),'#735060',2)
        for x in (12,82):
            a.box(x,96,59,37,4,grad('#e3a77e','#ab7366'),'#6b4a59',1.4)
            a.box(x+5,101,49,27,3,None,'#ebba90',1)
            a.box(x+23,105,13,4,2,'#744c55',None)
        a.box(2,140,150,7,2,grad('#ab7868','#845659'),'#694955',1.5)
    a.face('front',0,80,161,merchandise)
    for u in (0,154):
        a.block(u-2,76,7,5,6,129,(CREAM,'#e4ae83','#a66a61'),sw=2)
    def side_trim():
        a.box(4,7,26,92,4,grad('#72546b','#463951'),INK,1.8)
        a.box(8,11,18,84,2,grad('#6bab9a','#316960'),None)
        a.letter(11,15,'24',11,CREAM,edge=0)
        for y in (37,54,71,87): a.line([(11,y),(23,y)],'#bfe2c0',2)
    a.face('side',155,7,121,side_trim)
    return a

def coffee_maker(a,u,v,z):
    a.block(u+2,v+1,z,47,36,12,DARK,sw=2)
    a.block(u+6,v,z+12,39,16,49,DARK,sw=2)
    a.block(u,v,z+60,48,38,19,(grad('#ffab81','#ff735f'),grad('#df605c','#a34456'),grad('#ae4654','#813955')),sw=2.4)
    def strip():
        a.box(4,4,16,9,2,'#2d3349',INK,1)
        a.box(7,7,10,3,1,MINT,None)
        for x in (26,34,42):a.oval(x,8,2,2,'#ffd18a',None)
    a.face('front',u,v+38,z+79,strip)
    def jug():
        a.path('M 5 6 L 25 6 L 29 10 L 27 28 Q 16 37 4 28 L 2 12 Z',grad('#dac8bc','#62758f'),INK,1.9)
        a.path('M 5 18 Q 16 14 26 18 L 25 27 Q 17 33 6 27 Z',grad('#c47b51','#633c42'),'#563d49',1)
        a.path('M 27 10 Q 40 7 35 22 Q 34 25 28 25',None,INK,3)
        a.box(4,4,22,5,2,'#51465c',INK,1)
        a.line([(7,11),(7,19)],'#fff3d8',1.4)
    a.face('front',u+8,v+33,z+49,jug)

def hot_bar():
    a=Art((640,512),(400,320)); a.origin=(99,142)
    a.shadow(175,241,177,50)
    a.block(2,4,0,217,75,7,DARK)
    a.block(0,0,6,220,78,59,(grad('#fbd2a4','#e3a578'),grad('#dc9971','#ad6a5c'),grad('#b77861','#824e58')))
    def case():
        for x,w in [(7,52),(66,67),(140,71)]:
            a.box(x,11,w,43,4,grad('#eba979','#bd7a63'),'#82565c',1.8)
            a.box(x+4,15,w-8,35,2,None,'#f0b991',1)
            a.line([(x+w*.42,19),(x+w*.58,19)],'#6d505e',3)
        a.box(136,33,21,15,2,'#473853',None)
        for y in (36,40,44):a.line([(139,y),(153,y)],'#b9877f',1)
    a.face('front',0,78,65,case)
    a.block(-3,-3,64,226,84,8,(grad('#ffefd1','#dbb699'),'#f0c098','#b08377'))
    coffee_maker(a,7,15,72)
    # Hotdog roller with visible chrome rails, rolls and glass sneeze guard.
    a.block(62,9,72,83,64,13,STEEL,sw=2.3)
    def roller():
        a.box(4,2,72,43,4,grad('#7f8499','#555975'),INK,1.6)
        for y in range(6,43,7):
            a.box(7,y,66,4,2,grad('#fdf8dc','#b5c7ce'),'#59596a',.8)
            a.line([(9,y+1),(71,y+1)],'#fff8e3',.8)
        for x,y in [(10,8),(41,14),(12,27),(42,34)]:
            a.box(x,y,24,8,4,grad('#ffab62','#bb4e43'),'#773f4b',1)
            a.line([(x+3,y+2),(x+20,y+2)],'#ffc181',.75)
    a.face('top',62,16,85,roller)
    p=a.iso
    a.glaze([p(63,14,131),p(144,14,131),p(144,53,119),p(63,53,119)],(184,225,230,48))
    a.glaze([p(63,53,119),p(144,53,119),p(144,65,85),p(63,65,85)],(168,215,221,44))
    a.glaze([p(74,14,131),p(96,14,131),p(80,53,119),p(69,53,119)],(235,255,239,42))
    a.line([p(63,65,84),p(63,53,119),p(63,14,131),p(144,14,131),p(144,53,119),p(144,65,84)],'#6f8796',2.2)
    a.line([p(63,53,119),p(144,53,119)],'#729dac',2)
    a.line([p(69,53,118),p(86,53,118),p(69,56,109)],'#e8f9e8',1.6)
    a.line([p(123,53,118),p(139,53,118),p(129,57,107)],'#ddf0e3',1.4)
    # Siopao steamer case with curved glass and buns.
    a.block(152,12,73,61,57,38,STEEL,sw=2)
    def steamfront():
        a.box(4,2,53,26,4,grad('#698fa0','#bfd5cb'),INK,1.5)
        for x in (13,29,45):
            a.path(f'M {x-7} 23 Q {x-8} 17 {x-3} 14 Q {x-1} 10 {x+1} 13 Q {x+7} 14 {x+7} 23 Z',grad('#fff7da','#d5a67d'),'#9f7770',.8)
            a.line([(x-1,14),(x+1,17)],'#bd8e74',.7)
        a.line([(8,8),(29,5),(49,5)],'#e8fff0',1.5)
        a.box(7,31,22,4,1,'#48475f',None)
        a.oval(49,33,2.4,2.4,MINT,None)
    a.face('front',152,69,111,steamfront)
    for j in range(3):
        x,y=p(166+j*14,37,114)
        a.path(f'M {x} {y} Q {x-7} {y-5} {x-2} {y-11} Q {x+2} {y-16} {x-1} {y-20}',None,'#fce9cf',1.6)
    return a

def slurpee():
    a=Art((448,512),(280,320)); a.origin=(100,209)
    a.shadow(122,271,98,38)
    a.block(0,0,0,105,56,10,DARK)
    a.block(1,0,8,103,55,143,(grad('#bcb4cd','#7d729d'),grad('#635684','#3e3c65'),grad('#6b608f','#443d62')))
    def flank():
        a.box(6,13,43,86,5,grad('#846a9f','#554a78'),INK,1.7)
        a.path('M 16 40 L 30 21 L 40 30 L 29 46 L 41 45 L 18 74 L 23 55 L 12 56 Z',grad('#ff98c8','#ed64b1'),'#b95a9a',1)
        for y in (109,114,119,124):a.line([(12,y),(43,y)],'#383451',2)
    a.face('side',104,0,151,flank)
    def fascia():
        a.box(4,5,95,18,3,'#282b4d','#8d6caa',1.5)
        a.letter(18,6,'FROST MIX',12,'#b4fffa','#487791',.45)
        a.box(7,28,89,48,4,grad('#243a62','#5b4074'),INK,2)
        for j in range(2):
            x=12+j*43
            a.box(x,31,36,41,6,grad('#dbfeff' if j==0 else '#ffdeed','#31cce8' if j==0 else '#f56bb4'),'#6a6393',1.4)
            a.path(f'M {x+3} 45 Q {x+12} 40 {x+20} 46 Q {x+28} 50 {x+33} 42 L {x+33} 66 Q {x+31} 70 {x+28} 70 L {x+6} 70 Q {x+3} 68 {x+3} 65 Z',grad('#4eddda' if j==0 else '#ff9bcc','#578ed9' if j==0 else '#be579d'),None)
            a.line([(x+6,49),(x+6,58)],'#f1fcff',2)
            a.oval(x+24,54,2.4,2.4,'#e3fbff',None)
            a.oval(x+27,60,1.4,1.4,'#fff6fc',None)
            a.box(x+12,71,14,10,3,DARK[1],INK,1.5)
            a.box(x+15,79,7,11,2,'#bec4dc',INK,1)
        a.box(9,88,85,42,5,grad('#29253e','#474768'),INK,1.6)
        for x in (29,73): a.oval(x,95,3,2,'#73f7e5',None)
        a.box(15,116,74,9,3,'#8c94a8','#3e3e5a',1)
        for x in range(20,86,5):a.line([(x,119),(x+2,122)],'#555772',1)
        a.line([(10,135),(91,135)],'#27e7d6',3)
        a.line([(10,140),(91,140)],'#fa73b9',2)
    a.face('front',1,55,151,fascia)
    a.block(-2,-3,145,110,61,9,(grad('#e0c7e5','#9d8ab4'),grad('#997fa7','#65547b'),'#6e608a'),sw=2)
    a.glow(126,137,80,52,'#48cdef',43)
    star(a,130,125,6,'#d9fff9')
    star(a,155,146,5,'#ffe6f9')
    return a

def checkout():
    a=Art((576,512),(360,320)); a.origin=(113,176)
    a.shadow(152,261,142,51)
    a.block(0,0,0,67,94,53,WOOD)
    a.block(67,43,0,119,51,53,WOOD)
    def drawers():
        for x,w in ((5,55),(65,44),(113,33),(150,30)):
            a.box(x,7,w,35,3,grad('#e1a07d','#a76762'),'#744f61',1.6)
            a.box(x+4,11,w-8,26,2,None,'#e6a888',.9)
            a.line([(x+w*.35,14),(x+w*.65,14)],'#593f53',2.8)
    a.face('front',0,94,53,drawers)
    def cabinet():
        a.box(5,8,40,32,4,grad('#a66d69','#6f495e'),'#573f54',1.6)
        a.box(10,11,30,23,2,'#68485e',None)
        for x,y in [(13,24),(24,20),(34,22)]:
            a.box(x,y,5,10,1,'#ecab7c','#5e4356',.8)
    a.face('side',186,43,53,cabinet)
    p=a.iso
    rim=[(-3,-3),(69,-3),(69,40),(189,40),(189,97),(-3,97)]
    for facet in ((0,1),(1,2),(2,3),(3,4),(4,5),(5,0)):
        q,r=[rim[i] for i in facet]
        a.poly([p(*q,54),p(*r,54),p(*r,61),p(*q,61)],'#bf866f',INK,2)
    a.poly([p(*q,61) for q in rim],grad('#ffe3b8','#db9f79'),INK,2.8)
    a.line([p(-1,94,62),p(186,94,62),p(186,42,62)],'#fff0c8',2)
    a.block(108,50,61,52,28,6,DARK,sw=1.8)
    a.block(119,52,67,23,11,17,STEEL,sw=1.7)
    a.block(100,38,82,62,13,45,DARK,sw=2.4)
    def screen():
        a.box(4,4,54,36,4,grad('#173f48','#287765'),'#79ccad',1.5)
        a.letter(8,6,'24/7',11,'#adffbb',edge=0)
        for i,w in enumerate((35,22,31)): a.line([(10,20+i*4),(10+w,20+i*4)],'#66dca9',1.2)
        a.oval(49,28,3,3,MINT,None)
        a.line([(37,12),(51,12)],'#c2ffe0',1)
    a.face('front',100,51,127,screen)
    a.block(108,64,67,42,21,4,STEEL,sw=1.3)
    def keys():
        for x in range(3,39,6):
            for y in range(4,18,4):a.box(x,y,4,2,0,'#494963',None)
        a.box(15,17,16,2,0,'#94e4c0',None)
    a.face('top',108,64,71,keys)
    a.block(73,56,61,24,22,8,DARK,sw=1.8)
    def scan():
        a.box(2,2,20,18,2,grad('#e77294','#7b4469'),INK,1)
        a.line([(4,11),(19,11)],'#ffb1a5',1.8)
        for x in (7,10,14,16): a.line([(x,6),(x,16)],'#ff92a2',.8)
    a.face('top',73,56,69,scan)
    a.block(12,14,62,42,33,4,(grad('#73b19e','#519b96'),'#4c777d','#3e6474'),sw=1.5)
    a.face('top',16,18,67,lambda:a.box(0,0,34,25,2,None,'#aae6c6',1))
    a.glow(210,142,60,46,'#82ffc5',43)
    return a
PEOPLE=[
    # skin light, skin shadow, hair light, hair shade, garment light, garment shade, trousers, shoes
    ('#ffdbb1','#ed9b77','#754a49','#3c2c3c','#4edca2','#15956f','#3d4a64','#63475b'),
    ('#ffcd9d','#db8b65','#493952','#29263e','#85eeec','#23a7c6','#52516a','#44516a'),
    ('#ffe0b6','#f1a783','#a5644f','#5a3542','#e6b6fb','#af7dce','#6a75a7','#986778'),
    ('#ce8968','#9a564d','#55414e','#342838','#acdc94','#52966f','#4c6484','#684b62'),
    ('#ffceae','#dc8c77','#614363','#352840','#ff9f9c','#e75978','#576694','#786087'),
    ('#ffdfb8','#e6a27d','#f9bf65','#bd704e','#ffe493','#d69742','#615978','#796171'),
]

def person(kind):
    a=Art((384,448),(192,224))
    sk,sh,hl,hd,cl,cd,pt,shoe=PEOPLE[kind]
    skin, hair, cloth=grad(sk,sh),grad(hl,hd),grad(cl,cd)
    a.shadow(97,203,58,15)
    if kind==5:
        a.glow(96,114,86,103,'#ffc868',87)
    if kind==1:
        a.path('M 107 44 C 127 24 152 38 156 57 Q 155 79 165 93 C 166 110 149 123 137 118 C 142 102 121 93 123 76 Z',hair,INK,2.6)
        a.path('M 143 60 Q 149 75 149 90',None,'#70556c',1.9)
        a.box(127,48,15,9,4,'#38c8c5',INK,1.5)
    elif kind==2:
        a.path('M 43 88 C 34 43 65 31 99 35 C 134 34 149 64 145 102 Q 145 122 130 134 Q 118 127 106 133 Q 82 137 63 133 Q 38 118 43 88 Z',hair,INK,3)
        a.path('M 48 93 Q 47 115 63 127',None,'#a36758',1.7)
    elif kind==4:
        a.path('M 45 87 C 33 43 57 30 95 30 C 138 28 156 62 150 99 Q 151 114 139 131 L 108 133 L 63 130 Q 47 122 45 87 Z',grad('#ffb09d','#c64d72'),INK,3)
        a.path('M 53 75 C 53 49 69 38 94 37 Q 127 36 138 61',None,'#ffd2b1',2.6)
    # Far arm, legs and two small shoes with turned toes.
    a.path('M 120 121 Q 135 122 142 137 L 146 150 Q 149 158 142 164 Q 136 168 131 162 L 121 148 Z',skin,INK,2.5)
    a.path('M 122 117 Q 135 119 141 133 L 145 144 Q 138 150 129 149 L 116 134 Z',cloth,INK,2.6)
    a.path('M 97 164 L 125 160 Q 126 174 123 192 Q 116 201 105 194 L 101 178 Z',pt,INK,2.7)
    a.path('M 68 163 L 100 169 L 95 191 Q 92 201 78 196 Q 72 192 71 186 Z',pt,INK,2.7)
    if kind in (2,4):
        a.path('M 76 183 L 92 185 L 90 195 L 78 196 Z',grad('#ffe2bf','#f1ae98'),INK,1.3)
        a.path('M 105 184 L 122 183 L 121 192 L 108 194 Z',grad('#ffe2bf','#edac94'),INK,1.3)
    a.path('M 106 190 Q 113 193 123 188 Q 134 189 137 197 Q 136 204 128 205 L 108 204 Q 104 202 106 190 Z',grad(shoe,'#3d334a'),INK,2.7)
    a.path('M 76 191 Q 82 195 92 191 Q 96 189 100 195 Q 104 201 99 206 Q 93 210 78 209 Q 71 208 71 202 Z',grad(shoe,'#423349'),INK,2.7)
    a.path('M 76 202 Q 86 205 97 202',None,'#e9bda3',1.6)
    a.path('M 110 199 Q 122 201 132 198',None,'#dba88f',1.5)
    # Main silhouette and separate garments.
    a.path('M 75 113 Q 86 106 108 110 Q 127 113 132 132 L 130 166 Q 120 177 98 177 Q 77 176 64 167 L 65 138 Q 65 127 75 113 Z',cloth,INK,2.9)
    a.path('M 84 107 L 83 119 Q 94 132 108 116 L 108 104 Z',skin,INK,2.1)
    if kind==0:
        a.path('M 73 119 L 87 116 L 99 128 L 110 116 L 122 119 L 127 164 Q 109 173 93 171 L 71 166 Z',grad('#1bb28a','#167462'),INK,1.8)
        a.path('M 74 121 L 82 117 L 94 128 L 90 140 Z',grad('#ffa762','#f46a46'),INK,1.5)
        a.path('M 111 116 L 121 121 L 111 139 L 104 128 Z',grad('#ffc176','#ed7948'),INK,1.5)
        a.line([(100,130),(103,168)],'#a3f2b0',1.5)
        a.box(106,139,17,10,2,CREAM,INK,1)
        a.letter(108,139,'24/7',6,'#226754',edge=0)
        a.box(78,154,16,8,1,'#167d66','#26665f',1.2)
    elif kind==1:
        a.path('M 72 117 L 78 115 L 87 134 L 112 133 L 118 116 L 125 119 L 119 136 L 129 169 Q 99 183 69 168 L 81 138 Z',grad('#5feae4','#2098ba'),INK,2)
        a.box(88,148,27,17,3,grad('#7de3df','#4cc0d0'),'#326d8d',1.5)
        a.path('M 94 151 Q 100 155 109 151',None,'#befff0',1.4)
        a.path('M 69 141 Q 60 132 58 140 Q 60 145 70 145 Q 61 149 62 155 Q 67 157 72 146',None,'#246180',2)
    elif kind==2:
        a.path('M 71 157 Q 95 163 125 155 L 132 179 Q 108 185 96 181 Q 79 184 64 176 Z',grad('#838cb5','#535e88'),INK,2)
        a.path('M 82 164 L 78 176',None,'#a2a6c4',1.3)
        a.path('M 112 164 L 114 178',None,'#a2a6c4',1.3)
        a.path('M 117 116 Q 97 140 77 165',None,'#654565',3.8)
        a.path('M 117 116 Q 97 140 77 165',None,'#f0b376',1.5)
        a.box(65,156,21,23,5,grad('#ffce90','#e18b68'),INK,2)
        a.line([(67,162),(83,162)],'#ffe6a7',1.5)
    elif kind==3:
        a.path('M 75 118 L 92 131 L 113 115 L 119 121 L 109 141 L 109 172 L 91 174 L 91 141 Z',grad('#fff0bf','#ebc496'),INK,1.7)
        a.line([(78,155),(88,156)],'#376e62',2.4)
        a.line([(113,156),(124,153)],'#376e62',2.4)
    elif kind==4:
        a.path('M 70 133 Q 96 145 128 131 L 127 148 Q 101 157 71 144 Z',grad('#ffbd9e','#f17c84'),None)
        a.line([(90,126),(88,141)],'#ffe0bd',1.6)
        a.line([(109,124),(109,138)],'#ffe0bd',1.6)
        a.path('M 81 160 Q 101 163 118 157 L 117 168 Q 99 174 83 167 Z',grad('#fe9ca0','#dc647a'),'#a84464',1.3)
    else:
        a.path('M 79 117 L 96 135 L 113 114 L 116 121 L 107 139 L 110 172 L 93 174 L 92 144 Z',grad('#75536b','#513e5d'),INK,1.5)
        a.path('M 75 122 L 86 118 L 98 134 L 84 141 Z',grad('#ffedaa','#e7b359'),'#98624f',1.7)
        a.path('M 110 118 L 120 121 L 117 137 L 102 135 Z',grad('#fff0a9','#dda252'),'#97604c',1.7)
        a.line([(110,151),(123,149)],'#b27255',1.6)
        a.oval(112,155,1.9,1.9,'#fff2bb',None)
    # Near sleeve and hand, bent selectively to carry a basket or drink.
    if kind in (1,3,4):
        a.path('M 70 129 Q 79 136 73 146 L 83 151 Q 89 153 87 159 Q 83 167 75 162 L 60 155 Q 55 150 57 141 Z',skin,INK,2.4)
    else:
        a.path('M 69 133 Q 78 140 73 149 L 68 164 Q 65 172 57 169 Q 51 167 54 159 L 56 138 Z',skin,INK,2.4)
    a.path('M 71 118 Q 80 119 81 128 L 76 144 Q 68 148 57 142 Q 56 129 64 121 Z',cloth,INK,2.6)
    a.path('M 59 139 Q 66 143 74 141',None,cl,1.6)
    # Head turned to the right, ears, cheek and facial accents.
    a.path('M 54 67 Q 62 40 93 38 C 117 35 138 52 137 77 Q 138 89 143 96 Q 146 101 138 105 Q 127 124 101 125 Q 71 125 59 110 Q 47 103 51 85 Z',skin,INK,2.9)
    a.oval(56,99,9.5,11.3,skin,INK,2)
    a.path('M 52 100 Q 53 94 58 98 L 59 103',None,sh,1.6)
    a.oval(84,102,8.5,4.2,'#e99482' if kind!=3 else '#bd6864',None)
    a.oval(132,98,5,3.5,'#ed9987' if kind!=3 else '#b76a65',None)
    a.path('M 100 100 Q 109 104 118 98 Q 116 111 108 112 Q 101 111 100 100 Z','#733a4b',INK,1.3)
    a.path('M 103 106 Q 109 104 114 106 Q 111 111 107 110 Z','#f19790',None)
    a.oval(91,89,3.6,5.6,'#382535',None)
    a.oval(126,86,3.2,5.3,'#382535',None)
    a.oval(92,87.2,1.15,1.4,'#fff4df',None)
    a.oval(127,84.6,1,1.25,'#fff4df',None)
    a.path('M 84 81 Q 90 77 96 80',None,hd,1.5)
    a.path('M 122 78 Q 126 75 131 77',None,hd,1.4)
    a.path('M 108 92 Q 112 90 114 93',None,sh,1.4)
    # Individually authored hair silhouettes and headwear.
    haircuts=[
        'M 48 89 Q 40 72 48 56 Q 54 35 84 34 Q 117 32 134 56 Q 141 66 134 76 L 124 68 Q 107 74 95 65 Q 85 76 71 76 Q 68 95 60 96 Z',
        'M 48 93 Q 42 82 45 65 Q 46 51 58 44 Q 57 32 72 34 Q 79 24 93 33 Q 110 24 119 38 Q 135 40 141 56 Q 149 73 134 79 L 130 67 Q 119 73 110 66 Q 102 76 93 70 Q 81 83 68 77 L 64 93 Q 55 89 48 93 Z',
        'M 47 103 C 35 83 44 51 61 42 C 80 27 117 30 131 52 Q 142 66 134 77 Q 124 74 117 59 Q 102 78 78 81 Q 73 103 76 120 Q 63 122 53 111 Z',
        'M 46 88 Q 34 80 42 68 Q 32 55 45 48 Q 44 34 58 33 Q 65 21 78 28 Q 89 19 101 28 Q 113 20 123 31 Q 137 29 141 42 Q 153 51 144 63 Q 150 76 137 81 L 129 70 Q 122 77 115 69 Q 104 80 94 72 Q 84 84 72 78 Q 66 89 57 89 Z',
        'M 48 97 Q 42 71 58 55 Q 74 40 98 42 Q 124 42 134 66 Q 140 74 134 82 Q 119 78 112 61 Q 108 76 91 79 Q 79 83 68 78 L 63 99 Z',
        'M 49 96 Q 37 84 46 66 Q 40 45 65 34 Q 76 26 87 31 Q 104 23 117 35 Q 139 33 144 50 Q 147 61 138 68 Q 126 66 124 58 Q 111 74 92 69 Q 83 80 70 79 L 64 97 Z',
    ]
    a.path(haircuts[kind],hair,INK,2.8)
    if kind==0:
        a.path('M 43 63 Q 35 43 58 30 C 82 13 118 24 131 46 L 134 58 Q 115 47 91 54 Q 71 59 51 68 Z',grad('#75e2b1','#1d9575'),INK,3)
        a.path('M 81 54 Q 99 47 135 49 Q 150 50 152 59 Q 153 64 144 67 Q 130 70 117 64 Q 100 60 84 64 Z',grad('#ffc174','#ed703f'),INK,2.6)
        a.path('M 53 49 Q 64 34 85 30',None,'#c9facd',2)
        a.box(86,32,26,14,5,CREAM,'#247b66',1.5)
        a.letter(89,32,'24/7',8,'#26644f',edge=0)
    elif kind==1:
        a.path('M 60 52 Q 68 39 77 47 Q 80 37 89 41',None,'#8b697b',2)
        a.path('M 100 41 Q 110 42 114 49',None,'#836479',2)
        a.box(61,69,16,5,2,'#67eadb','#37647c',1)
        a.oval(59,107,3,3,'#fdf0ab',INK,.8)
    elif kind==2:
        a.path('M 55 70 Q 58 55 74 46 Q 88 38 102 44',None,'#ce8b64',2.4)
        a.path('M 55 83 Q 51 97 58 108',None,'#ba775e',1.7)
        a.box(68,65,17,5,2,'#ffca82','#734751',1)
        star(a,78,64,4,'#fff0bd')
    elif kind==3:
        a.path('M 49 57 Q 50 48 61 48 Q 58 40 70 38 Q 73 31 82 34',None,'#876172',2)
        a.path('M 96 33 Q 108 31 111 42 Q 122 37 130 47',None,'#77586d',2)
        a.box(78,83,27,15,6,None,'#4b344b',1.9)
        a.box(118,80,22,15,6,None,'#4b344b',1.9)
        a.path('M 104 87 Q 111 82 119 85',None,'#4b344b',1.6)
    elif kind==4:
        a.path('M 54 75 Q 68 52 92 53 Q 111 51 125 63',None,'#87617a',2)
        a.line([(56,108),(59,117)],'#ffbdab',1.5)
    else:
        a.path('M 53 58 Q 61 39 81 41 Q 94 31 111 39',None,'#ffed9a',2.6)
        a.path('M 80 65 Q 96 61 101 51 Q 121 50 127 43',None,'#f8d182',2)
        a.oval(58,107,3.8,4.3,'#ffd76b','#a26654',1.25)
        star(a,143,38,9,'#ffe2a2'); star(a,153,138,7,'#ffeabb'); star(a,42,111,5,'#fff0ba')
    if kind==3:
        # Tilted woven shopping basket, carrying two colorful packs.
        a.path('M 48 157 L 88 156 L 84 181 Q 70 188 51 181 Z',grad('#f8827f','#b44e64'),INK,2.3)
        a.poly([(45,156),(61,149),(93,154),(85,164),(49,165)],'#834557',INK,1.6)
        a.poly([(55,156),(62,151),(70,153),(65,160)],'#ffd074',INK,1)
        a.poly([(69,157),(76,151),(86,153),(80,161)],'#9fdc95',INK,1)
        a.path('M 52 157 Q 53 141 69 145 Q 78 146 81 158',None,'#5c394d',2.3)
        for x in (55,61,67,73,79):a.line([(x,167),(x,180)],'#963e56',.9)
        a.line([(52,173),(83,173)],'#f6a08f',.9)
    if kind==4:
        a.path('M 73 144 L 92 144 L 90 162 Q 82 168 76 162 Z',grad('#ffe1a9','#b97b58'),INK,1.7)
        a.box(72,141,22,6,2,'#e3f5e3',INK,1.6)
        a.path('M 84 141 L 85 133 L 89 132',None,'#38afac',1.5)
        a.oval(83,154,3,3,'#e8837b',None)
    return a
def icon(kind):
    a=Art((256,256),(128,128))
    a.shadow(64,106,47,13)
    if kind=='coin_icon':
        a.oval(66,64,43,44,grad('#d67b31','#9d502f'),INK,3.8)
        a.oval(60,60,39,42,grad('#ffe69a','#efa238'),INK,3.3)
        a.oval(60,60,31,34,grad('#ffd267','#ffb944'),'#c98436',2.1)
        a.oval(60,60,25,28,grad('#ffefaa','#f8b94c'),'#ffe897',1.2)
        a.path('M 72 46 Q 59 35 49 48 Q 40 62 50 72 Q 60 82 73 71 L 69 65 Q 62 73 56 67 Q 51 61 55 53 Q 60 46 68 53 Z',grad('#f49835','#a65936'),'#b46b37',1.4)
        a.path('M 30 56 Q 30 40 43 29 Q 50 24 61 24',None,'#fff8c4',2.8)
        a.path('M 87 35 Q 92 46 93 52',None,'#fff3a8',2.3)
        star(a,94,28,9,'#fff1a5'); star(a,22,82,5,'#ffda7c')
    elif kind=='clipboard_icon':
        a.path('M 28 24 L 96 19 Q 104 19 104 27 L 106 100 Q 106 108 98 109 L 34 115 Q 26 115 25 107 L 21 34 Q 20 26 28 24 Z',grad('#dc9e74','#98616c'),INK,3.4)
        a.path('M 33 32 L 94 27 L 98 99 L 35 105 Z',grad('#fff7d6','#f8d8b6'),'#76515c',1.7)
        a.path('M 43 24 L 49 23 Q 51 13 60 12 Q 68 12 71 21 L 80 20 Q 85 20 86 26 L 86 34 L 44 38 Z',grad('#c6d5da','#858fa9'),INK,2.4)
        a.oval(60,19,3.5,3,'#53455f',None)
        for yy in (50,67,85):
            a.line([(41,yy),(45,yy+4),(52,yy-4)],'#229d7b',3.2)
            a.line([(61,yy-2),(85,yy-4)],'#a58887',2.4)
            a.line([(61,yy+3),(75,yy+2)],'#ccaa93',1.5)
    elif kind=='icon_ramen':
        a.path('M 25 69 Q 30 96 51 101 Q 63 104 78 99 Q 99 92 105 69 Z',grad('#fff5d5','#efb898'),INK,3)
        a.path('M 31 83 Q 69 101 97 83',None,'#ed746d',4)
        a.oval(65,66,42,19,grad('#fff5d1','#f4b28d'),INK,2.9)
        a.oval(65,66,36,14,grad('#cd714c','#9d4e48'),'#8d4d4a',1.6)
        for x,y in [(51,60),(63,67),(38,66),(79,61),(54,71)]:
            a.path(f'M {x-7} {y} Q {x-4} {y-5} {x} {y} Q {x+4} {y+5} {x+8} {y-1}',None,'#ffc76b',1.8)
        for x,y in [(39,60),(54,57),(65,60),(46,71),(73,69),(83,63),(60,72),(88,60)]:
            a.box(x,y,4,2,1,'#70cb88',None)
        a.oval(77,71,15,7,'#ffebbd','#92574d',1.2)
        a.oval(78,71,6,4,'#f8ac49',None)
        a.path('M 80 59 L 95 23 Q 97 19 100 21 Q 103 22 101 27 L 85 61 Z',grad('#c58e75','#8f5a5e'),INK,1.8)
        a.path('M 87 58 L 106 29 Q 108 26 110 28 Q 113 30 111 33 L 92 61 Z',grad('#d29771','#98605d'),INK,1.8)
        a.path('M 49 45 Q 43 41 48 35 Q 52 30 49 25',None,'#f0a895',2)
        a.path('M 65 43 Q 59 38 65 32 Q 69 27 66 22',None,'#ffd29a',2.4)
    elif kind=='icon_drink':
        a.path('M 47 31 L 80 31 L 81 44 Q 87 48 90 61 L 87 98 Q 86 108 64 109 Q 43 107 41 100 L 37 65 Q 37 52 46 44 Z',grad('#aff1d8','#39b5aa'),INK,3.1)
        a.box(45,23,37,14,4,grad('#d6fff0','#55c5b9'),INK,2.6)
        for x in range(50,80,5): a.line([(x,26),(x,33)],'#68b9b7',1)
        a.path('M 39 62 Q 63 56 89 63 L 87 90 Q 62 96 41 88 Z',grad('#f6f7bd','#c5e797'),'#45918a',1.9)
        a.path('M 62 64 Q 53 79 56 83 Q 63 90 71 83 Q 75 77 62 64 Z',grad('#50d9b4','#36a69a'),'#35938c',1)
        a.path('M 48 55 Q 52 47 53 42',None,'#e9ffe7',2.1)
        for x,y in [(78,51),(74,98),(49,95)]: a.oval(x,y,2,1.8,'#dcfff2',None)
        star(a,98,46,7,'#bbf8e3')
    elif kind=='icon_coffee':
        a.path('M 36 43 L 93 43 L 87 96 Q 85 105 65 108 Q 45 106 42 97 Z',grad('#f8dfb0','#9b695a'),INK,3)
        a.path('M 39 60 Q 64 51 90 61 L 87 93 Q 65 103 43 94 Z',grad('#bd835c','#78494e'),'#7a5353',1.7)
        for x,y in [(52,65),(73,61),(80,74),(62,80)]:
            a.poly([(x-5,y),(x+2,y-3),(x+6,y+3),(x+1,y+7),(x-4,y+5)],'#ddaf88','#aa7464',1)
        a.path('M 39 71 Q 66 82 89 71 L 87 92 Q 65 105 43 92 Z',grad('#fff2c4','#e0bc8a'),'#9e6557',1.6)
        a.oval(65,86,9,6,'#c18452','#a56e4d',1)
        a.path('M 62 89 Q 63 85 69 82',None,'#f9d8a6',1.2)
        a.box(33,36,63,11,4,grad('#e3f6eb','#a5c7cc'),INK,2.4)
        a.path('M 41 35 Q 48 23 65 24 Q 81 23 89 35 Z',grad('#e7f9f0','#9fced1'),INK,1.8)
        a.path('M 72 36 L 79 15 L 91 13',None,'#347977',5.6)
        a.path('M 72 35 L 79 15 L 91 13',None,'#77e0c2',3.3)
        star(a,101,56,7,'#ffe7ac')
    elif kind=='icon_hotdog':
        a.path('M 22 78 C 22 65 51 47 80 36 Q 102 27 112 39 C 121 55 101 76 77 89 C 56 101 24 109 22 78 Z',grad('#ffd790','#d48756'),INK,3.4)
        a.path('M 26 79 Q 36 56 88 38 Q 103 34 110 41 C 112 51 97 65 78 75 C 54 89 34 91 26 79 Z',grad('#fff0aa','#f3ae64'),'#aa674f',2)
        a.path('M 21 74 C 28 62 64 45 85 34 Q 100 23 112 31 Q 123 40 109 51 C 93 65 50 88 33 88 Q 23 88 21 74 Z',grad('#ffac80','#d35756'),INK,2.6)
        a.path('M 30 74 C 50 64 67 58 96 38 Q 104 32 108 36',None,'#ffc69a',2.3)
        a.path('M 36 77 C 38 64 47 74 53 64 C 56 55 63 65 69 55 C 73 48 81 53 85 46 Q 88 39 99 41',None,'#ffe268',3.3)
        a.path('M 32 91 Q 61 94 93 71',None,'#ffebaa',2.2)
        for x,y in [(51,90),(61,86),(75,82),(83,76),(91,74)]:a.oval(x,y,1.2,.8,'#bc764e',None)
    else:
        a.path('M 38 45 L 92 45 L 86 101 Q 84 109 65 111 Q 46 109 44 101 Z',grad('#d5ffff','#7baddc'),INK,3)
        a.path('M 41 57 Q 51 53 64 58 Q 76 62 89 53 L 87 80 Q 66 88 44 81 Z',grad('#7df9ee','#3dbbde'),None)
        a.path('M 44 81 Q 63 79 86 74 L 84 100 Q 73 109 65 107 Q 53 107 47 100 Z',grad('#ffb1d6','#dc69b9'),None)
        a.path('M 38 44 Q 38 30 53 28 Q 54 21 64 21 Q 74 21 77 28 Q 90 30 92 44 Z',grad('#eccbff','#f38dc5'),INK,2.2)
        a.path('M 45 37 Q 51 31 62 33 Q 73 34 82 38',None,'#ffd9ed',1.8)
        a.box(34,42,62,10,4,grad('#dcfff2','#9dcdd6'),INK,2.2)
        a.path('M 70 36 L 77 14 L 91 13',None,'#ab527f',5.4)
        a.path('M 70 35 L 77 14 L 91 13',None,'#ffb388',3.1)
        a.path('M 64 62 L 57 76 L 65 77 L 61 92 L 75 74 L 67 73 L 72 62 Z',grad('#fcffc4','#ffde7e'),'#aa768d',1.3)
        a.line([(47,60),(50,75)],'#eaffec',2)
        star(a,101,29,8,'#ffd6f4'); star(a,29,57,5,'#bbfff2')
    return a

ICONS=('coin_icon','clipboard_icon','icon_ramen','icon_drink','icon_coffee','icon_hotdog','icon_slurpee')
CHARACTERS=('manager','cashier_helper','customer_1','customer_2','customer_3','customer_vip')
RECIPES={
    'room/store_shell':room,
    'props/drink_cooler':cooler,'props/snack_shelf':shelf,
    'props/hot_food_bar':hot_bar,'props/slurpee_machine':slurpee,
    'props/checkout_counter':checkout,
    **{f'characters/{name}':lambda i=i:person(i) for i,name in enumerate(CHARACTERS)},
    **{f'ui/{name}':lambda name=name:icon(name) for name in ICONS},
}
EXPECTED={'room/store_shell':(1080,1200),'props/drink_cooler':(512,512),
          'props/snack_shelf':(512,512),'props/hot_food_bar':(640,512),
          'props/slurpee_machine':(448,512),'props/checkout_counter':(576,512),
          **{f'characters/{name}':(384,448) for name in CHARACTERS},
          **{f'ui/{name}':(256,256) for name in ICONS}}

def verify():
    for name,size in EXPECTED.items():
        path=ROOT/'assets'/f'{name}.png'
        with Image.open(path) as im:
            im.load()
            assert im.format=='PNG' and im.mode=='RGBA' and im.size==size,path
            a=im.getchannel('A'); hist=a.histogram()
            assert hist[0]>0 and hist[255]>0 and sum(hist[1:255])>0,path
            assert all(a.getpixel(xy)==0 for xy in [(0,0),(0,size[1]-1),(size[0]-1,0),(size[0]-1,size[1]-1)]),path
            assert path.stat().st_size>0,path
            print(f'{path} | {size[0]}x{size[1]} | RGBA | alpha 0..255 | transparent {hist[0]:,} | {path.stat().st_size:,} bytes')

def preview(path):
    sheet=Image.new('RGB',(1450,1100),'#252033')
    draw=ImageDraw.Draw(sheet)
    font=ImageFont.truetype('segoeuib.ttf',22)
    small=ImageFont.truetype('segoeui.ttf',15)
    draw.text((25,19),'RUSH MART 24/7    /    PHASE 1 ART KIT',fill='#ffe8ca',font=font)
    panels=[
        ('room/store_shell',18,60,570,658),
        *[(f'props/{name}',615+269*(i%3),63+248*(i//3),248,229)
          for i,name in enumerate(('drink_cooler','snack_shelf','hot_food_bar','slurpee_machine','checkout_counter'))],
        *[(f'characters/{name}',610+136*i,565,125,211) for i,name in enumerate(CHARACTERS)],
        *[(f'ui/{name}',25+200*i,841,175,197) for i,name in enumerate(ICONS)],
    ]
    for name,x,y,w,h in panels:
        draw.rounded_rectangle((x,y,x+w,y+h),radius=17,fill='#433951',outline='#69536b',width=1)
        with Image.open(ROOT/'assets'/f'{name}.png') as im:
            im.thumbnail((w-10,h-29),Image.Resampling.LANCZOS)
            sheet.paste(im,(x+(w-im.width)//2,y+(h-23-im.height)//2),im)
        label=name.split('/')[-1].replace('icon_','').replace('_',' ').upper()
        draw.text((x+w/2,y+h-15),label,fill='#f2d7c8',font=small,anchor='mm')
    sheet.save(path)

def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--verify-only',action='store_true')
    cli.add_argument('--preview',type=Path,metavar='PATH',help='optional contact sheet for visual QA')
    args=cli.parse_args()
    if not args.verify_only:
        for name,factory in RECIPES.items():
            path=ROOT/'assets'/f'{name}.png'
            path.parent.mkdir(parents=True,exist_ok=True)
            factory().result().save(path,optimize=True)
    verify()
    if args.preview: preview(args.preview)

if __name__=='__main__':
    main()
