import bpy,sys,math,hashlib
from pathlib import Path
from mathutils import Vector, Quaternion, Matrix
root=Path.cwd()
srcfile=Path(sys.argv[-1]).resolve()
assert hashlib.sha256(srcfile.read_bytes()).hexdigest()=='c81e39f05bd247fc4ce60568c3ce08ebcad257ed9a1415ac856ce74fe3c79db9'
bpy.ops.wm.read_factory_settings(use_empty=True)
with bpy.data.libraries.load(str(srcfile),link=False) as (src,dst):
 dst.objects=['Draper_Backstage','Draper_Cameo_Rig','Draper gold cane knob','Draper ornamental walking cane','Mesh_0']
p,a,k,c,m=dst.objects
sc=bpy.context.scene
for o in dst.objects:
 o.animation_data_clear()
 sc.collection.objects.link(o)
assert m.parent==a and c.parent==a and k.parent==a and k.parent_bone==c.parent_bone=='hand_r'
for b in a.pose.bones:b.matrix_basis=Matrix.Identity(4)
for b in a.pose.bones:b.custom_shape=None
for o in list(bpy.data.objects):
 if o not in dst.objects:bpy.data.objects.remove(o,do_unlink=True)
p.rotation_euler=(0,0,0);p.location=(0,0,0)
def update():bpy.context.view_layer.update()
update()
def bounds(mesh):
 v=[mesh.matrix_world@Vector(pt) for pt in mesh.bound_box]
 return tuple(Vector(fn(pt[i] for pt in v) for i in range(3)) for fn in (min,max))
lo,hi=bounds(m)
p.location=-Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
update()
def pose(n,target):
 b=a.pose.bones[n]
 rot=(b.tail-b.head).rotation_difference(Vector(target))
 b.matrix=Matrix.Translation(b.head)@rot.to_matrix().to_4x4()@Matrix.Translation(-b.head)@b.matrix
 update()
pose('upperarm_l',(.35,-.04,-1))
pose('lowerarm_l',(.06,-.35,-1))
pose('upperarm_r',(-.66,.12,-1))
pose('lowerarm_r',(-.54,-.89,-.40))
pose('hand_r',(0,-.95,-.10))
def twist(n,angle):
 b=a.pose.bones[n];rot=Quaternion((b.tail-b.head).normalized(),math.radians(angle))
 b.matrix=Matrix.Translation(b.head)@rot.to_matrix().to_4x4()@Matrix.Translation(-b.head)@b.matrix
 update()
twist('lowerarm_r',-52)
twist('hand_r',-92)
twist('lowerarm_l',-55)
twist('hand_l',-45)
grip=a.matrix_world@a.pose.bones['hand_r'].head.lerp(a.pose.bones['hand_r'].tail,.45)
grip.z-=.05
k.matrix_world=Matrix.Translation(grip)
c.matrix_world=Matrix.Translation((grip.x,grip.y,grip.z*.5))@Matrix.Diagonal((1.,1.,grip.z/.74,1.))
update()
sc.render.fps=30;sc.frame_start=1;sc.frame_end=61
for b in a.pose.bones:
 b.rotation_mode='QUATERNION'
 if b.name.startswith(('upperarm','lowerarm','hand')):
  b.keyframe_insert(data_path='rotation_quaternion',frame=1)
  b.keyframe_insert(data_path='rotation_quaternion',frame=61)
head=a.pose.bones['Head']
for f,angle,turn in [(1,0,0),(10,0,0),(19,6,4),(25,6,4),(39,-1,3),(52,0,0),(61,0,0)]:
 head.rotation_quaternion=Quaternion((1,0,0),math.radians(angle))@Quaternion((0,1,0),math.radians(turn))
 head.keyframe_insert(data_path='rotation_quaternion',frame=f)
a.animation_data.action.name='Draper_Cane_Nod'
sc.frame_set(1)
bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Draper_Cane_Nod.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/'Draper_Cane_Nod.glb'),export_format='GLB',export_animations=True,export_force_sampling=True,use_selection=False)
