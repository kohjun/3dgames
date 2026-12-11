#!/usr/bin/env python3
"""Pure-Python glTF 2.0 (.glb) 3D Sculptor & Visual QA Preview Renderer.
Zero external dependencies beyond stdlib + Pillow.
Generates 10 smooth-shaded, beveled, multi-material PEAK/BOMBANANA stylized .glb models
for Godot 4 runtime loading via GLTFDocument.append_from_buffer()!"""
import json
import math
import struct
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
MODELS_DIR = ROOT / "assets" / "models"
MODELS_DIR.mkdir(parents=True, exist_ok=True)
PREVIEW_PATH = Path(
    "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/"
    "c7101ed5-c213-4cd7-a4cb-f9c67f804a2d/scratch/models_preview.png"
)
PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)


def rot_xyz(vx: float, vy: float, vz: float, rx: float, ry: float, rz: float):
    if rx != 0.0:
        c, s = math.cos(rx), math.sin(rx)
        vy, vz = vy * c - vz * s, vy * s + vz * c
    if ry != 0.0:
        c, s = math.cos(ry), math.sin(ry)
        vx, vz = vx * c + vz * s, -vx * s + vz * c
    if rz != 0.0:
        c, s = math.cos(rz), math.sin(rz)
        vx, vy = vx * c - vy * s, vx * s + vy * c
    return vx, vy, vz


def norm3(x: float, y: float, z: float):
    l = math.sqrt(x * x + y * y + z * z)
    if l < 1e-8:
        return 0.0, 1.0, 0.0
    return x / l, y / l, z / l


class GlbBuilder:
    def __init__(self) -> None:
        self.materials: list[dict] = []
        self.mat_map: dict[str, int] = {}
        # per material index: positions, normals, uvs, indices
        self.prims: dict[int, dict] = {}

    def mat(self, name: str, rgb: tuple[float, float, float], rough: float = 0.45) -> int:
        if name in self.mat_map:
            return self.mat_map[name]
        idx = len(self.materials)
        self.materials.append({
            "name": name,
            "pbrMetallicRoughness": {
                "baseColorFactor": [rgb[0], rgb[1], rgb[2], 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": rough,
            },
        })
        self.mat_map[name] = idx
        self.prims[idx] = {"pos": [], "nrm": [], "uv": [], "idx": []}
        return idx

    def _add_mesh(self, mat_idx: int, verts, nrms, uvs, tris, loc=(0, 0, 0), rot=(0, 0, 0)):
        p = self.prims[mat_idx]
        base = len(p["pos"])
        lx, ly, lz = loc
        rx, ry, rz = rot
        for (vx, vy, vz), (nx, ny, nz), (u, v) in zip(verts, nrms, uvs):
            tx, ty, tz = rot_xyz(vx, vy, vz, rx, ry, rz)
            tnx, tny, tnz = norm3(*rot_xyz(nx, ny, nz, rx, ry, rz))
            p["pos"].append((tx + lx, ty + ly, tz + lz))
            p["nrm"].append((tnx, tny, tnz))
            p["uv"].append((u, v))
        for a, b, c in tris:
            p["idx"].extend((base + a, base + b, base + c))

    def add_ellipsoid(self, mat_idx: int, loc, radii, segs=18, rings=12, rot=(0, 0, 0)):
        rx, ry, rz = radii
        verts, nrms, uvs, tris = [], [], [], []
        for j in range(rings + 1):
            v = j / rings
            phi = v * math.pi
            sp, cp = math.sin(phi), math.cos(phi)
            for i in range(segs + 1):
                u = i / segs
                th = u * math.tau
                ct, st = math.cos(th), math.sin(th)
                px, py, pz = sp * ct * rx, cp * ry, sp * st * rz
                nx, ny, nz = norm3(sp * ct / max(rx, 1e-4), cp / max(ry, 1e-4), sp * st / max(rz, 1e-4))
                verts.append((px, py, pz))
                nrms.append((nx, ny, nz))
                uvs.append((u, v))
        row = segs + 1
        for j in range(rings):
            for i in range(segs):
                a = j * row + i
                b = a + 1
                c = a + row
                d = c + 1
                tris.append((a, b, c))
                tris.append((b, d, c))
        self._add_mesh(mat_idx, verts, nrms, uvs, tris, loc=loc, rot=rot)

    def add_rounded_box(self, mat_idx: int, loc, size, power=0.28, segs=20, rings=14, rot=(0, 0, 0)):
        """Superellipsoid smooth-beveled rounded cartoon box (zero sharp split corners!)."""
        hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
        verts, nrms, uvs, tris = [], [], [], []

        def sgn_pow(val: float, p: float) -> float:
            return math.copysign(abs(val) ** p, val) if abs(val) > 1e-9 else 0.0

        for j in range(rings + 1):
            v = j / rings
            phi = (v - 0.5) * math.pi  # -pi/2 .. +pi/2
            cp, sp = math.cos(phi), math.sin(phi)
            for i in range(segs + 1):
                u = i / segs
                th = u * math.tau
                ct, st = math.cos(th), math.sin(th)
                px = hx * sgn_pow(cp, power) * sgn_pow(ct, power)
                py = hy * sgn_pow(sp, power)
                pz = hz * sgn_pow(cp, power) * sgn_pow(st, power)
                nx = sgn_pow(cp, 2.0 - power) * sgn_pow(ct, 2.0 - power) / max(hx, 1e-4)
                ny = sgn_pow(sp, 2.0 - power) / max(hy, 1e-4)
                nz = sgn_pow(cp, 2.0 - power) * sgn_pow(st, 2.0 - power) / max(hz, 1e-4)
                verts.append((px, py, pz))
                nrms.append(norm3(nx, ny, nz))
                uvs.append((u, v))
        row = segs + 1
        for j in range(rings):
            for i in range(segs):
                a = j * row + i
                b = a + 1
                c = a + row
                d = c + 1
                # Outward winding (counter-clockwise looking from outside)
                tris.append((a, c, b))
                tris.append((b, c, d))
        self._add_mesh(mat_idx, verts, nrms, uvs, tris, loc=loc, rot=rot)

    def add_lathe(self, mat_idx: int, loc, profile_ry: list[tuple[float, float]], segs=22, rot=(0, 0, 0)):
        """Smooth surface of revolution around Y axis. profile_ry = [(radius, y), ...] bottom to top."""
        verts, nrms, uvs, tris = [], [], [], []
        n_pts = len(profile_ry)
        # Compute 2D profile normals
        prof_n = []
        for j in range(n_pts):
            r0, y0 = profile_ry[max(0, j - 1)]
            r1, y1 = profile_ry[min(n_pts - 1, j + 1)]
            dr, dy = r1 - r0, y1 - y0
            nr, ny = dy, -dr
            ln = math.hypot(nr, ny)
            if ln < 1e-7:
                nr, ny = 0.0, (1.0 if j == n_pts - 1 else -1.0)
            else:
                nr, ny = nr / ln, ny / ln
            prof_n.append((nr, ny))

        for j, (r, y) in enumerate(profile_ry):
            v = j / max(1, n_pts - 1)
            nr, ny = prof_n[j]
            for i in range(segs + 1):
                u = i / segs
                th = u * math.tau
                ct, st = math.cos(th), math.sin(th)
                verts.append((r * ct, y, r * st))
                nrms.append(norm3(nr * ct, ny, nr * st))
                uvs.append((u, v))

        row = segs + 1
        for j in range(n_pts - 1):
            for i in range(segs):
                a = j * row + i
                b = a + 1
                c = a + row
                d = c + 1
                tris.append((a, c, b))
                tris.append((b, c, d))
        self._add_mesh(mat_idx, verts, nrms, uvs, tris, loc=loc, rot=rot)

    def add_quad_ring_loft(self, mat_idx: int, rings_xy_y: list[tuple[float, float, float]], loc=(0, 0, 0)):
        """Loft a beveled rectangular cross-section vertically (great for gabled milk cartons!)."""
        # 12-point beveled rectangle per ring for smooth rounded vertical corners!
        def ring_pts(hx: float, hz: float, y: float, bev: float):
            b = min(bev, hx * 0.45, hz * 0.45)
            corners = [
                (hx - b, hz - b, 0.0, math.pi * 0.5),
                (-hx + b, hz - b, math.pi * 0.5, math.pi),
                (-hx + b, -hz + b, math.pi, math.pi * 1.5),
                (hx - b, -hz + b, math.pi * 1.5, math.tau),
            ]
            pts = []
            for cx, cz, a0, a1 in corners:
                for k in range(3):
                    a = a0 + (a1 - a0) * (k / 2.0)
                    pts.append((cx + math.cos(a) * b, y, cz + math.sin(a) * b))
            return pts

        all_rings = [ring_pts(hx, hz, y, 0.018) for hx, hz, y in rings_xy_y]
        n_s = len(all_rings[0])
        verts, nrms, uvs, tris = [], [], [], []
        # Side loft
        for r_i in range(len(all_rings) - 1):
            r0 = all_rings[r_i]
            r1 = all_rings[r_i + 1]
            v0 = r_i / (len(all_rings) - 1)
            v1 = (r_i + 1) / (len(all_rings) - 1)
            for s in range(n_s):
                ns = (s + 1) % n_s
                p00, p01 = r0[s], r0[ns]
                p10, p11 = r1[s], r1[ns]
                # Face normal
                ex, ey, ez = p01[0] - p00[0], p01[1] - p00[1], p01[2] - p00[2]
                fx, fy, fz = p10[0] - p00[0], p10[1] - p00[1], p10[2] - p00[2]
                nx, ny, nz = norm3(fy * ez - fz * ey, fz * ex - fx * ez, fx * ey - fy * ex)
                base = len(verts)
                verts.extend((p00, p01, p11, p10))
                nrms.extend(((nx, ny, nz),) * 4)
                uvs.extend(((s / n_s, v0), ((s + 1) / n_s, v0), ((s + 1) / n_s, v1), (s / n_s, v1)))
                tris.extend(((base, base + 2, base + 1), (base, base + 3, base + 2)))
        # Top cap & bottom cap
        for is_top, ring in ((False, all_rings[0]), (True, all_rings[-1])):
            y_c = ring[0][1]
            ny = 1.0 if is_top else -1.0
            c_idx = len(verts)
            verts.append((0.0, y_c, 0.0))
            nrms.append((0.0, ny, 0.0))
            uvs.append((0.5, 0.5))
            start = len(verts)
            for p in ring:
                verts.append(p)
                nrms.append((0.0, ny, 0.0))
                uvs.append((0.5 + p[0], 0.5 + p[2]))
            for s in range(n_s):
                ns = (s + 1) % n_s
                if is_top:
                    tris.append((c_idx, start + ns, start + s))
                else:
                    tris.append((c_idx, start + s, start + ns))
        self._add_mesh(mat_idx, verts, nrms, uvs, tris, loc=loc)

    def save_glb(self, out_path: Path) -> None:
        bin_chunks = bytearray()
        buffer_views = []
        accessors = []
        primitives = []

        def add_view(raw_bytes: bytes, target: int) -> int:
            while len(bin_chunks) % 4 != 0:
                bin_chunks.append(0)
            offset = len(bin_chunks)
            bin_chunks.extend(raw_bytes)
            bv_idx = len(buffer_views)
            buffer_views.append({
                "buffer": 0,
                "byteOffset": offset,
                "byteLength": len(raw_bytes),
                "target": target,
            })
            return bv_idx

        for mat_idx, data in self.prims.items():
            if not data["idx"]:
                continue
            pos = data["pos"]
            nrm = data["nrm"]
            uv = data["uv"]
            idx = data["idx"]

            min_p = [min(p[k] for p in pos) for k in range(3)]
            max_p = [max(p[k] for p in pos) for k in range(3)]

            pos_bytes = b"".join(struct.pack("<fff", *p) for p in pos)
            nrm_bytes = b"".join(struct.pack("<fff", *n) for n in nrm)
            uv_bytes = b"".join(struct.pack("<ff", *t) for t in uv)
            idx_bytes = b"".join(struct.pack("<I", i) for i in idx)

            bv_pos = add_view(pos_bytes, 34962)
            bv_nrm = add_view(nrm_bytes, 34962)
            bv_uv = add_view(uv_bytes, 34962)
            bv_idx = add_view(idx_bytes, 34963)

            acc_pos = len(accessors)
            accessors.append({
                "bufferView": bv_pos, "componentType": 5126, "count": len(pos),
                "type": "VEC3", "min": min_p, "max": max_p,
            })
            acc_nrm = len(accessors)
            accessors.append({
                "bufferView": bv_nrm, "componentType": 5126, "count": len(nrm), "type": "VEC3",
            })
            acc_uv = len(accessors)
            accessors.append({
                "bufferView": bv_uv, "componentType": 5126, "count": len(uv), "type": "VEC2",
            })
            acc_idx = len(accessors)
            accessors.append({
                "bufferView": bv_idx, "componentType": 5125, "count": len(idx), "type": "SCALAR",
            })

            primitives.append({
                "attributes": {"POSITION": acc_pos, "NORMAL": acc_nrm, "TEXCOORD_0": acc_uv},
                "indices": acc_idx,
                "material": mat_idx,
            })

        while len(bin_chunks) % 4 != 0:
            bin_chunks.append(0)

        gltf = {
            "asset": {"version": "2.0", "generator": "TotallyEarthlingSculptor"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [{"name": out_path.stem, "mesh": 0}],
            "meshes": [{"name": out_path.stem, "primitives": primitives}],
            "materials": self.materials,
            "buffers": [{"byteLength": len(bin_chunks)}],
            "bufferViews": buffer_views,
            "accessors": accessors,
        }
        json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        while len(json_bytes) % 4 != 0:
            json_bytes += b" "

        total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_chunks)
        header = struct.pack("<4sII", b"glTF", 2, total_len)
        c0 = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
        c1 = struct.pack("<II", len(bin_chunks), 0x004E4942) + bytes(bin_chunks)
        out_path.write_bytes(header + c0 + c1)
        print(f"Exported {out_path.name} ({total_len} bytes, {len(primitives)} materials)")


# ==================== 10 SCULPTED STYLIZED 3D ASSETS ====================

def build_carton() -> GlbBuilder:
    g = GlbBuilder()
    m_body = g.mat("CartonBody", (0.95, 0.97, 1.0), 0.36)
    m_roof = g.mat("CartonRoof", (0.72, 0.86, 1.0), 0.34)
    m_cap = g.mat("CartonCap", (0.20, 0.48, 0.92), 0.24)
    g.add_quad_ring_loft(m_body, [
        (0.148, 0.148, 0.0),
        (0.142, 0.142, 0.32),
    ])
    g.add_quad_ring_loft(m_roof, [
        (0.145, 0.145, 0.318),
        (0.140, 0.024, 0.435),
        (0.140, 0.016, 0.482),
    ])
    g.add_lathe(m_cap, (0.0, 0.402, -0.072), [
        (0.0, -0.018), (0.042, -0.018), (0.044, 0.016), (0.036, 0.024), (0.0, 0.024)
    ], segs=16, rot=(math.radians(-38), 0, 0))
    return g


def build_flatbox() -> GlbBuilder:
    g = GlbBuilder()
    m_base = g.mat("BoxBase", (0.95, 0.90, 0.84), 0.42)
    m_lid = g.mat("BoxLid", (1.0, 1.0, 1.0), 0.38)
    m_seal = g.mat("BoxSeal", (0.98, 0.80, 0.24), 0.32)
    g.add_rounded_box(m_base, (0.0, 0.048, 0.0), (0.44, 0.095, 0.44), power=0.25)
    g.add_rounded_box(m_lid, (0.0, 0.098, 0.0), (0.465, 0.038, 0.465), power=0.28)
    g.add_rounded_box(m_seal, (0.0, 0.075, -0.234), (0.12, 0.058, 0.018), power=0.35, segs=12, rings=8)
    return g


def build_can() -> GlbBuilder:
    g = GlbBuilder()
    m_body = g.mat("CanBody", (0.96, 0.98, 0.98), 0.24)
    m_metal = g.mat("CanMetal", (0.84, 0.89, 0.94), 0.18)
    m_tab = g.mat("CanTab", (0.96, 0.84, 0.28), 0.22)
    g.add_lathe(m_metal, (0.0, 0.0, 0.0), [
        (0.0, 0.002), (0.092, 0.002), (0.104, 0.028), (0.118, 0.052)
    ], segs=24)
    g.add_lathe(m_body, (0.0, 0.0, 0.0), [
        (0.118, 0.050), (0.122, 0.068), (0.122, 0.295), (0.118, 0.312)
    ], segs=24)
    g.add_lathe(m_metal, (0.0, 0.0, 0.0), [
        (0.118, 0.310), (0.098, 0.340), (0.104, 0.354), (0.090, 0.358), (0.0, 0.358)
    ], segs=24)
    g.add_rounded_box(m_tab, (0.0, 0.365, -0.018), (0.044, 0.012, 0.075), power=0.35, segs=10, rings=6)
    return g


def build_staff(shirt_rgb, apron_rgb, cap_rgb, has_clipboard: bool) -> GlbBuilder:
    """Adorable PEAK/BOMBANANA stylized chibi-proportioned Mart Staff & Clerk (facing -Z)."""
    g = GlbBuilder()
    m_shirt = g.mat("Shirt", shirt_rgb, 0.46)
    m_apron = g.mat("Apron", apron_rgb, 0.45)
    m_pants = g.mat("Pants", (0.24, 0.32, 0.44), 0.56)
    m_shoe = g.mat("Shoe", (0.97, 0.95, 0.90), 0.40)
    m_sole = g.mat("Sole", (0.22, 0.24, 0.28), 0.52)
    m_skin = g.mat("Skin", (0.98, 0.82, 0.68), 0.38)
    m_cheek = g.mat("Cheek", (0.98, 0.58, 0.52), 0.40)
    m_hair = g.mat("Hair", (0.30, 0.20, 0.14), 0.55)
    m_cap = g.mat("Cap", cap_rgb, 0.42)
    m_eye = g.mat("Eye", (0.12, 0.10, 0.10), 0.12)
    m_white = g.mat("White", (0.99, 0.99, 1.0), 0.16)
    m_wood = g.mat("Wood", (0.76, 0.52, 0.26), 0.48)
    m_badge = g.mat("Badge", (1.0, 0.92, 0.55), 0.28)

    # Chunky Rounded Sneakers + Legs
    for sx in (-0.15, 0.15):
        g.add_rounded_box(m_sole, (sx, 0.03, -0.04), (0.22, 0.055, 0.34), power=0.35, segs=14, rings=8)
        g.add_rounded_box(m_shoe, (sx, 0.095, -0.03), (0.20, 0.12, 0.31), power=0.52, segs=16, rings=10)
        g.add_lathe(m_pants, (sx, 0.15, 0.0), [
            (0.085, 0.0), (0.110, 0.10), (0.115, 0.34), (0.105, 0.44)
        ], segs=16)

    # Plump Bean Torso + Clean Non-Clipping Apron + Front Pocket + Name Badge
    g.add_lathe(m_shirt, (0.0, 0.52, 0.0), [
        (0.0, 0.0), (0.24, 0.05), (0.34, 0.24), (0.35, 0.52), (0.28, 0.78), (0.16, 0.88), (0.0, 0.89)
    ], segs=22)
    g.add_rounded_box(m_apron, (0.0, 0.88, -0.32), (0.44, 0.58, 0.14), power=0.36)
    g.add_rounded_box(m_apron, (0.0, 0.73, -0.39), (0.26, 0.17, 0.055), power=0.38, segs=14, rings=8)
    g.add_rounded_box(m_badge, (-0.14, 1.09, -0.395), (0.15, 0.08, 0.035), power=0.36, segs=12, rings=8)

    # Cute Chubby Arms (monotonic bottom-to-top lathe -> crisp outward normals!) + Shoulder Puffs + Hands
    for i, sx in enumerate((-0.41, 0.41)):
        ang_x = math.radians(26) if (i == 1 and has_clipboard) else math.radians(-6)
        ang_z = math.radians(-16 if sx < 0 else 16)
        g.add_ellipsoid(m_shirt, (sx * 0.90, 1.18, 0.0), (0.125, 0.125, 0.125), segs=14, rings=10)
        g.add_lathe(m_shirt, (sx, 1.18, 0.0), [
            (0.0, -0.44), (0.082, -0.42), (0.098, -0.32), (0.104, -0.02), (0.0, 0.04)
        ], segs=16, rot=(ang_x, 0, ang_z))
        hx = sx * 1.16
        hy = 0.80 if (i == 1 and has_clipboard) else 0.76
        hz = -0.18 if (i == 1 and has_clipboard) else -0.02
        g.add_ellipsoid(m_skin, (hx, hy, hz), (0.095, 0.095, 0.095), segs=14, rings=10)

    if has_clipboard:
        g.add_rounded_box(m_wood, (0.44, 0.86, -0.31), (0.24, 0.028, 0.30), power=0.25, segs=12, rings=8, rot=(math.radians(-26), math.radians(-14), 0))
        g.add_rounded_box(m_white, (0.44, 0.88, -0.31), (0.19, 0.014, 0.24), power=0.25, segs=10, rings=6, rot=(math.radians(-26), math.radians(-14), 0))

    # Expressive Oversized Cartoon Head (PEAK/BOMBANANA charm!)
    g.add_ellipsoid(m_skin, (0.0, 1.66, 0.0), (0.33, 0.30, 0.30), segs=24, rings=16)
    for sx in (-0.32, 0.32):
        g.add_ellipsoid(m_skin, (sx, 1.64, 0.02), (0.06, 0.075, 0.055), segs=12, rings=8)
    g.add_ellipsoid(m_cheek, (0.0, 1.63, -0.305), (0.056, 0.048, 0.056), segs=12, rings=8)
    for sx in (-0.18, 0.18):
        g.add_ellipsoid(m_cheek, (sx, 1.58, -0.255), (0.056, 0.036, 0.032), segs=12, rings=8)
    for sx in (-0.115, 0.115):
        g.add_ellipsoid(m_eye, (sx, 1.69, -0.275), (0.048, 0.064, 0.034), segs=14, rings=10)
        g.add_ellipsoid(m_white, (sx - 0.016, 1.716, -0.302), (0.018, 0.020, 0.016), segs=10, rings=8)
        g.add_rounded_box(m_hair, (sx, 1.785, -0.282), (0.11, 0.032, 0.030), power=0.45, segs=10, rings=6)

    # Stylized Back Hair Puff + Cheeky Store Visor Cap
    g.add_ellipsoid(m_hair, (0.0, 1.69, 0.16), (0.29, 0.24, 0.21), segs=18, rings=12)
    g.add_ellipsoid(m_cap, (0.0, 1.87, 0.02), (0.315, 0.175, 0.315), segs=22, rings=12)
    g.add_rounded_box(m_cap, (0.0, 1.84, -0.27), (0.44, 0.046, 0.27), power=0.42, segs=16, rings=8, rot=(math.radians(14), 0, 0))
    g.add_ellipsoid(m_badge, (0.0, 2.04, 0.02), (0.045, 0.028, 0.045), segs=12, rings=8)
    return g


def build_register() -> GlbBuilder:
    g = GlbBuilder()
    m_cream = g.mat("RegCream", (0.97, 0.94, 0.86), 0.34)
    m_mint = g.mat("RegMint", (0.22, 0.78, 0.60), 0.36)
    m_dark = g.mat("RegDark", (0.20, 0.22, 0.26), 0.42)
    m_screen = g.mat("RegScreen", (0.24, 0.96, 0.68), 0.15)
    m_key_y = g.mat("KeyYellow", (0.98, 0.78, 0.22), 0.30)
    m_key_r = g.mat("KeyRed", (0.94, 0.36, 0.30), 0.30)
    m_paper = g.mat("Paper", (0.99, 0.99, 0.97), 0.55)

    g.add_rounded_box(m_mint, (0.0, 0.09, 0.0), (0.60, 0.18, 0.52), power=0.25)
    g.add_rounded_box(m_key_y, (0.0, 0.09, -0.27), (0.18, 0.045, 0.036), power=0.40, segs=12, rings=8)
    g.add_rounded_box(m_cream, (0.0, 0.28, 0.04), (0.54, 0.26, 0.42), power=0.30)
    g.add_rounded_box(m_dark, (-0.10, 0.49, 0.12), (0.32, 0.22, 0.14), power=0.28, rot=(math.radians(-14), 0, 0))
    g.add_rounded_box(m_screen, (-0.10, 0.49, 0.052), (0.25, 0.15, 0.022), power=0.25, segs=12, rings=8, rot=(math.radians(-14), 0, 0))
    for r in range(3):
        for c in range(3):
            km = m_key_r if (r == 2 and c == 2) else (m_key_y if c == 0 else m_dark)
            g.add_rounded_box(km, (-0.12 + c * 0.085, 0.39 + r * 0.024, -0.14 + r * 0.068), (0.064, 0.036, 0.052), power=0.38, segs=10, rings=6)
    g.add_rounded_box(m_paper, (0.17, 0.48, 0.08), (0.10, 0.18, 0.018), power=0.30, segs=10, rings=6, rot=(math.radians(-20), 0, 0))
    return g


def build_produce_crate() -> GlbBuilder:
    g = GlbBuilder()
    m_wood = g.mat("CrateWood", (0.76, 0.54, 0.30), 0.52)
    m_dark = g.mat("CrateCorner", (0.58, 0.38, 0.20), 0.55)
    m_apple = g.mat("Apple", (0.94, 0.26, 0.22), 0.25)
    m_orange = g.mat("Orange", (0.98, 0.58, 0.14), 0.30)
    m_lemon = g.mat("Lemon", (0.98, 0.86, 0.20), 0.28)
    m_leaf = g.mat("Leaf", (0.28, 0.78, 0.34), 0.38)

    g.add_rounded_box(m_wood, (0.0, 0.04, 0.0), (0.78, 0.06, 0.56), power=0.25, segs=14, rings=8)
    for sx in (-0.36, 0.36):
        for sz in (-0.25, 0.25):
            g.add_rounded_box(m_dark, (sx, 0.20, sz), (0.065, 0.36, 0.065), power=0.28, segs=10, rings=8)
    for sy in (0.14, 0.29):
        g.add_rounded_box(m_wood, (0.0, sy, -0.265), (0.78, 0.10, 0.035), power=0.25, segs=12, rings=6)
        g.add_rounded_box(m_wood, (0.0, sy, 0.265), (0.78, 0.10, 0.035), power=0.25, segs=12, rings=6)
        g.add_rounded_box(m_wood, (-0.375, sy, 0.0), (0.035, 0.10, 0.56), power=0.25, segs=12, rings=6)
        g.add_rounded_box(m_wood, (0.375, sy, 0.0), (0.035, 0.10, 0.56), power=0.25, segs=12, rings=6)

    fruits = [
        (-0.22, 0.22, -0.10, m_apple), (-0.02, 0.24, -0.12, m_orange), (0.20, 0.22, -0.10, m_lemon),
        (-0.18, 0.23, 0.10, m_orange), (0.04, 0.25, 0.11, m_apple), (0.22, 0.22, 0.10, m_apple),
        (-0.08, 0.36, 0.0, m_lemon), (0.11, 0.35, -0.01, m_orange),
    ]
    for fx, fy, fz, fm in fruits:
        g.add_ellipsoid(fm, (fx, fy, fz), (0.105, 0.095, 0.105), segs=14, rings=10)
        g.add_ellipsoid(m_leaf, (fx + 0.035, fy + 0.095, fz), (0.04, 0.012, 0.02), segs=8, rings=6, rot=(0, 0.4, 0.35))
    return g


def build_stylized_tree() -> GlbBuilder:
    g = GlbBuilder()
    m_trunk = g.mat("Trunk", (0.58, 0.36, 0.20), 0.62)
    m_leaf1 = g.mat("Leaf1", (0.24, 0.76, 0.36), 0.44)
    m_leaf2 = g.mat("Leaf2", (0.44, 0.86, 0.38), 0.44)
    m_leaf3 = g.mat("Leaf3", (0.18, 0.64, 0.34), 0.48)

    g.add_lathe(m_trunk, (0.0, 0.0, 0.0), [
        (0.56, 0.0), (0.44, 0.32), (0.33, 1.15), (0.24, 2.25), (0.16, 2.75), (0.0, 2.80)
    ], segs=16)
    g.add_lathe(m_trunk, (0.28, 1.85, 0.0), [
        (0.11, 0.0), (0.075, 0.75), (0.0, 0.80)
    ], segs=12, rot=(0, 0, math.radians(-46)))

    puffs = [
        ((0.0, 3.25, 0.0), (1.25, 1.05, 1.18), m_leaf1),
        ((-0.95, 2.65, 0.35), (0.88, 0.76, 0.85), m_leaf3),
        ((0.92, 2.75, -0.25), (0.94, 0.80, 0.90), m_leaf2),
        ((0.15, 2.85, 0.85), (0.86, 0.76, 0.84), m_leaf2),
        ((-0.25, 2.70, -0.78), (0.90, 0.78, 0.86), m_leaf1),
    ]
    for loc, rad, lm in puffs:
        g.add_ellipsoid(lm, loc, rad, segs=16, rings=12)
    return g


def build_alien_hand() -> GlbBuilder:
    """Adorable sculpted 3-fingered green alien hand with suction pads & beveled khaki coat cuff!"""
    g = GlbBuilder()
    m_sleeve = g.mat("CoatSleeve", (0.82, 0.64, 0.42), 0.56)
    m_cuff = g.mat("CuffStrap", (0.64, 0.46, 0.28), 0.52)
    m_btn = g.mat("CuffBtn", (0.28, 0.18, 0.12), 0.34)
    m_skin = g.mat("AlienSkin", (0.36, 0.90, 0.44), 0.28)
    m_pad = g.mat("SuctionPad", (0.76, 1.0, 0.68), 0.22)

    # Forward along -Z in Godot!
    g.add_lathe(m_sleeve, (0.0, 0.0, 0.0), [
        (0.098, 0.0), (0.105, 0.14), (0.118, 0.58), (0.0, 0.62)
    ], segs=20, rot=(math.radians(90), 0, 0))
    g.add_lathe(m_cuff, (0.0, 0.0, 0.05), [
        (0.104, -0.045), (0.112, -0.03), (0.112, 0.03), (0.104, 0.045)
    ], segs=20, rot=(math.radians(90), 0, 0))
    g.add_ellipsoid(m_btn, (0.0, 0.112, 0.05), (0.025, 0.012, 0.025), segs=12, rings=8)

    # Chubby sculpted alien palm
    g.add_ellipsoid(m_skin, (0.0, 0.0, -0.075), (0.115, 0.075, 0.115), segs=18, rings=12)

    # 3 plump splayed fingers with cute bulbous suction-cup tips
    for fi, yaw_deg in ((-1, 22), (0, 0), (1, -22)):
        rad = math.radians(yaw_deg)
        fx = fi * 0.068
        fz = -0.165 - (0.022 if fi == 0 else 0.0)
        g.add_lathe(m_skin, (fx, 0.004, fz), [
            (0.0, -0.07), (0.032, -0.05), (0.034, 0.05), (0.028, 0.075), (0.0, 0.08)
        ], segs=14, rot=(math.radians(-84), rad, 0))
        tx = fx - math.sin(rad) * 0.045
        tz = fz - 0.088
        g.add_ellipsoid(m_pad, (tx, 0.014, tz), (0.042, 0.036, 0.040), segs=14, rings=10)
    return g


def build_shopping_basket() -> GlbBuilder:
    g = GlbBuilder()
    m_bask = g.mat("Basket", (0.94, 0.36, 0.28), 0.38)
    m_rim = g.mat("BasketRim", (0.99, 0.94, 0.84), 0.34)
    m_hdl = g.mat("Handle", (0.24, 0.28, 0.34), 0.42)

    g.add_rounded_box(m_bask, (0.0, 0.03, 0.0), (0.50, 0.05, 0.36), power=0.26, segs=14, rings=8)
    g.add_rounded_box(m_bask, (0.0, 0.14, -0.18), (0.52, 0.22, 0.038), power=0.28, segs=12, rings=8)
    g.add_rounded_box(m_bask, (0.0, 0.14, 0.18), (0.52, 0.22, 0.038), power=0.28, segs=12, rings=8)
    g.add_rounded_box(m_bask, (-0.25, 0.14, 0.0), (0.038, 0.22, 0.38), power=0.28, segs=12, rings=8)
    g.add_rounded_box(m_bask, (0.25, 0.14, 0.0), (0.038, 0.22, 0.38), power=0.28, segs=12, rings=8)
    g.add_rounded_box(m_rim, (0.0, 0.255, -0.185), (0.56, 0.042, 0.05), power=0.34, segs=12, rings=6)
    g.add_rounded_box(m_rim, (0.0, 0.255, 0.185), (0.56, 0.042, 0.05), power=0.34, segs=12, rings=6)
    g.add_rounded_box(m_rim, (-0.265, 0.255, 0.0), (0.05, 0.042, 0.42), power=0.34, segs=12, rings=6)
    g.add_rounded_box(m_rim, (0.265, 0.255, 0.0), (0.05, 0.042, 0.42), power=0.34, segs=12, rings=6)
    g.add_rounded_box(m_hdl, (0.0, 0.41, 0.0), (0.48, 0.034, 0.034), power=0.45, segs=12, rings=6)
    for sx in (-0.23, 0.23):
        g.add_rounded_box(m_hdl, (sx, 0.33, 0.0), (0.030, 0.17, 0.030), power=0.45, segs=10, rings=6)
    return g


def render_qa_preview(models: list[tuple[str, GlbBuilder, tuple[float, float, float], float]]):
    """Fast pure-Python Z-buffered 3D Cel-Shaded Showcase Renderer for visual QA!"""
    W, H = 960, 540
    img = Image.new("RGB", (W, H), (176, 224, 250))
    px = img.load()
    # Soft sky-to-cream gradient backdrop
    for y in range(H):
        t = y / (H - 1)
        if y < int(H * 0.55):
            r = int(125 + 95 * (t / 0.55))
            g = int(196 + 44 * (t / 0.55))
            b = int(248 + 4 * (t / 0.55))
        else:
            r, g, b = 238, 229, 206
        for x in range(W):
            px[x, y] = (r, g, b)

    zbuf = [1e9] * (W * H)
    # Camera at (0.0, 2.35, -7.2) looking toward (0.0, 1.05, 0.0)
    cam_pos = (0.0, 2.35, -7.2)
    pitch = math.radians(-11.5)
    cp, sp = math.cos(pitch), math.sin(pitch)
    fov = 720.0
    light_dir = norm3(0.45, 0.78, -0.45)

    for _name, builder, offset, sc in models:
        ox, oy, oz = offset
        for mat_idx, data in builder.prims.items():
            col = builder.materials[mat_idx]["pbrMetallicRoughness"]["baseColorFactor"]
            pos = data["pos"]
            nrm = data["nrm"]
            idx = data["idx"]
            for t in range(0, len(idx), 3):
                i0, i1, i2 = idx[t], idx[t + 1], idx[t + 2]
                p0, p1, p2 = pos[i0], pos[i1], pos[i2]
                n0, n1, n2 = nrm[i0], nrm[i1], nrm[i2]

                # Transform to camera space
                pts = []
                ok = True
                for (x, y, z) in (p0, p1, p2):
                    wx = x * sc + ox - cam_pos[0]
                    wy = y * sc + oy - cam_pos[1]
                    wz = z * sc + oz - cam_pos[2]
                    # Pitch around X
                    cy = wy * cp - wz * sp
                    cz = wy * sp + wz * cp
                    if cz < 0.25:
                        ok = False
                        break
                    sx = W * 0.5 + (wx / cz) * fov
                    sy = H * 0.5 - (cy / cz) * fov
                    pts.append((sx, sy, cz))
                if not ok:
                    continue

                (x0, y0, z0), (x1, y1, z1), (x2, y2, z2) = pts
                area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
                if abs(area) < 0.25:
                    continue
                # Average smooth normal for crisp PEAK 2-band cel shading!
                nx, ny, nz = norm3(n0[0] + n1[0] + n2[0], n0[1] + n1[1] + n2[1], n0[2] + n1[2] + n2[2])
                ndl = nx * light_dir[0] + ny * light_dir[1] + nz * light_dir[2]
                cel = 1.04 if ndl > 0.08 else 0.72
                cr = int(max(0, min(255, col[0] * 255 * cel)))
                cg = int(max(0, min(255, col[1] * 255 * (cel if ndl > 0.08 else 0.70))))
                cb = int(max(0, min(255, col[2] * 255 * (cel if ndl > 0.08 else 0.82))))

                min_x = max(0, int(min(x0, x1, x2)))
                max_x = min(W - 1, int(max(x0, x1, x2)))
                min_y = max(0, int(min(y0, y1, y2)))
                max_y = min(H - 1, int(max(y0, y1, y2)))
                inv_a = 1.0 / area
                for py_i in range(min_y, max_y + 1):
                    py_f = py_i + 0.5
                    row_off = py_i * W
                    for px_i in range(min_x, max_x + 1):
                        px_f = px_i + 0.5
                        w0 = ((x1 - px_f) * (y2 - py_f) - (x2 - px_f) * (y1 - py_f)) * inv_a
                        w1 = ((x2 - px_f) * (y0 - py_f) - (x0 - px_f) * (y2 - py_f)) * inv_a
                        w2 = 1.0 - w0 - w1
                        if w0 >= 0.0 and w1 >= 0.0 and w2 >= 0.0:
                            z = w0 * z0 + w1 * z1 + w2 * z2
                            if z < zbuf[row_off + px_i]:
                                zbuf[row_off + px_i] = z
                                px[px_i, py_i] = (cr, cg, cb)

    # Crisp depth-edge comic outline pass (just like stylized_outline.gdshader!)
    out_img = img.copy()
    opx = out_img.load()
    for y in range(1, H - 1):
        ro = y * W
        for x in range(1, W - 1):
            dc = zbuf[ro + x]
            if dc > 500.0:
                continue
            dd = (
                abs(zbuf[ro + x - 1] - dc)
                + abs(zbuf[ro + x + 1] - dc)
                + abs(zbuf[ro - W + x] - dc)
                + abs(zbuf[ro + W + x] - dc)
            ) / max(dc, 0.5)
            if dd > 0.14:
                opx[x, y] = (38, 28, 22)

    out_img.save(PREVIEW_PATH, optimize=True)
    print(f"Rendered 3D cel+outline QA preview to {PREVIEW_PATH}")


def main() -> None:
    specs = [
        ("mart_staff.glb", build_staff((0.24, 0.78, 0.62), (0.98, 0.78, 0.22), (0.18, 0.70, 0.54), True), (-3.2, 0.0, 0.0), 1.0),
        ("mart_clerk.glb", build_staff((0.98, 0.94, 0.80), (0.92, 0.32, 0.28), (0.90, 0.28, 0.26), False), (-1.75, 0.0, 0.0), 1.0),
        ("prop_carton.glb", build_carton(), (-0.55, 0.0, -0.7), 2.1),
        ("prop_flatbox.glb", build_flatbox(), (0.45, 0.0, -0.7), 1.7),
        ("prop_can.glb", build_can(), (1.35, 0.0, -0.7), 2.3),
        ("prop_register.glb", build_register(), (0.45, 0.0, 0.85), 1.65),
        ("prop_crate.glb", build_produce_crate(), (2.25, 0.0, 0.4), 1.45),
        ("prop_basket.glb", build_shopping_basket(), (2.3, 0.0, -0.85), 1.35),
        ("prop_alien_hand.glb", build_alien_hand(), (-0.6, 0.9, 0.6), 2.1),
        ("prop_tree.glb", build_stylized_tree(), (3.85, 0.0, 1.35), 0.75),
    ]
    for fname, builder, _off, _sc in specs:
        builder.save_glb(MODELS_DIR / fname)
    render_qa_preview(specs)


if __name__ == "__main__":
    main()
