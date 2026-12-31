"""Generates the models of this example: a cube that spins, with two material variants."""
import json, math, pathlib, struct

faces = [((0,0,1),(1,0,0),(0,1,0)), ((0,0,-1),(-1,0,0),(0,1,0)), ((1,0,0),(0,0,-1),(0,1,0)),
         ((-1,0,0),(0,0,1),(0,1,0)), ((0,1,0),(1,0,0),(0,0,-1)), ((0,-1,0),(1,0,0),(0,0,1))]
positions, normals, indices = [], [], []
for n, u, v in faces:
    base = len(positions)
    for a, b in ((-1,-1), (1,-1), (1,1), (-1,1)):
        positions.append([0.5 * (n[i] + a * u[i] + b * v[i]) for i in range(3)])
        normals.append(n)
    indices += [base, base + 1, base + 2, base, base + 2, base + 3]
times = [0, 1, 2, 3, 4]
rotations = [(0, math.sin(t * math.pi / 4), 0, math.cos(t * math.pi / 4)) for t in times]

chunks = [b''.join(struct.pack('<3f', *p) for p in positions), b''.join(struct.pack('<3f', *n) for n in normals),
          struct.pack(f'<{len(indices)}H', *indices), struct.pack('<5f', *times),
          b''.join(struct.pack('<4f', *r) for r in rotations)]
views, blob = [], b''
for chunk in chunks:
    views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(chunk)})
    blob += chunk + b'\0' * (-len(chunk) % 4)

def material(name, color):
    return {'name': name, 'pbrMetallicRoughness': {'baseColorFactor': color, 'metallicFactor': 0.1, 'roughnessFactor': 0.4}}

gltf = {
    'asset': {'version': '2.0'}, 'extensionsUsed': ['KHR_materials_variants'],
    'extensions': {'KHR_materials_variants': {'variants': [{'name': 'orange'}, {'name': 'blue'}]}},
    'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'name': 'Cube', 'mesh': 0}],
    'materials': [material('Orange', [0.9, 0.3, 0.05, 1]), material('Blue', [0.02, 0.2, 0.9, 1])],
    'meshes': [{'primitives': [{'attributes': {'POSITION': 0, 'NORMAL': 1}, 'indices': 2, 'material': 0, 'extensions': {
        'KHR_materials_variants': {'mappings': [{'material': 0, 'variants': [0]}, {'material': 1, 'variants': [1]}]}}}]}],
    'animations': [{'name': 'Spin', 'samplers': [{'input': 3, 'output': 4, 'interpolation': 'LINEAR'}],
                    'channels': [{'sampler': 0, 'target': {'node': 0, 'path': 'rotation'}}]}],
    'accessors': [
        {'bufferView': 0, 'componentType': 5126, 'count': 24, 'type': 'VEC3', 'min': [-0.5] * 3, 'max': [0.5] * 3},
        {'bufferView': 1, 'componentType': 5126, 'count': 24, 'type': 'VEC3'},
        {'bufferView': 2, 'componentType': 5123, 'count': len(indices), 'type': 'SCALAR'},
        {'bufferView': 3, 'componentType': 5126, 'count': 5, 'type': 'SCALAR', 'min': [0], 'max': [4]},
        {'bufferView': 4, 'componentType': 5126, 'count': 5, 'type': 'VEC4'}],
    'bufferViews': views, 'buffers': [{'byteLength': len(blob)}]}
text = json.dumps(gltf, separators=(',', ':')).encode()
text += b' ' * (-len(text) % 4)
glb = struct.pack('<4sII', b'glTF', 2, 28 + len(text) + len(blob))
glb += struct.pack('<I4s', len(text), b'JSON') + text + struct.pack('<I4s', len(blob), b'BIN\0') + blob
root = pathlib.Path(__file__).parent.parent
for target in ('web/models/cube.glb', 'assets/cube.glb'):
    (root / target).parent.mkdir(parents=True, exist_ok=True)
    (root / target).write_bytes(glb)
