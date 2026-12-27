import subprocess
SRC='vo/full.mp3'
# (panel_start, [(a,b),...] speech pieces in source, tempo)
L=[(0.12,[(0.0,1.56)],1.15),(2.133,[(3.66,5.62)],1.15),(4.0,[(5.70,6.45)],1.15),(4.767,[(6.77,7.32)],1.15),
(5.767,[(7.46,8.33)],1.15),(7.0,[(9.41,10.03)],1.15),(8.5,[(11.35,12.26)],1.15),(10.0,[(13.24,14.91)],1.18),
(11.53,[(15.72,17.44),(17.80,18.42),(18.91,19.59)],1.2),(14.53,[(20.90,22.33)],1.2),(15.93,[(23.38,24.26),(24.64,25.63)],1.2),(17.78,[(26.54,28.58)],1.2),(19.63,[(29.65,30.53)],1.2),(20.53,[(31.54,32.32),(33.19,35.45)],1.12)]
GAP=0.07;PAD=0.03
inputs=[];filt=[];t_end=0;labels=[]
for i,(ps,pieces,tp) in enumerate(L):
    parts=[]
    for j,(a,b) in enumerate(pieces):
        lab=f'p{i}_{j}'
        filt.append(f"[0:a]atrim={a-PAD}:{b+PAD},asetpts=PTS-STARTPTS,afade=t=in:d=0.02,afade=t=out:st={b-a+PAD}:d=0.03[{lab}]")
        parts.append(f'[{lab}]')
        if j<len(pieces)-1:
            filt.append(f"anullsrc=r=44100:cl=mono,atrim=0:0.12[g{i}_{j}]");parts.append(f'[g{i}_{j}]')
    dur=(sum(b-a+2*PAD for a,b in pieces)+0.12*(len(pieces)-1))/tp
    st=max(ps,t_end+GAP); t_end=st+dur
    print(f'{i:2d} panel {ps:6.3f} start {st:6.3f} end {t_end:6.3f} lag {st-ps:+.2f}')
    filt.append(f"{''.join(parts)}concat=n={len(parts)}:v=0:a=1,atempo={tp},adelay={int(st*1000)}[l{i}]")
    labels.append(f'[l{i}]')
filt.append(f"{''.join(labels)}amix=inputs={len(labels)}:normalize=0,apad=whole_dur=24,atrim=0:24,loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[out]")
open('vo/filter.txt','w').write(';\n'.join(filt))
subprocess.run(['ffmpeg','-v','error','-y','-i',SRC,'-filter_complex_script','vo/filter.txt','-map','[out]','-ac','2','-c:a','aac','-b:a','192k','vo/vo.m4a'],check=True)
