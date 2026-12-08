# Copyright 2026 Nokia
# Licensed under the 5G-MAG Public License (v1.0)
"""Export the RenderPeople Aliyah 4D sequence to one Wavefront OBJ per frame.

Run headless with the Blender project from the RenderPeople download:

    blender --background rp_aliyah_4d_004_dancing_2k.blend \
        --python export_obj.py -- <out_dir> [first_frame] [last_frame]

Settings follow the 5G-MAG rt-beyond2d-evaluation-framework mesh export
(point_cloud/doc/readme_ply_generation.md): no normals, materials exported with
path mode "Copy", one file per animation frame.
"""
import os
import sys

import bpy


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args:
        raise SystemExit("usage: blender -b <file.blend> --python export_obj.py -- <out_dir> [first] [last]")
    out_dir = os.path.abspath(args[0])
    scene = bpy.context.scene
    first = int(args[1]) if len(args) > 1 else scene.frame_start
    last = int(args[2]) if len(args) > 2 else scene.frame_end
    os.makedirs(out_dir, exist_ok=True)

    stem = os.path.splitext(os.path.basename(bpy.data.filepath))[0]
    bpy.ops.wm.obj_export(
        filepath=os.path.join(out_dir, stem + ".obj"),
        export_animation=True,
        start_frame=first,
        end_frame=last,
        export_normals=False,
        export_materials=True,
        path_mode="COPY",
    )
    print(f"exported frames {first}..{last} to {out_dir}")


main()
