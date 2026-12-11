"""Phase S1 poses and carved surfaces built with RiftHarvest's mesh tools."""

from math import cos, exp, pi, sin, tau
from random import Random

from sculpture_geometry import Surface, add, bead, cross, mix, mul, profile, sub, unit

SEED = 19051
PLINTH_HEIGHT = .448
STUDS_PER_METER = 5

STONE = {
    "granite": ((112, 109, 105), "Slate"),
    "limestone": ((196, 181, 156), "SmoothPlastic"),
    "aged_limestone": ((175, 158, 132), "SmoothPlastic"),
    "marble": ((222, 217, 202), "SmoothPlastic"),
    "shadow_marble": ((200, 193, 179), "SmoothPlastic"),
    "wing_marble": ((213, 205, 191), "SmoothPlastic"),
    "basalt": ((150, 150, 145), "SmoothPlastic"),
    "weathered_basalt": ((117, 118, 115), "SmoothPlastic"),
}


def gauss(x, z, cx, cz, w, h):
    return exp(-((x-cx)/w)**2 - ((z-cz)/h)**2)


def head(stone, center, yaw=0, bow=0, size=1, gentle=False):
    """Contour the orbital sockets, nose, lips and chin on a continuous head."""
    def pose(point):
        x, y, z = mul(point, size)
        y, z = y*cos(bow) - z*sin(bow), y*sin(bow) + z*cos(bow)
        return add(center, (x*cos(yaw)-y*sin(yaw), x*sin(yaw)+y*cos(yaw), z))

    keys = [
        (-.111, 0, -.017, .026, .029), (-.101, 0, -.011, .044, .049),
        (-.075, 0, .002, .061, .063), (-.046, 0, .008, .067, .072),
        (-.012, 0, .010, .075, .079), (.024, 0, .012, .077, .084),
        (.059, 0, .014, .073, .082), (.083, 0, .016, .056, .066),
        (.100, 0, .018, .035, .044), (.109, 0, .015, .008, .010),
    ]

    def face(point):
        x, y, z = point
        front = max(0, min(1, (.01-y)/.065))**2
        eye = abs(x) - .032
        cheek = .007 if gentle else .010
        relief = (
            .012*gauss(x, z, 0, -.009, .013, .046)  # nasal bridge
            + (.018 if gentle else .023)*gauss(x, z, 0, -.035, .015, .014)  # nasal tip
            + .010*gauss(abs(x), z, .014, -.039, .010, .010)
            - .006*gauss(abs(x), z, .012, -.047, .005, .004)  # nostrils
            - .008*gauss(abs(x), z, .034, .003, .023, .016)  # orbits
            + .007*gauss(eye, z, 0, .003 - 13*eye**2, .018, .006)  # upper lid
            - .003*gauss(eye, z, 0, -.004 + 9*eye**2, .016, .003)  # eye crease
            + .006*gauss(abs(x), z, .032, .018, .023, .011)  # brows
            + cheek*gauss(abs(x), z, .046, -.026, .024, .019)
            + .006*gauss(abs(x), z, .009, -.061, .018, .005)
            - .003*gauss(x, z, 0, -.067 + 3*x*x, .022, .003)
            + .005*gauss(x, z, 0, -.074, .025, .008)
            + .006*gauss(x, z, 0, -.096, .035, .014)
        )
        return pose((x, y - front*relief, z))

    stone.rings("Facial anatomy", keys, 34, 56, transform=face)
    return pose


def ears_and_hair(stone, pose):
    for side in (-1, 1):
        for offset in (0, .007):
            ear = [(side*(.069+offset), -.001, -.043), (side*(.078+offset), .003, -.020),
                   (side*(.079+offset), .002, .001), (side*(.072+offset), -.006, .006)]
            bead(stone, "Carved ear rim", [pose(p) for p in ear], .007 - offset/3)

    # Broad cap and separate flowing locks, with the brow and temples exposed.
    rings = []
    for t in (0, .12, .24, .38, .52, .66, .79, .90, .97):
        ring = []
        for i in range(44):
            a = tau*i/44
            forehead = max(0, min(1, (cos(a)+.02)/.74))
            edge = -.079 + .148*forehead + .011*sin(a)*forehead
            nape = max(0, -cos(a))
            ripple = (.003*sin(8*a+4*t) + (.0013+.002*nape)*cos(17*a-3*t)) * (.7+.3*t)
            ring.append(pose(((.080+ripple)*sin(a)*cos(pi*t/2),
                              .014-(.089+.005*nape+ripple)*cos(a)*cos(pi*t/2),
                              edge + (.115-edge)*sin(pi*t/2))))
        rings.append(ring)
    stone.loft("Incised wavy hair cap", rings)
    for side in (-1, 1):
        for i in range(4):
            path = [(side*(.056+i*.006), -.020+i*.013, .061+i*.002),
                    (side*(.080+i*.004), .000+i*.013, .007),
                    (side*(.087+i*.005), .020+i*.012, -.054),
                    (side*(.070+i*.010), .038+i*.011, -.121-i*.008),
                    (side*(.077+i*.010), .060+i*.010, -.151-i*.009)]
            stone.sweep("Deep swept hair lock", [
                (*pose(p), width, width*.59)
                for p, width in zip(path, (.013, .016, .014, .010, .0035))
            ], 9, 11, .10)


def hand(stone, wrist, direction, width_hint, curled=False, glove=False, relaxed=False):
    """Palm, thumb web and four tapered articulated fingers."""
    forward = unit(direction)
    side = unit(cross(forward, cross(width_hint, forward)))
    depth = cross(forward, side)

    def point(u, v, w):
        return add(wrist, add(mul(side, u), add(mul(forward, v), mul(depth, w))))

    thickness = 1.15 if glove else 1
    stone.sweep("Palm and knuckles", [
        (*point(0, -.012, 0), .024, .016*thickness),
        (*point(0, .028, -.002), .037, .020*thickness),
        (*point(.003, .070, 0), .033, .014*thickness),
    ], 14, 8, hint=depth)
    for i, length in enumerate((.065, .075, .069, .054)):
        u = -.024 + .017*i
        off = (i-1.5)*(.002 if relaxed else .004)
        middle, tip = (.44, .21) if curled else ((.65, .82) if relaxed else (.71, 1.0))
        mid_depth, tip_depth = (-.026, -.038) if curled else ((-.013, -.026) if relaxed else (-.009, -.014))
        joints = [
            (u, .054, 0),
            (u+off, .070+length*.25, -.004),
            (u+off*1.4, .070+length*middle, mid_depth-i*.002),
            (u+off*1.5, .070+length*tip, tip_depth-i*.002),
        ]
        stone.sweep("Jointed finger", [
            (*point(*p), r*thickness, r*.85*thickness)
            for p, r in zip(joints, (.010, .0095, .0078, .0049))
        ], 8, 7, hint=side)
    stone.sweep("Opposed thumb", [
        (*point(-.018, .022, -.003), .018, .014),
        (*point(-.041, .040, -.010), .014, .011),
        (*point(-.047 if relaxed else -.050, .061, -.020), .010, .008),
        (*point(-.043 if curled or relaxed else -.060, .086, -.025), .006, .005),
    ], 10, 8, hint=side)


def drapery(stone, name, keys, seed, fold_strength, steps=39, sides=56):
    rng = Random(seed)
    phases = [rng.uniform(-.16, .16) for _ in range(9)]

    def folds(a, z):
        t = (z-keys[0][0])/(keys[-1][0]-keys[0][0])
        amplitude = fold_strength*(.46 + .54*(1-t)**.7)
        flow = a + .52*t + .18*sin(5*t + a)
        primary = sum(
            (max(0, cos(flow - (i*tau/9 + phase)))**28)
            * (.62 + .36*sin(1.8*t + i)**2)
            for i, phase in enumerate(phases)
        ) - .38
        secondary = .19*sin(17*flow + 3*t) + .13*cos(23*a - 13*t)
        return amplitude*(primary + secondary), .009*sin(5*a + 7*t)*(1-t)

    stone.rings(name, keys, steps, sides, folds)


def knight_crest(stone):
    # Relief over the sternum, following the breastplate rather than hovering.
    rows = [
        (1.214, -.002, -.117, .004, .003),
        (1.228, -.001, -.123, .025, .008),
        (1.251, -.002, -.131, .038, .012),
        (1.301, -.006, -.142, .046, .013),
        (1.333, -.009, -.144, .047, .011),
    ]
    stone.rings("Raised heraldic shield", rows, 7, 18)
    for side in (-1, 1):
        path = [(-.006,-.156,1.256),(-.006+side*.012,-.158,1.277),
                (-.006+side*.029,-.151,1.296),(-.006+side*.033,-.146,1.311)]
        bead(stone, "Fleur-de-lis relief", path, .004, 7)
    bead(stone, "Fleur-de-lis central blade", [(-.005,-.155,1.249),
         (-.006,-.159,1.287),(-.009,-.157,1.323)], .004, 7)


def knight():
    plate = Surface("Plate harness", "basalt")
    dark = Surface("Armor joints and sword", "weathered_basalt")
    plate.rings("Ridged breast and back plates", [
        (1.00, .02, .018, .105, .087), (1.07, .015, .010, .153, .109),
        (1.20, .011, .010, .150, .113), (1.32, -.007, .014, .182, .134),
        (1.45, -.017, .004, .215, .124), (1.52, -.023, .014, .130, .084),
        (1.548, -.027, .018, .087, .067),
    ], 20, 40, lambda a, z: (.017*max(0, cos(a))**32, 0))
    knight_crest(dark)
    for i in range(4):
        z = .957 + .050*i
        width = .195 - .015*i
        plate.rings("Overlapping waist lame", [
            (z, .018, .014, width-.005, .109),
            (z+.013, .018, .014, width, .121),
            (z+.057, .014, .015, width-.011, .107),
        ], 3, 32, lambda a, h: (.007*cos(2*a), .012*cos(a)))
    dark.rings("Mail skirt under fauld", [
        (.889, .010, .023, .185, .109), (.997, .011, .019, .176, .098),
        (1.064, .013, .016, .160, .112),
    ], 10, 36, lambda a, z: (.002*cos(26*a + 40*z), 0))
    for side in (-1, 1):
        side_plate = [
            (.840, .018+side*.104, -.067, .048, .028),
            (.855, .018+side*.107, -.079, .063, .033),
            (.898, .018+side*.111, -.087, .067, .037),
            (.944, .018+side*.109, -.092, .066, .039),
            (.982, .018+side*.101, -.084, .053, .030),
        ]
        dark.rings("Hinged tasset over the thigh", side_plate, 8, 20,
                   lambda a, z: (.005*max(0, cos(a))**9, side*.009*sin(a)))
        dx = -.033 if side < 0 else .042
        y = .031 if side < 0 else -.069
        x = side*.090 + dx
        plate.rings("Tapered greave and cuisse", [
            (.084, x, y, .047, .043), (.205, x, y+.018, .049, .052),
            (.342, x-side*.014, y+.024, .066, .060),
            (.484, x-side*.020, y-.010, .063, .059),
            (.586, x-side*.009, y-.040, .062, .059),
            (.726, side*.102, y-.014, .074, .075),
            (.892, side*.091, .020, .091, .087),
            (1.034, side*.087, .021, .071, .070),
        ], 22, 24, lambda a, z: (
            (.004+.013*exp(-((z-.300)/.182)**2))*max(0, cos(a))**13, 0
        ))
        plate.sweep("Knee cop with side wing", [
            (x-side*.014, y-.058, .484, .032, .024),
            (x-side*.009, y-.078, .536, .070, .038),
            (x-side*.009, y-.058, .587, .036, .025),
        ], 18, 8)
        plate.rings("Pointed articulated sabaton", [
            (.001, x, y-.057, .052, .115), (.014, x, y-.061, .060, .123),
            (.038, x, y-.053, .059, .108), (.075, x, y-.026, .050, .078),
            (.111, x, y, .041, .048),
        ], 9, 24, lambda a, z: (.002*cos(12*a), 0))
        for i in range(3):
            z = .019 + i*.012
            path = [(x+.051*sin(a), y-.047-(.112-i*.020)*cos(a), z+.023*(1-cos(a)))
                    for a in (-1.36, -1.02, -.68, -.34, 0, .34, .68, 1.02, 1.36)]
            bead(dark, "Sabaton lame seam", path, .0028)
        elbow = (side*.264, -.073 if side < 0 else -.020, 1.177 if side < 0 else 1.138)
        shoulder = (side*.156-.014, .017, 1.420)
        wrist = (side*.067-.027, -.225, 1.126 if side < 0 else 1.045)
        dark.sweep("Mail and articulated elbow", [
            (*shoulder, .082, .072), (*elbow, .058, .051), (*wrist, .034, .029)
        ], 16, 16, .04)
        plate.sweep("Proportioned vambrace", [
            (*mix(elbow, wrist, .10), .057, .053),
            (*mix(elbow, wrist, .33), .060, .054),
            (*mix(elbow, wrist, .80), .040, .034),
            (*mix(elbow, wrist, .96), .039, .032),
        ], 20, 13)
        for i in range(3):
            a = .02 + .115*i
            b = .36 + .125*i
            plate.sweep("Pauldron with overlapping shoulder lames", [
                (*mix(shoulder, elbow, a), .044-i*.003, .050-i*.004),
                (*mix(shoulder, elbow, a+.12), .109-i*.009, .099-i*.009),
                (*mix(shoulder, elbow, b), .085-i*.010, .074-i*.008),
            ], 20, 8)
        hand(dark, wrist, (-side*.94, -.13, -.24), (0, -.9, -.4), curled=True, glove=True)
    plate.rings("Visored bascinet", [
        (1.532, -.023, .009, .077, .069), (1.572, -.025, .001, .082, .087),
        (1.611, -.029, .005, .093, .092), (1.668, -.031, .007, .098, .100),
        (1.714, -.032, .016, .092, .092), (1.776, -.033, .025, .078, .075),
        (1.800, -.035, .034, .051, .059), (1.825, -.037, .041, .012, .017),
    ], 32, 48, lambda a, z: (
        .044*max(0, cos(a))**11*exp(-((z-1.632)/.037)**2)
        - .011*max(0, cos(a))**2*exp(-((z-1.695)/.006)**2), 0
    ))
    for side in (-1, 1):
        bead(dark, "Visor sight cut", [
            (-.031+side*.098*sin(a), .009-.108*cos(a), 1.695-.010*sin(a))
            for a in (.07, .19, .31, .44, .57, .70, .83, .95)
        ], .0043)
        for i in range(4):
            a = .26 + i*.15
            point = (-.030+side*.094*sin(a), .005-.108*cos(a), 1.645-.006*i)
            bead(dark, "Breathing slot", [add(point, (0, 0, -.004)), point,
                 add(point, (-side*.001, 0, .004))], .0019, 6)
    # Sword point sits in the pedestal. Opposing grip heights and flared quillons.
    cx, cy = -.025, -.242
    blade = [(0, .004, .008), (.102, .022, .011), (.727, .038, .013),
             (.834, .035, .014), (.880, .029, .014)]
    dark.loft("Double-edged ceremonial blade with ridged fuller", [[
        (cx-w, cy, z), (cx-w*.52, cy-d, z), (cx, cy-d*.65, z),
        (cx+w*.52, cy-d, z), (cx+w, cy, z), (cx+w*.50, cy+d, z),
        (cx, cy+d*.65, z), (cx-w*.50, cy+d, z)
    ] for z, w, d in blade])
    bead(plate, "Flared crossguard", [(cx+x, cy, z) for x, z in
         ((-.136,.845),(-.111,.858),(-.070,.882),(0,.889),(.070,.882),(.111,.858),(.136,.845))], .016)
    dark.rings("Gripped sword handle", [(z, cx, cy, r, r) for z, r in
               ((.886,.025),(.928,.020),(1.155,.020),(1.178,.027))], 18, 20,
               lambda a, z: (.002*cos(a + 320*z), 0))
    plate.rings("Sword wheel pommel", [(z, cx, cy, w, d) for z, w, d in
                ((1.160,.021,.018),(1.176,.040,.026),(1.204,.042,.027),(1.230,.021,.016))], 8, 20)
    return [plate, dark]


def guardian():
    fabric = Surface("Mantle and habit", "aged_limestone")
    carve = Surface("Face, hands and relic", "limestone")
    drapery(fabric, "Weighted robe with forward knee and trailing hem", [
        (.010, -.020, .043, .288, .224), (.069, -.018, .025, .274, .204),
        (.245, -.028, .027, .234, .186), (.474, -.044, -.008, .177, .161),
        (.693, -.049, -.019, .164, .126), (.888, -.038, .010, .160, .111),
        (1.103, -.021, .016, .161, .105), (1.287, -.017, .018, .184, .104),
        (1.411, -.027, .016, .173, .102), (1.500, -.034, .023, .078, .068),
    ], SEED, .044, 37, 56)
    # Asymmetrical shoulder mantle terminates in a doubled, undulating hem.
    drapery(fabric, "Heavy mantle", [
        (1.172, -.019, .044, .243, .168), (1.220, -.021, .039, .248, .169),
        (1.335, -.028, .027, .223, .144), (1.430, -.035, .014, .187, .115),
        (1.520, -.042, .018, .100, .079),
    ], SEED+1, .017, 15, 38)
    bead(carve, "Stitched mantle edge", [
        (-.019+.235*sin(a), .041-.166*cos(a), 1.185+.025*sin(a)-.009*cos(4*a))
        for a in [-1.03+i*.103 for i in range(21)]
    ], .007)
    for side in (-1, 1):
        bead(carve, "Mantle clasp pins", [
            (-.021+side*.031, -.111, 1.390),
            (-.020+side*.035, -.112, 1.384),
            (-.020+side*.035, -.111, 1.376),
        ], .009)
    bead(carve, "Mantle clasp link", [(-.055,-.120,1.381),(-.019,-.122,1.369),
         (.016,-.120,1.381)], .0065)
    head(carve, (-.045, -.040, 1.626), yaw=-.11, bow=.21, size=1.03)
    # A continuous turned opening, with lip, inner lining and pointed outer crown.
    rings = []
    for w, h, y, lift in [
        (.028,.042,.075,-.018),(.093,.114,.031,0),(.095,.124,-.062,0),
        (.090,.119,-.130,.004),(.092,.126,-.143,.003),(.113,.138,-.137,.007),
        (.126,.151,-.093,.015),(.132,.172,-.015,.030),(.116,.168,.055,.045),
        (.090,.132,.109,.036),(.038,.072,.135,.017),(.010,.023,.146,0),
    ]:
        ring = []
        for i in range(44):
            a = tau*i/44
            ripple = .004*cos(7*a + 23*y)
            ring.append((-.044+(w+ripple)*sin(a), y+.017*cos(a)+.010*sin(2*a),
                         1.613 + lift + h*cos(a) + .020*max(0, cos(a))**12))
        rings.append(ring)
    fabric.loft("Pointed hood with turned opening and recessed lining", rings)
    for sign, elbow, wrist in (
        (-1, (-.215, -.062, 1.102), (-.337, -.202, 1.327)),
        (1, (.210, -.076, 1.081), (.051, -.183, 1.150)),
    ):
        fabric.sweep("Wool sleeve gathered at elbow", [
            (sign*.103-.019, .016, 1.405, .055, .060),
            (*elbow, .108, .099),
            (*mix(elbow, wrist, .66), .075, .071),
            (*wrist, .049, .044),
        ], 22, 20, .17)
        hand(carve, wrist, (-.6, -.31, .70) if sign > 0 else (-.43, -.22, .90),
             (0, -1, 0), curled=sign < 0)
    for x, y in ((-.125, -.103), (.107, -.119)):
        carve.rings("Sandal toe under hem", [
            (.001,x,y,.042,.086),(.026,x,y,.049,.089),(.060,x,y+.028,.042,.068)
        ], 5, 20)
    x, y = -.386, -.240
    carve.rings("Ceremonial staff with hand-worn shaft", [(z, x+z*.014, y, r, r) for z, r in
                ((0,.031),(.055,.030),(.127,.024),(1.447,.023),(1.567,.032),(1.619,.047),
                 (1.664,.039),(1.713,.031),(1.745,.020))], 26, 18)
    for i in range(4):
        z = 1.603 + .033*i
        carve.rings("Turned staff collar", [(z+d, x+z*.014, y, r, r) for d,r in
                    ((0,.032),(.006,.045),(.013,.046),(.020,.034))], 3, 18)
    path = [(x+.024+.066*sin(a), y-.006, 1.775-.082*cos(a))
            for a in [tau*i/28 for i in range(29)]]
    # Terminate the circlet at the two points that overlap the carved iron socket.
    carve.sweep("Staff open reliquary loop", [(*p, .012, .012) for p in path[1:-1]], 10, 30,
                hint=(0, -1, 0))
    bead(carve, "Staff diamond finial", [(x+.024, y-.007, 1.731),
         (x+.020, y-.009, 1.764), (x+.025, y-.012, 1.802)], .014)
    return [fabric, carve]

def wing(side, seed):
    stone = Surface("Left wing" if side < 0 else "Right wing", "wing_marble")
    rng = Random(seed)
    # The shoulder blends into the back. The leading edge crests at the wrist
    # and falls toward the outer primaries, following the bend of a bird wing.
    leading = [
        (0.00,.092,.091,1.378,.075,.061), (.14,.277,.156,1.578,.091,.058),
        (.32,.518,.201,1.796,.071,.041), (.53,.779,.218,2.004,.054,.032),
        (.70,1.006,.206,2.094,.040,.024), (.86,1.236,.191,2.070,.029,.019),
        (1.00,1.439,.177,1.981,.011,.012),
    ]
    sweep = .084 if side < 0 else -.025
    lift = .020 if side < 0 else -.016

    def wing_frame(p):
        x, y, z = p
        return (side*x, y + sweep*x, z + lift*x)

    stone.sweep("Tapered scapular attachment and leading edge", [
        (*wing_frame((x, y, z)), width, depth)
        for _, x, y, z, width, depth in leading
    ], 18, 16)

    def feather(name, origin, tip, bow, width, covert=False):
        origin, tip, bow = map(wing_frame, (origin, tip, bow))
        direction = sub(tip, origin)
        # Keep a visible central ridge, a narrower leading vane, and shallow,
        # swept trailing vanes. The covert tip is rounded over a shorter run.
        profile_keys = ((0,.30),(.13,.65),(.31,.91),(.53,1.0),(.70,.88),
                        (.85,.63),(.95,.38),(1,.16)) if covert else (
                            (0,.25),(.13,.53),(.31,.84),(.53,1.0),(.71,.91),
                            (.85,.69),(.95,.42),(1,.12))
        rings = []
        for t, taper in profile_keys:
            center = add(mix(origin, tip, t), mul(bow, sin(pi*t)))
            tangent = unit(add(direction, mul(bow, pi*cos(pi*t))))
            across = unit(cross((0, -1, 0), tangent))
            normal = cross(tangent, across)
            ring = []
            for j in range(8):
                a = tau*j/8
                v = cos(a)
                vane = width*taper*v*(1+.21*v*side)
                spine = (.27+.73*(1-abs(v))**4)*sin(a)
                front_ridge = 1 + .10*sin(30*t + v*side*4)
                camber = width*taper*(.115*spine*front_ridge - .09*v*v)
                ring.append(add(center, add(mul(across, vane), mul(normal, camber))))
            rings.append(ring)
        stone.loft(name, rings)

    for i in range(11):
        t = i/10
        x, y, z, _, _ = profile(leading, .45+.55*t)
        tip = (.86+1.05*t + .067*sin(pi*t), y+.085+.035*t, .849+1.053*t**1.52)
        feather("Primary flight feather", (x, y-.016, z-.050), tip,
                (.117+.023*t, -.013, -.054), (.098-.036*t)*rng.uniform(.94, 1.06))
    for i in range(9):
        t = i/8
        x, y, z, _, _ = profile(leading, .10+.43*t)
        tip = (.266+.602*t, y+.053, 1.064-.266*sin(t*pi*.72))
        feather("Secondary flight feather", (x, y-.017, z-.057), tip,
                (.058, -.007, -.040), (.072+.012*t)*rng.uniform(.94, 1.06))
    for row, count in enumerate((11, 11, 9)):
        for i in range(count):
            # Offset the rows so the long mid-coverts bridge the primary roots.
            t = (i + (0.37 if row == 1 else 0.08))/(count + .22)
            joint = .09 + t*(.905 if row < 2 else .83)
            x, y, z, _, _ = profile(leading, joint)
            x += .052*row
            z += .026 - (.134+.050*t)*row
            y -= .045 - .008*row
            length = (.182+.076*row)*rng.uniform(.86, 1.16)
            tip = (x+length*(.32+.48*t), y+.022+.018*t, z-length*(.92-.29*t))
            feather("Overlapping covert", (x, y, z), tip, (.018+.008*row,-.025,-.012),
                    (.053+.002*row)*rng.uniform(.90, 1.11), covert=True)
    # Dorsal coverts spread over the shoulder and hide the leading-edge join.
    for i in range(5):
        t = i/4
        x, y, z, _, _ = profile(leading, .032+.37*t)
        feather("Dorsal scapular covert", (x-.031, y+.021, z+.011),
                (x+.105+.117*t, y+.050, z-.218-.087*t),
                (.021,.026,-.037), .062+.015*t, covert=True)
    return stone


def grounded_sandal(body, cloth, x, y, turn):
    """Carve a planted foot from toe through instep to heel."""
    def place(p):
        u, v, z = p
        return (x+u*cos(turn)-v*sin(turn), y+u*sin(turn)+v*cos(turn), z)

    rings = []
    for depth, drift, width, height in (
        (-.191,.004,.013,.019),(-.177,.003,.031,.030),(-.148,.001,.044,.039),
        (-.110,-.004,.046,.048),(-.067,-.006,.037,.061),(-.026,-.001,.034,.078),
        (.017,.002,.030,.078),(.042,.002,.024,.060),(.052,.002,.014,.039),
    ):
        ring = []
        for i in range(24):
            a = tau*i/24
            u = drift + width*cos(a)
            z = .010 + height*max(0,sin(a))**.74 + .013*min(0,sin(a))
            ring.append(place((u, depth, max(.001, z))))
        rings.append(ring)
    body.loft("Grounded carved sandal and toes", rings)
    body.rings("Ankle rising behind sandal beneath the robe", [
        (.043,x,y+.005,.024,.029),(.079,x,y+.004,.028,.034),
        (.112,x,y+.013,.025,.028),(.154,x,y+.019,.029,.030),(.198,x,y+.024,.031,.032),
    ], 7, 18)
    for depth, lift in ((-.114, .047), (-.071, .056)):
        bead(cloth, "Sandal leather crossing", [place(p) for p in [
            (-.038,depth-.011,.025),(-.021,depth-.004,lift-.003),
            (0,depth+.004,lift+.007),(.021,depth+.011,lift),(.037,depth+.016,.027),
        ]], .0055, 7)


def seraph():
    fabric = Surface("Wind-drawn chiton", "shadow_marble")
    body = Surface("Face, hands and limbs", "marble")
    drapery(fabric, "Continuous chiton with a weight-bearing hip and a turned knee", [
        (.018,-.047,.077,.220,.170),(.068,-.053,.059,.225,.168),
        (.231,-.058,.046,.201,.154),(.424,-.063,.027,.179,.138),
        (.555,-.059,.018,.164,.129),(.695,-.054,.015,.156,.125),
        (.814,-.050,.016,.169,.118),(.915,-.044,.020,.161,.106),(.998,-.033,.022,.142,.095),
        (1.128,-.011,.019,.120,.081),(1.245,.008,.019,.148,.105),
        (1.361,.019,.023,.166,.103),(1.425,.022,.027,.160,.091),
        (1.474,.024,.034,.115,.067),
    ], SEED+5, .037, 48, 50)
    fabric.rings("Rope girdle gathering the chiton", [
        (1.067,-.022,.014,.126,.092),(1.078,-.020,.015,.140,.107),
        (1.094,-.018,.016,.140,.106),(1.106,-.017,.017,.126,.089),
    ], 6, 36, lambda a, z: (.0018*sin(12*a+145*z), .018*sin(a+.6)))
    bead(fabric, "Tied girdle end", [(.070,-.057,1.085),(.076,-.065,1.022),
         (.042,-.077,.962),(.050,-.091,.910)], .009, 9)
    body.rings("Clavicle and neck transition", [
        (1.414,.020,.020,.119,.069),(1.461,.025,.013,.125,.072),
        (1.490,.030,.012,.087,.054),(1.539,.033,.000,.045,.040),
        (1.594,.033,-.011,.044,.043),
    ], 10, 30)
    pose = head(body, (.039,-.025,1.659), yaw=.11, bow=.12, size=1.03, gentle=True)
    ears_and_hair(body, pose)
    grounded_sandal(body, fabric, -.107, .036, -.12)
    grounded_sandal(body, fabric, .098, -.032, .15)

    for shoulder, elbow, wrist, gesture, thumb in (
        ((-.109,.017,1.429),(-.263,-.054,1.234),(-.358,-.180,1.150),
         (-.58,-.26,-.71),(.74,.10,-.58)),
        ((.131,.020,1.442),(.258,-.031,1.213),(.139,-.154,1.264),
         (-.54,.16,.82),(-.76,-.02,-.61)),
    ):
        body.sweep("Continuous deltoid, elbow and forearm", [
            (*shoulder, .048, .046),(*mix(shoulder, elbow, .25), .058, .053),
            (*mix(shoulder, elbow, .63), .043, .044),(*elbow, .037, .039),
            (*mix(elbow, wrist, .36), .042, .039),(*mix(elbow, wrist, .68), .035, .029),
            (*wrist, .025, .019),
        ], 21, 21)
        hand(body, wrist, gesture, thumb, relaxed=True)

    # The mantle crosses the ribcage and disappears into the right hip and back.
    fabric.sweep("Wrapped diagonal shoulder mantle", [
        (-.137,.072,1.363,.073,.027),(-.091,.029,1.464,.078,.023),
        (-.074,-.051,1.454,.080,.023),(-.035,-.090,1.385,.086,.023),
        (.029,-.112,1.302,.099,.026),(.090,-.108,1.230,.087,.025),
        (.133,-.072,1.170,.064,.023),(.120,.034,1.153,.041,.025),
    ], 23, 25, .10)
    return [fabric, body, wing(-1, SEED+17), wing(1, SEED+18)]


STATUES = (
    ("Knight", "Knight of Vaeltharyn", -27, knight, (.57, .37, 1.71)),
    ("Guardian", "Guardian of the Last Light", 0, guardian, (.52, .44, 1.66)),
    ("Seraph", "Celestial Seraph", 27, seraph, (.39, .32, 1.65)),
)

