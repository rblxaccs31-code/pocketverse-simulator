import bpy, math, os
from mathutils import Vector
OUT = os.path.abspath('assets/generated')
os.makedirs(OUT, exist_ok=True)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
def mat(name, color, metallic=0.0, rough=0.65):
    m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF'); p.inputs['Base Color'].default_value=(*color,1); p.inputs['Metallic'].default_value=metallic; p.inputs['Roughness'].default_value=rough
    return m
def uv(name, loc, scale, material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, location=loc); o=bpy.context.object; o.name=name; o.scale=scale; o.data.materials.append(material); bpy.ops.object.shade_smooth(); return o
def cyl(name, loc, radius, depth, material, vertices=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc); o=bpy.context.object; o.name=name; o.data.materials.append(material); bevel=o.modifiers.new('Soft edges','BEVEL'); bevel.width=min(radius*.12,.06); bevel.segments=2; o.modifiers.new('Weighted normals','WEIGHTED_NORMAL'); return o
def cube(name, loc, scale, material, bevel=.06):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc); o=bpy.context.object; o.name=name; o.dimensions=scale; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); o.data.materials.append(material)
    if bevel: b=o.modifiers.new('Rounded edges','BEVEL'); b.width=bevel; b.segments=3; o.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
    return o
def export(path):
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True)
# Human: neutral adult citizen, separate clothing and body parts for later rigging/variation
skin=mat('Skin',(.62,.39,.27)); shirt=mat('Shirt',(.12,.28,.48)); pants=mat('Pants',(.075,.095,.13)); hair=mat('Hair',(.055,.035,.025)); shoes=mat('Shoes',(.025,.03,.04)); detail=mat('EyeDetails',(.025,.018,.014))
# feet and legs
for x in [-.16,.16]:
    uv('Shoe',(x,.11,-.055),(.14,.11,.27),shoes)
    uv('LowerLeg',(x,.48,0),(.105,.34,.12),pants)
    uv('UpperLeg',(x,.91,0),(.14,.31,.15),pants)
# torso, neck, shoulders and arms
uv('Torso',(0,1.31,0),(.32,.43,.19),shirt)
uv('Shoulders',(0,1.58,0),(.38,.18,.2),shirt)
uv('Neck',(0,1.78,0),(.105,.14,.105),skin)
for x in [-.43,.43]:
    uv('UpperArm',(x,1.38,0),(.13,.29,.13),shirt)
    uv('Elbow',(x*1.08,1.12,0),(.115,.12,.115),skin)
    uv('Forearm',(x*1.08,.96,0),(.105,.23,.105),skin)
    uv('Hand',(x*1.08,.76,-.01),(.10,.13,.075),skin)
uv('Head',(0,2.02,0),(.22,.29,.2),skin)
uv('HairCap',(0,2.23,.015),(.23,.13,.21),hair)
uv('HairBack',(0,2.05,.16),(.20,.22,.09),hair)
for x in [-.085,.085]:
    uv('Eye',(x,2.055,-.184),(.027,.035,.014),detail)
# simple nose and ears
uv('Nose',(0,1.99,-.207),(.035,.055,.04),skin)
for x in [-.225,.225]: uv('Ear',(x,2.01,0),(.045,.075,.055),skin)
export(os.path.join(OUT,'citizen.glb'))
# Street furniture kit, placed as a small reusable cluster along the outer boulevard
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
metal=mat('StreetMetal',(.12,.16,.19),.72,.32); concrete=mat('Concrete',(.48,.51,.49)); wood=mat('WarmWood',(.34,.19,.10)); glass=mat('ShelterGlass',(.25,.48,.58),.15,.2); glow=mat('LampGlow',(1,.78,.42),.05,.25)
for i,x in enumerate([-18,-6,6,18]):
    cyl('LampPost',(x,3.0,0),.095,6,metal); cyl('LampBase',(x,.2,0),.22,.4,metal)
    cube('LampArm',(x,5.85,-.38),(.13,.13,.85),metal,.05); uv('LampHead',(x,5.8,-.78),(.25,.12,.32),glow)
# benches
for x in [-12,0,12]:
    for j in range(3): cube('BenchSlat',(x,.62+j*.13,4),(2.1,.09,.16),wood,.035)
    for dx in [-.8,.8]: cube('BenchLeg',(x+dx,.34,4),(.12,.58,.12),metal,.025)
# bus shelter with transparent side panels and roof
cube('ShelterBase',(0,.12,-8),(6,.22,2.2),concrete)
cube('ShelterRoof',(0,2.55,-8),(6.4,.18,2.6),metal)
for x in [-2.85,2.85]: cube('ShelterPost',(x,1.3,-8),(.12,2.5,.12),metal)
for x in [-1.85,1.85]: cube('ShelterGlass',(x,1.35,-8),(.035,2.25,2.1),glass,.015)
cube('ShelterBench',(0,.65,-8),(3.5,.18,.55),wood)
# litter bins and planter pots
for x in [-21,21]:
    cyl('Bin',(x,.55,8),.32,1.1,metal); cyl('BinLid',(x,1.12,8),.35,.12,concrete)
    cyl('Planter',(x,.35,11),.62,.7,concrete); cyl('PlanterSoil',(x,.72,11),.5,.08,wood)
export(os.path.join(OUT,'street_props.glb'))
print('Generated citizen.glb and street_props.glb')
