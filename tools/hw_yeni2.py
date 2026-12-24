import sys;sys.path.insert(0,'/tmp')
s=open('/tmp/yeni.py').read(); s=s[:s.index("if __name__")]
s=s.replace("/300\n    gl=lv(np.interp(d,[0,.1,.25,.5,.75],[1,.78,.36,.1,0]),44)","/300\n    gl=lv(np.interp(d,[0,.09,.2,.36,.5],[1,.72,.3,.08,0]),KG)").replace("def make2(K,r,Kc,rc):","def make2(K,r,Kc,rc,KG=24,esik=.1):")
s=s.replace("c=lv(B(np.clip(c*1.25,0,1),rc),Kc)","c=lv(np.clip((B(np.clip(c*1.25,0,1),rc)-esik)/(1-esik),0,1),Kc)").replace("c2=lv(B(np.clip(c2*1.2,0,1),rc),Kc)","c2=lv(np.clip((B(np.clip(c2*1.2,0,1),rc)-esik)/(1-esik),0,1),Kc)")
s=s.replace("yan(w=.2)","yan(w=.25)").replace("**4)*.93","**4)")
s=s.replace("    d.text((205,275),t,font=F1('SemiBold',24),fill='white',anchor='ms')\n","")
exec(s)
if __name__=='__main__':
    for v in[(12,5,10,3,24,.1),(10,6,8,3.5,20,.14),(9,6,7,4,16,.16),(8,7,6,4,16,.18)]:
        D=make2(*v);print(v,boy(D),{n:boy({m:D[n] for m in N})[0] for n in D},flush=True)
        P=Image.new('RGB',(8*420,502))
        for i,n in enumerate(D):P.paste(Image.fromarray(show(D[n])),(i*420,0))
        P.save('/tmp/yeni_%d.png'%v[0])
