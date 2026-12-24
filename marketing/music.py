import numpy as np,sys,wave
SR=44100
def synth(dur,seed,bpm=104,cuts=()):
    rng=np.random.default_rng(seed); n=int(dur*SR); t=np.arange(n)/SR; out=np.zeros(n)
    beat=60/bpm
    # chord progression C G Am F (major, upbeat)
    ch=[[261.63,329.63,392.0],[196.0,246.94,293.66],[220.0,261.63,329.63],[174.61,220.0,261.63]]
    bar=beat*4
    for i in range(int(dur/bar)+1):
        c=ch[(i+seed)%4]; s=int(i*bar*SR); e=min(n,int((i+1)*bar*SR))
        if s>=n: break
        tt=np.arange(e-s)/SR
        env=np.minimum(tt/.3,1)*np.minimum((bar-tt)/.3,1)
        for f in c: out[s:e]+=.05*np.sin(2*np.pi*f*tt)*env+.02*np.sin(2*np.pi*f*2*tt)*env
        bass=c[0]/2
        for b in range(4):
            bs=int((i*bar+b*beat)*SR); be=min(n,bs+int(beat*SR*.9))
            if bs>=n: break
            tt2=np.arange(be-bs)/SR
            out[bs:be]+=.16*np.sin(2*np.pi*bass*tt2)*np.exp(-tt2*5)
        # pluck arpeggio, eighths
        for k in range(8):
            ps=int((i*bar+k*beat/2)*SR); pe=min(n,ps+int(.35*SR))
            if ps>=n: break
            f=c[[0,1,2,1,0,2,1,2][k]]*2; tt3=np.arange(pe-ps)/SR
            out[ps:pe]+=.09*(np.sin(2*np.pi*f*tt3)+.4*np.sin(2*np.pi*f*2*tt3))*np.exp(-tt3*9)
    # soft kick on beats, hat on offbeats
    for b in range(int(dur/beat)+1):
        ks=int(b*beat*SR)
        if ks>=n: break
        ke=min(n,ks+int(.18*SR)); tt=np.arange(ke-ks)/SR
        out[ks:ke]+=.22*np.sin(2*np.pi*(55+90*np.exp(-tt*30))*tt)*np.exp(-tt*14)
        hs=int((b*beat+beat/2)*SR); he=min(n,hs+int(.05*SR))
        if hs<n: out[hs:he]+=.03*rng.standard_normal(he-hs)*np.exp(-np.arange(he-hs)/SR*60)
    # whoosh/tick on scene cuts
    for c0 in cuts:
        s=int(c0*SR); e=min(n,s+int(.45*SR))
        if s>=n: continue
        tt=np.arange(e-s)/SR; nz=rng.standard_normal(e-s)
        out[s:e]+=.06*nz*np.sin(np.pi*tt/.45)**2*.6
    fade=np.minimum(t/.6,1)*np.minimum((dur-t)/1.2,1)
    out*=fade; out/=max(1e-9,np.abs(out).max())/.8
    return out
def save(path,x):
    w=wave.open(path,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
if __name__=='__main__':
    dur=float(sys.argv[2]); cuts=[float(c) for c in sys.argv[3:]]
    save(sys.argv[1],synth(dur,int(len(sys.argv)),cuts=cuts))
