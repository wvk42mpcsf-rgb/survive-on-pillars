import cairosvg, io, os
from PIL import Image, ImageDraw, ImageFont
OUT='/home/user/tab/files/game/stasis-7s/cartoon/'; os.makedirs(OUT,exist_ok=True)
W,H=624,1340
GOLD='#D4AF37'; GOLD_D='#A9862A'; GOLD_L='#F3D774'; NAVY='#1B263B'; NAVY_L='#2C3E5C'; IVORY='#F8F9FA'; IVORY_D='#D9DEE6'; CYAN='#00F0FF'; CYAN_D='#00B4D8'; CYAN_L='#B8FDFF'

def glass_path(hw_top=200, neck=16, y0=252, y1=1088, cx=312, k1=0.43, k2=0.0):
    # symmetric double-bulb outline
    L=cx-hw_top; R=cx+hw_top; nl=cx-neck; nr=cx+neck
    return (f"M {L},{y0} C {L-14},{y0+190} {nl-6},{560} {nl},672 "
            f"C {nl-6},{784} {L-14},{y1-190} {L},{y1} "
            f"Q {cx},{y1+26} {R},{y1} "
            f"C {R+14},{y1-190} {nr+6},{784} {nr},672 "
            f"C {nr+6},{560} {R+14},{y0+190} {R},{y0} Q {cx},{y0-26} {L},{y0} Z")

def defs_sand(hw):
    inner=glass_path(hw_top=hw-16, neck=9, y0=262, y1=1078)
    return inner

def sand_svg(part, hw=200):
    inner=defs_sand(hw)
    band=(288,667) if part=='top' else (680,1046)
    y0,y1=band
    cx=312
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<defs><clipPath id="c"><path d="{inner}"/></clipPath><clipPath id="b"><rect x="0" y="{y0}" width="{W}" height="{y1-y0}"/></clipPath></defs>
<g clip-path="url(#b)"><g clip-path="url(#c)">
<rect x="0" y="0" width="{W}" height="{H}" fill="{CYAN}"/>
<rect x="{cx+40}" y="0" width="{W}" height="{H}" fill="{CYAN_D}"/>
<path d="M {cx+40},0 Q {cx+10},{(y0+y1)/2} {cx+40},{H} L {cx+70},{H} Q {cx+40},{(y0+y1)/2} {cx+70},0 Z" fill="{CYAN_D}"/>
<rect x="0" y="0" width="{cx-110}" height="{H}" fill="{CYAN_L}" opacity="0.55"/>
<circle cx="{cx-40}" cy="{y0+70}" r="13" fill="#FFFFFF" opacity="0.9"/>
<circle cx="{cx+60}" cy="{y0+150}" r="8" fill="#FFFFFF" opacity="0.8"/>
<circle cx="{cx-90}" cy="{y0+210}" r="9" fill="#FFFFFF" opacity="0.75"/>
</g></g></svg>'''

def glass_layer(hw=200):
    gp=glass_path(hw_top=hw)
    cx=312
    return f'''<path d="{gp}" fill="#9FE9FF" fill-opacity="0.16" stroke="#CFF6FF" stroke-opacity="0.85" stroke-width="16" stroke-linejoin="round"/>
<path d="M {cx-hw+34},300 C {cx-hw+26},420 {cx-110},520 {cx-60},600" fill="none" stroke="#FFFFFF" stroke-opacity="0.85" stroke-width="22" stroke-linecap="round"/>
<path d="M {cx-hw+34},1040 C {cx-hw+30},960 {cx-120},860 {cx-80},800" fill="none" stroke="#FFFFFF" stroke-opacity="0.6" stroke-width="18" stroke-linecap="round"/>
<circle cx="{cx-hw+40}" cy="{252+ -0}" r="0" fill="none"/>'''

def frame_A():  # faithful to his back relic: wide gold disc caps, gold posts, finial, navy band + cyan gem
    cx=312; hw=196
    s=[glass_layer(hw)]
    # posts
    for x in (58,520):
        s.append(f'<rect x="{x}" y="210" width="46" height="920" rx="23" fill="{GOLD}"/>')
        s.append(f'<rect x="{x+28}" y="210" width="18" height="920" rx="9" fill="{GOLD_D}"/>')
        s.append(f'<rect x="{x+8}" y="230" width="10" height="880" rx="5" fill="{GOLD_L}"/>')
        s.append(f'<ellipse cx="{x+23}" cy="672" rx="40" ry="34" fill="{GOLD}"/><ellipse cx="{x+33}" cy="680" rx="26" ry="24" fill="{GOLD_D}"/><ellipse cx="{x+12}" cy="660" rx="12" ry="10" fill="{GOLD_L}"/>')
    # top cap
    def cap(y, flip=False):
        out=[]
        out.append(f'<rect x="28" y="{y}" width="568" height="96" rx="40" fill="{GOLD}"/>')
        out.append(f'<rect x="28" y="{y+56}" width="568" height="40" rx="20" fill="{GOLD_D}"/>' if not flip else f'<rect x="28" y="{y}" width="568" height="40" rx="20" fill="{GOLD_D}"/>')
        out.append(f'<rect x="70" y="{y+30}" width="484" height="36" rx="18" fill="{NAVY}"/>')
        out.append(f'<rect x="60" y="{y+12 if not flip else y+74}" width="300" height="12" rx="6" fill="{GOLD_L}"/>')
        out.append(f'<circle cx="{cx}" cy="{y+48}" r="30" fill="{CYAN}"/><circle cx="{cx-9}" cy="{y+39}" r="10" fill="#FFFFFF"/>')
        return out
    s+=cap(150); s+=cap(1094, True)
    # finial + feet
    s.append(f'<path d="M {cx-70},150 Q {cx},70 {cx+70},150 Z" fill="{GOLD}"/><circle cx="{cx}" cy="64" r="44" fill="{GOLD}"/><circle cx="{cx+12}" cy="74" r="28" fill="{GOLD_D}"/><circle cx="{cx-14}" cy="50" r="13" fill="{GOLD_L}"/>')
    for x in (70,474):
        s.append(f'<rect x="{x}" y="1186" width="80" height="70" rx="26" fill="{GOLD_D}"/><rect x="{x}" y="1186" width="56" height="54" rx="22" fill="{GOLD}"/>')
    return s

def frame_B():  # chunky toon: ivory caps w/ gold rims, navy posts with gold bands, rounder bulbs
    cx=312; hw=206
    s=[glass_layer(hw)]
    for x in (40,530):
        s.append(f'<rect x="{x}" y="220" width="54" height="900" rx="27" fill="{NAVY}"/>')
        s.append(f'<rect x="{x+10}" y="240" width="12" height="860" rx="6" fill="{NAVY_L}"/>')
        for y in (330,672,1010):
            s.append(f'<rect x="{x-8}" y="{y-24}" width="70" height="48" rx="20" fill="{GOLD}"/><rect x="{x-8}" y="{y+4}" width="70" height="20" rx="10" fill="{GOLD_D}"/>')
    def cap(y, top=True):
        out=[f'<rect x="14" y="{y}" width="596" height="112" rx="56" fill="{GOLD}"/>',
             f'<rect x="34" y="{y+16}" width="556" height="80" rx="40" fill="{IVORY}"/>',
             f'<rect x="34" y="{y+60}" width="556" height="36" rx="18" fill="{IVORY_D}"/>',
             f'<rect x="80" y="{y+26}" width="200" height="14" rx="7" fill="#FFFFFF"/>',
             f'<path d="M {cx},{y+22} L {cx+38},{y+56} L {cx},{y+90} L {cx-38},{y+56} Z" fill="{CYAN}"/>',
             f'<path d="M {cx},{y+22} L {cx+38},{y+56} L {cx},{y+56} Z" fill="{CYAN_D}"/>']
        return out
    s+=cap(130); s+=cap(1100,False)
    s.append(f'<circle cx="{cx}" cy="80" r="52" fill="{GOLD}"/><circle cx="{cx}" cy="80" r="30" fill="{NAVY}"/><circle cx="{cx}" cy="80" r="16" fill="{CYAN}"/><circle cx="{cx-6}" cy="74" r="6" fill="#FFFFFF"/>')
    s.append(f'<rect x="{cx-120}" y="1212" width="240" height="70" rx="30" fill="{GOLD_D}"/><rect x="{cx-120}" y="1212" width="240" height="46" rx="23" fill="{GOLD}"/>')
    return s

def frame_C():  # relic emblem: navy caps with gold trim, bead-stack gold posts, star finial, cyan gems
    cx=312; hw=196
    s=[glass_layer(hw)]
    for x in (66,558):
        for i,y in enumerate(range(250,1110,62)):
            s.append(f'<circle cx="{x}" cy="{y}" r="30" fill="{GOLD}"/><circle cx="{x+8}" cy="{y+8}" r="20" fill="{GOLD_D}"/><circle cx="{x-9}" cy="{y-9}" r="8" fill="{GOLD_L}"/>')
    def cap(y, top=True):
        return [f'<path d="M 40,{y+100} L 80,{y} L 544,{y} L 584,{y+100} Z" fill="{GOLD}"/>' if top else f'<path d="M 40,{y} L 584,{y} L 544,{y+100} L 80,{y+100} Z" fill="{GOLD}"/>',
                f'<rect x="20" y="{y+(68 if top else 0)}" width="584" height="44" rx="22" fill="{GOLD_D}"/>',
                f'<rect x="20" y="{y+(60 if top else -8)}" width="584" height="36" rx="18" fill="{GOLD}"/>',
                f'<rect x="96" y="{y+18 if top else y+40}" width="432" height="40" rx="20" fill="{NAVY}"/>',
                f'<circle cx="{cx}" cy="{y+38 if top else y+60}" r="26" fill="{CYAN}"/><circle cx="{cx-150}" cy="{y+38 if top else y+60}" r="12" fill="{IVORY}"/><circle cx="{cx+150}" cy="{y+38 if top else y+60}" r="12" fill="{IVORY}"/>']
    s+=cap(140); s+=cap(1100,False)
    # star finial
    import math
    pts=[]
    for i in range(10):
        r=70 if i%2==0 else 32; a=-math.pi/2+i*math.pi/5
        pts.append(f'{cx+r*math.cos(a):.1f},{78+r*math.sin(a):.1f}')
    s.append(f'<polygon points="{" ".join(pts)}" fill="{GOLD}" stroke="{GOLD}" stroke-width="10" stroke-linejoin="round"/><circle cx="{cx}" cy="78" r="18" fill="{CYAN}"/>')
    s.append(f'<path d="M {cx-150},1212 L {cx+150},1212 L {cx+110},1290 L {cx-110},1290 Z" fill="{GOLD_D}" stroke="{GOLD_D}" stroke-width="16" stroke-linejoin="round"/>')
    return s

def svg_wrap(elems): return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'+''.join(elems)+'</svg>'
def render(svg): return Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode()))).convert('RGBA')

HW={'A':196,'B':206,'C':196}
cands={}
for k,f in [('A',frame_A),('B',frame_B),('C',frame_C)]:
    fr=render(svg_wrap(f())); top=render(sand_svg('top',HW[k])); bot=render(sand_svg('bot',HW[k]))
    full=Image.new('RGBA',(W,H)); full.alpha_composite(top); full.alpha_composite(bot); full.alpha_composite(fr)
    cands[k]=(fr,top,bot,full)
    for n,imx in zip(['frame','top','bot','full'],cands[k]): imx.save(f'{OUT}opt{k}_{n}.png')
