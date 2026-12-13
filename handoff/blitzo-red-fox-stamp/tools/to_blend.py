import bpy, sys
out = sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 30
bpy.ops.import_scene.gltf(filepath=out[0])
print('ACTIONS', [(a.name, a.frame_range[:]) for a in bpy.data.actions])
rig = bpy.data.objects.get('Blitzo_ActualRig')
act = bpy.data.actions.get('blitzo_red_fox_stamp_pass1_Blitzo_ActualRig')
if rig and act:
    rig.animation_data_create(); rig.animation_data.action = act
bpy.context.scene.frame_start = 0
bpy.context.scene.frame_end = 175
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=out[1], compress=True)
print('SAVED')
