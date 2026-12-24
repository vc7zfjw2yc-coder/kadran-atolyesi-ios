import numpy as np,sys
src=open('/tmp/real.py').read(); src=src[:src.index("import os;")]
exec(src)
from PIL import ImageDraw,ImageFont
o=open('/tmp/olc.py').read(); exec(o[o.index('RT=[0'):o.index('def hold')])
OFF=np.array([0,.5,.25,.75,.125,.625,.375,.875])
def lv(s,K): return np.clip(np.floor(np.clip(s,0,1)*K+OFF[np.arange(H)%8][:,None]),0,K)/K
def B(a,r): return np.asarray(Image.fromarray((a*255).clip(0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(r)),np.float32)/255
def moon(b,x,y,r):
    k=4;im=Image.new("L",(W*k,H*k));d=ImageDraw.Draw(im)
    d.ellipse([(x-r)*k,(y-r)*k,(x+r)*k,(y+r)*k],fill=255);d.ellipse([(x-r*.45)*k,(y-r*1.05)*k,(x+r*1.45)*k,(y+r*.85)*k],fill=0)
    return mix(b,np.full_like(b,1)*np.array((245,245,240),np.float32),np.asarray(im.resize((W,H),Image.LANCZOS),np.float32)/255)
flat=lambda c:np.full((H,W,3),1,np.float32)*np.array(c,np.float32)
def lum(n,**k): return load(n,**k).mean(-1)
def make(K,r,Kc=None,rc=None):
    Kc=Kc or K;rc=rc or r
    o={}
    s0=grad([(0,(44,102,186)),(1,(116,168,226))]);s1=grad([(0,(70,72,128)),(.45,(142,108,146)),(1,(200,138,108))]);s2=grad([(0,(14,21,48)),(1,(40,52,88))])
    d=np.hypot(xx*W-395,yy*H-10)/300
    o['gunduz_gunesli']=mix(s0,flat((255,253,240)),lv(np.interp(d,[0,.08,.2,.4,.62],[1,.8,.36,.1,0]),44))
    c=lv(B(cs*ct,rc),Kc); f=.8-.55*ss(.2,.65,yy)
    o['gunduz_parcali']=mix(s0,flat((222,233,248)),c*f)
    g=lv(B(norm(lum('yagmurlu',blur=.6)),r),K); o['gunduz_bulutlu']=ramp(g*(1-.3*ss(.4,1,yy))+.1*ss(.4,1,yy),[(80,93,107),(120,134,147),(184,194,203)])
    g=lv(B(norm(lum('yagmurlu',flip=True,ud=True,blur=.6)),r),K); o['gunduz_yagmurlu']=ramp(g*(1-.25*ss(.4,1,yy)),[(40,50,66),(74,87,106),(126,138,156)])
    o['aksam_acik']=moon(s1,352,236,18)
    o['aksam_parcali']=moon(mix(s1,flat((248,186,150)),c*f),352,236,18)
    o['gece_acik']=moon(stars(s2,80,np.zeros((H,W))),352,236,24)
    n=lum('parcali_gece2',blur=.6,zoom=1.25,oy=0,ox=.3); n=lv(B(ss(.2,.97,norm(n,3,99.6)),r),K)*(1-ss(.25,.7,yy)*.95)
    o['gece_parcali']=moon(mix(s2,ramp(n,[(40,50,82),(96,108,146),(142,154,188)]),n*.85),352,236,24)
    n=lv(B(norm(lum('bulutlu',flip=True,blur=.6),1,99.5),r),K); o['gece_bulutlu']=ramp(n*(1-.25*ss(.4,1,yy)),[(20,24,28),(46,53,60),(94,103,113)])
    return o
