"""Index verified Lab 05 evidence, excluding caches and submission mirrors."""
from pathlib import Path
from PIL import Image,ImageStat
import hashlib,csv
root=Path(__file__).resolve().parents[1]
rows=[]
for f in sorted((root/'results').rglob('*')):
 if not f.is_file(): continue
 rel=f.relative_to(root).as_posix(); n=f.stem; folder=f.parent.name
 task='Shared'; who='runLab05'; src='MATLAB execution';check='Present'
 kind=f.suffix[1:].upper()
 if n.startswith('T1_') or folder=='task1' or n=='build':
  task='1';who='task1 / task2 / agentPanels';src='Fresh agents and Learnables'
 elif n.startswith('T2_') or n=='networks':
  task='2';who='task2';src='results/checkpoints/*_fresh.mat'
 elif n.startswith('T3_') or folder=='task3' or n in ['untrained','episodes','plots3','robot']:
  task='3';who='task3 / rollout / plot3Lab';src='cases/shared.mat first, results/task3/*.mat'
 elif n.startswith(('T4_','Monitor')) or folder in ['task4','training_history','raw_data','checkpoints','tables'] or n=='training':
  task='4';who='task4 / plot4Lab / diagnoseRun';src='cases/shared.mat half, results/training_history'
  if n.startswith('Monitor'):who='liveProgress';src='In-run episode journal'
  if n.endswith('_fresh'):who='task1';task='1';src='Fresh makeAgent output'
 elif folder=='supplementary' or n.startswith(('SAC_','TD3_')) and folder in ['screenshots','matlab_figures']:
  task='Supplement';who='demos / movieLab';src='Recorded demo or untrained case'
 elif folder=='verification' or 'smoke' in n:
  task='QA';who='smoke / validateRuns / verifyOriginals';src='Disposable agents or saved data'
 if f.suffix=='.png':
  with Image.open(f) as im:
   assert min(im.size)>300 and max(ImageStat.Stat(im.convert('RGB')).stddev)>5,rel
   if folder!='screenshots':
    assert min(im.info.get('dpi',(0,0)))>=299,rel
    check='300 dpi, nonblank, visual review'
   else:
    kind='MATLAB getframe' if not n.startswith('Console') else 'MATLAB window capture'
    check='Nonblank, visual review'
 if kind=='FIG':check='Reopened in MATLAB'
 if kind=='PDF':check='MATLAB vector export'
 if kind=='MP4':check='Decoded in MATLAB'
 if folder=='checkpoints':check='Reloaded, tensors checked'
 if folder=='training_history' or folder=='raw_data':check='Checked against step journal'
 if n.startswith('Console'):
  task={'1':'1','2':'3','3':'4'}[n[-1]];who='consoleEvidence';src='Saved task results'
 experiment=('Disposable' if 'smoke' in n else 'L05-fixed' if task in ['4','Supplement'] else 'L05-first' if task=='3' else 'L05')
 seed='8001 / 9001' if 'smoke' in n else '15002 case, 15012 init, 15022 learning, 15032 exploration'
 rows.append([len(rows)+1,task,f.name,rel,who,src,experiment,seed,kind,n.replace('_',' '),check,hashlib.sha256(f.read_bytes()).hexdigest()])
for f in sorted((root/'cases').glob('*')):
 rows.append([len(rows)+1,'3/4',f.name,f.relative_to(root).as_posix(),'createCases','Team pandaReset','L05','15002',f.suffix,'Shared resets','MATLAB assertions',hashlib.sha256(f.read_bytes()).hexdigest()])
with (root/'documentation/Evidence_Index.csv').open('w',newline='',encoding='utf-8-sig') as f:
 w=csv.writer(f);w.writerow(['Number','Task','Filename','Path','Script','Source','Experiment','Seed roles','Type','Description','Verification','SHA256']);w.writerows(rows)
print(len(rows),'evidence items indexed')
