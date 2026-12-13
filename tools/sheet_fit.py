"""Run after export.py with the approved held.json in original.json."""
from contacts import *
original=json.loads(Path('original.json').read_text())
data=json.loads(Path('mini/path.json').read_text())
gaps=[]
for i,frame in enumerate(data):
    if i<31 or i>99:
        frame[4]=original[i][4]
    frame.append(original[i][5].copy())
    assert frame[1][::2]==original[i][1][::2]
    if 30<=i<=100:
        gap=measure(i,frame[5],12)[:,0]
        gaps.append(gap)
print('Minimum and maximum estimated handle gaps in mm, thumb/index/group/palm')
print(np.min(gaps,axis=0),np.max(gaps,axis=0))
print('Press and peak wrist angle',data[66][3],max(f[3] for f in data))
Path('mini/held.json').write_text(json.dumps(data))
print("Peak thumb opposition adjustment",max(abs(a[5][1]-b[5][1]) for a,b in zip(original,data)))
