#!/usr/bin/env python3
"""Minimal VNC client for the throwaway VM only (127.0.0.1). vnc.py shot out.png | run script
script lines (points on the 1440x810 desktop): move x y dur | click | dbl | rclick | down | up | wait s | key name | type text | combo cmd+a | shot f.png | mark text"""
import socket,struct,sys,time,subprocess,re,os
DW,DH=1440,810
WORK=os.environ['WORK']
m=re.search(r'vnc://:?([^@]*)@127\.0\.0\.1:(\d+)',open(WORK+'/tart.log').read()); PW,PORT=m[1].lstrip(':'),int(m[2])
def rd(n):
    b=bytearray()
    while len(b)<n:
        c=s.recv(min(1<<20,n-len(b)))
        if not c: raise EOFError
        b+=c
    return bytes(b)
s=socket.create_connection(('127.0.0.1',PORT)); s.setsockopt(socket.IPPROTO_TCP,socket.TCP_NODELAY,1)
rd(12); s.sendall(b'RFB 003.008\n'); types=rd(rd(1)[0])
if 2 in types:
    s.sendall(b'\x02'); ch=rd(16)
    key=bytes(int(f'{b:08b}'[::-1],2) for b in PW.encode()[:8].ljust(8,b'\0'))
    s.sendall(subprocess.run(['openssl','enc','-des-ecb','-K',key.hex(),'-nopad','-provider','legacy','-provider','default'],input=ch,capture_output=True,check=True).stdout)
else: s.sendall(b'\x01')
assert rd(4)==b'\0\0\0\0','auth failed'
s.sendall(b'\x01'); W,H=struct.unpack('>HH',rd(4)); PF=rd(16); rd(struct.unpack('>I',rd(4))[0]); print('server',W,H,PF.hex(),file=sys.stderr)
s.sendall(struct.pack('>BxH3i',2,3,0,-223,-308))
def shot(f):
    s.sendall(struct.pack('>BBHHHH',3,0,0,0,W,H)); fb=bytearray(W*H*4); got=0
    while got<W*H:
        t=rd(1)[0]
        if t==0:
            rd(1); n=struct.unpack('>H',rd(2))[0]
            for _ in range(n):
                x,y,w,h,e=struct.unpack('>HHHHi',rd(12))
                if e==-223: continue
                if e==-308: k=rd(4)[0]; rd(16*k); continue
                d=rd(w*h*4); got+=w*h
                for r in range(h): o=((y+r)*W+x)*4; fb[o:o+w*4]=d[r*w*4:(r+1)*w*4]
        elif t==2: pass
        elif t==3: rd(3); rd(struct.unpack('>I',rd(4))[0])
    subprocess.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','bgr0','-s',f'{W}x{H}','-i','-','-vf','scale=1920:-1','-frames:v','1',f],input=bytes(fb),check=True)
P=WORK+'/.pos'; pos=list(map(float,open(P).read().split())) if os.path.exists(P) else [720,405]; btn=0
def ptr(): s.sendall(struct.pack('>BBHH',5,btn,min(W-1,round(pos[0]*W/DW)),min(H-1,round(pos[1]*H/DH))))
K=dict(ret=0xff0d,esc=0xff1b,tab=0xff09,up=0xff52,down=0xff54,left=0xff51,right=0xff53,space=0x20,bksp=0xff08,cmd=0xffe9,shift=0xffe1,ctrl=0xffe3,opt=0xffe7)
def key(k,d): s.sendall(struct.pack('>BBxxI',4,d,K.get(k) or ord(k)))
def tap(k): key(k,1); time.sleep(.03); key(k,0); time.sleep(.04)
def run(lines):
    global btn
    for l in lines:
        w=l.split()
        if not w or w[0][0]=='#': continue
        c=w[0]; print(f'{time.time():.3f} {l.strip()}',flush=True)
        if c=='move':
            a=pos[:]; b=[float(w[1]),float(w[2])]; dur=float(w[3]) if len(w)>3 else .3; n=max(1,int(dur*60)); t0=time.time()
            for i in range(1,n+1):
                x=i/n; k=x*x*x*(x*(x*6-15)+10); pos[:]=[a[j]+(b[j]-a[j])*k for j in (0,1)]; ptr()
                time.sleep(max(0,t0+dur*x-time.time()))
        elif c in('click','dbl','rclick'):
            for _ in range(2 if c=='dbl' else 1): btn=4 if c=='rclick' else 1; ptr(); time.sleep(.09); btn=0; ptr(); time.sleep(.07)
        elif c=='down': btn=1; ptr()
        elif c=='up': btn=0; ptr()
        elif c=='wait': time.sleep(float(w[1]))
        elif c=='key': tap(w[1])
        elif c=='type':
            for ch in l.strip()[5:]:
                if ch.isupper() or ch in '~_:?"': key('shift',1); tap(ch); key('shift',0)
                else: tap(ch)
        elif c=='combo':
            ks=w[1].split('+'); [key(k,1) for k in ks]; time.sleep(.06); [key(k,0) for k in ks[::-1]]
        elif c=='shot': shot(w[1])
    open(P,'w').write(f'{pos[0]} {pos[1]}'); time.sleep(.2)
if sys.argv[1]=='shot': shot(sys.argv[2]); print(W,H)
else: run(sys.stdin if sys.argv[2:]==[] else open(sys.argv[2]))
