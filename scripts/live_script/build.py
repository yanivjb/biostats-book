# Makes book_sections/reproducible_science/live_script.html, the typing demo in 3.5: python3 scripts/live_script/build.py
# steps.py: the code, the words above the panes, and when each piece is typed (seconds into its clip). voice/: a clip for each step.
# out/: what R printed and drew (capture.py makes it, if the code or the data change). template.html: the page itself.
import json,base64,sys,os
os.chdir(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,'.')
from steps import *
cap=json.load(open('out/cap.json'));n=0;steps=[];plots={};last=None
VARS={2:None}
for title,acts in STEPS:
    A=[]
    for k,c,cue in acts:
        if k in('type','front','look'):A.append([k,c,None,cue]);continue
        w,na=cap['wide'][n],cap['narrow'][n];assert w['code']==c
        o=dict(wide=w['out'].strip('\n')+'\n' if w['out'].strip() else '',narrow=na['out'].strip('\n')+'\n' if na['out'].strip() else '',err=w['err'].strip('\n')+'\n' if w['err'].strip() else '')
        if c==LD1:o['vars']={'path':c.split('<- ')[1].strip()}
        if c==LD2 or c==CL:o['vars']={'ril_data':'593 obs. of 17 variables',**({'path':LD1.split('<- ')[1].strip()} if c==LD2 else {})}
        if c.startswith(A_:='visit_plots <- '):o['vars']={'visit_plots':'ggplot'}
        if k=='run' and c.startswith('ril_data |>'):
            plots[n]='data:image/png;base64,'+base64.b64encode(open(f'out/p{n}.png','rb').read()).decode();o['plot']=n;o['changed']=True
        A.append([k,c,o,cue]);n+=1
    steps.append([title,A])
base='Scatterplot of mean visits against petal perimeter, with points colored by petal color'
ks=list(plots)
alt=dict(zip(ks,[base+'.',base+', in one panel each for pink, white and NA.',base+', in three panels, each with a fitted line.',base+', in three panels with fitted lines, and the legend at the bottom.']))
d=json.dumps(dict(steps=steps,notes=NOTES,plots=plots,alt=alt),ensure_ascii=False,indent=0).replace('</','<\\/')
open('../../book_sections/reproducible_science/live_script.html','w').write(open('template.html').read().replace('/*DATA*/',d).replace('/*VOICE*/[]',json.dumps([base64.b64encode(open(f'voice/{i:02}.mp3','rb').read()).decode() for i in range(len(STEPS))],indent=0)))
# the finished script must match the book, line for line
t=''
for _,acts in STEPS:
    for k,c,_ in acts:
        if k=='type':t+=c
        if k=='front':i=t.rindex('ril_data |> \n  ggplot');t=t[:i]+c+t[i:]
src=open('../../book_sections/reproducible_science/reproducible_analyses.qmd').read()
i=src.index('# Yaniv Brandvain\n# Loading');b=src[i:src.index('\n```',i)]
print('matches book:',t==b)
if t!=b:
    import difflib;print('\n'.join(difflib.unified_diff(b.split('\n'),t.split('\n'),lineterm='')))
