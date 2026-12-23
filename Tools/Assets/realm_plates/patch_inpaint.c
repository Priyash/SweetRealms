// Multi-scale PatchMatch inpainting (Wexler-style voting). Deterministic.
// Usage: patch_inpaint in.rgb mask.gray width height out.rgb
// Build: gcc -O3 -march=native -ffast-math patch_inpaint.c -lm -o patch_inpaint
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#define R 3
typedef struct { int w, h; float *c; unsigned char *m; } Img;
static unsigned rs = 12345;
static inline unsigned rnd(void) { rs ^= rs << 13; rs ^= rs >> 17; rs ^= rs << 5; return rs; }
static Img mk(int w, int h) { Img i = {w, h, calloc(w * h * 3, 4), calloc(w * h, 1)}; return i; }
static Img down(Img a) {
  Img b = mk((a.w + 1) / 2, (a.h + 1) / 2);
  for (int y = 0; y < b.h; y++) for (int x = 0; x < b.w; x++) {
    float s[3] = {0}, n = 0, sa[3] = {0}, na = 0; int masked = 0;
    for (int dy = 0; dy < 2; dy++) for (int dx = 0; dx < 2; dx++) {
      int X = x * 2 + dx, Y = y * 2 + dy; if (X >= a.w || Y >= a.h) continue;
      int i = Y * a.w + X; for (int k = 0; k < 3; k++) sa[k] += a.c[i * 3 + k]; na++;
      if (a.m[i]) { masked++; continue; }
      for (int k = 0; k < 3; k++) s[k] += a.c[i * 3 + k]; n++;
    }
    int j = y * b.w + x; b.m[j] = masked > 0;
    for (int k = 0; k < 3; k++) b.c[j * 3 + k] = n ? s[k] / n : sa[k] / na;
  }
  return b;
}
static float dist(Img *a, int ax, int ay, int bx, int by, float best) {
  float d = 0; int n = 0;
  for (int dy = -R; dy <= R; dy++) {
    for (int dx = -R; dx <= R; dx++) {
      int x = ax + dx, y = ay + dy, X = bx + dx, Y = by + dy;
      if (x < 0 || y < 0 || x >= a->w || y >= a->h) continue;
      float *p = a->c + (y * a->w + x) * 3, *q = a->c + (Y * a->w + X) * 3;
      float e = p[0] - q[0], f = p[1] - q[1], g = p[2] - q[2];
      // Known pixels constrain the match more than synthesized ones.
      float w = a->m[y * a->w + x] ? 1.f : 2.2f;
      d += w * (e * e + f * f + g * g); n++;
    }
    if (n > 20 && d / 49.f > best) return 1e30f;
  }
  return d / n;
}
static unsigned char *validSources(Img *a) {
  unsigned char *v = calloc(a->w * a->h, 1);
  for (int y = R; y < a->h - R; y++) for (int x = R; x < a->w - R; x++) {
    int ok = 1; for (int dy = -R; dy <= R && ok; dy++) for (int dx = -R; dx <= R; dx++) if (a->m[(y + dy) * a->w + x + dx]) { ok = 0; break; }
    v[y * a->w + x] = ok;
  }
  return v;
}
int main(int argc, char **argv) {
  int w = atoi(argv[3]), h = atoi(argv[4]); Img p[10]; p[0] = mk(w, h);
  unsigned char *buf = malloc(w * h * 3); FILE *f = fopen(argv[1], "rb"); if (fread(buf, 1, w * h * 3, f) != (size_t)w * h * 3) return 1; fclose(f);
  for (int i = 0; i < w * h * 3; i++) p[0].c[i] = buf[i];
  f = fopen(argv[2], "rb"); if (fread(p[0].m, 1, w * h, f) != (size_t)w * h) return 1; fclose(f);
  int L = 1; while (L < 6 && (p[L - 1].w > 60 && p[L - 1].h > 60)) { p[L] = down(p[L - 1]); L++; }
  int *nn = NULL, pw = 0, ph = 0;
  for (int l = L - 1; l >= 0; l--) {
    Img *a = &p[l]; int W = a->w, H = a->h; unsigned char *v = validSources(a); int *cur = malloc(W * H * 8); float *cost = malloc(W * H * 4);
    int *src = malloc(W * H * 4), ns = 0; for (int i = 0; i < W * H; i++) if (v[i]) src[ns++] = i; if (!ns) return 2;
    if (l == L - 1) { // diffuse initial guess
      for (int it = 0; it < 400; it++) for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (a->m[y * W + x]) for (int k = 0; k < 3; k++) {
        float s = 0; int n = 0; if (x) s += a->c[(y * W + x - 1) * 3 + k], n++; if (x < W - 1) s += a->c[(y * W + x + 1) * 3 + k], n++;
        if (y) s += a->c[((y - 1) * W + x) * 3 + k], n++; if (y < H - 1) s += a->c[((y + 1) * W + x) * 3 + k], n++; a->c[(y * W + x) * 3 + k] = s / n; }
    } else for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (a->m[y * W + x]) { int X = x / 2, Y = y / 2; if (X >= pw) X = pw - 1; if (Y >= ph) Y = ph - 1;
      int *q = nn + (Y * pw + X) * 2; int sx = q[0] * 2 + (x & 1), sy = q[1] * 2 + (y & 1); if (sx >= W) sx = W - 1; if (sy >= H) sy = H - 1;
      if (!a->m[sy * W + sx]) for (int k = 0; k < 3; k++) a->c[(y * W + x) * 3 + k] = a->c[(sy * W + sx) * 3 + k]; else for (int k = 0; k < 3; k++) a->c[(y * W + x) * 3 + k] = p[l + 1].c[(Y * pw + X) * 3 + k]; }
    unsigned char *need = calloc(W * H, 1);
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (a->m[y * W + x]) for (int dy = -R; dy <= R; dy++) for (int dx = -R; dx <= R; dx++) { int X = x + dx, Y = y + dy; if (X >= 0 && Y >= 0 && X < W && Y < H) need[Y * W + X] = 1; }
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { int i = y * W + x; if (!need[i]) { cur[i * 2] = x; cur[i * 2 + 1] = y; cost[i] = 0; continue; }
      int ok = 0; if (nn) { int X = x / 2, Y = y / 2; if (X >= pw) X = pw - 1; if (Y >= ph) Y = ph - 1; int sx = nn[(Y * pw + X) * 2] * 2 + (x & 1), sy = nn[(Y * pw + X) * 2 + 1] * 2 + (y & 1);
        if (sx >= 0 && sy >= 0 && sx < W && sy < H && v[sy * W + sx]) { cur[i * 2] = sx; cur[i * 2 + 1] = sy; ok = 1; } }
      if (!ok) { int s = src[rnd() % ns]; cur[i * 2] = s % W; cur[i * 2 + 1] = s / W; } }
    int EM = l == 0 ? 6 : 14;
    float *nc = malloc(W * H * 12), *wt = malloc(W * H * 4);
    for (int em = 0; em < EM; em++) {
      for (int i = 0; i < W * H; i++) if (need[i]) cost[i] = dist(a, i % W, i / W, cur[i * 2], cur[i * 2 + 1], 1e29f);
      for (int it = 0; it < 4; it++) { int rev = it & 1; for (int o = 0; o < W * H; o++) { int i = rev ? W * H - 1 - o : o; if (!need[i]) continue; int x = i % W, y = i / W, s = rev ? 1 : -1;
          #define TRY(X, Y) do { int _x = (X), _y = (Y); if (_x >= R && _y >= R && _x < W - R && _y < H - R && v[_y * W + _x]) { float d = dist(a, x, y, _x, _y, cost[i]); if (d < cost[i]) { cost[i] = d; cur[i * 2] = _x; cur[i * 2 + 1] = _y; } } } while (0)
          if (x + s >= 0 && x + s < W) TRY(cur[(i + s) * 2] - s, cur[(i + s) * 2 + 1]);
          if (y + s >= 0 && y + s < H) TRY(cur[(i + s * W) * 2], cur[(i + s * W) * 2 + 1] - s);
          for (int r = W > H ? W : H; r > 1; r /= 2) TRY(cur[i * 2] + (int)(rnd() % (2 * r + 1)) - r, cur[i * 2 + 1] + (int)(rnd() % (2 * r + 1)) - r); } }
      memset(nc, 0, W * H * 12); memset(wt, 0, W * H * 4);
      for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { int i = y * W + x; if (!need[i]) continue; float g = expf(-cost[i] / 700.f) + 1e-4f;
        for (int dy = -R; dy <= R; dy++) for (int dx = -R; dx <= R; dx++) { int X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X >= W || Y >= H || !a->m[Y * W + X]) continue;
          float *q = a->c + ((cur[i * 2 + 1] + dy) * W + cur[i * 2] + dx) * 3; float u = g * expf(-(dx * dx + dy * dy) / (l == 0 && em > 2 ? 1.2f : 5.f)); float *d = nc + (Y * W + X) * 3; d[0] += u * q[0]; d[1] += u * q[1]; d[2] += u * q[2]; wt[Y * W + X] += u; } }
      for (int i = 0; i < W * H; i++) if (a->m[i] && wt[i] > 0) for (int k = 0; k < 3; k++) a->c[i * 3 + k] = nc[i * 3 + k] / wt[i];
    }
    free(nn); nn = cur; pw = W; ph = H; free(v); free(cost); free(src); free(need); free(nc); free(wt);
  }
  for (int i = 0; i < w * h * 3; i++) { float x = p[0].c[i]; buf[i] = x < 0 ? 0 : x > 255 ? 255 : (unsigned char)(x + .5f); }
  f = fopen(argv[5], "wb"); fwrite(buf, 1, w * h * 3, f); fclose(f); return 0;
}
