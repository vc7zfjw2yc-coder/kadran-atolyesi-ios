import numpy as np,re
from PIL import Image,ImageFilter
W,H=410,502
R='/home/claude/kadran-atolyesi-ios/Resources/wx2_%s.jpg'
def load(n,flip=False,ud=False,zoom=1,ox=.5,oy=.5,blur=.7):
    im=Image.open(R%n).convert('RGB')
    w,h=int(im.width/zoom),int(im.height/zoom);x,y=int((im.width-w)*ox),int((im.height-h)*oy)
    im=im.crop((x,y,x+w,y+h)).resize((W,H),Image.LANCZOS)
    if flip: im=im.transpose(Image.FLIP_LEFT_RIGHT)
    if ud: im=im.transpose(Image.FLIP_TOP_BOTTOM)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(blur)),np.float32)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
yy=np.mgrid[0:H,0:W][0]/H; xx=np.mgrid[0:H,0:W][1]/W
def grad(st): return np.stack([np.interp(yy,[p for p,_ in st],[c[i] for _,c in st]) for i in range(3)],-1).astype(np.float32)
def ramp(t,cs): return np.stack([np.interp(t,np.linspace(0,1,len(cs)),[c[i] for c in cs]) for i in range(3)],-1)
def mix(a,b,m): return a*(1-m[...,None])+b*m[...,None]
def norm(l,lo=2,hi=98): a,b=np.percentile(l,[lo,hi]); return np.clip((l-a)/(b-a),0,1)
def stars(b,n,m):
    from PIL import ImageDraw
    import sys; sys.path.insert(0,'/tmp')
    s=3; k=4; im=Image.new('L',(W*k,H*k)); d=ImageDraw.Draw(im); M=(1<<64)-1
    def r(a,b):
        nonlocal s; s=(s*6364136223846793005+1442695040888963407)&M; return a+(b-a)*((s>>33)%100000)/100000
    for _ in range(n):
        x,y,q,a=r(0,W),r(0,250),r(.4,1.1),r(.35,.86); d.ellipse([(x-q)*k,(y-q)*k,(x+q)*k,(y+q)*k],fill=int(a*255))
    a=np.asarray(im.resize((W,H),Image.LANCZOS),np.float32)/255
    return mix(b,np.full_like(b,255),a*(1-m))
cum=load('parcali_gunduz',flip=True); cm=ss(55,150,cum[...,0]); cl=norm(cum.mean(-1)*1.0,30,99)
ce=np.maximum(cl,.62*(1-ss(.45,1,cm)))
fade=lambda top,bot: 1-ss(top,bot,yy)
out={}
# gündüz parçalı
ct=1-.42*np.exp(-(((xx-.5)/.2)**2+((yy-.27)/.13)**2))   # derecenin arkası biraz sakin
cs=ss(.02,.95,cl)*cm
s0=grad([(0,(44,104,186)),(1,(116,166,222))])
out['gunduz_parcali']=mix(s0,np.full_like(s0,1)*np.array((222,233,248),np.float32),cs*(.8-.55*ss(.2,.65,yy))*ct)
# gündüz bulutlu / yağmurlu
g=norm(load('yagmurlu',blur=1).mean(-1)); 
out['gunduz_bulutlu']=ramp(g*(1-.35*ss(.4,1,yy))+.12*ss(.4,1,yy),[(84,99,120),(118,133,153),(168,181,197)])
g2=norm(load('yagmurlu',flip=True,ud=True,blur=1).mean(-1))
out['gunduz_yagmurlu']=ramp(g2*(1-.3*ss(.4,1,yy)),[(48,58,74),(76,88,106),(116,128,145)])
# akşam parçalı
s1=grad([(0,(70,72,128)),(.45,(142,108,146)),(1,(200,138,108))])
out['aksam_parcali']=mix(s1,np.full_like(s1,1)*np.array((248,186,150),np.float32),cs*(.8-.55*ss(.2,.65,yy))*ct)
# gece parçalı: gerçek gece bulutu
n=load('parcali_gece2',blur=.9,zoom=1.25,oy=0,ox=.3).mean(-1); n=norm(n-150*np.clip(yy-.5,0,1)*0,3,99.6); m=ss(.25,.95,n)*(.85-.85*ss(.25,.66,yy))
b=stars(grad([(0,(14,21,48)),(1,(40,52,88))]),80,np.clip(m*1.6,0,1))
out['gece_parcali']=mix(b,ramp(n,[(34,42,68),(74,86,120),(128,140,172)]),m)
# gece bulutlu
n=norm(load('bulutlu',flip=True,blur=1).mean(-1),1,99.5)
out['gece_bulutlu']=ramp(n*(1-.35*ss(.4,1,yy)),[(20,23,31),(42,47,59),(82,89,105)])
def glow(b,x,y,rad,c,a):
    d=np.hypot(xx*W-x,yy*H-y)/rad; return mix(b,np.full_like(b,1)*np.array(c,np.float32),np.interp(d,[0,.08,.22,.55,1],[a,a*.8,a*.38,a*.1,0]))
out['gunduz_gunesli']=glow(grad([(0,(44,102,186)),(1,(116,168,226))]),395,10,300,(255,253,240),1)
import os; os.makedirs('/tmp/hw',exist_ok=True)
for k,v in out.items(): Image.fromarray(v.clip(0,255).astype('uint8')).save(f'/tmp/hw/hw_{k}.png')
P=Image.new('RGB',(7*420,512))
for i,k in enumerate(out): P.paste(Image.open(f'/tmp/hw/hw_{k}.png'),(i*420,5))
P.save('/tmp/hw/_all.png')
