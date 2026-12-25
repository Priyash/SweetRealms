"""Outlines of every board shape, read from BoardShape.swift so art and rules can never differ.
A cell is one unit; the grid runs from 0 to 8, y down. Corners are rounded, outer and inner alike."""
import re, os, math
SWIFT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../Packages/GameCore/Sources/GameCore/BoardShape.swift')
def shapes():
    s = open(SWIFT).read(); full = 'X' * 8; out = {'square': [full] * 8}
    for name, body in re.findall(r'case \.(\w+): return \[(.*?)\]', s): out[name] = [full if t.strip() == 'full' else t.strip().strip('"') for t in body.split(',')]
    assert all(len(r) == 8 and all(len(x) == 8 for x in r) for r in out.values()); return out
def loops(rows):
    """Closed corner lists around the cells, cells on the right-hand side; holes come out as loops of their own."""
    on = lambda r, c: 0 <= r < 8 and 0 <= c < 8 and rows[r][c] == 'X'; edge = {}
    for r in range(8):
        for c in range(8):
            if not on(r, c): continue
            for a, b, free in (((c, r), (c + 1, r), not on(r - 1, c)), ((c + 1, r), (c + 1, r + 1), not on(r, c + 1)), ((c + 1, r + 1), (c, r + 1), not on(r + 1, c)), ((c, r + 1), (c, r), not on(r, c - 1))):
                if free: edge.setdefault(a, []).append(b)
    out = []
    while edge:
        start = next(iter(edge)); path = [start]; cur = edge[start].pop(); prev = start
        if not edge[start]: del edge[start]
        while cur != start:
            path.append(cur); nxt = edge[cur]; d = (cur[0] - prev[0], cur[1] - prev[1])
            # where two cells only touch at a corner, turn right so they stay apart
            k = max(range(len(nxt)), key=lambda i: d[0] * (nxt[i][1] - cur[1]) - d[1] * (nxt[i][0] - cur[0])); prev, cur = cur, nxt.pop(k)
            if not nxt: del edge[prev]
        n = len(path); out.append([path[i] for i in range(n) if (path[i][0] - path[i - 1][0], path[i][1] - path[i - 1][1]) != (path[(i + 1) % n][0] - path[i][0], path[(i + 1) % n][1] - path[i][1])] if n else path)
    # straight runs carry several unit edges; keep only true corners
    clean = []
    for p in out:
        n = len(p); q = [p[i] for i in range(n) if ((p[i][0] - p[i - 1][0] == 0) != (p[(i + 1) % n][0] - p[i][0] == 0))]; clean.append(q)
    return clean
def rounded(corners, grow=0., radius=.46, inner=.30, steps=14):
    """Corner list to a smooth line, pushed outwards by `grow`."""
    n = len(corners); pts = []; off = []
    for i in range(n):
        a, b, c = corners[i - 1], corners[i], corners[(i + 1) % n]; u = [(b[k] - a[k]) / max(1e-9, math.dist(a, b)) for k in (0, 1)]; v = [(c[k] - b[k]) / max(1e-9, math.dist(b, c)) for k in (0, 1)]
        turn = u[0] * v[1] - u[1] * v[0]                                   # y down, cells on the right: positive is an outer corner
        nu, nv = (u[1], -u[0]), (v[1], -v[0]); off.append(((b[0] + (nu[0] + nv[0]) * grow, b[1] + (nu[1] + nv[1]) * grow), u, v, turn))
    for i in range(n):
        p, u, v, turn = off[i]; r = min((radius + grow) if turn > 0 else max(.05, inner - grow), .49 * math.dist(p, off[i - 1][0]), .49 * math.dist(p, off[(i + 1) % n][0])); s = (p[0] - u[0] * r, p[1] - u[1] * r); m = (s[0] + v[0] * r, s[1] + v[1] * r)
        for k in range(steps + 1): t = math.pi / 2 * k / steps; pts.append((m[0] + u[0] * r * math.sin(t) - v[0] * r * math.cos(t), m[1] + u[1] * r * math.sin(t) - v[1] * r * math.cos(t)))
    return pts
if __name__ == '__main__':
    for n, r in shapes().items(): print(n, sum(x.count('X') for x in r), [len(l) for l in loops(r)])
