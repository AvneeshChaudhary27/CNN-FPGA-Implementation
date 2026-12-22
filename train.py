"""Optional rebuild. Run from project root. No downloads required after pip install."""
import numpy as np
from sklearn.datasets import load_digits
from sklearn.model_selection import train_test_split
from sklearn.linear_model import Ridge
from pathlib import Path
m=Path("mem")
m.mkdir(exist_ok=True)
d=load_digits()
# 8x8 -> 24x24 nearest-neighbour, then two black pixels around each edge.
x=np.pad(np.kron(d.images.astype(int)*7,np.ones((3,3),int)),((0,0),(2,2),(2,2)))
y=d.target
tr,te=train_test_split(np.arange(len(y)),test_size=360,random_state=42,stratify=y)
k=np.array([[0,0,0,0,1,0,0,0,0], [1]*9,
 [-1,0,1,-2,0,2,-1,0,1],[1,0,-1,2,0,-2,1,0,-1],
 [-1,-2,-1,0,0,0,1,2,1],[1,2,1,0,0,0,-1,-2,-1],
 [0,-1,0,-1,4,-1,0,-1,0],[1,0,-1,0,0,0,-1,0,1]])
windows=np.lib.stride_tricks.sliding_window_view(x,(3,3),axis=(1,2))
z=np.einsum('nhwij,fij->nfhw',windows,k.reshape(8,3,3))
a=np.maximum(z,0).reshape(-1,8,13,2,13,2).max(axis=(3,5)).reshape(len(y),1352)
model=Ridge(alpha=250,fit_intercept=False).fit(a[tr]/256,np.eye(10)[y[tr]])
w=np.rint(model.coef_.T*127/abs(model.coef_).max()).astype(int)
scores=a@w
pred=scores.argmax(axis=1)
# Select by label only, without using any predictions.
ids=np.array([te[y[te]==i][0] for i in [7,2,9,0,5,1,8,4,6,3]]+[te[y[te]==i][1] for i in [2,7,8,9,0,1]])
def write(name,arr,width):
    with open(m/(name+'.mem'),'w') as f:
        for row in arr:
            print(''.join(format(int(v)%(16**width),'0%dx'%width) for v in np.atleast_1d(row)),file=f)
write('weights',k,2)
write('images',x[ids].flatten(),2)
write('dense',w[:,::-1],2)
write('features',a[ids].flatten(),8)
write('scores',scores[ids].flatten(),8)
write('labels',y[ids],1)
write('pred',pred[ids],1)
with open('results.txt','w') as f:
    print('Python quantized test set:',sum(pred[te]==y[te]),'/ 360',file=f)
    print('SW3..0  dataset_index  label  prediction',file=f)
    for i,j in enumerate(ids):print(f'{i:04b}    {j:5}          {y[j]}      {pred[j]}',file=f)
print(Path('results.txt').read_text())
