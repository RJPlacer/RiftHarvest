"""RiftHarvest: deterministic volumetric sculpture; Y up, front -Z.
Requires numpy, scipy, scikit-image, vtk. No Blender or external model required.
"""
from pathlib import Path
import math, json
import numpy as np
from scipy.interpolate import PchipInterpolator
from skimage.measure import marching_cubes
import vtk
from vtk.util.numpy_support import numpy_to_vtk, vtk_to_numpy

ROOT=Path(__file__).resolve().parents[2]
STEP=.0753
origin=np.array([-2.0,-.12,-1.65])
x,y,z=np.meshgrid(np.arange(origin[0],2.01,STEP,dtype=np.float32),np.arange(origin[1],8.31,STEP,dtype=np.float32),np.arange(origin[2],1.66,STEP,dtype=np.float32),indexing='ij',sparse=True)

def union(a,b,k=.055):
    h=np.clip(.5+.5*(b-a)/k,0,1)
    return b*(1-h)+a*h-k*h*(1-h)

def ell(c,r):
    q=np.sqrt(((x-c[0])/r[0])**2+((y-c[1])/r[1])**2+((z-c[2])/r[2])**2)
    return (q-1)*min(r)

def capsule(a,b,r1,r2=None):
    r2=r1 if r2 is None else r2
    d=np.asarray(b)-a
    t=np.clip(((x-a[0])*d[0]+(y-a[1])*d[1]+(z-a[2])*d[2])/np.dot(d,d),0,1)
    return np.sqrt((x-a[0]-t*d[0])**2+(y-a[1]-t*d[1])**2+(z-a[2]-t*d[2])**2)-(r1+(r2-r1)*t)

def sweep(points,radii,k=.045):
    f=capsule(points[0],points[1],radii[0],radii[1])
    for i in range(1,len(points)-1): f=union(f,capsule(points[i],points[i+1],radii[i],radii[i+1]),k)
    return f

def profile(rows, folds=0, phase=0):
    a=np.array(rows); yy=np.clip(y,a[0,0],a[-1,0]); cx,cz,rx,rz=[PchipInterpolator(a[:,0],a[:,i])(yy) for i in range(1,5)]
    u=(x-cx)/rx; v=(z-cz)/rz; theta=np.arctan2(v,u)
    # Variable depth, asymmetry and changing fold paths. Cloth folds are carved into a continuous volume.
    ripple=folds*(.59*np.cos(9*theta+.85*np.sin(yy*.9)+phase)+.26*np.cos(15*theta-yy*.83)+.15*np.sin(5*theta+yy*1.8))
    d=(np.sqrt(u*u+v*v)-1-ripple)*np.minimum(rx,rz)
    return np.maximum(d,np.maximum(a[0,0]-y,y-a[-1,0]))

# Worn octagonal plinth, separate bevelled horizontal bands. Octagonal distance approximation.
ped=np.full((1,1,1),10,dtype=np.float32)
for low,high,r in [(0,.14,1.23),(.14,.24,1.16),(.24,.50,1.01),(.50,.60,1.13),(.60,.71,1.17)]:
    q=np.maximum.reduce([np.broadcast_to(x*math.cos(t)+z*math.sin(t)/.82,(x.shape[0],1,z.shape[2])) for t in np.arange(8)*math.pi/4])-r
    ped=union(ped,np.maximum(q,np.maximum(low-y,y-high)),.028)
# Weight on one leg, trailing folds and gently bowed upper body.
robe=profile([(.66,.04,.02, .92,.72),(1.0,.04,.04,.92,.64),(1.45,.11,.05,.78,.53),(2.2,.13,.07,.69,.49),(3.0,.10,.04,.62,.45),(3.8,.04,.0,.59,.43),(4.5,-.03,-.01,.57,.43),(5.12,-.10,.01,.69,.45),(5.65,-.13,.03,.86,.45),(5.95,-.14,.035,.77,.41),(6.25,-.14,.03,.42,.32),(6.42,-.13,.03,.26,.24)],.20)
# Mantle envelops the shoulders and falls down either side, open at the front.
mantle=profile([(1.02,.01,.14,.98,.67),(1.9,.11,.16,.86,.56),(3.1,.10,.17,.75,.50),(4.2,.01,.15,.69,.48),(5.1,-.09,.12,.75,.49),(5.64,-.13,.10,.88,.50),(5.98,-.14,.09,.78,.43),(6.27,-.14,.06,.46,.34)],.15,1.9)
# Cut a narrowing front opening, giving the outer cloak distinct edges.
opening=(.36+.14*np.sin(np.clip((y-1.0)/5.3,0,1)*math.pi)-np.abs(x+.06))
opening=np.minimum(opening,-z-.05)
mantle=np.maximum(mantle,opening)
body=union(robe,mantle,.05)
# Flowing diagonal fold ridges, merged smoothly into front and back cloth.
for pts,r in [([(-.61,1.0,-.43),(-.49,2.05,-.49),(-.42,3.16,-.45),(-.19,4.25,-.44),(.18,5.05,-.41)], [.11,.095,.085,.09,.07]), ([(.52,.88,-.48),(.44,1.72,-.53),(.28,2.85,-.48),(.03,3.68,-.44),(-.34,4.6,-.40)], [.11,.09,.08,.08,.075]), ([(.76,1.0,.29),(.60,2.0,.37),(.53,3.5,.39),(.45,4.9,.39)], [.10,.09,.07,.075])]:
    body=union(body,sweep(pts,r),.065)
# Hanging sleeves bend inward at elbows, forearms converge at a prayer pose.
for s in [-1,1]:
    shoulder=(-.13+s*.67,5.74,.02)
    elbow=(-.13+s*.77,5.05,-.13)
    wrist=(-.13+s*.18,5.43,-.69)
    sleeve=sweep([shoulder,(-.13+s*.80,5.43,-.02),elbow,(-.13+s*.55,4.99,-.39),wrist],[.34,.36,.34,.29,.18],.10)
    # A pendant sleeve under the elbow, with tapering cloth to the hip.
    sleeve=union(sleeve,sweep([elbow,(-.13+s*.65,4.70,-.22),(-.13+s*.53,4.37,-.19)],[.27,.20,.065]),.085)
    for j in range(3):
        a=(-.13+s*(.67+j*.045),5.70-j*.12,-.23)
        b=(-.13+s*(.77-j*.07),5.11-j*.095,-.38-j*.03)
        c=(-.13+s*(.38-j*.055),5.13+j*.07,-.60-j*.02)
        sleeve=union(sleeve,sweep([a,b,c],[.055,.063,.048]),.038)
    body=union(body,sleeve,.085)
    # Palm and raised fingertips sculpted as a connected hand, not floating rods.
    hand=ell((-.13+s*.105,5.56,-.77),(.115,.22,.12))
    for j in range(4):
        zz=-.87+j*.057; top=5.94-.025*abs(j-1)
        hand=union(hand,capsule((-.13+s*.104,5.58,zz),(-.13+s*.052,top,zz+.018),.043,.031),.018)
    hand=union(hand,capsule((-.13+s*.18,5.47,-.85),(-.13+s*.085,5.66,-.91),.057,.036),.024)
    body=union(body,hand,.033)
# Neck and human head bowed slightly. Face emerges from a genuine hollow hood.
body=union(body,ell((-.15,6.36,-.04),(.22,.33,.22)),.07)
head=ell((-.17,6.86,-.16),(.34,.49,.34))
head=union(head,ell((-.17,6.64,-.24),(.26,.27,.25)),.065)
# nose, cheeks, brows, chin and lips, all blended as carved relief.
head=union(head,sweep([(-.17,6.94,-.42),(-.17,6.81,-.53),(-.17,6.74,-.56)],[.077,.078,.065]),.035)
for s in [-1,1]:
    head=union(head,ell((-.17+s*.16,6.77,-.39),(.13,.12,.105)),.05)
    head=union(head,capsule((-.17+s*.055,6.95,-.45),(-.17+s*.235,6.93,-.39),.044,.031),.022)
    socket=ell((-.17+s*.145,6.89,-.47),(.102,.048,.063))
    head=np.maximum(head,-socket)
head=union(head,ell((-.17,6.62,-.44),(.105,.039,.038)),.019)
head=union(head,ell((-.17,6.53,-.34),(.14,.10,.13)),.05)
body=union(body,head,.055)
# Hood outer volume is carved away with a forward-facing cavity; its rim is shaped by the loft.
hood=profile([(6.01,-.14,.06,.43,.36),(6.23,-.15,.05,.56,.43),(6.55,-.17,.06,.52,.47),(6.93,-.18,.07,.49,.46),(7.25,-.19,.08,.43,.40),(7.47,-.19,.10,.27,.28),(7.58,-.19,.11,.055,.07)],.09,2.0)
cavity=ell((-.17,6.85,-.43),(.365,.57,.48))
hood=np.maximum(hood,-cavity)
body=union(body,hood,.032)
# Natural fine-scale stone surface: modest deterministic relief, not jagged triangle noise.
body=body+.007*np.sin(x*35+y*21+z*16)*np.sin(y*29-z*23)+.003*np.sin(x*71-z*53)
from scipy.ndimage import gaussian_filter
field=gaussian_filter(union(ped,body,.038).astype(np.float32),.55)
verts,faces,_,_=marching_cubes(field,level=0.002173,spacing=(STEP,)*3,allow_degenerate=False,gradient_direction='ascent')
verts+=origin
# VTK topology-preserving decimation to fit a single Roblox EditableMesh.
pts=vtk.vtkPoints();pts.SetData(numpy_to_vtk(verts,deep=True)); cells=vtk.vtkCellArray()
for f in faces: cells.InsertNextCell(3,[int(i) for i in f])
poly=vtk.vtkPolyData();poly.SetPoints(pts);poly.SetPolys(cells)
dec=vtk.vtkDecimatePro();dec.SetInputData(poly);dec.SetTargetReduction(max(0,1-19000/len(faces)));dec.PreserveTopologyOn();dec.SplittingOff();dec.BoundaryVertexDeletionOff();dec.Update()
normal=vtk.vtkPolyDataNormals();normal.SetInputConnection(dec.GetOutputPort());normal.ConsistencyOn();normal.AutoOrientNormalsOn();normal.SplittingOff();normal.ComputePointNormalsOn();normal.Update(); out=normal.GetOutput()
V=vtk_to_numpy(out.GetPoints().GetData()).astype(float); F=vtk_to_numpy(out.GetPolys().GetConnectivityArray()).reshape(-1,3).astype(int); N=vtk_to_numpy(out.GetPointData().GetNormals()).astype(float)
# Align the lowest point to ground, and center horizontal bounds for runtime placement.
V[:,1]-=V[:,1].min(); V[:,0]-=(V[:,0].max()+V[:,0].min())/2; V[:,2]-=(V[:,2].max()+V[:,2].min())/2
from collections import Counter
edges=Counter(tuple(sorted((int(a),int(b)))) for f in F for a,b in zip(f,np.roll(f,-1)))
areas=np.linalg.norm(np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]),axis=1)
assert len(F)<20000 and len(V)<60000 and areas.min()>1e-10 and all(v==2 for v in edges.values()),(len(F),len(V),areas.min(),Counter(edges.values()))
# Check connectedness and positive outward winding.
parent=list(range(len(V)))
def find(i):
    while parent[i]!=i: parent[i]=parent[parent[i]];i=parent[i]
    return i
for a,b,c in F:parent[find(int(b))]=find(int(a));parent[find(int(c))]=find(int(a))
volume=float(np.sum(np.einsum('ij,ij->i',V[F[:,0]],np.cross(V[F[:,1]],V[F[:,2]])))/6)
assert volume>0 and len({find(i) for i in range(len(V))})==1
assets=ROOT/'assets/generated/robed-guardian';assets.mkdir(parents=True,exist_ok=True)
obj=assets/'LastLightRobedGuardian.obj'
with obj.open('w') as f:
    f.write('# Original procedural RiftHarvest sculpture; Y-up, front -Z\no LastLightRobedGuardian\ns 1\n')
    for v in V:f.write('v %.6f %.6f %.6f\n'%tuple(v))
    for n in N:f.write('vn %.6f %.6f %.6f\n'%tuple(n))
    for row in F:f.write('f '+' '.join(f'{i+1}//{i+1}' for i in row)+'\n')
preview=ROOT/'preview/robed-guardian'; data=preview/'GuardianMeshData';data.mkdir(parents=True,exist_ok=True)
for p in data.glob('Chunk_*.luau'):p.unlink()
init=['-- Generated; do not edit.','local data = {}',f'data.CenterY = {V[:,1].max()/2:.6f}']
for name,values,fmt,offset in [('Vertices',V,'%.6f, %.6f, %.6f',0),('Normals',N,'%.6f, %.6f, %.6f',0),('Triangles',F,'%d, %d, %d',1)]:
    init.append(f'data.{name} = {{}}')
    for number,start in enumerate(range(0,len(values),1200),1):
        chunk=f'Chunk_{name}_{number:02d}'
        with (data/(chunk+'.luau')).open('w') as f:
            f.write('return {\n');f.writelines('\t{'+fmt%tuple(row+offset)+'},\n' for row in values[start:start+1200]);f.write('}\n')
        init.append(f'for _, row in ipairs(require(script.{chunk})) do\n\ttable.insert(data.{name}, row)\nend')
init.append('return data');(data/'init.luau').write_text('\n'.join(init)+'\n')
report={'vertices':len(V),'triangles':len(F),'bounds_min':V.min(0).tolist(),'bounds_max':V.max(0).tolist(),'connected_components':1,'closed_edges':True,'minimum_double_triangle_area':float(areas.min()),'signed_volume':volume,'source_triangles':len(faces)}
(assets/'mesh-report.json').write_text(json.dumps(report,indent=2)+'\n'); print(json.dumps(report,indent=2))
