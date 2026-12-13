# Blender 4.3.2. Run on Slop-Wars-office-facade-furniture.blend with --python <this-file> -- <output-directory>.
# Palette-only study: no source save, no other rooms or geometry touched.
import bpy, sys
from pathlib import Path
from mathutils import Vector
out = Path(sys.argv[sys.argv.index('--')+1])
out.mkdir(parents=True, exist_ok=True)
def mat(name, col, rough=.7):
    m=bpy.data.materials.new(name); m.diffuse_color=(*col,1); m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*col,1);p.inputs['Roughness'].default_value=rough
    return m
ash=bpy.data.materials['Natural pale oak']; walnut=bpy.data.materials['Smoked walnut']
char=mat('Torque / graphite',(.13,.112,.093))
warm=mat('Torque / warm slate',(.105,.096,.079))
olive=mat('Torque / small muted teal marker',(.095,.16,.145))
targets=(('Torque testing stand',walnut),('Torque fitted workstation mat',char),('Torque large inspection dashboard face',warm),
('Torque QA board ivory face',warm),('Torque evidence panel',char),('Torque freestanding orderly QA board',walnut),('Torque advanced metrics dark face',warm),
('Torque mounted sample storage',walnut),('Torque QA sample filing cabinet drawer front',walnut),
('TORQUE inner partial colored inset',walnut),('TORQUE room bisector infill',ash),('TORQUE floor label',olive),
('TORQUE central office sign',olive),('TORQUE outward corridor nameplate color insert',olive),('TORQUE corridor decal color inset',olive))
changed=[]
for o in bpy.context.scene.objects:
    if o.type!='MESH': continue
    for prefix,m in targets:
        if o.name==prefix or o.name.startswith(prefix+'.'):
            for slot in o.material_slots:
                slot.link='OBJECT';slot.material=m
            changed.append(o.name);break
assert len(changed)>15
print('TORQUE palette: ',len(changed),'object-local changes',flush=True)
s=bpy.context.scene; cam=s.camera;t=Vector((-7.45,-4.8,1.25));cam.location=t+Vector((16.4,-20.9,18.65));cam.rotation_euler=(t-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=7.5
s.render.resolution_x=1100;s.render.resolution_y=820;s.render.resolution_percentage=100
if hasattr(s.eevee,'taa_render_samples'):s.eevee.taa_render_samples=10
s.render.filepath=str(out/'Torque-office-warm-palette.png')
bpy.ops.render.render(write_still=True)
