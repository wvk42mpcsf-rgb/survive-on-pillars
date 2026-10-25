# render_lib2.py (Tab, Oct 10 2026): renders a lib_harness.luau dump (absolute rects computed in Lune) with Chromium.
import json, html as H, os, glob
MAP={}
def load_maps():
    for f in ['/home/user/tab/files/game/shop/asset_ids_v12.json']:
        A=json.load(open(f))['assets']
        for k,v in A.items(): MAP[str(v['id'])]='/home/user/tab/files/game/shop/v12/'+v['file']
    for f in glob.glob('/home/user/tab/files/game/*/asset_ids.json')+['/home/user/tab/files/game/gui_art/asset_map.json']:
        if os.path.exists(f):
            A=json.load(open(f)); A=A.get('assets',A)
            for k,v in A.items():
                if isinstance(v,dict) and v.get('id') and v.get('path'): MAP[str(v['id'])]=v['path']
                elif isinstance(v,str): MAP[str(k)]=v
load_maps()
SKIPC={'UICorner','UIStroke','UIGradient','UIScale','UIListLayout','UIPadding','UIAspectRatioConstraint','LocalScript','ModuleScript','Script',
       'UITextSizeConstraint','UIGridLayout','UISizeConstraint','UIPageLayout','UITableLayout','UIFlexItem','Folder','StringValue','IntValue',
       'NumberValue','BoolValue','ObjectValue','Configuration','Sound','RemoteEvent','BindableEvent'}
def rgba(c,t=0): return f"rgba({round(c[0]*255)},{round(c[1]*255)},{round(c[2]*255)},{max(0,min(1,1-t)):.3f})"
def interp(seq,t,idx):
    for a,b in zip(seq,seq[1:]):
        if a[0]<=t<=b[0]:
            u=0 if b[0]==a[0] else (t-a[0])/(b[0]-a[0]); return a[idx]+(b[idx]-a[idx])*u
    return seq[-1][idx] if t>seq[-1][0] else seq[0][idx]
def node(n,parent_a,ztop):
    c=n['c']; p=n['p']
    if c in SKIPC or c=='ScreenGui': return ''
    if p.get('Visible') is False: return ''
    if 'a' not in n: return ''
    ks=n['k'] if isinstance(n['k'],list) else []
    a=n['a']; k=n.get('s',1)
    st=['position:absolute','box-sizing:border-box',f"left:{a[0]-parent_a[0]:.2f}px",f"top:{a[1]-parent_a[1]:.2f}px",f"width:{max(0,a[2]):.2f}px",f"height:{max(0,a[3]):.2f}px"]
    rot=p.get('Rotation',0) or 0
    if rot: st.append(f"transform:rotate({rot}deg);transform-origin:50% 50%")
    st.append(f"z-index:{p.get('ZIndex',1)}")
    if p.get('ClipsDescendants') or c=='ScrollingFrame': st.append('overflow:hidden')
    corner=[q for q in ks if q['c']=='UICorner']
    if corner:
        cr=corner[0]['p'].get('CornerRadius',[0,8]); rad=cr[0]*min(a[2],a[3])+cr[1]*k
        st.append(f"border-radius:{rad:.2f}px")
    grads=[q for q in ks if q['c']=='UIGradient' and q['p'].get('Enabled',True)!=False]
    textlike=c in ('TextLabel','TextButton','TextBox')
    bt=p.get('BackgroundTransparency',1)
    if bt<1 and 'BackgroundColor3' in p:
        base=p['BackgroundColor3']
        if grads and not textlike:
            g=grads[0]['p']; cols=g.get('Color') or [[0,1,1,1],[1,1,1,1]]; rotg=g.get('Rotation',0) or 0
            trs=g.get('Transparency') or [[0,0],[1,0]]; off=g.get('Offset') or [0,0]
            if not isinstance(trs,list): trs=[[0,0],[1,0]]
            if not isinstance(cols,list): cols=[[0,1,1,1],[1,1,1,1]]
            sh=off[1] if rotg%180==90 else off[0]
            times=sorted(set([q[0] for q in cols]+[q[0] for q in trs]))
            parts=[]
            for t in times:
                parts.append(f"rgba({round(interp(cols,t,1)*base[0]*255)},{round(interp(cols,t,2)*base[1]*255)},{round(interp(cols,t,3)*base[2]*255)},{(1-bt)*(1-interp(trs,t,1)):.3f}) {(t+sh)*100:.1f}%")
            st.append(f"background:linear-gradient({rotg+90}deg,{','.join(parts)})")
        else: st.append("background:"+rgba(base,bt))
    strokes=[q for q in ks if q['c']=='UIStroke' and q['p'].get('Enabled',True)!=False]
    shadows=[]
    for s_ in strokes:
        sp=s_['p']; th=sp.get('Thickness',1)*k; col=rgba(sp.get('Color',[0,0,0]),sp.get('Transparency',0))
        if sp.get('ApplyStrokeMode')=='Contextual' and textlike:
            st.append(f"-webkit-text-stroke:{2*th:.2f}px {col};paint-order:stroke fill")
        elif th>0 and sp.get('Transparency',0)<1: shadows.append(f"0 0 0 {th:.2f}px {col}")
    if shadows: st.append("box-shadow:"+','.join(shadows))
    inner=''
    if c in ('ImageLabel','ImageButton') and p.get('Image'):
        aid=str(p['Image']).split('//')[-1]; f=MAP.get(aid)
        if f:
            it=p.get('ImageTransparency',0); sc=p.get('ScaleType','Stretch'); ic=p.get('ImageColor3',[1,1,1])
            tint='' if ic==[1,1,1] or ic==[1.0,1.0,1.0] else f"filter:brightness(0) saturate(100%);" if sum(ic)<0.3 else ''
            rs=p.get('ImageRectSize',[0,0]); mir=bool(rs) and rs[0]<0
            if sc=='Tile':
                ts=p.get('TileSize',[0,64,0,64])
                inner+=f'<div style="position:absolute;inset:0;background:url(file://{f});background-size:{ts[1]*k:.1f}px {ts[3]*k:.1f}px;opacity:{1-it:.3f};border-radius:inherit"></div>'
            else:
                fit='contain' if sc=='Fit' else ('cover' if sc=='Crop' else 'fill')
                inner+=f'<img src="file://{f}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:{fit};opacity:{1-it:.3f};{tint}{"transform:scaleX(-1);" if mir else ""}">'
    if textlike:
        txt=p.get('Text','') or (p.get('PlaceholderText','') if c=='TextBox' else '')
        if txt:
            import re
            if p.get('RichText'): txt=re.sub(r'<[^>]+>','',txt)
            tt=p.get('TextTransparency',0); col=p.get('TextColor3',[0,0,0])
            if grads:
                g=grads[0]['p'].get('Color')
                if isinstance(g,list) and g: col=[g[0][1]*col[0],g[0][2]*col[1],g[0][3]*col[2]]
            ax={'Left':'flex-start','Right':'flex-end'}.get(p.get('TextXAlignment','Center'),'center')
            ta={'Left':'left','Right':'right'}.get(p.get('TextXAlignment','Center'),'center')
            ay={'Top':'flex-start','Bottom':'flex-end'}.get(p.get('TextYAlignment','Center'),'center')
            fs=p.get('TextSize',14)*k
            ws='pre-wrap' if (p.get('TextWrapped') or p.get('TextScaled')) else 'pre'
            st.append(f"display:flex;justify-content:{ax};align-items:{ay};text-align:{ta};font-family:F;font-size:{fs:.2f}px;line-height:{p.get('LineHeight',1)};white-space:{ws};color:{rgba(col,tt)}")
            attr=f' data-scaled="1" data-max="{(p.get("MaxTextSize") or 100)*k:.1f}"' if p.get('TextScaled') else ''
            inner+=f'<span{attr}>'+H.escape(txt)+'</span>'
            if p.get('TextScaled'): st.append('overflow:visible')
    ch=''.join(node(q,a,ztop) for q in ks)
    return f'<div data-n="{H.escape(n["n"])}" style="{";".join(st)}">{inner}{ch}</div>'
FIT_JS="""
for (const s of document.querySelectorAll('span[data-scaled]')) {
  const box=s.parentElement; const W=box.clientWidth, Hh=box.clientHeight; let f=Math.min(Hh, parseFloat(s.dataset.max));
  s.style.display='inline-block'; s.style.lineHeight='1';
  while (f>4) { s.style.fontSize=f+'px'; if (s.scrollWidth<=W+1 && s.scrollHeight<=Hh+1) break; f-=0.5; }
}
"""
def render(dump_json, out_png, bg_css='background:#7fb0d8', extra_html='', dpr=1.0, order=None, clip=None):
    T=json.load(open(dump_json)); vp=T['layout']['vp']
    layers=[]
    guis=T['guis']
    guis=sorted(guis,key=lambda g:g['p'].get('DisplayOrder',0))
    for i,g in enumerate(guis):
        if g['p'].get('Enabled') is False: continue
        body=''.join(node(q,[0,0],0) for q in g['k'])
        layers.append(f'<div data-gui="{H.escape(g["n"])}" style="position:absolute;inset:0;z-index:{10+i}">{body}</div>')
    page=f"""<html><head><meta charset="utf-8"><style>@font-face{{font-family:F;src:url(file:///home/user/tab/work/shopmock/fonts/FredokaOne.ttf)}}
    body{{margin:0;width:{vp[0]}px;height:{vp[1]}px;overflow:hidden;position:relative;{bg_css}}}</style></head>
    <body>{extra_html}{''.join(layers)}</body></html>"""
    open('/tmp/r2.html','w').write(page)
    from playwright.sync_api import sync_playwright
    with sync_playwright() as pw:
        br=pw.chromium.launch()
        pg=br.new_page(viewport={'width':int(vp[0]),'height':int(vp[1])}, device_scale_factor=dpr)
        pg.goto('file:///tmp/r2.html'); pg.wait_for_timeout(500); pg.evaluate(FIT_JS); pg.wait_for_timeout(100)
        pg.screenshot(path=out_png, clip=clip)
        br.close()
    return T['layout']
