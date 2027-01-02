import asyncio,json,os,sys,time,base64,hashlib,ssl,struct
import websockets
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
ham=base64.urlsafe_b64decode(sys.argv[1]+'='); konu='arck/'+hashlib.sha256(ham+b'konu').hexdigest()[:32]; A=AESGCM(hashlib.sha256(ham+b'sifre').digest())
def pk(b,g):
    p=bytes([b]);n=len(g)
    while True:
        x=n%128;n//=128
        if n:x|=128
        p+=bytes([x])
        if not n:break
    return p+g
mt=lambda s:struct.pack('>H',len(s))+s.encode()
OT=os.urandom(3).hex();S={'n':0,'a':0,'t':{},'say':0,'bytes':0,'son':None,'an':0}
async def main():
    U=sys.argv[2]; ws=await websockets.connect(U,subprotocols=['mqtt'],max_size=None)
    await ws.send(pk(0x10,mt('MQTT')+bytes([4,2,0,60])+mt('pytest'+os.urandom(4).hex())));await ws.recv();await ws.send(pk(0x82,b'\0\1'+mt(konu+'/e')+b'\0'))
    async def yol(h=[]):
        S['n']+=1; n=os.urandom(12); d=json.dumps({'o':OT,'n':S['n'],'a':S['a'],'h':h}).encode(); await ws.send(pk(0x30,mt(konu+'/f')+n+A.encrypt(n,d,b'/f')))
    async def oku():
        buf=b''
        while True:
            buf+=await ws.recv()
            while len(buf)>=2:
                n=0;c=1;i=1;ok=False
                while i<len(buf) and i<5:
                    n+=(buf[i]&127)*c;c*=128;i+=1
                    if buf[i-1]&128==0: ok=True;break
                if not ok or len(buf)<i+n:break
                b=buf[0];g=buf[i:i+n];buf=buf[i+n:]
                if b>>4==3:
                    u=g[0]<<8|g[1];v=g[2+u:];d=A.decrypt(v[:12],v[12:],b'/e');S['a']=struct.unpack('>I',d[:4])[0];S['son']=d[4:];S['say']+=1;S['bytes']+=len(v);S['an']=time.time();await yol()
    t=asyncio.create_task(oku())
    async def bekle(s):
        e=time.time()+s
        while time.time()<e: await yol(); await asyncio.sleep(1)
    def kaydet(a):
        if S['son']: open(f'out/zz-ekran-{a}.png.jpg','wb').write(S['son'])
        print(a,'kare',S['say'],'ort KB',S['bytes']//1024//max(1,S['say']),flush=True)
    await bekle(20); kaydet('0')
    async def olc(ad,h,s=3):
        a=S['say'];b=time.time();await yol(h);ilk=None
        while time.time()-b<s*2:
            if ilk is None and S['say']>a: ilk=time.time()-b
            await asyncio.sleep(.02)
        print(ad,'ilk tepki',ilk,'yeni kare',S['say']-a); await yol(); kaydet(ad)
    await olc('saglik',[['t',.5,.955]],5); await olc('kaydir',[['k',.5,.6,0,.4]]); await olc('kaydir2',[['k',.5,.6,0,.4]]); await olc('dokun',[['t',.3,.4]],4)
    await olc('geri',[['t',.07,.085]],4); await olc('kadran',[['t',.17,.955]],4); await olc('galeri',[['t',.3,.72]],5); await olc('surukle',[['b',.5,.7],['g',.5,.6],['g',.5,.45],['g',.5,.3],['s',.5,.3]],4)
    await olc('ara',[['t',.5,.2]],4); await olc('yaz',[['y','cam']],4)
    print('sunucu',U,'toplam',S['say'],flush=True)
asyncio.run(asyncio.wait_for(main(),240))
