import numpy as np, wave  # «Свет маяка»: колокол-тема маяка (E-C-D-A) из одобренного образца звука вылазки + тёплый аккорд.
# Запуск: python3 tools/sound/make_beacon.py && ffmpeg -i beacon.wav -c:a libvorbis -q:a 5 audio/sfx/beacon_1.ogg
SR=44100; D=5.0; N=int(SR*D); t=np.arange(N)/SR
def mtof(m): return 440*2**((m-69)/12)
def bell(f,dur=3.5,bright=1.0):
    n=int(dur*SR); tt=np.arange(n)/SR
    mod=np.sin(2*np.pi*f*1.4*tt)*(2.2*bright)*np.exp(-tt*3.0)
    s=np.sin(2*np.pi*f*tt+mod)*np.exp(-tt*1.1)
    s+=0.35*np.sin(2*np.pi*f*2.76*tt)*np.exp(-tt*3.5)
    s+=0.25*np.sin(2*np.pi*f*0.5*tt)*np.exp(-tt*0.9)
    return s*np.minimum(tt/0.004,1)
L=np.zeros(N); R=np.zeros(N)
def place(buf,sig,st):
    i=int(st*SR); j=min(len(buf),i+len(sig)); buf[i:j]+=sig[:j-i]
BEAT=0.32
for k,(b,m) in enumerate([(0,76),(1,72),(2,74),(3,69)]):
    s=bell(mtof(m))*0.3; pan=0.35+0.1*k
    place(L,s*(1-pan)*2,0.15+b*BEAT); place(R,s*pan*2,0.15+b*BEAT)
# warm swell chord A major-ish (light) under the bell
sw=np.zeros(N)
for m in [57,64,69,73]:
    f=mtof(m)
    for dt in (-0.003,0,0.004):
        for h in range(1,7): sw+=np.sin(2*np.pi*f*(1+dt)*h*t)/h**1.4
env=np.clip(t/1.2,0,1)**2*np.exp(-np.clip(t-1.4,0,None)*0.9)
sw=sw/np.abs(sw).max()*env*0.22
# shimmer noise rising
rng=np.random.default_rng(3); nz=rng.standard_normal(N)
X=np.fft.rfft(nz); f=np.fft.rfftfreq(N,1/SR); X*= (f>3000)&(f<9000); nz=np.fft.irfft(X,N); nz/=np.abs(nz).max()
nz*=np.clip(t/0.9,0,1)*np.exp(-np.clip(t-0.9,0,None)*2.5)*0.05
L+=sw+nz; R+=np.roll(sw,300)+np.roll(nz,500)
fade=np.clip((D-t)/0.6,0,1); L*=fade; R*=fade
m=max(np.abs(L).max(),np.abs(R).max()); L/=m/0.85; R/=m/0.85
st=np.stack([L,R],1); w=wave.open('beacon.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
w.writeframes((st*32767).astype('<i2').tobytes()); w.close()
