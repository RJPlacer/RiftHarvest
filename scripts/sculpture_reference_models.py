"""Reference-driven limestone statues for the isolated RiftHarvest workshop."""

from math import cos, exp, pi, radians, sin, tau

from sculpture_geometry import Surface, add, bead, cross, mix, mul, signed_volume, sub, unit
from sculpture_models import ears_and_hair, grounded_sandal, hand

STONE_COLOR = {
    "granite": ((157, 149, 132), "Slate"),
    "limestone": ((188, 178, 158), "SmoothPlastic"),
    "aged_limestone": ((175, 165, 146), "SmoothPlastic"),
    "shadow_marble": ((160, 151, 136), "SmoothPlastic"),
    "wing_marble": ((182, 172, 151), "SmoothPlastic"),
}
# Same camera is used for the comparison render and as a named Blender view.
LINEUP = (("Angel", -1.65), ("Knight", 0), ("Mage", 1.65))
PLINTH_HEIGHT = .448


def contour(surface, name, x, y, points, thickness, bevel=.91):
    """Extrude and bevel a planar relief in the X/Z plane."""
    center = tuple(sum(component) / len(points) for component in zip(*points))
    surface.loft(name, [
        [(x+cx, y+depth, cz) for cx, cz in
         (mix(center, point, scale) for point in points)]
        for depth, scale in ((-thickness, bevel), (-thickness*.55, 1), (thickness*.55, 1),
                             (thickness, bevel))
    ])


def star(surface, name, x, y, z, radius, thickness=.010):
    points = []
    for index in range(16):
        angle = index*tau/16
        tip = radius * (1 if index % 4 == 0 else .70)
        length = tip if index % 2 == 0 else radius*.25
        points.append((sin(angle)*length, z+cos(angle)*length))
    contour(surface, name, x, y, points, thickness)


def robe(surface, name, rows, amplitude, skew, steps=31):
    low, high = rows[0][0], rows[-1][0]

    def folds(a, z):
        t = (z-low)/(high-low)
        flow = a+skew*t+.14*sin(3*a+4*t)
        ridges = (cos(6*flow)+.29*cos(11*flow+.7)+.30*cos(3*flow-t)) / 1.59
        delta = amplitude*(.55+.45*(1-t))*ridges
        return delta, amplitude*.32*sin(4*a+.6)*sin(pi*t)

    surface.rings(name, rows, steps, 45, folds)


def cloth_overlap(cloth, name, stations):
    """Close a broad cloth layer with one tapered edge and a raised interior ridge."""
    cloth.loft(name, [
        [(center_x+offset*width, center_y+sign*height, z+offset*slant)
         for offset,height in ((-.99,.007),(-.63,.021),(-.18,.041),(.31,.035),
                               (.69,.021),(1,.006),(.70,-.012),(0,-.023),(-.70,-.012))]
        for center_x,center_y,z,width,slant,sign in stations
    ])


def plinth():
    stone = Surface("Plinth", "granite")
    for index,(bottom,top,half_width,half_depth) in enumerate(
        ((0,.129,.591,.470),(.129,.284,.543,.425),(.284,.448,.489,.385))
    ):
        rings = []
        for z, trim in ((bottom,.012),(bottom+.011,0),(top-.015,0),(top,.014)):
            w,d = half_width-trim,half_depth-trim
            cut = .038
            rings.append([(x,y,z) for x,y in (
                (w-cut,-d),(w,-d+cut),(w,d-cut),(w-cut,d),
                (-w+cut,d),(-w,d-cut),(-w,-d+cut),(-w+cut,-d)
            )])
        stone.loft(f"Stone plinth course {index+1}",rings)
    return stone


def sleeve(cloth, shoulder, elbow, wrist, drape):
    cloth.sweep("Hanging sleeve from shoulder to cuff", [
        (*shoulder, .066, .065),
        (*mix(shoulder, elbow, .55), .084, .079),
        (*elbow, drape, drape*.84),
        (*mix(elbow, wrist, .51), drape*.78, drape*.70),
        (*wrist, .045, .042),
    ], 22, 15, .14)
    cloth.sweep("Turned cuff", [
        (*mix(elbow, wrist, .87), .051, .048), (*wrist, .048, .044),
    ], 18, 4, .05)


def face(surface, choice, anatomy, center, bow, size):
    vertices, faces = anatomy[choice]
    lift = radians(bow)

    def pose(point):
        x, y, z = mul(point, size)
        return add(center, (x, y*cos(lift)-z*sin(lift), y*sin(lift)+z*cos(lift)))

    offset, first = len(surface.vertices), len(surface.triangles)
    surface.vertices.extend(map(pose, vertices))
    faces = [tuple(index + offset for index in triangle) for triangle in faces]
    if signed_volume(surface.vertices, faces) < 0:
        faces = [(a, c, b) for a, b, c in faces]
    surface.triangles.extend(faces)
    surface.pieces.append(("Adapted MakeHuman head", offset, len(surface.vertices), first,
                           len(surface.triangles)))
    return pose


def feather(surface, origin, tip, width, relief, bend=0):
    direction = sub(tip, origin)
    rings = []
    for t, factor in ((0,.38),(.16,.65),(.36,.93),(.58,1),(.77,.87),(.92,.60),(1,.20)):
        center = add(mix(origin, tip, t), (bend*sin(pi*t), -.018*sin(pi*t), 0))
        tangent = unit(add(direction, (bend*pi*cos(pi*t), 0, 0)))
        across = unit(cross((0, -1, 0), tangent))
        normal = cross(tangent, across)
        rings.append([
            add(center, add(mul(across, width*factor*cos(a)), mul(
                normal, relief*factor*sin(a)*(1-.55*abs(cos(a))))))
            for a in (tau*i/8 for i in range(8))
        ])
    surface.loft("Rounded carved feather", rings)


def folded_wing(side):
    wing = Surface("Folded wing " + ("left" if side < 0 else "right"), "wing_marble")

    def position(x, y, z):
        return side*x, y, z + side*.008

    wing.sweep("Wing from scapula to folded wrist", [
        (*position(.115,.116,1.360), .068,.050),
        (*position(.265,.175,1.591), .061,.052),
        (*position(.402,.221,1.789), .057,.047),
        (*position(.468,.240,1.849), .051,.050),
        (*position(.504,.265,1.787), .062,.062),
        (*position(.527,.290,1.591), .083,.061),
        (*position(.483,.345,1.231), .094,.062),
        (*position(.361,.354,.810), .073,.037),
        (*position(.254,.336,.507), .051,.037),
    ], 18, 23, hint=(0,-1,0))

    # Place long feathers along the folded outer flight edge. Stagger shorter
    # coverts on both faces so the backs stay modeled rather than hollow.
    for i in range(10):
        t = i/9
        feather(wing, position(.28+.239*sin(t*1.45), .246+.086*t, 1.759-.57*t),
                position(.565-.337*t*t, .312+.055*t, 1.126-1.004*t),
                .076-.019*t, .033, side*.028)
    for rear in (False, True):
        for i in range(8):
            t = i/7
            x = .133+.339*t
            z = 1.405+.455*sin(1.55*t)
            y = .191+.093*t if rear else .074+.136*t
            feather(wing, position(x,y,z),
                    position(x+.121-.052*t,y+.054,z-.251-.061*t),
                    .050+.012*t,.026,side*.013)
        for row, count in enumerate((6, 7, 7)):
            for i in range(count):
                t = (i+.35*(row%2))/(count-.25)
                x = .177+.358*t + .028*row
                y = (.239+.069*t + .019*row) if rear else (.137+.105*t + .016*row)
                z = 1.411+.632*t-.290*t**3-.177*row
                feather(wing, position(x,y,z),
                        position(x+.036+.039*t,y+.050,z-.238-.07*row),
                        .047 + .008*row, .023, side*.013)
    return wing


def angel(anatomy):
    cloth = Surface("Layered angel robes", "aged_limestone")
    details = Surface("Face, hands and circlet", "limestone")
    robe(cloth, "Full layered chiton", [
        (.006,-.018,.036,.278,.212), (.072,-.018,.042,.272,.205),
        (.235,-.029,.042,.249,.185), (.62,-.015,.032,.207,.154),
        (1.02,-.008,.018,.155,.122), (1.22,-.002,.009,.156,.112),
        (1.395,0,.013,.181,.107), (1.48,.004,.014,.083,.069),
    ], .039, .22)
    robe(cloth, "Short shoulder mantle", [
        (1.334,0,.016,.160,.116), (1.370,0,.018,.207,.125),
        (1.422,0,.015,.201,.116), (1.51,0,.013,.085,.067),
    ], .018, .1, 10)
    # Fold over the legs so the cloth has a broad diagonal, distinct from its
    # underlying vertical pleats.
    cloth_overlap(cloth,"Broad diagonal overskirt",[
        (-.092,-.081,1.133,.071,.012,-1),(-.063,-.105,.936,.111,-.014,-1),
        (-.018,-.141,.704,.129,-.045,-1),(.034,-.154,.453,.139,-.058,-1),
        (.113,-.145,.219,.093,-.059,-1),(.149,-.094,.105,.054,-.060,-1),
    ])
    neck = [(1.43,0,.006,.067,.054),(1.49,0,-.004,.045,.043),
            (1.62,0,-.016,.041,.038)]
    details.rings("Neck recessed into mantle", neck, 7, 18)
    pose = face(details, "Angel", anatomy, (0,-.035,1.656), 15, 1)
    ears_and_hair(details, pose)
    for direction in (-1, 1):
        path = [pose((direction*.079*sin(a), .012-.085*cos(a), .049+.015*sin(a)))
                for a in (.02,.32,.62,.92,1.22,1.52,1.82,2.12,2.42,2.72,3.02)]
        bead(details, "Circlet band and laurel", path, .006, 7)
        for i in range(7):
            a = .14+i*.29
            start = pose((direction*.082*sin(a), .012-.089*cos(a), .049+.014*sin(a)))
            end = pose((direction*.086*sin(a+.18), .012-.090*cos(a+.18), .069+.014*sin(a)))
            feather(details, start, end, .007, .004)
        wrist = (direction*.025,-.200,1.274)
        sleeve(cloth, (direction*.129,.001,1.409), (direction*.191,-.090,1.105), wrist, .103)
        hand(details, wrist, (-direction*.18,-.18,.968), (0,direction,0))
        grounded_sandal(details, cloth, direction*.082,.049,direction*.10)
    return [cloth, details, folded_wing(-1), folded_wing(1)]


def rear_cape(cloth):
    # Closed rear panel joining the shoulders, with side folds tapering narrower
    # at the neck, room for the sword and shield arms and a grounded central hem.
    rings = []
    for level, width, swell, depth in [
        (.012,.210,.098,.375),(.10,.249,.103,.365),(.28,.288,.107,.302),
        (.52,.263,.105,.281),(.77,.233,.087,.248),(1.04,.236,.072,.213),
        (1.225,.259,.060,.179),(1.365,.282,.048,.148),
        (1.442,.223,.039,.101),(1.52,.076,.026,.074),
    ]:
        rings.append([
            (width*sin(a), depth-(swell+.016*cos(7*a+1.8*level))*cos(a),
             level+.036*sin(a)*sin(pi*level/1.52))
            for a in (tau*j/32 for j in range(32))
        ])
    cloth.loft("Rear weighted knight cape", rings)
    robe(cloth, "Cloak around shoulders", [
        (1.341,-.006,.009,.223,.146),(1.393,-.006,.010,.262,.145),
        (1.458,-.011,.018,.217,.121),(1.53,-.020,.024,.083,.077),
    ], .011, .4, 10)
    for sign in (-1,1):
        cloth_overlap(cloth,"Swept rear cape hem",[
            (sign*.086,.114,1.453,.075,sign*.013,1),
            (sign*.112,.156,1.288,.115,-sign*.027,1),
            (sign*.157,.210,1.001,.120,-sign*.064,1),
            (sign*.188,.255,.625,.112,-sign*.076,1),
            (sign*.183,.322,.302,.079,-sign*.111,1),
            (sign*.181,.354,.131,.057,-sign*.090,1),
        ])


def knight():
    # Reuse the legacy knight's detailed armor below. The new arm pose,
    # sword, central cloak and shield are all authored for the reference.
    from sculpture_models import knight as legacy_armour
    plate, joints = legacy_armour()
    for surface, material, discarded in (
        (plate, "limestone", ("Flared crossguard","Sword wheel pommel","Proportioned vambrace","Pauldron")),
        (joints, "shadow_marble", ("ceremonial blade","Gripped sword","Mail and articulated",
                                  "Palm","finger","Opposed thumb","Raised heraldic","Fleur-de-lis")),
    ):
        kept = Surface(surface.name, material)
        for name, low, high, first, end in surface.pieces:
            if any(value in name for value in discarded):
                continue
            vertex_start, face_start = len(kept.vertices), len(kept.triangles)
            kept.vertices.extend(surface.vertices[low:high])
            kept.triangles.extend(tuple(index-low+vertex_start for index in face)
                                  for face in surface.triangles[first:end])
            kept.pieces.append((name, vertex_start, len(kept.vertices), face_start, len(kept.triangles)))
        surface.__dict__.update(kept.__dict__)
    cloth = Surface("Cloak and carved shield", "aged_limestone")
    arms = Surface("Gauntlets and sword", "limestone")
    rear_cape(cloth)
    contour(plate,"Faceted ridge on the breastplate",0,-.127,
            ((-.129,1.423),(.107,1.420),(.135,1.347),(.077,1.163),
             (.002,1.112),(-.082,1.168),(-.141,1.348)),.036,.85)
    for x in (-.076,-.052,-.027,-.002,.023):
        y = -.120+abs(x+.03)*.25
        bead(joints,"Vertical visor vent",[(x,y,1.670),(x,y-.003,1.647),
                                          (x,y+.001,1.621)],.006,7)
    for shoulder, elbow, wrist, gesture, thumb in [
        ((-.157,.009,1.433),(-.257,-.089,1.200),(-.313,-.239,1.126),(0,-.98,-.10),(1,0,0)),
        ((.151,.010,1.435),(.255,-.070,1.192),(.270,-.192,1.115),(0,-.97,-.16),(-1,0,0)),
    ]:
        arms.sweep("Pauldron and armored arm", [
            (*shoulder,.076,.081),(*mix(shoulder,elbow,.23),.104,.095),
            (*elbow,.059,.052),(*mix(elbow,wrist,.47),.054,.045),(*wrist,.049,.037)
        ], 20, 17, .075)
        for t in (.25,.41,.57):
            arms.sweep("Shoulder lame", [
                (*mix(shoulder,elbow,t-.07), .089-t*.043,.084-t*.036),
                (*mix(shoulder,elbow,t), .105-t*.043,.095-t*.036),
                (*mix(shoulder,elbow,t+.055), .096-t*.043,.088-t*.036)
            ], 15, 4)
        hand(arms,wrist,gesture,thumb,curled=True,glove=True)
    shaft_x, shaft_y = -.313, -.333
    arms.loft("Grounded knight sword", [
        [(shaft_x-w,shaft_y,z),(shaft_x,shaft_y-d,z),
         (shaft_x+w,shaft_y,z),(shaft_x,shaft_y+d,z)]
        for z,w,d in ((0,.004,.003),(.12,.024,.010),(.79,.035,.012),(.903,.037,.012))
    ])
    bead(arms,"Sword crossguard",[(shaft_x+v,shaft_y,.905-.014*abs(v)*10)
                                  for v in (-.124,-.08,0,.08,.124)],.014)
    arms.rings("Sword grip beneath gauntlet",[(.896,shaft_x,shaft_y,.019,.019),
               (1.077,shaft_x,shaft_y,.020,.020),(1.129,shaft_x,shaft_y,.026,.021)],7,17)
    shield = ((-.172,1.092),(-.138,1.247),(0,1.307),(.138,1.247),(.172,1.092),
              (.144,.944),(.093,.812),(0,.709),(-.093,.812),(-.144,.944))
    contour(cloth,"Kite shield with beveled edge",.283,-.258,shield,.046)
    star(arms,"Eight point shield relief",.283,-.319,1.012,.106,.018)
    star(arms,"Cloak clasp",-.102,-.132,1.409,.037)
    return [plate,joints,cloth,arms]


def hood(cloth):
    cloth.loft("Thick open cowl and rolled rim", [
        [(.003+w*sin(a), y+.021*cos(a),
          1.622+lift+h*cos(a)+.027*max(0,cos(a))**10)
         for a in (tau*i/42 for i in range(42))]
        for w,h,y,lift in [
            (.024,.047,.084,-.020),(.084,.098,.031,0),(.088,.111,-.087,0),
            (.091,.115,-.135,.003),(.099,.122,-.146,.011),(.116,.142,-.137,.017),
            (.127,.153,-.095,.025),(.134,.160,-.018,.032),(.126,.150,.057,.025),
            (.089,.110,.114,.020),(.033,.044,.147,.030),(.011,.023,.153,.018),
        ]
    ])


def mage(anatomy):
    cloth = Surface("Hood and layered mage robes","aged_limestone")
    carve = Surface("Hands, face and open book","limestone")
    props = Surface("Staff and carved relief","shadow_marble")
    robe(cloth,"Long travel robe",[
        (.009,.027,.039,.278,.211),(.082,.026,.039,.280,.212),(.260,.022,.070,.247,.185),
        (.465,.016,.057,.212,.154),(.740,.025,.042,.187,.129),
        (1.012,.014,.031,.163,.114),(1.226,.011,.026,.156,.117),
        (1.423,.012,.029,.186,.116),(1.505,.014,.041,.082,.075)
    ],.036,-.40)
    robe(cloth,"Layered mantle over shoulders",[
        (1.190,.014,.049,.233,.165),(1.261,.013,.047,.247,.166),
        (1.376,.010,.043,.218,.142),(1.444,.012,.038,.180,.110),
        (1.514,.016,.037,.082,.069),
    ],.019,.47,13)
    for sign in (-1, 1):
        cloth_overlap(cloth,"Diagonal drape across the robe",[
            (sign*.138,.111*sign,1.337,.059,sign*.020,sign),
            (sign*.111,.129*sign,1.103,.092,sign*.031,sign),
            (sign*.051,.137*sign,.857,.109,sign*.046,sign),
            (-sign*.075,.161*sign,.573,.135,sign*.067,sign),
            (-sign*.137,.173*sign,.273,.119,sign*.087,sign),
            (-sign*.161,.124*sign,.136,.058,sign*.105,sign),
        ])
    hood(cloth)
    face(carve,"Mage",anatomy,(.006,-.028,1.626),9,1.03)
    carve.rings("Carved beard mass",[
        (1.383,0,-.129,.011,.016),(1.416,0,-.144,.034,.021),
        (1.474,.002,-.132,.045,.034),(1.525,.005,-.111,.056,.036),
        (1.570,.005,-.087,.056,.043),(1.587,.005,-.067,.045,.028),
    ],12,29,lambda a,z:(.005*cos(11*a+21*z),.001*cos(4*a)))
    for i in range(7):
        j = i-3
        carve.sweep("Pointed carving in long beard",[
            (.014+j*.017,-.108+abs(j)*.006,1.575+abs(j)*.004,.014,.011),
            (.012+j*.016,-.158+abs(j)*.005,1.505,.014,.012),
            (j*.012,-.158+abs(j)*.005,1.438+abs(j)*.012,.011,.010),
            (j*.009,-.143,1.383+abs(j)*.021,.004,.005),
        ],10,11)
    for shoulder,elbow,wrist,gesture,thumb,curl in [
        ((-.132,.020,1.405),(-.247,-.071,1.137),(-.333,-.211,1.260),(0,-.95,.29),(1,0,0),True),
        ((.141,.025,1.409),(.245,-.085,1.108),(.227,-.265,1.228),(.25,-.41,.88),(-1,0,0),False),
    ]:
        sleeve(cloth,shoulder,elbow,wrist,.095)
        hand(carve,wrist,gesture,thumb,curled=curl,relaxed=not curl)
    for sign in (-1,1):
        grounded_sandal(carve,cloth,sign*.085,.060,.10*sign)
        # Open book covers form a gently tilted V with the page block inset.
        for cover in (True,False):
            rings = []
            shift = .008 if cover else 0
            y_near,y_far = (-.415,-.246) if cover else (-.405,-.256)
            for x,z in ((.201,1.280),(.221+sign*.066,1.311),(.220+sign*.154,1.388)):
                rings.append([(x,y_near,z+shift),(x,y_near,z+.023),
                              (x,y_far,z+.119),(x,y_far,z+.098+shift)])
            carve.loft("Open book cover" if cover else "Carved page block",rings)
    x, y = -.362,-.276
    props.rings("Grounded staff",[(z,x,y,r,r) for z,r in
        ((0,.040),(.09,.036),(.14,.025),(1.30,.025),(1.71,.032),(1.79,.045),(1.86,.026))],20,20)
    for z in (.123,.530,1.505,1.725):
        props.rings("Staff collar",[(z+d,x,y,r,r) for d,r in
                    ((0,.025),(.008,.036),(.020,.035),(.028,.025))],4,16)
    for offset in (0,pi):
        angles = [offset+pi*i/15 for i in range(16)]
        bead(props,"Half of open staff ring",[(x+.115*sin(a),y,1.961+.115*cos(a))
                                              for a in angles],.019)
    props.rings("Stone sphere joined to staff ring",[(1.961+.059*sin(a),x,y,.059*cos(a),.059*cos(a))
        for a in (-1.52,-1.25,-.9,-.55,-.22,0,.22,.55,.9,1.25,1.52)],13,20)
    for sign in (-1,1):
        contour(props,"Staff ring finial",x+sign*.115,y,
                ((-.025,1.961),(0,1.988),(.025,1.961),(0,1.937)),.018)
    bead(props,"Recessed stone stem behind the sphere", [(x,y+.007,1.852),
         (x,y+.018,1.905),(x,y+.020,1.936)],.013)
    star(props,"Mantle clasp",.002,-.125,1.384,.037)
    return [cloth,carve,props]


def make_models(anatomy):
    return {name: surfaces+[plinth()] for name,surfaces in (
        ("Angel",angel(anatomy)), ("Knight",knight()), ("Mage",mage(anatomy)),
    )}

