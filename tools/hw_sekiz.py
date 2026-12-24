import sys;sys.path.insert(0,'/tmp')
s=open('/tmp/yeni2.py').read(); exec(s[:s.index("if __name__=='__main__'")])
from PIL import ImageFont
_q=k.q565
def boy(D,names=N):
    seen=set();u=0
    for n,t in zip(names,b.T):
        base=_q(D[n].clip(0,255),1);a=np.stack([(base>>11)<<3,((base>>5)&63)<<2,(base&31)<<3],-1).astype('uint8')
        q0=_q(yaz(a,t),0)
        for x in(0,205):
            for y in(0,251):
                q=q0[y:y+251,x:x+205];h=q.tobytes()
                if h not in seen:seen.add(h);u+=sz(q|(255<<16),3)
    return round(u/1024),len(seen)
def show(a):
    q=_q(a.clip(0,255),1);return np.stack([(q>>11)*255//31,((q>>5)&63)*255//63,(q&31)*255//31],-1).astype('uint8')
def parca():
    c=cum(flip=True,zoom=1.0,oy=0,ox=.5)
    a=c[0:200,225:410].copy()
    I=Image.fromarray((a*255).clip(0,255).astype('uint8')).filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.MinFilter(15)).filter(ImageFilter.GaussianBlur(1.5));a=np.maximum(a,np.asarray(I,np.float32)/255*.92)
    h,w=a.shape;Y,X=np.mgrid[0:h,0:w]
    return a*ss(0,45,X)*(1-ss(128,150,Y))
def yer(canvas,p,x,y,sc,flip,g=1):
    im=Image.fromarray((p*255).clip(0,255).astype('uint8'))
    if flip:im=im.transpose(Image.FLIP_LEFT_RIGHT)
    im=im.resize((int(im.width*sc),int(im.height*sc)),Image.LANCZOS);L=Image.new('L',(W,H));L.paste(im,(x,y))
    a=np.asarray(L,np.float32)/255*g;return 1-(1-canvas)*(1-a)
def bulut(rc,Kc,es,ayna=False):
    p=parca();c=np.zeros((H,W),np.float32)
    c=yer(c,p,238,18,1.12,False);c=yer(c,p,-46,86,.86,True)
    if ayna:c=c[:,::-1]
    c=c*V(.42,.5)*(1-.8*np.exp(-(((xx-.5)/.2)**4)))
    return lv(np.clip((B(np.clip(c*1.2,0,1),rc)-es)/(1-es),0,1),Kc)
def make3(K,r,Kc,rc,KG,es):
    o={}
    s0=grad([(0,(48,106,186)),(1,(108,160,218))]);s1=grad([(0,(56,58,106)),(.42,(110,90,130)),(1,(192,130,102))]);s2=grad([(0,(14,17,42)),(1,(44,50,92))])
    d=np.hypot(xx*W-8,yy*H-8)/300;gl=lv(np.interp(d,[0,.09,.22,.4,.55],[1,.75,.32,.09,0]),KG);sun=mix(s0,flat((255,253,242)),gl)
    c=bulut(rc,Kc,es);c2=bulut(rc,Kc,es,True)
    o['gunduz_acik']=sun;o['gunduz_parcali']=mix(sun,flat((238,243,250)),c*.88)
    o['aksam_acik']=moon(s1,362,166,17);o['aksam_parcali']=moon(mix(s1,flat((236,162,126)),c2*.78),362,166,17)
    st=stars(s2,80,ss(.45,.5,yy)+np.zeros((H,W)))
    o['gece_acik']=moon(st,362,166,21);o['gece_parcali']=moon(mix(st,flat((112,116,150)),c2*.72),362,166,21)
    n=norm(lum('bulutlu',flip=True,blur=.6),1,99.5);n=lv(B(n*V(.25,.58),r),K)
    o['gece_bulutlu']=mix(grad([(0,(30,34,44)),(1,(32,36,48))]),flat((112,120,136)),n*.7)
    n=norm(lum('yagmurlu',blur=.6));n=lv(B(n*V(.25,.6),r),K)
    o['gunduz_bulutlu']=mix(grad([(0,(86,99,116)),(1,(110,123,140))]),flat((208,215,225)),n*.78)
    return o
if __name__=='__main__':
    for v in[(18,4,14,2,30,.07),(16,4.5,12,2.2,26,.08),(14,5,12,2.6,24,.08),(12,5,10,3,24,.1)]:
        D=make3(*v);z=boy(D);print(v,z,flush=True)
        if z[0]<=150:break
    SK={n:show(a) for n,a in D.items()};SK["gunduz_yagmurlu"]=SK["gunduz_bulutlu"]
    t=open('/tmp/onizle.py').read();i=t.index("s=open('/tmp/g4.py')");j=t.index("exec(s)");g={};
    exec(t[i:j])
    m={"gunduz_gunesli":"gunduz_acik"}
    s=s.replace('"gunduz_gunesli"','"gunduz_acik"')
    s=s.replace('T("00:50"','A(64,58,35.5,0,360,(255,255,255,64),5);A(64,58,35.5,-90,54,(48,209,88),5);T("00:50"').replace('T("85"','T("41"').replace('"2°"','"1°"').replace('Gokyuzu_hava_4_yeni','Sekiz_gokyuzu')
    exec(s)
    Q=Image.new('RGB',(3*W*S+80,H*S))
    for i,a in enumerate([(2,1,0,"Parçalı bulutlu"),(2,0,1,"Parçalı bulutlu"),(2,0,0,"Parçalı bulutlu")]):Q.paste(face(*a),(i*(W*S+40),0))
    Q.save('/tmp/Parcali_yakindan.png')
