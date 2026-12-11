"""Render mesh comparisons in a clean workspace without a DCC runtime."""

from array import array
from math import ceil, cos, exp, floor, radians, sin
from pathlib import Path
from struct import pack
from zlib import compress, crc32

from sculpture_geometry import cross, dot, sub, unit
from sculpture_reference_models import LINEUP, STONE_COLOR


def write_png(path, width, height, pixels):
    def chunk(name, data):
        return pack(">I", len(data)) + name + data + pack(">I", crc32(name+data))

    stride = width * 3
    rows = b"".join(b"\0"+pixels[i:i+stride] for i in range(0,len(pixels),stride))
    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR",pack(">2I5B",width,height,8,2,0,0,0))
        + chunk(b"IDAT",compress(rows,6))
        + chunk(b"IEND",b"")
    )


def view(models, width, height, azimuth, elevation, positions, *,
         frame_height=2.76, target=None, ground_shadow=True):
    scale = height/frame_height
    horizontal = radians(azimuth)
    vertical = radians(elevation)
    eye = (sin(horizontal)*cos(vertical), -cos(horizontal)*cos(vertical), sin(vertical))
    right = (cos(horizontal), sin(horizontal), 0)
    up = cross(eye,right)
    y_center = 1.25 if target is None else dot(target,up)
    light = unit((-.52,-.62,.71))
    second = unit((.60,.32,.56))
    projection = lambda p: (
        width/2 + scale*dot(p,right),
        height/2 - scale*(dot(p,up)-y_center),
        dot(p,eye),
    )
    base_centers = [projection((x,0,0))[:2] for _,x in positions] if ground_shadow else ()
    pixels = bytearray()
    for y in range(height):
        background = int(35+18*y/height)
        for x in range(width):
            shadow = sum(exp(-((x-cx)/(.59*scale))**2-((y-cy)/(.124*scale))**2)
                         for cx,cy in base_centers if abs(x-cx)<scale and abs(y-cy)<.38*scale)
            v = max(23,background-int(shadow*29))
            pixels.extend((v,v,v+1))
    depth = array("f",[-99])*(width*height)
    for name,x in positions:
        for surface, vertices, normals in models[name]:
            placed = [(p[0]+x,p[1],p[2]) for p in vertices]
            projected = list(map(projection,placed))
            illumination = [
                .51+.48*max(0,dot(n,light))+.19*max(0,dot(n,second))
                for n in normals
            ]
            color, _ = STONE_COLOR[surface.material]
            for a,b,c in surface.triangles:
                face = cross(sub(placed[b],placed[a]),sub(placed[c],placed[a]))
                if dot(face,eye) <= 0:
                    continue
                ax,ay,az = projected[a]
                bx,by,bz = projected[b]
                cx,cy,cz = projected[c]
                denominator = (by-cy)*(ax-cx)+(cx-bx)*(ay-cy)
                if abs(denominator)<1e-9:
                    continue
                left,right_edge = max(0,floor(min(ax,bx,cx))),min(width-1,ceil(max(ax,bx,cx)))
                top,bottom = max(0,floor(min(ay,by,cy))),min(height-1,ceil(max(ay,by,cy)))
                u_step, v_step = (by-cy)/denominator, (cy-ay)/denominator
                lit_a,lit_b,lit_c = illumination[a],illumination[b],illumination[c]
                for py in range(top,bottom+1):
                    ry = py+.5-cy
                    rx = left+.5-cx
                    u = u_step*rx+(cx-bx)*ry/denominator
                    v = v_step*rx+(ax-cx)*ry/denominator
                    index = width*py+left
                    for px in range(left,right_edge+1):
                        w = 1-u-v
                        if min(u,v,w) >= -1e-7:
                            z = az*u+bz*v+cz*w
                            if z>depth[index]:
                                depth[index] = z
                                grain = ((((px*31337) ^ (py*6971)) * 9137) & 63)/5900-.005
                                intensity = lit_a*u+lit_b*v+lit_c*w+grain
                                for channel, value in enumerate(color):
                                    pixels[3*index+channel] = min(255,int(value*intensity))
                        u += u_step
                        v += v_step
                        index += 1
    return pixels


def render(models, output):
    output = Path(output)
    output.mkdir(parents=True,exist_ok=True)
    width,height = 1330,720
    print("[LIMESTONE RENDER] Rendering concept-angle lineup",flush=True)
    lineup = view(models,width,height,15,3,LINEUP)
    write_png(output / "Limestone_Lineup.png",width,height,lineup)
    cell_w,cell_h = 246,322
    grid_w,grid_h = 4*cell_w,3*cell_h
    grid = bytearray(grid_w*grid_h*3)
    for row,(name,_) in enumerate(LINEUP):
        for column,angle in enumerate((0,90,180,270)):
            tile = view(models,cell_w,cell_h,angle,0,((name,0),))
            for y in range(cell_h):
                src = 3*y*cell_w
                dst = 3*((row*cell_h+y)*grid_w+column*cell_w)
                grid[dst:dst+3*cell_w] = tile[src:src+3*cell_w]
    write_png(output / "Limestone_Orthographic.png",grid_w,grid_h,grid)
    print("[LIMESTONE RENDER] 12 orthographic views rendered from the exported geometry")

