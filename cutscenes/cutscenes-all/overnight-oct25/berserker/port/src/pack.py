
import sys, os, json, shutil, wave, subprocess, importlib, numpy as np, cv2
from PIL import Image
T="/home/user/tab/tasks/c6cc5a96-77ad-4f08-9251-6e05a8bb45fb"; OLD="/home/user/tab/tasks/5d441a96-065f-47bb-80eb-a639b8d5f41c"
O="/home/user/tab/files/game/cutscenes-all/overnight-oct25"
sys.path.insert(0,T); import lay, aud
def finalize(silent,audio,name,grid_ts):
    d=f"{O}/{name}"; v2=f"{d}/{name}_v2.mp4"; send=f"{d}/{name}_v2_send.mp4"
    cmd=f"""timeout -k 5 300 ffmpeg -v error -y -i {silent} -i {audio} -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart {v2} &&
timeout -k 5 600 ffmpeg -v error -y -i {v2} -c:v libx264 -preset slow -b:v 2500k -maxrate 3200k -bufsize 5000k -pix_fmt yuv420p -c:a aac -b:a 128k -movflags +faststart {send}"""
    subprocess.run(cmd,shell=True,check=True)
    fs=[]
    for t in grid_ts:
        rr=subprocess.run(["timeout","-k","5","60","ffmpeg","-v","error","-ss",str(t),"-i",send,"-frames:v","1","-f","image2pipe","-vcodec","png","-"],capture_output=True)
        im=cv2.imdecode(np.frombuffer(rr.stdout,np.uint8),1); im=cv2.resize(im,(640,360),interpolation=cv2.INTER_AREA)
        cv2.putText(im,"%.1fs"%t,(8,24),cv2.FONT_HERSHEY_SIMPLEX,0.7,(255,255,255),2,cv2.LINE_AA); fs.append(im)
    cv2.imwrite(f"{d}/{name}_v2_grid.jpg",np.vstack([np.hstack(fs[i:i+4]) for i in range(0,12,4)]),[cv2.IMWRITE_JPEG_QUALITY,86])
    for f in (v2,send): print(f, round(os.path.getsize(f)/1e6,2),"MB")
def budget(AS,R,win=1.3):
    used=[]
    for draws in R.fr:
        s=set()
        for d in draws:
            A=AS.a[d["asset"]]
            if A["type"]=="image": s.add(A["file"])
            elif A["type"]=="flipbook": s.add(A["files"][(d["frame"]%A["count"])//A["per_sheet"]])
        used.append(s)
    size={}
    for n,A in AS.a.items():
        if A["type"]=="image": size[A["file"]]=A["tex"][0]*A["tex"][1]*4
        elif A["type"]=="flipbook":
            for f in A["files"]: im=Image.open(os.path.join(AS.root,f)); size[f]=im.size[0]*im.size[1]*4
    W_=int(win*30); peak=0; pt=0; pn=0
    for i in range(len(used)):
        s=set().union(*used[i:i+W_+1]); b=sum(size[f] for f in s)
        if b>peak: peak=b; pt=i/30; pn=len(s)
    first={}; last={}
    for i,s in enumerate(used):
        for f in s: first.setdefault(f,i/30); last[f]=i/30
    sched=sorted([dict(file="img/"+f,loadAt=round(max(0,first[f]-win),3),firstUse=round(first[f],3),lastUse=round(last[f],3),bytesRGBA=size[f]) for f in first],key=lambda x:x["loadAt"])
    return dict(window_s=win,peak_MB_RGBA=round(peak/1e6,1),peak_at_s=round(pt,2),peak_textures=pn,total_textures=len(size),total_MB_RGBA=round(sum(size.values())/1e6,1)),sched
def pack(name,AS,R,doc,audio_wav,vo):
    P=f"{O}/{name}/port"
    if os.path.exists(P): shutil.rmtree(P)
    os.makedirs(P+"/img"); os.makedirs(P+"/audio")
    for n,A in AS.a.items():
        for f in ([A["file"]] if A["type"]=="image" else A.get("files",[])): shutil.copy(os.path.join(AS.root,f),P+"/img/"+f)
    b,sched=budget(AS,R)
    subprocess.run(["timeout","-k","5","120","ffmpeg","-v","error","-y","-i",audio_wav,"-c:a","libvorbis","-q:a","5",P+"/audio/track.ogg"],check=True)
    cues=[dict(id="track",file="audio/track.ogg",start=0.0,volume=0.9,note="full mix (music+SFX+voice). Play once at t=0 and drive the timeline from Sound.TimePosition (Chronos Part 1 method).")]
    for (cid,x,at,txt) in vo:
        x=x/max(1e-6,np.abs(x).max())*0.89; fn=f"audio/{cid}.wav"
        with wave.open(P+"/"+fn,"wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(aud.SR); w.writeframes((x*32767).astype(np.int16).tobytes())
        cues.append(dict(id=cid,file=fn,start=round(at,3),duration=round(len(x)/aud.SR,3),text=txt,note="voice line, already inside track.ogg; separate copy only if you want the voice on its own Sound"))
    doc["audio"]=cues; doc["textureBudget"]=b; doc["preload"]=sched; doc["howToPlay"]="see PORT-NOTES.md"
    for n,e in doc["assets"].items():
        if "file" in e: e["file"]="img/"+e["file"]
        if "files" in e: e["files"]=["img/"+f for f in e["files"]]
    json.dump(doc,open(P+"/layers.json","w"),separators=(",",":"))
    sheets=[f for f in os.listdir(P+"/img") if "_sheet" in f]
    print(dict(pngs=len(os.listdir(P+"/img")),sheets=len(sheets),sheet_sizes=sorted(set(str(Image.open(P+"/img/"+f).size) for f in sheets)),max_side=max(max(Image.open(P+"/img/"+f).size) for f in os.listdir(P+"/img")),layers=len(doc["layers"]),budget=b))
NOTES=open(T+"/PORT-NOTES.tmpl").read()
def write_notes(name,title,extra,maxon,src_files):
    P=f"{O}/{name}/port"; d=json.load(open(P+"/layers.json")); b=d["textureBudget"]
    nk=sum(len(v) for L in d["layers"] for sp in L["spans"] for v in sp["keys"].values())
    au="\n".join(f"- {c['start']:.2f} s  {c['file']}" + (f"  \u201c{c['text']}\u201d ({c['duration']} s)" if c.get('text') else "  (full mix, start at 0)") for c in d["audio"])
    sheets=[f for f in os.listdir(P+"/img") if "_sheet" in f]
    txt=NOTES.format(TITLE=title,name=name,pngs=len(os.listdir(P+"/img")),sheets=len(sheets),layers=len(d["layers"]),keys=nk,dur=d["duration"],
        zlevels=len(set(L["z"] for L in d["layers"])),peak=b["peak_MB_RGBA"],peakn=b["peak_textures"],peakt=b["peak_at_s"],ntex=b["total_textures"],totmb=b["total_MB_RGBA"],
        maxon=maxon,jsonkb=os.path.getsize(P+"/layers.json")//1024,audio=au,trackkb=os.path.getsize(P+"/audio/track.ogg")//1024,extra=extra)
    open(P+"/PORT-NOTES.md","w").write(txt)
    os.makedirs(P+"/src",exist_ok=True)
    for f in src_files: shutil.copy(T+"/"+f,P+"/src/"+f)
if __name__=="__main__":
    which=sys.argv[1]
    if which=="nc":
        import nc
        if os.path.exists(T+"/n_v2_silent.mp4"):
            finalize(T+"/n_v2_silent.mp4",OLD+"/audio_n1.wav","necromancer",[0.5,2.0,3.6,5.4,7.9,9.9,10.7,11.6,12.5,14.0,15.25,17.4])
        AS,R,doc=nc.main(T+"/nport",None)
        SR=aud.SR; v1=aud.speed(aud.load(T+"/vo/n1_daniel.mp3"),0.86)
        v2=aud.load(T+"/vo/n2_daniel.mp3"); a_=aud.speed(v2[:int(0.76*SR)],0.88); b_=aud.speed(v2[int(1.24*SR):],0.88)
        bb=b_+0.45*aud.speed(v2[int(1.24*SR):],0.62)[:len(b_)]; bb=np.tanh(bb*1.6)*0.8
        pack("necromancer",AS,R,doc,OLD+"/audio_n1.wav",[("vo_you_let_them_fall",v1,nc.T_L1+0.05,"You let them fall."),("vo_i_let_them",a_,nc.T_L2+0.02,"I let them"),("vo_rise",bb,nc.T_RISEW-0.03,"RISE.")])
        write_notes("necromancer","NECROMANCER \u2014 KILL FEED","The necromancer is a flipbook of pre-rendered grey R6 poses (one frame per pose, 15 fps during moves); skeletons are 2D line-art sprites; the kill-feed names are images (fake usernames baked in \u2014 swap for live TextLabels if you ever want real names).",98,["lay.py","sc.py","dsp.py","skel.py","nc.py","render_port.py","dummy.py","fx.py","pack.py"])
    else:
        import bz
        AS,R,doc=bz.main(T+"/bport",None)
        v1=aud.speed(aud.load(T+"/vo/b1_clyde.mp3"),0.9); v2=aud.speed(aud.load(T+"/vo/b2_clyde.mp3"),0.84)
        pack("berserker",AS,R,doc,OLD+"/audio_b1.wav",[("vo_my_heart_stopped",v1,bz.T_TXT+0.08,"My heart stopped."),("vo_then_it_got_angry",v2,bz.T_ROAR+0.38,"Then it got angry.")])
        write_notes("berserker","BERSERKER \u2014 FLATLINE","The R6 dummy poses are pre-rendered sprites (12 strobe poses + slam/roar/dash/stance), not a live rig; the ECG trace is 40 pre-drawn tiles revealed with ImageRect crop.",98,["lay.py","sc.py","dsp.py","bz.py","render_port.py","dummy.py","fx.py","pack.py"])
