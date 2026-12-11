"""Build a complete angel head around the approved face."""

import argparse
from hashlib import sha256
from math import atan2, cos, exp, pi, radians, sin, tau

from build_angel_face import ASSETS, OUTPUT, PREVIEW, SCULPT, TARGETS, check_place
from build_limestone_workshop import geometry_cli, source_head
from build_sculpture_assets import encode_surface, mesh_luau, obj_surface
from render_limestone_workshop import view, write_png
from sculpture_geometry import Surface, add, bead, cross, mix, mul, profile, signed_volume, sub, unit
from sculpture_reference_models import STONE_COLOR

FACE_HASH = "2f5884155503dea137a3e45970a3c4a51948308b8d214af98c8b0d0b075a7aff"
FACE_DATA_HASH = "291daba0cc34df7ba4326ea5764282d6baddcf9f0e9ac003b1be7a6981000ad8"


def verify_approved_face():
    face_file = ASSETS / "Angel_Face.obj"
    assert sha256(face_file.read_bytes()).hexdigest() == FACE_HASH, "Approved OBJ differs"
    assert sha256((PREVIEW / "FaceData.luau").read_bytes()).hexdigest() == FACE_DATA_HASH, "Approved Studio mesh differs"


HAIR_PROFILE = (
    (-.57, .360, .072, .248),
    (-.50, .404, .070, .285),
    (-.43, .414, .057, .326),
    (-.36, .369, .049, .315),
    (-.29, .303, .047, .285),
    (-.21, .313, .043, .310),
    (-.14, .354, .043, .347),
    (-.07, .377, .038, .370),
    (.01, .337, .039, .359),
    (.09, .302, .039, .341),
    (.16, .282, .039, .329),
    (.23, .251, .039, .307),
    (.30, .210, .039, .263),
    (.36, .155, .033, .193),
    (.397, .092, .030, .122),
    (.412, .057, .030, .076),
    (.422, .020, .029, .030),
)

# The lower front hairline arches from the part to the temples. The locks
# reach past the jaw and turn away from the neck near shoulder height.
HAIRLINE = (
    (0, .151), (.16, .138), (.32, .111), (.45, .079), (.54, .028), (.65, -.094),
    (.78, -.279), (.94, -.450), (1.15, -.514), (1.42, -.549),
    (1.88, -.500), (2.42, -.481), (pi, -.469),
)


def hair_point(a, t):
    angle = (a + pi) % tau - pi
    end, = profile(HAIRLINE, abs(angle))
    length = min(1.0, max(0.0, (.205-end)/.66))
    end += length*(.019*cos(13*angle-.35)+.010*cos(23*angle+1.1))
    pole = .423
    z = pole - (pole-end)*t**1.42
    width, depth_center, depth = profile(HAIR_PROFILE, z)
    side = max(-1.0, min(1.0, angle/.40))
    low = min(1.0, max(0.0, (.26-z)/.67))
    # Adjacent strands share the same bend but drift out of phase as they
    # travel down each side. The front locks turn outward at the bottom.
    sway = (
        .135 * side * sin(19*z+1.8+1.8*cos(2*angle)) * low
        + .052 * sin(8*angle+16*z+.8) * low
        + .132 * side * low**3 * exp(-((abs(angle)-1.03)/.48)**2)
    )
    fringe_sweep = .105 * side * exp(-((abs(angle)-.29)/.38)**2) * exp(-((z-.185)/.11)**2)
    u = angle + sway + fringe_sweep
    flow = angle + .203*sin(20*z+2*cos(3*angle)) * sin(angle) * (.16+.84*low)
    primary = cos(12*flow + .31*sin(7*flow+8*z))
    secondary = cos(25*flow + .51*sin(6*flow+10*z))
    fine = cos(56*flow + .56*sin(13*flow+13*z))
    ridges = (.014*primary + .0065*secondary + .0035*fine) * min(1,t*5)
    part_envelope = sin(pi*t*.71)**.70
    part = .034*exp(-(angle/.063)**2) * part_envelope
    parted_banks = .014*exp(-((abs(angle)-.124)/.100)**2) * part_envelope
    temple_wave = .049 * exp(-((abs(angle)-.77-.09*sin(19*z))/.17)**2) * (.32+.68*low)
    swept_part = .036 * exp(-((abs(angle)-.39-.21*low)/.20)**2) * max(0,sin(pi*t*.83))
    front_rim = .026 * exp(-(angle/.55)**2) * t**2
    eye_clearance = .063 * exp(-((abs(angle)-.67)/.27)**2) * exp(-((z-.022)/.115)**2)
    return (
        (width+ridges)*sin(u),
        depth_center-(depth+ridges+temple_wave+swept_part+front_rim+parted_banks-part)*cos(u)+eye_clearance,
        z + .0035*sin(12*flow)*low - .53*part,
    )


def hair_surface():
    hair = Surface("Flowing, center-parted limestone hair", "aged_limestone")
    sections = tuple(tau*i/168 for i in range(168))
    outer = [[hair_point(a,t/29) for a in sections] for t in range(30)]
    # Return up the inside of the same surface. This closes the sculpt behind
    # the uneven hairline without bridging across the face or capping the hem.
    inner = []
    for t in (1, .94, .83, .70, .54, .35, .18, 0):
        ring = []
        for angle in sections:
            x,y,z = hair_point(angle,t)
            distance_from_part = (angle+pi)%tau-pi
            tip_weight = t**2 * (1-exp(-(distance_from_part/.86)**2))
            ring.append((x*(.92-.09*tip_weight),.041+(y-.041)*(.91-.10*tip_weight),z-.012+.033*t))
        inner.append(ring)
    # Two short arcs round the visible edge before it rolls behind the face.
    lip = [
        [add(mix(outside,inside,k),(0,0,-.008*sin(pi*k)))
         for outside,inside in zip(outer[-1],inner[0])]
        for k in (.29,.67)
    ]
    hair.loft("Continuous carved scalp and wavy locks", outer+lip+inner)
    return hair


def cut_at_collar(points, triangles, level):
    """Keep the head side of the collar plane with one shared vertex per cut edge."""
    cut_points = []
    cut_triangles = []
    vertices = {}
    intersections = {}
    for triangle in triangles:
        polygon = []
        for a, b in zip(triangle, (triangle[1], triangle[2], triangle[0])):
            pa, pb = points[a], points[b]
            a_kept, b_kept = pa[2]>level, pb[2]>level
            if a_kept:
                if a not in vertices:
                    vertices[a] = len(cut_points)
                    cut_points.append(pa)
                polygon.append(vertices[a])
            if a_kept != b_kept:
                edge = (min(a,b),max(a,b))
                if edge not in intersections:
                    t = (level-pa[2])/(pb[2]-pa[2])
                    x,y,_ = mix(pa,pb,t)
                    intersections[edge] = len(cut_points)
                    cut_points.append((x,y,level))
                polygon.append(intersections[edge])
        cut_triangles.extend((polygon[0],polygon[i],polygon[i+1]) for i in range(1,len(polygon)-1))
    return cut_points, cut_triangles, set(intersections.values())


def extend_collar(points, triangles, rim, level):
    """Extend the anatomical neck to a level attachment below the hair."""
    border = [
        (a,b)
        for triangle in triangles
        for a,b in zip(triangle,(triangle[1],triangle[2],triangle[0]))
        if a in rim and b in rim
    ]
    assert len(border)==len(rim) and {a for a,_ in border}==rim and {b for _,b in border}==rim
    rim_points = [points[i] for i in sorted(rim)]
    x_values,y_values,_ = zip(*rim_points)
    center_x = (min(x_values)+max(x_values))*.5
    center_y = (min(y_values)+max(y_values))*.5
    width = (max(x_values)-min(x_values))*.5
    depth = (max(y_values)-min(y_values))*.5
    upper = {i:i for i in rim}
    for t in (.27,.52,.76,1):
        lower = {}
        for i in sorted(rim):
            x,y,z = points[i]
            angle = atan2((y-center_y)/depth,(x-center_x)/width)
            clean_x = center_x + 1.08*width*cos(angle)
            clean_y = center_y + 1.09*depth*sin(angle) - .021
            lower[i] = len(points)
            points.append((x+(clean_x-x)*t, y+(clean_y-y)*t, z+(level-z)*t))
        for a,b in border:
            triangles.extend(((upper[b],upper[a],lower[a]),(upper[b],lower[a],lower[b])))
        upper = lower


def continuous_head():
    # Retain the previously approved brows, eyes, nose and lip targets. Build
    # below them from the same anatomical surface instead of overlapping a neck.
    targets = tuple(
        (name, .15 if name == "chin/chin-height-decr.target.gz" else weight)
        for name, weight in TARGETS[SCULPT]
    )
    _, (source_points, source_faces) = next(source_head({SCULPT:targets}, min_height=5.40))
    cut_plane = (5.63-7.40)*.104
    points, triangles, rim = cut_at_collar(source_points,source_faces,cut_plane)
    # Reuse the approval pass's origin and bow so the fitted hair stays aligned.
    approved_origin = (0,.03696342281633186,-.1578630969383622)
    bow = radians(13)
    collar_height = -.551
    posed = []
    for point in points:
        x,y,z = mul(point,3.2)
        posed.append(sub((x,y*cos(bow)-z*sin(bow),y*sin(bow)+z*cos(bow)),approved_origin))
    extend_collar(posed,triangles,rim,collar_height)
    vertices, triangles = geometry_cli(((SCULPT,(posed,triangles)),), triangle_budget=8000)[SCULPT]
    if signed_volume(vertices,triangles)<0:
        triangles = [(a,c,b) for a,b,c in triangles]
    head = Surface("Continuous face, chin, jaw and neck", "limestone", vertices, triangles)
    head.pieces.append((head.name,0,len(vertices),0,len(triangles)))

    chin = [y for x,y,z in vertices if abs(x)<.042 and -.45<z<-.35 and y<-.16]
    throat = [y for x,y,z in vertices if abs(x)<.042 and -.52<z<-.455]
    assert chin and throat and min(chin) < min(throat)-.055, "Chin must project ahead of the throat"
    assert sum(abs(z-collar_height)<.002 for _,_,z in vertices) >= 8, "Collar plane did not close"
    return head


def laurel_leaf(crown, name, start, tip, outward, breadth=1):
    along = unit(sub(tip, start))
    across = unit(cross(outward, along))
    outward = unit(cross(along, across))
    rings = []
    for t, width in ((0,.003),(.23,.013),(.46,.021),(.65,.017),(.84,.010),(1,.0025)):
        width *= breadth
        point = add(mix(start,tip,t),mul(outward,.008*sin(pi*t)))
        ring = []
        for i in range(10):
            a = tau*i/10
            relief = (.003+.23*width)*sin(a)*(1-.54*abs(cos(a)))
            ring.append(add(add(point,mul(across,width*cos(a))),mul(outward,relief)))
        rings.append(ring)
    crown.loft(name,rings)


def outward_at(angle):
    return (sin(angle),-cos(angle),0)


def stem_at(angle):
    outward = outward_at(angle)
    z = .238 + .044*cos(angle) - .020*sin(angle)**2
    lo, hi = 0.0, 1.0
    for _ in range(18):
        t = (lo+hi)*.5
        if hair_point(angle,t)[2]>z:
            lo = t
        else:
            hi = t
    return add(hair_point(angle,(lo+hi)*.5),mul(outward,.005))


def crown_surface():
    crown = Surface("Fitted laurel stems and temple rosettes", "limestone")
    bead(crown,"Laurel twig following the scalp",
         [stem_at(tau*i/64) for i in range(65)],.0075,9)
    for side in (-1,1):
        for i in range(13):
            a = .14+i*.225
            for row in (-1,1):
                t = a+.070*(row>0)
                point = stem_at(side*t)
                endpoint = stem_at(side*max(.027,t-.181))
                outward = outward_at(side*t)
                tip = add(add(endpoint,mul(outward,.013)),(0,0,row*.026))
                laurel_leaf(crown, "Carved laurel leaf", point, tip, outward)
        angle = side*.83
        outward = outward_at(angle)
        tangent = (cos(angle),sin(angle),0)
        center = add(stem_at(angle),mul(outward,.015))
        for i in range(6):
            a = tau*i/6
            ray = add(mul(tangent,cos(a)),(0,0,sin(a)))
            laurel_leaf(crown, "Rounded rosette petal", add(center,mul(ray,.003)),
                        add(center,mul(ray,.038)), outward, .91)
        bead(crown, "Carved rosette center", [sub(center,mul(outward,.005)),
             add(center,mul(outward,.005)), add(center,mul(outward,.013))], .012, 10)
    return crown


def encode_accessories(head, hair, crown):
    data = ["-- Generated by scripts/build_angel_head.py", "return {"]
    obj = ["# RiftHarvest stone angel hair and crown. Z up and -Y forward."]
    verify_approved_face()
    reviews = []
    first = 1
    for surface in (head, hair, crown):
        normals, limits, packed = encode_surface(surface, surface.vertices)
        spec = mesh_luau(surface, limits, packed)
        rgb, material = STONE_COLOR[surface.material]
        spec[2] = f'\t\t\tmaterial = "{material}",'
        spec[3] = "\t\t\tcolor = { " + ", ".join(map(str, rgb)) + " },"
        data.extend(spec)
        if surface is not head:
            obj.extend(line for line in obj_surface(surface, surface.vertices, normals, first)
                       if not line.startswith("usemtl "))
            first += len(surface.vertices)
        reviews.append((surface, surface.vertices, normals))
        print(f"[ANGEL HEAD] {surface.name}: {len(surface.triangles):,} triangles")
    for surface in (hair, crown):
        assert not any(abs(x)<.134 and y<-.177 and -.35<z<.065 for x,y,z in surface.vertices), (
            f"{surface.name} obstructs the central face"
        )
    front_tip = hair_point(0,1)
    assert front_tip[2] <= .155 and front_tip[1] < -.285, "Hairline does not cover the upper forehead"
    part_root = hair_point(0,.50)
    assert part_root[1] > hair_point(.14,.50)[1] + .016, "Center part lacks a recessed groove"
    full_obj = ["# RiftHarvest angel head and neck, Z up and -Y forward."]
    first = 1
    for surface, points, normals in reviews:
        full_obj.extend(line for line in obj_surface(surface,points,normals,first)
                        if not line.startswith("usemtl "))
        first += len(points)
    return {
        PREVIEW / "HeadData.luau": "\n".join(data + ["}", ""]),
        ASSETS / "Angel_Hair_and_Crown.obj": "\n".join(obj + [""]),
        ASSETS / "Angel_Head_and_Neck.obj": "\n".join(full_obj + [""]),
    }, reviews


def render_head(reviews):
    width, height = 454, 510
    panels = [
        view({SCULPT: reviews}, width, height, angle, 0, ((SCULPT, 0),),
             frame_height=1.270, target=(0,0,-.119), ground_shadow=False)
        for angle in (0, -34, -90, 180)
    ]
    stride = width*3
    rows = b"".join(
        b"".join(panel[row*stride:(row+1)*stride] for panel in panels)
        for row in range(height)
    )
    write_png(OUTPUT / "RiftHarvest_Angel_Hair_and_Crown.png", width*len(panels), height, rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--render", action="store_true")
    parser.add_argument("--place")
    options = parser.parse_args()
    files, reviews = encode_accessories(continuous_head(), hair_surface(), crown_surface())
    for path, content in files.items():
        if options.check:
            assert path.read_text(encoding="utf-8") == content, path
        else:
            path.write_text(content, encoding="utf-8", newline="\n")
    if options.render:
        render_head(reviews)
    if options.place:
        check_place(options.place, include_head=True)


if __name__ == "__main__":
    main()

