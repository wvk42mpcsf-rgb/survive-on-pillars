import json, html as H
A=json.load(open('/home/user/tab/files/game/shop/asset_ids_v12.json'))['assets']
idfile={str(v['id']):'/home/user/tab/files/game/shop/v12/'+v['file'] for k,v in A.items()}
SKIP=set()
def kids(n): return n['k'] if isinstance(n['k'],list) else []
def rgba(c,t=0): return f"rgba({round(c[0]*255)},{round(c[1]*255)},{round(c[2]*255)},{max(0,1-t):.3f})"
def node_html(n):
    c=n['c']; p=n['p']
    if n['n'] in SKIP: return ''
    if c in ('UICorner','UIStroke','UIGradient','UIScale','UIListLayout','UIPadding','UIAspectRatioConstraint','LocalScript','ModuleScript','Script','UITextSizeConstraint'): return ''
    if p.get('Visible') is False: return ''
    ks=kids(n)
    style=['position:absolute','box-sizing:border-box']
    S=p.get('Size',[0,0,0,0]); P=p.get('Position',[0,0,0,0]); AP=p.get('AnchorPoint',[0,0])
    style.append(f"width:calc({S[0]*100}% + {S[1]}px);height:calc({S[2]*100}% + {S[3]}px)")
    style.append(f"left:calc({P[0]*100}% + {P[1]}px);top:calc({P[2]*100}% + {P[3]}px)")
    tf=[f"translate({-AP[0]*100}%,{-AP[1]*100}%)"]
    scale=1
    for k in ks:
        if k['c']=='UIScale': scale*=k['p'].get('Scale',1)
    rot=p.get('Rotation',0) or 0
    if rot: tf.append(f"rotate({rot}deg)")
    if scale!=1: tf.append(f"scale({scale})")
    style.append("transform:"+' '.join(tf))
    style.append(f"transform-origin:{AP[0]*100}% {AP[1]*100}%")
    style.append(f"z-index:{p.get('ZIndex',1)}")
    if p.get('ClipsDescendants') or c=='ScrollingFrame': style.append('overflow:hidden')
    bt=p.get('BackgroundTransparency',1)
    grad=[k for k in ks if k['c']=='UIGradient' and k['p'].get('Enabled',True)!=False]
    corner=[k for k in ks if k['c']=='UICorner']
    if corner:
        cr=corner[0]['p'].get('CornerRadius',[0,8]); style.append(f"border-radius:{cr[1]}px")
    textlike=c in ('TextLabel','TextButton','TextBox')
    if bt<1 and 'BackgroundColor3' in p:
        if grad and not textlike:
            g=grad[0]['p']; cols=g.get('Color',[]) or [[0,1,1,1],[1,1,1,1]]; rotg=g.get('Rotation',0) or 0
            trs=g.get('Transparency',[]) or [[0,0],[1,0]]
            if not isinstance(trs,list): trs=[[0,0],[1,0]]
            if not isinstance(cols,list): cols=[[0,1,1,1],[1,1,1,1]]
            off=g.get('Offset',[0,0]) or [0,0]
            base=p['BackgroundColor3']
            def interp(seq,t,idx):
                for a,b in zip(seq,seq[1:]):
                    if a[0]<=t<=b[0]:
                        u=0 if b[0]==a[0] else (t-a[0])/(b[0]-a[0])
                        return a[idx]+(b[idx]-a[idx])*u
                return seq[-1][idx] if t>seq[-1][0] else seq[0][idx]
            times=sorted(set([k[0] for k in cols]+[k[0] for k in trs]))
            # gradient Offset shifts along its axis (only the horizontal / vertical component that matters)
            sh_=off[1] if rotg%180==90 else off[0]
            parts=[]
            for t in times:
                r_=interp(cols,t,1)*base[0]; g_=interp(cols,t,2)*base[1]; b_=interp(cols,t,3)*base[2]
                a_=(1-bt)*(1-interp(trs,t,1))
                parts.append(f"rgba({round(r_*255)},{round(g_*255)},{round(b_*255)},{a_:.3f}) {(t+sh_)*100:.1f}%")
            style.append(f"background:linear-gradient({rotg+90}deg,{','.join(parts)})")
        else:
            style.append("background:"+rgba(p['BackgroundColor3'],bt))
    strokes=[k for k in ks if k['c']=='UIStroke' and k['p'].get('Enabled',True)!=False]
    inner=''
    for st in strokes:
        sp=st['p']; th=sp.get('Thickness',1); col=rgba(sp.get('Color',[0,0,0]),sp.get('Transparency',0))
        if sp.get('ApplyStrokeMode')=='Contextual' and textlike:
            style.append(f"-webkit-text-stroke:{2*th}px {col};paint-order:stroke fill")
        elif th>0 and sp.get('Transparency',0)<1:
            style.append(f"box-shadow:0 0 0 {th}px {col}")
    if c in ('ImageLabel','ImageButton') and p.get('Image'):
        aid=p['Image'].split('//')[-1]; f=idfile.get(aid)
        if f:
            it=p.get('ImageTransparency',0); st=p.get('ScaleType','Stretch')
            rs=p.get('ImageRectSize',[0,0]); mir= bool(rs) and rs[0]<0
            if st=='Tile':
                ts=p.get('TileSize',[0,64,0,64])
                inner+=f'<div style="position:absolute;inset:0;background:url(file://{f});background-size:{ts[1]}px {ts[3]}px;opacity:{1-it:.3f};border-radius:inherit"></div>'
            else:
                fit='contain' if st=='Fit' else 'fill'
                inner+=f'<img src="file://{f}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:{fit};opacity:{1-it:.3f};{"transform:scaleX(-1);" if mir else ""}">'
    if textlike:
        txt=p.get('Text','') or (p.get('PlaceholderText','') if c=='TextBox' else '')
        if txt:
            tt=p.get('TextTransparency',0); col=p.get('TextColor3',[0,0,0])
            if grad:
                g=grad[0]['p']['Color']; col=[g[0][1],g[0][2],g[0][3]]
            if c=='TextBox' and not p.get('Text'): col=[0.6,0.6,0.65]
            ax={'Left':'flex-start','Right':'flex-end'}.get(p.get('TextXAlignment','Center'),'center')
            ta={'Left':'left','Right':'right'}.get(p.get('TextXAlignment','Center'),'center')
            ay={'Top':'flex-start','Bottom':'flex-end'}.get(p.get('TextYAlignment','Center'),'center')
            style.append(f"display:flex;justify-content:{ax};align-items:{ay};text-align:{ta};font-family:F;font-size:{p.get('TextSize',14)}px;line-height:{p.get('LineHeight',1)};white-space:pre;color:{rgba(col,tt)}")
            inner+=H.escape(txt)
    ch=''.join(node_html(k) for k in ks)
    return f'<div data-n="{H.escape(n["n"])}" style="{";".join(style)}">{inner}{ch}</div>'

def render_tree(tree_json, out_png, vp, bg_css, extra_html='', dpr=1.0, clip=None):
    T=json.load(open(tree_json))
    body=''.join(node_html(k) for k in kids(T['shop']))
    page=f"""<html><head><style>@font-face{{font-family:F;src:url(file:///home/user/tab/work/shopmock/fonts/FredokaOne.ttf)}}
    body{{margin:0;width:{vp[0]}px;height:{vp[1]}px;overflow:hidden;position:relative;{bg_css}}}</style></head>
    <body>{extra_html}<div style="position:absolute;inset:0;z-index:10">{body}</div></body></html>"""
    open('/tmp/v13_render.html','w').write(page)
    from playwright.sync_api import sync_playwright
    with sync_playwright() as pw:
        br=pw.chromium.launch()
        pg=br.new_page(viewport={'width':vp[0],'height':vp[1]}, device_scale_factor=dpr)
        pg.goto('file:///tmp/v13_render.html'); pg.wait_for_timeout(700)
        pg.screenshot(path=out_png, clip=clip)
        br.close()
    return T['layout']
