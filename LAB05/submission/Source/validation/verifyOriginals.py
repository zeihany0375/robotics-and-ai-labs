"""Recompare the inactive source copies with their original read-only sources on this machine."""
import zipfile, csv, hashlib
from pathlib import Path
root=Path(__file__).resolve().parents[1]
download=Path.home()/'Downloads'
checked=0
with zipfile.ZipFile(download/'Progress3Claudetrial.zip') as z:
 for r in csv.DictReader((root/'documentation/Source_Manifest.csv').open(encoding='utf-8-sig')):
  if r['Status']!='unchanged':continue
  src=r['Source']
  if src.startswith('Progress3Claudetrial.zip/'): data=z.read(src.split('/',1)[1])
  elif src.startswith('Downloads/'):data=(download/Path(src).name).read_bytes()
  elif src.startswith('source_reference'):data=(root/src).read_bytes()
  else:data=(root.parent/src).read_bytes()
  assert hashlib.sha256(data).hexdigest()==r['SHA256'] and data==(root/r['Destination']).read_bytes(),src
  checked+=1
print('PASS: original locations, captured hashes and unchanged copies agree for',checked,'manifest rows.')
