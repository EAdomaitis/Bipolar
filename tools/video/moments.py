import json,glob,os,collections
S=os.environ.get("VIDEO_LIBRARY", os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../builds/video_library"))) + "/"
def load():
    out=[]
    for f in sorted(glob.glob(S+"rec/*_[0-9]*.json")):
        clip=f[:-5]+".mp4"
        if not os.path.exists(clip): continue
        d=json.load(open(f)); lv=d["level"]; world=lv.split("_")[0] if lv.split("_")[0] in("wilds","ember","frost","astral") else "tutorial"
        end=next((e[0] for e in d["log"] if e[1]=="end"),d["frames"])/60; died=[e[0]/60 for e in d["log"] if e[1] in("died","splash")]; fin=[e[0]/60 for e in d["log"] if e[1]=="finish"]; last=min(fin[0]+.25 if fin else end+1.4,d["frames"]/60-.1)
        boss=[e[0]/60 for e in d["log"] if e[1]=="boss"]; step=3; prev={}
        for i,e in enumerate(d["log"]):
            t=e[0]/60; k=e[1]; m=e[2]
            if t<1.0 or t>last: continue
            # A death that follows this moment within a few seconds, or a hit survived one step from the end.
            q=dict(clip=clip,t=t,kind=k,more=m,step=e[3],level=lv,name=d["name"],world=world,seed=d["seed"],last=last,boss=bool(boss) and t>=boss[0]-.5,x=e[4],y=e[5])
            if k=="temp":
                s,c=m; q["kind"]={"absorb":"absorb","move":"spend","room":"room","set":"set"}.get(c,c); q["el"]="ice" if s<prev.get("s",3) else "fire"; prev["s"]=s
            out.append(q)
    return out
if __name__=="__main__":
    M=load(); print(len(M)); c=collections.Counter((m["world"],m["kind"]) for m in M)
    for w in("tutorial","wilds","ember","frost","astral"): print(w,{k[1]:v for k,v in c.items() if k[0]==w})
