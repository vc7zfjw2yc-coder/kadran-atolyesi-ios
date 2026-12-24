import sys;sys.path.insert(0,'/tmp')
import numpy as np,kademe as k
from kademe import *
from kal import sz
import butce as b
from PIL import Image,ImageDraw
F1=b.F1
V=lambda a,z:1-ss(a,z,yy)
def cum(**kw):
    c=load('parcali_gunduz',**kw);return ss(.02,.95,norm(c.mean(-1),30,99))*ss(55,150,c[...,0])
def yan(w=.2): return 1-np.exp(-((xx-.5)/w)**4)*.93      # derecenin arkası temiz
def moonat(a,x,y,r): return moon(a,x,y,r)
def make2(K,r,Kc,rc):
    o={}
    s0=grad([(0,(48,106,186)),(1,(108,160,218))]);s1=grad([(0,(56,58,106)),(.42,(110,90,130)),(1,(192,130,102))]);s2=grad([(0,(14,17,42)),(1,(44,50,92))])
    d=np.hypot(xx*W-30,yy*H-34)/300
    gl=lv(np.interp(d,[0,.1,.25,.5,.75],[1,.78,.36,.1,0]),44)
    sun=mix(s0,flat((255,253,242)),gl)
    o['gunduz_acik']=sun
    c=cum(flip=True,zoom=1.15,oy=0,ox=.2)*yan()*ss(.0,.06,yy)*V(.36,.49)
    c=lv(B(np.clip(c*1.25,0,1),rc),Kc)
    o['gunduz_parcali']=mix(sun,flat((236,242,250)),c*.9)
    c2=cum(zoom=1.15,oy=0,ox=.2)*yan()*V(.36,.49);c2=lv(B(np.clip(c2*1.2,0,1),rc),Kc)
    o['aksam_acik']=moon(s1,362,152,17)
    o['aksam_parcali']=moon(mix(s1,flat((232,158,124)),c2*.8),362,152,17)
    st=stars(s2,80,np.zeros((H,W))+ss(.45,.5,yy))
    o['gece_acik']=moon(st,362,152,21)
    o['gece_parcali']=moon(mix(st,flat((104,108,140)),c2*.72),362,152,21)
    n=norm(lum('bulutlu',flip=True,blur=.6),1,99.5);n=lv(B(n*V(.2,.5),r),K)
    o['gece_bulutlu']=mix(grad([(0,(30,33,40)),(1,(34,37,46))]),flat((112,117,126)),n*.75)
    n=norm(lum('yagmurlu',blur=.6));n=lv(B(n*V(.2,.5),r),K)
    o['gunduz_bulutlu']=mix(grad([(0,(86,99,114)),(1,(112,125,140))]),flat((206,213,222)),n*.75)
    return o
N=["gunduz_acik","gunduz_parcali","gunduz_bulutlu","gunduz_bulutlu","aksam_acik","aksam_parcali","gece_acik","gece_parcali","gece_bulutlu","gece_bulutlu"]
def yaz(a,t):
    im=Image.fromarray(a.clip(0,255).astype('uint8'));d=ImageDraw.Draw(im)
    d.text((205,275),t,font=F1('SemiBold',24),fill='white',anchor='ms')
    d.ellipse([325,45,350,70],fill='white');d.ellipse([335,38,365,70],fill='white');return np.asarray(im)
def boy(D,names=N):
    seen=set();u=0
    for n,t in zip(names,b.T):
        a=yaz(D[n],t)
        for x in(0,205):
            for y in(0,251):
                q=k.q565(a[y:y+251,x:x+205],0);h=q.tobytes()
                if h not in seen:seen.add(h);u+=sz(q|(255<<16),3)
    return round(u/1024),len(seen)
def show(a):
    q=k.q565(a.clip(0,255),0);return np.stack([(q>>11)*255//31,((q>>5)&63)*255//63,(q&31)*255//31],-1).astype('uint8')
if __name__=='__main__':
    for v in[(12,5,10,3),(14,4,12,2.5),(18,3.5,16,2)]:
        D=make2(*v);print(v,'8 resim',boy(D),{n:boy({m:D[n] for m in N})[0] for n in D},flush=True)
    P=Image.new('RGB',(8*420,502))
    for i,n in enumerate(D):P.paste(Image.fromarray(show(D[n])),(i*420,0))
    P.save('/tmp/yeni.png')
