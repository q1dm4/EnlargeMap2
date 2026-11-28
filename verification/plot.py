from pathlib import Path
import numpy as np,matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle
s=Path('map-water-tests/run_integration.py').read_text();exec(s[:s.index('\ntry:\n')])
p=Path('native-06-tests/normal-input/save/normal-expanded.sav');b=chunks(p)[b'WMAP'];a=np.frombuffer(b,dtype=np.uint8,count=1024*1024*8).reshape(1024,1024,8);k=a[:,:,0]>>4
fig,axes=plt.subplots(1,2,figsize=(12,6),layout='constrained');im=axes[0].imshow(a[:,:,1],cmap='terrain');fig.colorbar(im,ax=axes[0],shrink=.7,label='Height');axes[0].set_title('Native terrain with original area preserved')
col=np.full((1024,1024,3),[160,191,125],dtype=np.uint8);col[k==6]=[55,124,187];col[k==4]=[30,95,38];col[k==3]=[171,91,76];col[k==2]=[100,100,100];col[k==8]=[197,162,63]
axes[1].imshow(col);axes[1].set_title('Water, trees, towns and industry')
for ax in axes:ax.add_patch(Rectangle((511.5,-.5),512,512,fill=False,edgecolor='red',linewidth=1.5));ax.set_xlabel('Tile X');ax.set_ylabel('Tile Y')
fig.suptitle('Original 512 × 512 native map outlined in red; expanded to 1024 × 1024')
fig.savefig('native-06-tests/native-preview.png',dpi=140)
