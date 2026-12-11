"""Original RiftHarvest mesh construction, in meters, Z up and -Y forward."""

from dataclasses import dataclass, field
from math import cos, sin, sqrt, tau

Vec = tuple[float, float, float]


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def mul(v, scalar):
    return tuple(x * scalar for x in v)


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    x, y, z = a
    u, v, w = b
    return (y * w - z * v, z * u - x * w, x * v - y * u)


def unit(v):
    return mul(v, 1 / sqrt(dot(v, v)))


def mix(a, b, t):
    return add(a, mul(sub(b, a), t))


def profile(keys, t):
    """Cubic Hermite interpolation clamped to each interval's range."""
    for i, (a, b) in enumerate(zip(keys, keys[1:])):
        if t <= b[0] or i == len(keys) - 2:
            break
    left, right = keys[max(0, i - 1)], keys[min(len(keys) - 1, i + 2)]
    span = b[0] - a[0]
    u = max(0, min(1, (t - a[0]) / span))
    result = []
    for k in range(1, len(a)):
        m = span * (b[k] - left[k]) / (b[0] - left[0])
        n = span * (right[k] - a[k]) / (right[0] - a[0])
        value = (2*u**3 - 3*u*u + 1)*a[k] + (u**3 - 2*u*u + u)*m
        value += (-2*u**3 + 3*u*u)*b[k] + (u**3 - u*u)*n
        result.append(max(min(a[k], b[k]), min(max(a[k], b[k]), value)))
    return result


@dataclass
class Surface:
    name: str
    material: str
    vertices: list[Vec] = field(default_factory=list)
    triangles: list[tuple[int, int, int]] = field(default_factory=list)
    pieces: list[tuple[str, int, int, int, int]] = field(default_factory=list)

    def loft(self, name, rings):
        """Close each connected shell with two cap fans and orient it outward."""
        start = len(self.vertices)
        first = len(self.triangles)
        sides = len(rings[0])
        for ring in rings:
            assert len(ring) == sides
            self.vertices.extend(ring)
        faces = []
        for i in range(len(rings) - 1):
            lo = start + i * sides
            hi = lo + sides
            for j in range(sides):
                k = (j + 1) % sides
                faces.extend(((lo+j, lo+k, hi+j), (lo+k, hi+k, hi+j)))
        for ring, offset, reverse in (
            (rings[0], start, True), (rings[-1], start + (len(rings)-1)*sides, False),
        ):
            center = len(self.vertices)
            self.vertices.append(tuple(sum(c) / sides for c in zip(*ring)))
            for j in range(sides):
                a, b = offset + j, offset + (j+1) % sides
                faces.append((center, b, a) if reverse else (center, a, b))
        if signed_volume(self.vertices, faces) < 0:
            faces = [(a, c, b) for a, b, c in faces]
        self.triangles.extend(faces)
        self.pieces.append((name, start, len(self.vertices), first, len(self.triangles)))

    def rings(self, name, keys, steps=28, sides=40, folds=None, transform=None):
        """Section keys: (height, center_x, center_y, half_width, half_depth)."""
        heights = {key[0] for key in keys}
        for i in range(1, steps):
            z = keys[0][0] + (keys[-1][0]-keys[0][0])*i/steps
            if all(abs(z - key[0]) > 0.001 for key in keys):
                heights.add(z)
        rings = []
        for z in sorted(heights):
            x, y, w, d = profile(keys, z)
            ring = []
            for i in range(sides):
                a = tau * i / sides
                dr, dz = folds(a, z) if folds else (0, 0)
                point = (x + (w+dr)*sin(a), y - (d+dr)*cos(a), z+dz)
                ring.append(transform(point) if transform else point)
            rings.append(ring)
        self.loft(name, rings)

    def sweep(self, name, sections, sides=14, steps=12, flutes=0.0, hint=(0, -1, 0)):
        """Sweep elliptical sections along a shaped centerline with optional folds."""
        keys = [(i/(len(sections)-1), *row) for i, row in enumerate(sections)]
        rings = []
        across = None
        for i in range(steps+1):
            t = i / steps
            *center, w, h = profile(keys, t)
            before = profile(keys, max(0, t - 0.01))[:3]
            after = profile(keys, min(1, t + 0.01))[:3]
            tangent = unit(sub(after, before))
            if across is None:
                across = cross(hint, tangent)
                if dot(across, across) < 1e-8:
                    fallback = min(((1, 0, 0), (0, 1, 0), (0, 0, 1)),
                                   key=lambda axis: abs(dot(axis, tangent)))
                    across = cross(fallback, tangent)
            u = unit(sub(across, mul(tangent, dot(across, tangent))))
            across = u
            v = cross(tangent, u)
            ring = []
            for j in range(sides):
                a = tau*j/sides
                fold = 1 + flutes * (0.74*sin(6*a + 10*t) + 0.26*sin(9*a - 5*t))
                ring.append(add(add(center, mul(u, w*cos(a)*fold)), mul(v, h*sin(a)*fold)))
            rings.append(ring)
        self.loft(name, rings)

    def normals(self):
        normals = [(0, 0, 0)] * len(self.vertices)
        for a, b, c in self.triangles:
            n = cross(sub(self.vertices[b], self.vertices[a]), sub(self.vertices[c], self.vertices[a]))
            for index in (a, b, c):
                normals[index] = add(normals[index], n)
        return [unit(normal) for normal in normals]


def signed_volume(vertices, faces):
    a = vertices[faces[0][0]]
    return sum(dot(sub(vertices[i], a), cross(sub(vertices[j], a), sub(vertices[k], a)))
               for i, j, k in faces) / 6


def bead(surface, name, path, radius, sides=8):
    sections = [(*p, radius, radius) for p in path]
    surface.sweep(name, sections, sides, max(3, len(path)-1), hint=(0, -1, 0.31))


def plinth():
    stone = Surface("Plinth", "granite")
    levels = [
        (0, .674, .517), (.009, .696, .536), (.033, .705, .546), (.082, .700, .541),
        (.103, .639, .480), (.122, .608, .450), (.145, .603, .445),
        (.157, .568, .416), (.344, .553, .410),
        (.358, .577, .430), (.378, .638, .483), (.403, .653, .497),
        (.430, .649, .494), (.448, .619, .465),
    ]
    rings = []
    for z, w, d in levels:
        c = .070
        perimeter = ((w-c, -d), (w, -d+c), (w, d-c), (w-c, d),
                     (-w+c, d), (-w, d-c), (-w, -d+c), (-w+c, -d))
        ring = []
        for a, b in zip(perimeter, perimeter[1:]+perimeter[:1]):
            ring.extend((*mix(a, b, t), z) for t in (.005, .05, .95, .995))
        rings.append(ring)
    stone.loft("Chamfered socketed granite plinth", rings)
    return stone
