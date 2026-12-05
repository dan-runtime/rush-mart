"""Build the Main Mart visual test with Blender 5.2.4.
Optional script arguments: -- --draft (half-res QA) or -- --scene-only (save only).
The default engine is Cycles CPU. Use -- --eevee for the optional EEVEE path.
All generated files stay beside this script. Source art is read and packed.
"""
import math
import random
import sys
from pathlib import Path
import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parent
ART = OUT.parents[1] / 'assets/themes/cozy_mart/characters'
args = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
draft = '--draft' in args
rng = random.Random(27)
pi = math.pi

bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene
s.render.engine = 'BLENDER_EEVEE' if '--eevee' in args else 'CYCLES'
if s.render.engine == 'CYCLES':
    s.cycles.device = 'CPU'
    s.cycles.samples = 24 if draft else 144
    # OIDN can exhaust host commit on this Windows install. Use adaptive CPU samples instead.
    s.cycles.use_denoising = False
    s.cycles.adaptive_threshold = .045 if draft else .018
    s.cycles.max_bounces = 5
    s.cycles.transparent_max_bounces = 12
s.render.resolution_x, s.render.resolution_y = 1080, 1920
s.render.resolution_percentage = 50 if draft else 100
s.render.threads_mode = 'FIXED'
s.render.threads = 12
s.render.image_settings.color_mode = 'RGB'
s.render.use_persistent_data = False
s.view_settings.view_transform = 'AgX'
s.view_settings.look = 'AgX - Medium High Contrast'
s.view_settings.exposure = -.28
s.world = bpy.data.worlds.new('Warm daylight bounce')
bg = s.world.node_tree.nodes['Background']
bg.inputs[0].default_value = (.76,.64,.54,1)
bg.inputs[1].default_value = .22

def collection(name):
    c = bpy.data.collections.new(name)
    s.collection.children.link(c)
    return c

shell = collection('01 | Room shell and practical lighting')
props = collection('02 | Fixtures and store stock')
cast = collection('03 | Packed cozy_mart cast')
studio = collection('04 | Locked camera and studio lights')

def rgb(h):
    c = [int(h[i:i+2], 16)/255 for i in (0,2,4)]
    return tuple(x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in c)+(1,)

def mat(name, h, rough=.43, metal=0, emit=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = rgb(h)
    p = m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value = m.diffuse_color
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    if emit:
        p.inputs['Emission Color'].default_value = m.diffuse_color
        p.inputs['Emission Strength'].default_value = emit
    return m

def grain(m, a, b, scale, stretch):
    n,l = m.node_tree.nodes,m.node_tree.links
    tex = n.new('ShaderNodeTexCoord')
    v = n.new('ShaderNodeVectorMath')
    v.operation = 'MULTIPLY'
    v.inputs[1].default_value = stretch
    l.new(tex.outputs['Generated'], v.inputs[0])
    q = n.new('ShaderNodeTexNoise')
    q.inputs['Scale'].default_value = scale
    q.inputs['Detail'].default_value = 2
    l.new(v.outputs[0],q.inputs[0])
    mix = n.new('ShaderNodeMixRGB')
    mix.inputs[1].default_value, mix.inputs[2].default_value = rgb(a), rgb(b)
    l.new(q.outputs['Fac'],mix.inputs[0])
    l.new(mix.outputs[0],n['Principled BSDF'].inputs['Base Color'])

oak = mat('Honey oak #D99B58','D99B58')
grain(oak,'C98A49','EDB171',11,(.37,3.1,2))
edge = mat('End grain #C48342','C48342')
grain(edge,'B3713A','D49A60',12,(.6,3,2))
light_oak = mat('Pale cut oak','F1BC80')
dark = mat('Toasted seams','975D3C')
cream = mat('Vanilla enamel','FFF0D6')
wall = mat('Warm cream plaster #FCEBD6','FCEBD6',.83)
grain(wall,'F6E4CD','FFF2E2',122,(2,2,.7))
trim = mat('Peach dado','E8B58C',.65)
wainscot = mat('Raised cream panel','F4DFC5',.72)
mint = mat('Pastel mint #9BE5CE','9BE5CE')
deep = mat('Deep seafoam','5A9B89')
pale = mat('Pale mint','C8F0DB')
pink = mat('Pastel pink #F8A5C2','F8A5C2')
coral = mat('Strawberry enamel','ED8E90')
rose = mat('Rose ink','A75857')
teal = mat('Blue spruce ink','376D64')
brass = mat('Brushed brass','DAA36E',.33,.42)
lamp = mat('Glazed custard','F0AD57')
glow = mat('Warm pendant diffuser','FFE2A3',emit=2.3)
strip = mat('Case lighting','FFF4CE',emit=.85)
glint = mat('Soft edge reflection','E8FAF3',emit=.15)
icy = mat('Cool case liner','DFE5DC')
window = mat('Frosted jade glass','C2E7DA',.28,emit=.08)
grain(window,'9DCBBC','E8F1D8',3,(1,1,.8))
leaf1 = mat('Frosted eucalyptus','A3C7A8')
leaf2 = mat('Frosted fern','D4DEAD')
steel = mat('Satin champagne','BCB5A5',.36,.21)
bread = mat('Golden baked bread','E99E54')
crust = mat('Golden scored accents','FBCB86')
bao = mat('Steamed dough','FFF1D8')
sausage = mat('Grilled filling','C75E43')
mustard = mat('Mustard ribbon','F8BF4E')
paper = mat('Cream paper labels','FFF4DD')
choc = mat('Cocoa','9E614B')
flavors = [mat(n,c) for n,c in zip(('Guava','Apricot','Pistachio','Blueberry','Tangerine','Melon','Vanilla peach','Berry'),
    ('EE919F','F6C45E','B1CE82','B3A4E5','F3A067','91D6BB','F7D5B1','C47791'))]
blue = mat('Blue ice crystals','52CBDD',emit=.12)
grain(blue,'44B7D3','B9F3EF',26,(1,1,1))

def make_glass():
    m=bpy.data.materials.new('Display glass | light transmission and soft reflection')
    m.diffuse_color=(.67,.86,.84,.16)
    n,l=m.node_tree.nodes,m.node_tree.links
    n.clear()
    out=n.new('ShaderNodeOutputMaterial')
    t=n.new('ShaderNodeBsdfTransparent')
    t.inputs[0].default_value=(.985,.994,.99,1)
    g=n.new('ShaderNodeBsdfGlossy')
    g.inputs['Roughness'].default_value=.18
    g.inputs['Color'].default_value=(.85,.94,1,1)
    mix=n.new('ShaderNodeMixShader')
    mix.inputs[0].default_value=.071
    l.new(t.outputs[0],mix.inputs[1])
    l.new(g.outputs[0],mix.inputs[2])
    l.new(mix.outputs[0],out.inputs[0])
    return m

glass=make_glass()

def obj(name,data,coll,parent=None,at=(0,0,0)):
    o=bpy.data.objects.new(name,data)
    coll.objects.link(o)
    o.parent=parent
    o.location=at
    return o

room=obj('Room grid | local X runs left, local Y runs right',None,shell)
room.rotation_euler.z=-pi/2

class Frame:
    def __init__(self,name,at,angle=0,coll=props):
        self.coll=coll
        self.root=obj(name,None,coll,room,at)
        self.root.rotation_euler.z=angle
        self.root.empty_display_size=.25

def mesh(name,verts,faces):
    m=bpy.data.meshes.new(name)
    m.from_pydata(verts,[],faces)
    m.update()
    return m

def assign(o,m):
    o.material_slots[0].link='OBJECT'
    o.material_slots[0].material=m

cube_cache={}
def box(f,name,at,dim,m,r=.035,angle=0):
    key=tuple(round(v,5) for v in dim)
    if key not in cube_cache:
        a,b,c=(v/2 for v in key)
        v=[(-a,-b,-c),(a,-b,-c),(a,b,-c),(-a,b,-c),(-a,-b,c),(a,-b,c),(a,b,c),(-a,b,c)]
        q=mesh('Manufactured block',v,[(3,2,1,0),(4,5,6,7),(0,1,5,4),
                                     (1,2,6,5),(2,3,7,6),(3,0,4,7)])
        q.materials.append(cream)
        cube_cache[key]=q
    o=obj(name,cube_cache[key],f.coll,f.root,at)
    assign(o,m)
    o.rotation_euler.z=angle
    if r:
        b=o.modifiers.new('Soft rounded edge','BEVEL')
        b.width=min(r,min(dim)*.48)
        b.segments=3
        b.harden_normals=True
    return o

lathe_cache={}
def lathe(f,name,at,profile,m,seg=16):
    key=(seg,tuple(profile))
    if key not in lathe_cache:
        v=[(r*math.cos(2*pi*i/seg),r*math.sin(2*pi*i/seg),z) for r,z in profile for i in range(seg)]
        fs=[tuple(reversed(range(seg)))]
        for j in range(len(profile)-1):
            for i in range(seg):
                a,b=j*seg+i,j*seg+(i+1)%seg
                fs.append((a,b,b+seg,a+seg))
        fs.append(tuple(range(len(v)-seg,len(v))))
        q=mesh('Turned profile',v,fs)
        q.materials.append(cream)
        for p in list(q.polygons)[1:-1]:
            p.use_smooth=True
        lathe_cache[key]=q
    o=obj(name,lathe_cache[key],f.coll,f.root,at)
    assign(o,m)
    return o

def cyl(f,name,at,r,h,m,seg=20):
    b=min(h*.27,r*.20)
    return lathe(f,name,at,[(r-b,-h/2),(r,-h/2+b),(r,h/2-b),(r-b,h/2)],m,seg)

sphere=[(max(.001,math.cos(i*pi/12)),math.sin(i*pi/12)) for i in range(-6,7)]
def oval(f,name,at,scale,m,angle=0):
    o=lathe(f,name,at,sphere,m,20)
    o.scale=scale
    o.rotation_euler.z=angle
    return o

def line(f,name,pts,m,r=.012):
    d=bpy.data.curves.new(name,'CURVE')
    d.dimensions='3D'
    d.bevel_depth=r
    d.bevel_resolution=2
    q=d.splines.new('POLY')
    q.points.add(len(pts)-1)
    for p,v in zip(q.points,pts):
        p.co=(*v,1)
    d.materials.append(m)
    return obj(name,d,f.coll,f.root)

def label(f,body,at,size,m):
    d=bpy.data.curves.new('Printed lettering','FONT')
    d.body=body
    d.align_x='CENTER'
    d.align_y='CENTER'
    d.size=size
    d.extrude=.0009
    d.materials.append(m)
    o=obj(body,d,f.coll,f.root,at)
    o.rotation_euler=(pi/2,0,pi)
    return o

def pane(f,name,v,m=glass):
    d=mesh(name,v,[(0,1,2,3)])
    d.materials.append(m)
    return obj(name,d,f.coll,f.root)

def wp(p):
    return Vector((p[1],-p[0],p[2]))

def area(name,p,target,w,color,size,coll=studio):
    d=bpy.data.lights.new(name,'AREA')
    d.energy,d.color,d.shape,d.size=w,color,'DISK',size
    o=obj(name,d,coll,at=wp(p))
    o.rotation_euler=(wp(target)-o.location).to_track_quat('-Z','Y').to_euler()

def tiles():
    m=mat('Checker tile #FFF5E4 and #F7D1B2','FFF5E4',.59)
    n,l=m.node_tree.nodes,m.node_tree.links
    g=n.new('ShaderNodeNewGeometry')
    sep=n.new('ShaderNodeSeparateXYZ')
    l.new(g.outputs['Position'],sep.inputs[0])
    def calc(op,*xs):
        q=n.new('ShaderNodeMath')
        q.operation=op
        for i,x in enumerate(xs):
            if isinstance(x,(int,float)):
                q.inputs[i].default_value=x
            else:
                l.new(x,q.inputs[i])
        return q.outputs[0]
    uv=[calc('MULTIPLY',sep.outputs['X'],1/1.08),calc('MULTIPLY',sep.outputs['Y'],-1/1.08)]
    parity=calc('FLOORED_MODULO',calc('ADD',*(calc('FLOOR',a) for a in uv)),2)
    fr=[calc('FRACT',a) for a in uv]
    seam=calc('LESS_THAN',calc('MINIMUM',*(calc('MINIMUM',a,calc('SUBTRACT',1,a)) for a in fr)),.006)
    ck=n.new('ShaderNodeMixRGB')
    ck.inputs[1].default_value,ck.inputs[2].default_value=rgb('FFF5E4'),rgb('F7D1B2')
    l.new(parity,ck.inputs[0])
    grout=n.new('ShaderNodeMixRGB')
    grout.inputs[2].default_value=rgb('F5E3CB')
    l.new(seam,grout.inputs[0])
    l.new(ck.outputs[0],grout.inputs[1])
    p=n['Principled BSDF']
    l.new(grout.outputs[0],p.inputs['Base Color'])
    noise=n.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value=8
    l.new(g.outputs['Position'],noise.inputs[0])
    bump=n.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value=.13
    bump.inputs['Distance'].default_value=.023
    l.new(noise.outputs['Fac'],bump.inputs['Height'])
    l.new(bump.outputs[0],p.inputs['Normal'])
    return m

arch=Frame('Architecture',(0,0,0),coll=shell)
box(arch,'Continuous slab, tile pitch 1.08',(24,24,-.10),(48,48,.20),tiles(),0)
left=Frame('Back-left wall',(0,0,0),coll=shell)
right=Frame('Back-right wall',(0,0,0),-pi/2,shell)
for f,sign in ((left,1),(right,-1)):
    box(f,'Full-bleed wall, inside face at zero',(sign*24,-.14,10.59),(48,.28,18.82),wall,0)
    box(f,'Recessed cream dado backing',(sign*24,-.158,.59),(48,.244,1.18),wainscot,0)
    box(f,'Flush peach baseboard',(sign*24,-.027,.105),(48,.052,.21),trim,.016)
    box(f,'Flush dado rail',(sign*24,-.024,1.08),(48,.046,.12),trim,.02)
    for j in range(15):
        box(f,'Lower wall inset',(sign*(.65+j*1.31),-.016,.59),(1.23,.030,.83),wall,.012)
box(arch,'Rounded corner bead',(.077,.077,4.65),(.154,.154,9.3),trim,.062)
box(arch,'Cream corner reed',(.081,.151,4.65),(.026,.017,9.29),wainscot,.007)

def sash(f,x,z,w,h):
    box(f,'Window rebate',(x,.003,z),(w+.18,.058,h+.18),trim,.075)
    box(f,'Rounded jade sash',(x,.055,z),(w+.08,.126,h+.08),deep,.058)
    box(f,'Frosted window panel',(x,.125,z),(w-.06,.036,h-.065),window,.048)
    for dx,dz,rx,rz,a in [(-.40,.19,.18,.08,-.48),(-.31,.26,.23,.10,.32),
                          (.27,-.21,.25,.09,-.34),(.42,-.26,.20,.10,.36)]:
        o=oval(f,'Frosted leaf shape',(x+dx*w,.145,z+dz*h),(rx*w,.003,rz*h),rng.choice((leaf1,leaf2)))
        o.rotation_euler.y=a
    for j in (-1,1):
        box(f,'Vertical muntin',(x+j*w/6,.157,z),(.047,.042,h),pale,.015)
    box(f,'Horizontal muntin',(x,.157,z+.08*h),(w,.044,.043),pale,.015)
    box(f,'Rounded oak window ledge',(x,.15,z-h/2),(w+.21,.25,.093),light_oak,.038)
sash(left,4.13,3.27,5.90,.93)
sash(right,-4.84,2.99,3.3,.91)

def pendant(u,v,z):
    f=Frame('Honey pendant',(u,v,z),coll=shell)
    cyl(f,'Brass cord',(0,0,.38),.021,.56,brass)
    cyl(f,'Ceiling cap',(0,0,.666),.11,.057,brass)
    lathe(f,'Spun custard shade',(0,0,0),[(.37,-.10),(.42,-.078),(.415,-.022),(.34,.038),
            (.245,.109),(.14,.159),(.073,.179)],lamp,40)
    cyl(f,'Glowing opal underside',(0,0,-.105),.370,.044,glow,40)
    cyl(f,'Polished pendant lip',(0,0,-.081),.423,.024,brass,40)
    area('Local honey pool',(u,v,z-.15),(u+.2,v+.2,.2),54,(1,.73,.45),.65,shell)

pendant(2.36,1.50,4.13)
pendant(.92,5.23,4.03)
area('Daylight through softbox',(7,9,13),(6,6,0),2860,(1,.88,.75),8)
area('Broad daylight fill',(18,16,10),(8,9,0),1740,(1,.97,.92),12)
area('Cool soft shelf edge',(2.2,13,8.5),(4.5,4,1),620,(.85,.92,1),7)
area('Foreground bounce',(25,24,13),(20,20,0),2300,(1,.91,.79),16)

def mount(name,axis,center,width):
    f=Frame(name,(center,0,0) if axis=='X' else (0,center,0),0 if axis=='X' else -pi/2)
    f.root['wall_axis_in_room_grid']=axis
    f.root['wall_gap_scene_units']=0.0
    f.root['floor_gap_scene_units']=0.0
    f.root['width_scene_units']=width
    return f


# Product meshes share rounded profiles but use per-object color variants.
def bottle(f,x,y,z,c,kind=0):
    ps=[
        [(.046,0),(.061,.019),(.061,.203),(.055,.231),(.030,.251),(.030,.282)],
        [(.055,0),(.067,.017),(.067,.175),(.059,.210),(.034,.233),(.032,.250)],
        [(.048,0),(.062,.015),(.062,.222),(.052,.243)]][kind]
    lathe(f,'Pastel bottled drink',(x,y,z),ps,c)
    cyl(f,'Cream ribbed cap',(x,y,z+ps[-1][1]+.012),.037 if kind<2 else .052,.034,cream)
    r=[.062,.068,.063][kind]
    lathe(f,'Printed drink wrap',(x,y,z),[(r,.070),(r,.161)],paper)
    oval(f,'Fruit label illustration',(x,y+r+.002,z+.112),(.024,.005,.024),c)
    oval(f,'Fruit leaf',(x+.012,y+r+.003,z+.137),(.012,.005,.007),deep)

def pouch(f,x,y,z,c,kind=0,k=1,front=1):
    w,h=.195*k,.270*k
    box(f,'Soft pillow pack',(x,y,z+h/2),(w,.112*k,h),c,.036*k)
    for zz in (.022*k,h-.020*k):
        box(f,'Crimped wrapper edge',(x,y,z+zz),(w*.98,.108*k,.023*k),c,.008)
    oval(f,'Printed snack badge',(x,y+front*.058*k,z+h*.54),(.064*k,.004,.059*k),paper)
    for j in (-1,1):
        o=oval(f,'Biscuit illustration',(x+j*.016*k,y+front*.063*k,z+h*.54+j*.013*k),
               (.026*k,.005,.018*k),choc if kind==1 else bread)
        o.rotation_euler.y=-.56

def tub(f,x,y,z,c,k=1,front=1):
    o=lathe(f,'Tapered dessert cup',(x,y,z),[(.069,0),(.079,.014),(.10,.157),(.107,.171)],c)
    o.scale=(k,)*3
    cyl(f,'Cream cup rim',(x,y,z+.180*k),.109*k,.035*k,cream)
    cyl(f,'Tinted lid',(x,y,z+.197*k),.088*k,.014*k,c)
    oval(f,'Dessert cup sticker',(x,y+front*.095*k,z+.105*k),(.052*k,.004,.036*k),paper)
    oval(f,'Printed dessert emblem',(x,y+front*.10*k,z+.105*k),(.025*k,.005,.015*k),bread)

def loaf(f,x,y,z,kind):
    if kind==0:
        oval(f,'Baguette',(x,y,z+.083),(.144,.093,.082),bread)
        for j in (-1,0,1):
            line(f,'Scored crust',[(x+j*.06-.014,y-.035,z+.152),(x+j*.06+.008,y+.02,z+.163),
                (x+j*.06+.023,y+.042,z+.146)],crust,.009)
    elif kind==1:
        for j in range(-2,3):
            oval(f,'Layered croissant',(x+j*.041,y-.014*j*j,z+.075),
                 (.044,.063-abs(j)*.008,.066-abs(j)*.011),bread if j%2 else crust,-j*.20)
    else:
        oval(f,'Round breakfast roll',(x,y,z+.070),(.106,.082,.069),bread)
        for j in range(5):
            a=j*2*pi/5
            oval(f,'Tiny sesame crumb',(x+.043*math.cos(a),y+.034*math.sin(a),z+.132),
                 (.010,.005,.003),crust,a)

def chiller():
    w,d,h=2.42,.98,2.64
    f=mount('wall_chiller','X',1.57,w)
    box(f,'Continuous flush back',(0,.046,h/2),(w,.092,h-.10),deep,.033)
    box(f,'Rounded compressor plinth',(0,d/2,.185),(w,d,.37),pale,.078)
    box(f,'Ivory grille plate',(0,d+.011,.196),(w-.17,.042,.193),cream,.032)
    for row in range(3):
        for j in range(3):
            box(f,'Vent slot',((j-1)*.75,d+.034,.146+row*.049),(.65,.012,.019),steel,.008)
    for x in (-w/2+.074,w/2-.074):
        box(f,'Seafoam insulated end',(x,d/2,1.444),(.148,d,2.29),mint,.066)
    box(f,'Soft cooler crown',(0,d/2,2.55),(w+.022,d,.19),mint,.075)
    box(f,'Enamel cooler placard',(0,d+.022,2.553),(.85,.049,.111),pale,.026)
    label(f,'C H I L L E D',(0,d+.052,2.552),.083,teal)
    box(f,'Cool case rear liner',(0,.139,1.43),(w-.30,.09,2.08),icy,.03)
    for k,x in enumerate((-.755,0,.755)):
        for row in range(5):
            z=.465+row*.385
            box(f,'Lit cream shelf',(x,.52,z-.025),(.705,.763,.05),cream,.019)
            for col in range(5):
                bottle(f,x+(col-2)*.133,.721,z,flavors[(k*3+row*2+col)%8],(row+k)%3)
                if col in (1,3):
                    bottle(f,x+(col-2)*.133+.04,.475,z,flavors[(col+row+4)%8],(row+k+1)%3)
        for side in (-1,1):
            box(f,'Rounded door stile',(x+side*.350,d,1.425),(.052,.087,2.09),deep,.023)
        for z in (.391,2.456):
            box(f,'Rounded door rail',(x,d,z),(.72,.087,.059),deep,.025)
        pane(f,'Cooler door glass',[(x-.34,d,.415),(x+.34,d,.415),(x+.34,d,2.430),(x-.34,d,2.430)])
        line(f,'Door glass corner glint',[(x-.308,d+.008,2.251),(x-.184,d+.008,2.405),
            (x-.114,d+.008,2.405)],glint,.008)
        box(f,'Rounded ivory pull',(x+.267,d+.063,1.36),(.045,.067,.33),cream,.02)
        box(f,'Case diffuser',(x,.64,2.41),(.59,.085,.023),strip,.009)

def grocery(i,center):
    w=2.43
    f=mount(f'wall_grocery_{i}','X',center,w)
    box(f,'Continuous flush cabinet back',(0,.071,1.23),(w,.142,2.46),edge,.03)
    box(f,'Toasted cabinet interior',(0,.154,1.35),(w-.23,.054,2.2),dark,.025)
    box(f,'Paneled honey kickboard',(0,.474,.157),(w,.948,.314),oak,.061)
    for j in range(14):
        box(f,'Kickboard bead',((j-6.5)*.156,.486+.474,.15),(.017,.022,.19),edge,.007)
    for x in (-w/2+.071,w/2-.071):
        box(f,'Rounded oak upright',(x,.484,1.39),(.142,.94,2.44),oak,.047)
    box(f,'Pale overhanging crown',(0,.491,2.64),(w+.045,.981,.162),light_oak,.073)
    for j in range(11):
        x=(j-5)*.210
        box(f,'Scalloped awning stripe',(x,.943,2.521),(.214,.111,.174),cream if j%2 else mint,.046)
    box(f,'Bakery plaque routed edge',(0,1.002,2.631),(.88,.071,.221),edge,.033)
    box(f,'Bakery cream plaque',(0,1.045,2.631),(.826,.029,.183),cream,.013)
    label(f,'B A K E R Y' if i==1 else 'P A N T R Y',(0,1.064,2.63),.088,dark)
    for row in range(5):
        z=.356+row*.41
        box(f,'Solid oak shelf',(0,.522,z-.031),(w-.115,.89,.07),oak,.03)
        box(f,'Rounded shelf nosing',(0,.968,z-.022),(w-.057,.086,.084),light_oak,.035)
        count=10 if row>2 else 8
        for j in range(count):
            x=(j-(count-1)/2)*(.208 if count==10 else .267)
            c=flavors[(j+row*2+i)%8]
            if row<2:
                loaf(f,x,.753,z+.01,(j+row+i)%3)
                if j%2==0:
                    loaf(f,x+.05,.49,z+.01,(j+1)%3)
            elif row==2:
                if j%4==3:
                    tub(f,x,.768,z+.011,c)
                else:
                    pouch(f,x,.775,z+.011,c,j%3)
            else:
                bottle(f,x,.748,z+.01,c,(j+row)%3)
        if row<2:
            for x in (-.759,0,.759):
                box(f,'Low woven bread basket',(x,.864,z+.042),(.679,.05,.062),bread,.022)
                for j in range(6):
                    box(f,'Basket weave stitch',(x+(j-2.5)*.10,.89,z+.042),(.012,.012,.045),crust,.005)
    for side in (-1,1):
        for j in range(6):
            x=side*(1.059+.034*math.sin(j*1.5))
            oval(f,'Trailing bakery wall leaf',(x,1.002+j*.004,2.55-j*.045),
                 (.061,.025,.039),(deep,leaf2,leaf1)[j%3],j*.65)

def hotdog(f,x,y,z):
    oval(f,'Split golden bun',(x,y,z+.073),(.175,.102,.072),bread,.21)
    oval(f,'Grilled filling',(x,y,z+.122),(.155,.055,.053),sausage,.21)
    line(f,'Mustard zig-zag',[(x+t,y+t*.21+.024*math.sin(j*pi*.64),z+.169-.043*(abs(t)/.15)**2)
        for j in range(17) for t in [-.139+j*.0174]],mustard,.010)

def siopao(f,x,y,z):
    oval(f,'Pleated siopao',(x,y,z+.102),(.124,.112,.103),bao)
    for j in range(8):
        a=j*pi/4
        line(f,'Hand-pinched bun pleat',[(x+r*math.cos(a+r*3.8),y+r*math.sin(a+r*3.8),z+h)
             for r,h in [(0,.205),(.041,.200),(.077,.181),(.104,.151)]],crust,.0045)

def warmer():
    w=2.74
    f=mount('hot_food_bar','Y',3.47,w)
    box(f,'Flush warmer back',(0,.076,1.09),(w,.152,2.16),edge,.035)
    box(f,'Rounded oak base',(0,.543,.40),(w,1.086,.80),oak,.068)
    for x in (-.651,.651):
        box(f,'Raised food case door',(x,1.104,.413),(1.235,.081,.592),edge,.044)
        box(f,'Inner oak door panel',(x,1.147,.41),(1.088,.028,.465),light_oak,.013)
        box(f,'Warm brass cabinet pull',(x*.26,1.176,.414),(.052,.049,.182),brass,.020)
    box(f,'Light case interior',(0,.169,1.47),(w-.16,.079,1.16),cream,.024)
    box(f,'Rounded seafoam console',(0,.59,.854),(w+.066,1.169,.181),deep,.066)
    box(f,'Mint console face',(0,1.182,.852),(w-.124,.057,.125),mint,.025)
    for i in range(7):
        box(f,'Warmer grille',((i-3)*.06,1.215,.851),(.018,.015,.070),teal,.007)
    for i,c in enumerate((coral,mustard,pale)):
        oval(f,'Status button',(-.82+i*.153,1.215,.852),(.046,.024,.039),c)
    x1,x2,y1,y2,z1,z2=-1.298,1.298,1.138,.836,.952,2.101
    for x in (x1,x2):
        pane(f,'Warmer glass end',[(x,.208,z1),(x,y1,z1),(x,y2,z2),(x,.208,z2)])
        line(f,'Continuous curved end rail',[(x,.208,z1),(x,y1-.017,z1),(x,y1,z1+.06),
            (x,y2+.023,z2-.042),(x,y2,z2),(x,.208,z2)],brass,.041)
    pane(f,'Sloped display glass',[(x1,y1,z1),(x2,y1,z1),(x2,y2,z2),(x1,y2,z2)])
    box(f,'Rounded warmer cap',(0,.523,2.127),(w+.03,.706,.121),light_oak,.048)
    line(f,'Display corner glint',[(-1.179,1.058,1.29),(-1.044,.961,1.82),(-.914,.91,1.94)],glint,.010)
    for row in range(2):
        z=1.017+row*.505
        box(f,'Warm tray rack',(0,.550,z-.029),(2.51,.665,.058),steel,.020)
        for j in range(6):
            for y in (.451,.714):
                (hotdog if j>=3 else siopao)(f,(j-2.5)*.405,y,z)
        box(f,'Heated shelf diffuser',(0,.769,z+.421),(2.36,.083,.028),strip,.012)
    box(f,'Cream warmer badge',(0,.89,2.154),(1.30,.092,.114),cream,.035)
    label(f,'H O T   B I T E S',(0,.941,2.153),.091,dark)

def slush():
    f=mount('slush_machine','Y',5.67,1.05)
    box(f,'Flush rose case back',(0,.067,1.14),(1.05,.134,2.28),coral,.048)
    box(f,'Rounded strawberry plinth',(0,.489,.34),(1.05,.978,.68),pink,.112)
    box(f,'Rounded seafoam midbody',(0,.487,.909),(1.05,.974,.49),mint,.094)
    box(f,'Rounded drip tray',(0,1.058,.754),(.829,.364,.135),deep,.058)
    box(f,'Mint grate',(0,1.067,.827),(.748,.314,.053),pale,.024)
    for j in range(5):
        box(f,'Grate slot',((j-2)*.115,1.07,.858),(.053,.216,.016),deep,.007)
    box(f,'Rounded cyan reservoir',(0,.491,1.525),(.945,.744,.799),blue,.114)
    for i in range(32):
        x=rng.uniform(-.386,.386)
        z=rng.uniform(1.229,1.832)
        r=rng.uniform(.008,.022)
        oval(f,'Frozen crystal mote',(x,.865 if abs(x)<.32 else .851,z),(r,.007,r),
             glint if i%4==0 else pale)
    pane(f,'Slush tank window',[(-.396,.884,1.187),(.396,.884,1.187),(.396,.884,1.885),(-.396,.884,1.885)])
    line(f,'Tank edge glint',[(-.357,.889,1.51),(-.357,.889,1.755),(-.285,.889,1.84)],glint,.012)
    box(f,'Soft pink dome',(0,.491,2.057),(1.087,.964,.356),pink,.119)
    box(f,'Cream dome badge',(0,.984,2.058),(.761,.075,.165),cream,.039)
    label(f,'S L U S H',(0,1.026,2.055),.115,rose)
    oval(f,'Cream tap mount',(0,.986,1.13),(.145,.061,.173),cream)
    oval(f,'Rose pull handle',(0,1.052,1.276),(.074,.055,.130),coral)
    box(f,'Cream tap spout',(0,1.076,1.066),(.094,.122,.112),cream,.035)

chiller()
grocery(1,4.083)
grocery(2,6.596)
warmer()
slush()


def gondola(name,u,v,theme):
    w=3.17
    f=Frame(name,(u,v,0))
    box(f,'Solid honey plinth',(0,0,.122),(w,1.206,.244),edge,.067)
    box(f,'Warm shelf spine',(0,0,.884),(w-.14,.152,1.493),oak,.045)
    for x in (-1.5,1.5):
        box(f,'Rounded low end cap',(x,0,.895),(.179,1.18,1.623),oak,.061)
        box(f,'Milled end panel',(x+math.copysign(.097,x),0,.87),(.032,.92,1.29),light_oak,.014)
        box(f,'Enamel end cap stripe',(x+math.copysign(.115,x),0,1.21),(.018,.86,.115),theme,.008)
        for y in (-.365,.365):
            box(f,'Vertical end cap bead',(x+math.copysign(.113,x),y,.814),(.015,.018,.683),edge,.007)
    box(f,'Wide rounded canopy',(0,0,1.715),(w+.13,1.26,.19),light_oak,.059)
    box(f,'Inset oak canopy top',(0,0,1.809),(w-.063,1.076,.032),oak,.015)
    for row in range(3):
        z=.277+row*.446
        box(f,'Full-depth oak shelf',(0,0,z-.042),(w,1.18,.084),oak,.034)
        for side in (-1,1):
            box(f,'Warm rounded shelf nosing',(0,side*.578,z-.018),(w+.036,.084,.077),light_oak,.033)
            for j in range(12):
                x=(j-5.5)*.239
                c=flavors[(j//2+row*2+(0 if name.endswith('1') else 3))%8]
                if (j+row*2)%7 in (4,5):
                    tub(f,x,side*.407,z,c,1.02,side)
                else:
                    pouch(f,x,side*.43,z,c,(j+row)%4,1.07,side)
            for x in (-.98,.0,.98):
                box(f,'Tiny paper shelf ticket',(x,side*.625,z-.012),(.159,.013,.039),cream,.006)
    box(f,'Pastel aisle plaque',(0,.646,1.717),(1.22,.064,.117),theme,.030)
    label(f,'S N A C K S' if name.endswith('1') else 'T R E A T S',(0,.684,1.716),.09,
          teal if theme==mint else rose)

gondola('snack_shelf_1',6.52,4.25,mint)
gondola('snack_shelf_2',6.52,8.35,pink)

def freezer():
    f=Frame('ice_cream_freezer',(10.91,8.68,0))
    w,d=3.34,1.57
    for x in (-1.46,1.46):
        for y in (-.58,.58):
            box(f,'Rounded freezer foot',(x,y,.091),(.25,.24,.182),deep,.06)
    box(f,'Mint enamel freezer base',(0,0,.24),(w,d,.35),mint,.106)
    box(f,'Warm cream freezer apron',(0,0,.565),(w-.025,d-.013,.57),cream,.102)
    box(f,'Insulated floor of freezer well',(0,0,.847),(w-.158,d-.152,.203),icy,.067)
    for y in (-.737,.737):
        box(f,'Rounded well surround',(0,y,1.06),(w,.11,.42),cream,.043)
    for x in (-1.611,1.611):
        box(f,'Rounded freezer end',(x,0,1.06),(.12,d,.42),cream,.046)
    for y in (-.774,.774):
        box(f,'Mint glass-lid rail',(0,y,1.283),(w+.074,.092,.108),deep,.043)
        box(f,'Pale mint top lip',(0,y,1.33),(w+.05,.067,.027),mint,.012)
        sign=math.copysign(1,y)
        for j in range(11):
            x=(j-5)*.286
            line(f,'Strawberry scallop',[(x+.142*math.cos(i*pi/12),y+sign*.016,
                 .675-.065*math.sin(i*pi/12)) for i in range(13)],coral,.018)
    for x in (-1.664,1.664):
        box(f,'Mint rounded end rail',(x,0,1.283),(.093,d+.053,.108),deep,.041)
    for x in (-.554,.554):
        box(f,'Ice cream basket divider',(x,0,1.012),(.037,1.34,.224),steel,.012)
    for j in range(4):
        for k in range(4):
            x=-1.431+j*.222
            y=-.481+k*.319
            box(f,'Wooden popsicle stick',(x,y-.143,1.001),(.042,.12,.055),light_oak,.020)
            box(f,'Rounded fruit popsicle',(x,y+.014,1.042),(.153,.227,.161),
                flavors[(j+k*2)%8] if k<3 else choc,.068)
            for dot in range(3):
                oval(f,'Popsicle sprinkles',(x+(dot-1)*.036,y+.026+(.027 if dot%2==0 else -.047),1.124),
                     (.010,.009,.005),cream)
    for j in range(3):
        for k in range(4):
            tub(f,-.35+j*.345,-.494+k*.325,.935,flavors[(j+k*3)%8],1.30)
    for j in range(3):
        for k in range(3):
            x=.757+j*.33
            y=-.451+k*.446
            cone=lathe(f,'Waffle cone',(x,y,.968),[(.031,0),(.087,.139),(.093,.151)],light_oak)
            oval(f,'Scooped ice cream',(x,y,1.140),(.103,.109,.076),flavors[(j+k+1)%8])
            for i in range(3):
                a=i*2*pi/3
                oval(f,'Ice cream chip',(x+.051*math.cos(a),y+.054*math.sin(a),1.206),
                     (.010,.010,.010),cream if k%2 else choc)
    for a,b in ((-1.61,0),(0,1.61)):
        pane(f,'Sliding clear freezer lid',[(a,-.726,1.281),(b,-.726,1.281),
             (b,.726,1.281),(a,.726,1.281)])
    box(f,'Central sliding lid seam',(0,0,1.287),(.041,1.489,.046),mint,.016)
    for x in (-.084,.084):
        box(f,'Inset sliding lid handle',(x,.23,1.316),(.068,.25,.039),pale,.018)
    for x in (-1.52,.16):
        line(f,'Soft lid reflection',[(x,-.54,1.287),(x+.31,-.13,1.287),
             (x+.34,.015,1.287)],glint,.009)
    return f

freezer()

def checkout():
    f=Frame('checkout_counter',(12.1,15.52,0))
    w=3.83
    box(f,'Rounded solid checkout plinth',(0,0,.084),(w,1.08,.168),edge,.056)
    box(f,'Honey oak service counter',(0,0,.523),(w-.07,1.035,.99),oak,.074)
    for j in range(16):
        box(f,'Grooved vertical counter slat',((j-7.5)*.228,.528,.527),(.215,.056,.824),
            oak if j%3 else light_oak,.016)
    for x in (-1.813,1.813):
        box(f,'Solid rounded corner stile',(x,.544,.538),(.18,.12,.881),edge,.043)
    for y in (-.55,.55):
        box(f,'Rounded honey oak horizontal molding',(0,y,.188),(w,.068,.081),edge,.027)
    box(f,'Pale rounded checkout worktop',(0,0,1.059),(w+.164,1.220,.213),light_oak,.077)
    box(f,'Rounded recessed display trim',(0,.60,1.072),(1.3,.061,.107),edge,.027)
    label(f,'C H E C K O U T',(0,.636,1.071),.095,cream)

    x,y=-1.36,.010
    box(f,'POS rounded seafoam rubber foot',(x,y,1.193),(.79,.59,.092),deep,.043)
    box(f,'Mint POS register',(x,y,1.293),(.752,.548,.226),mint,.085)
    box(f,'Cream cash drawer inset',(x,y+.281,1.26),(.615,.044,.099),cream,.025)
    oval(f,'Brass drawer knob',(x,y+.312,1.258),(.047,.028,.018),brass)
    for i in range(4):
        for j in range(2):
            box(f,'Rounded POS key',(x-.236+i*.142,y+.04+j*.114,1.407),(.106,.077,.046),
                cream if i<3 else coral,.019)
    box(f,'Register pedestal',(x,y-.158,1.475),(.108,.123,.149),deep,.038)
    screen=box(f,'Mint register display surround',(x,y-.156,1.631),(.584,.109,.289),mint,.048)
    screen.rotation_euler.x=-.17
    screen=box(f,'Recessed POS screen',(x,y-.095,1.635),(.480,.028,.194),teal,.026)
    screen.rotation_euler.x=-.17
    for i,k in enumerate((.11,.074,.102)):
        box(f,'POS soft interface line',(x-.11+i*.115,y-.075,1.642),(k,.011,.019),pale,.007)
    box(f,'Receipt printer',(x+.522,y-.112,1.255),(.23,.29,.185),cream,.05)
    box(f,'Printed receipt strip',(x+.522,y-.048,1.367),(.133,.162,.013),paper,.004)

    x,y=1.285,.10
    cyl(f,'Jar coaster',(x,y,1.182),.282,.042,edge)
    lathe(f,'Transparent candy jar',(x,y,1.192),[(.222,0),(.257,.041),(.263,.403),
          (.223,.462),(.187,.477)],glass,40)
    for i in range(31):
        a=i*2.39996
        r=.158 if i%5 else .073
        xx=x+r*math.cos(a)
        yy=y+r*math.sin(a)
        z=1.246+(i//8)*.087+.016*rng.random()
        oval(f,'Candy drops',(xx,yy,z),(.062,.057,.050),flavors[i%8],a)
    cyl(f,'Pink jar lid',(x,y,1.681),.218,.066,pink,36)
    cyl(f,'Jar lid brass band',(x,y,1.653),.221,.023,brass,36)
    oval(f,'Candy jar lid finial',(x,y,1.731),(.066,.066,.051),brass)
    line(f,'Jar glass shine',[(x+.095,y+.242,1.298),(x+.101,y+.240,1.542)],glint,.009)
    return f

checkout()

clock=Frame('Pastry-colored wall clock',(0,0,0),-pi/2,shell)
def round_on_wall(f,name,x,y,z,r,h,m):
    o=cyl(f,name,(x,y,z),r,h,m,48)
    o.rotation_euler.x=pi/2
    return o
round_on_wall(clock,'Brass clock casing',-1.13,.039,3.32,.337,.084,brass)
round_on_wall(clock,'Cream clock face',-1.13,.085,3.32,.299,.019,cream)
for i in range(12):
    a=i*pi/6
    oval(clock,'Clock minute bead',(-1.13+.244*math.sin(a),.098,3.32+.244*math.cos(a)),
         (.014,.011,.014),dark)
line(clock,'Clock hands',[(-1.226,.106,3.399),(-1.13,.106,3.32),(-1.044,.106,3.473)],teal,.012)

cam_data=bpy.data.cameras.new('Locked true isometric | 54.736 x 45')
cam=obj('Main Mart orthographic camera',cam_data,studio)
cam.rotation_euler=(math.acos(1/math.sqrt(3)),0,pi/4)
cam_data.type='ORTHO'
cam_data.ortho_scale=20.8
cam_data.lens=50
cam_data.clip_end=150
cam_data.passepartout_alpha=1
cam.location=wp((6.72,6.72,0))+cam.rotation_euler.to_matrix()@Vector((0,0,32))
cam.lock_location=cam.lock_rotation=cam.lock_scale=(True,True,True)
s.camera=cam
s['Camera math']='Orthographic. X tilt = acos(1/sqrt(3)), Z yaw = pi/4. Equal foreshortening.'
s['Coordinate convention']='Room-local X runs along the back-left wall, room-local Y runs along the back-right wall. Floor is Z=0.'

def uvquad(name,verts,uvs,material):
    d=mesh(name,verts,[(0,1,2,3)])
    uv=d.uv_layers.new(name='UVMap')
    for i,xy in enumerate(uvs):
        uv.data[i].uv=xy
    d.materials.append(material)
    return obj(name,d,cast)

def sprite_material(name,img):
    m=bpy.data.materials.new(name+' | original alpha artwork')
    n,l=m.node_tree.nodes,m.node_tree.links
    n.clear()
    tex=n.new('ShaderNodeTexImage')
    tex.image=img
    light=n.new('ShaderNodeEmission')
    light.inputs[1].default_value=1.17
    l.new(tex.outputs['Color'],light.inputs[0])
    trans=n.new('ShaderNodeBsdfTransparent')
    mix=n.new('ShaderNodeMixShader')
    l.new(tex.outputs['Alpha'],mix.inputs[0])
    l.new(trans.outputs[0],mix.inputs[1])
    l.new(light.outputs[0],mix.inputs[2])
    out=n.new('ShaderNodeOutputMaterial')
    l.new(mix.outputs[0],out.inputs[0])
    return m

def shadow_mat():
    m=bpy.data.materials.new('Soft illustrated shoe contact')
    n,l=m.node_tree.nodes,m.node_tree.links
    n.clear()
    uv=n.new('ShaderNodeTexCoord')
    dist=n.new('ShaderNodeVectorMath')
    dist.operation='DISTANCE'
    dist.inputs[1].default_value=(.5,.5,0)
    l.new(uv.outputs['UV'],dist.inputs[0])
    fade=n.new('ShaderNodeValToRGB')
    fade.color_ramp.interpolation='EASE'
    fade.color_ramp.elements[0].position=.045
    fade.color_ramp.elements[0].color=(.61,.61,.61,1)
    fade.color_ramp.elements[1].position=.5
    fade.color_ramp.elements[1].color=(0,0,0,1)
    l.new(dist.outputs['Value'],fade.inputs[0])
    t=n.new('ShaderNodeBsdfTransparent')
    ink=n.new('ShaderNodeEmission')
    ink.inputs[0].default_value=rgb('795646')
    mix=n.new('ShaderNodeMixShader')
    l.new(fade.outputs[0],mix.inputs[0])
    l.new(t.outputs[0],mix.inputs[1])
    l.new(ink.outputs[0],mix.inputs[2])
    out=n.new('ShaderNodeOutputMaterial')
    l.new(mix.outputs[0],out.inputs[0])
    return m
sm=shadow_mat()

def visibility(o):
    if hasattr(o,'visible_shadow'):
        o.visible_shadow=False
        o.visible_diffuse=False
        o.visible_glossy=False
        o.visible_transmission=False
        o.visible_volume_scatter=False

def character(name,u,v,h,flip=False):
    img=bpy.data.images.load(str(ART/(name+'.png')))
    img.pack()
    iw,ih=img.size
    inset=8
    w=h*(iw-inset*2)/(ih-inset*2)
    u0,v0=inset/iw,inset/ih
    u1,v1=1-u0,1-v0
    if flip:
        u0,u1=u1,u0
    o=uvquad(name,[(-w/2,0,0),(w/2,0,0),(w/2,h,0),(-w/2,h,0)],
                 [(u0,v0),(u1,v0),(u1,v1),(u0,v1)],sprite_material(name,img))
    o.location=wp((u,v,.022))
    o.rotation_euler=cam.rotation_euler
    visibility(o)
    q=uvquad(name+' | contact shadow',[(-w*.59,-.31,0),(w*.59,-.31,0),(w*.59,.31,0),(-w*.59,.31,0)],
             [(0,0),(1,0),(1,1),(0,1)],sm)
    q.location=wp((u-.024,v+.028,.012))
    q.rotation_euler.z=pi/4
    visibility(q)

character('manager',11.43,14.38,1.49)
character('cashier_helper',10.17,14.55,1.46)
character('customer_1',8.21,2.72,1.24)
character('customer_2',7.44,11.35,1.28)
character('customer_3',13.63,17.42,1.32)
character('customer_vip',15.22,15.88,1.35)

# Start the saved scene in camera view. Keep the cast and fixtures visible in the .blend.
for screen in bpy.data.screens:
    for ar in screen.areas:
        if ar.type=='VIEW_3D':
            ar.spaces.active.region_3d.view_perspective='CAMERA'
            ar.spaces.active.overlay.show_overlays=False


def verify_layout():
    """Check flush surfaces, grid rotations and frame coverage before rendering."""
    bpy.context.view_layer.update()
    inverse = room.matrix_world.inverted()
    left_names = ('wall_chiller', 'wall_grocery_1', 'wall_grocery_2')
    right_names = ('hot_food_bar', 'slush_machine')
    checks = left_names + right_names + ('snack_shelf_1', 'snack_shelf_2',
                                         'ice_cream_freezer', 'checkout_counter')
    for name in checks:
        root = bpy.data.objects[name]
        points = [inverse @ child.matrix_world @ Vector(corner)
                  for child in root.children if child.type == 'MESH' for corner in child.bound_box]
        assert abs(min(p.z for p in points)) < 1e-5, (name, 'floor contact')
        if name in left_names:
            assert abs(min(p.y for p in points)) < 1e-5, (name, 'left wall contact')
        if name in right_names:
            assert abs(min(p.x for p in points)) < 1e-5, (name, 'right wall contact')
        expected = -pi/2 if name in right_names else 0
        assert abs(root.rotation_euler.z - expected) < 1e-6, (name, 'grid orientation')
    assert abs(bpy.data.objects['snack_shelf_1'].location.x -
               bpy.data.objects['snack_shelf_2'].location.x) < 1e-6
    # Sample the whole camera frame against the oversized architectural envelope.
    vu = cam.matrix_world.to_3x3()
    ray = inverse.to_3x3() @ (vu @ Vector((0, 0, -1)))
    width = cam_data.ortho_scale * s.render.resolution_x / s.render.resolution_y
    height = cam_data.ortho_scale
    for i in range(17):
        for j in range(25):
            start = inverse @ (cam.location + vu @ Vector(((i/16-.5)*width, (j/24-.5)*height, 0)))
            candidates = [start + ray * (-start[k] / ray[k]) for k in range(3)]
            assert any(all(-.0001 <= p[k] <= (20 if k==2 else 48) for k in range(3))
                       for p in candidates), ('frame overhang', i, j)
    print('Verified nine grid-aligned fixtures, flush wall/floor contact and full-bleed coverage.', flush=True)

verify_layout()

blend=OUT/'main_mart_iso.blend'
full=OUT/('draft_full.jpg' if draft else 'preview_blender_iso_main_mart.jpg')
empty=OUT/('draft_shell.png' if draft else 'room_main_mart_iso.png')
s.render.image_settings.file_format='JPEG'
s.render.image_settings.quality=96
s.render.filepath='//'+full.name
if not draft:
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.preferences.filepaths.file_preview_type='NONE'
    bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
if '--scene-only' in args:
    if draft:
        raise ValueError('--scene-only and --draft cannot be combined')
else:
    s.render.filepath=str(full)
    bpy.ops.render.render(write_still=True)
    props.hide_render=cast.hide_render=True
    s.render.image_settings.file_format='PNG'
    s.render.image_settings.compression=30
    s.render.filepath=str(empty)
    bpy.ops.render.render(write_still=True)
    props.hide_render=cast.hide_render=False
    print('Main Mart art test built:',full,empty,flush=True)







