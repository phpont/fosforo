// Draws the terminal art: gcc -O3 -march=native -ffast-math -fopenmp art.c -o art $(pkg-config --cflags --libs freetype2) -lm
// ./art font.ttf folder [name...]
#include <ft2build.h>
#include FT_FREETYPE_H
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { ROWS = 20, COLS = 46, SX = 8, SY = 17, AA = 2, W = COLS * SX, H = ROWS * SY };
#define ASP 0.46
typedef double D;
typedef struct { D x, y, z; } V;
static inline V v(D x, D y, D z) { return (V){x, y, z}; }
static inline V add(V a, V b) { return v(a.x + b.x, a.y + b.y, a.z + b.z); }
static inline V sub(V a, V b) { return v(a.x - b.x, a.y - b.y, a.z - b.z); }
static inline V mul(V a, D k) { return v(a.x * k, a.y * k, a.z * k); }
static inline D dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline D len(V a) { return sqrt(dot(a, a)); }
static inline V norm(V a) { return mul(a, 1 / (len(a) + 1e-12)); }
static inline D cl(D x, D a, D b) { return x < a ? a : x > b ? b : x; }
static inline D max2(D a, D b) { return a > b ? a : b; }
static inline D min2(D a, D b) { return a < b ? a : b; }
static inline D sq(D x) { return x * x; }
static inline D fract(D x) { return x - floor(x); }
static inline V rx(V p, D a) { D c = cos(a), s = sin(a); return v(p.x, c * p.y - s * p.z, s * p.y + c * p.z); }
static inline V ry(V p, D a) { D c = cos(a), s = sin(a); return v(c * p.x + s * p.z, p.y, -s * p.x + c * p.z); }
static inline V rz(V p, D a) { D c = cos(a), s = sin(a); return v(c * p.x - s * p.y, s * p.x + c * p.y, p.z); }
static inline V ax(V p) { p.x = fabs(p.x); return p; }
static inline D hy(D a, D b) { return sqrt(a * a + b * b); }

static inline D sph(V p, D x, D y, D z, D r) { return len(sub(p, v(x, y, z))) - r; }
static inline D ell(V p, D x, D y, D z, D a, D b, D c) {
    V q = v((p.x - x) / a, (p.y - y) / b, (p.z - z) / c); D k = len(q), g = len(v(q.x / a, q.y / b, q.z / c)) + 1e-9;
    return k * (k - 1) / g;
}
static inline D cap(V p, V a, V b, D r, D s) { V d = sub(b, a), e = sub(p, a); D h = cl(dot(e, d) / dot(d, d), 0, 1); return len(sub(e, mul(d, h))) - (r + (s - r) * h); }
static inline D box(V p, D x, D y, D z, D a, D b, D c, D r) {
    D i = fabs(p.x - x) - a + r, j = fabs(p.y - y) - b + r, k = fabs(p.z - z) - c + r;
    return sqrt(sq(max2(i, 0)) + sq(max2(j, 0)) + sq(max2(k, 0))) + min2(max2(i, max2(j, k)), 0) - r;
}
static inline D cyl(V p, D r, D lo, D hi) { return max2(hy(p.x, p.z) - r, max2(lo - p.y, p.y - hi)); }
static inline D disc(V p, D x, D y, D z, D r, D t) { return max2(hy(p.x - x, p.y - y) - r, fabs(p.z - z) - t); }
static inline D sm(D a, D b, D k) { D h = cl(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h); }
static inline D bump(V p, D f) { return sin(p.x * f + 1.3 * sin(p.y * f * .7 + 1)) * sin(p.y * f * 1.1 + 1.7 * sin(p.z * f * .8)) * sin(p.z * f * .9 + sin(p.x * f * .6) + 2); }
static inline D seg(D x, D y, D ax_, D ay, D bx, D by) { D dx = bx - ax_, dy = by - ay, t = cl(((x - ax_) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1); return hy(x - ax_ - t * dx, y - ay - t * dy); }

static D hash(D a, D b) { return fract(sin(a * 12.9898 + b * 78.233) * 43758.5453); }

// Tones: 1 accent, 2 accent2, 3 accent3, 4 text, 5 dim. Tone 0 is empty.
#define SDF(n) static D n(V p)
#define SKIN(n) static void n(V q, V k __attribute__((unused)), D *l, int *m)
#define OVER(n) static void n(D x, D y, D *l, int *m)
#define SET(a, b) do { *l = (a); *m = (b); } while (0)

// ---- space
SDF(saturn) { D r = hy(p.x, p.z); return min2(sph(p, 0, 0, 0, .64), max2(fabs(p.y) - .015, max2(r - 1.44, .88 - r))); }
SKIN(saturn_s) {
    D r = hy(q.x, q.z);
    if (r > .8) { D g = r > 1.17 && r < 1.22 ? 0 : .5 + .5 * sin(r * 34); SET(*l * .5 + .22 + .38 * g, 2); if (r > 1.17 && r < 1.22) *l = 0; }
    else *l *= .78 + .22 * sin(q.y * 17 + .5 * sin(q.x * 3));
}
static const D crater[][4] = {{-.55, .35, .6, .17}, {-.2, -.25, .85, .21}, {-.65, -.3, .55, .13}, {-.3, .65, .55, .13}, {-.05, .18, .95, .11}, {-.5, .02, .75, .1}, {-.35, -.65, .5, .14}, {.1, -.55, .8, .1}, {.12, .55, .8, .09}, {-.85, .05, .35, .1}};
SDF(moon) { D d = sph(p, 0, 0, 0, .9); for (int i = 0; i < 10; i++) { V c = mul(norm(v(crater[i][0], crater[i][1], crater[i][2])), .95); d = max2(d, -(len(sub(p, c)) - crater[i][3])); } return d; }
OVER(hole_o) {
    D r = hy(x, y), q = hy(x, y / .19), side = x < 0 ? 1.08 : .68, d = q > .56 && q < 1.03 ? cl(1.2 - (q - .56) * 1.75, 0, 1) * (.78 + .22 * sin(q * 38)) * side : 0;
    D ring = exp(-sq((r - .60) / .055)) * (x < 0 ? 1.05 : .8) + exp(-sq((r - .78) / .11)) * .32;
    if (y < .02 && d > 0) SET(d, 1); else if (r > .52 && ring > .05) SET(min2(ring, 1), 2);
}
OVER(galaxy_o) {
    D u = x * cos(.4) + y * sin(.4), w = (-x * sin(.4) + y * cos(.4)) / .5, r = hy(u, w), a = atan2(w, u), arm = .5 + .5 * cos(2 * (a - 2.9 * log(r + .1)));
    D n = .8 + .35 * sin(u * 31 + 5 * sin(w * 17)) * sin(w * 29), b = exp(-sq(r / .17)) * 1.2 + pow(arm, 2.6) * exp(-r * 1.25) * 1.3 * n * (r < 1.35);
    if (b > .07) SET(min2(b, 1), r < .28 ? 4 : r < .62 ? 2 : r < .95 ? 1 : 3);
}
SDF(earth) { return sph(p, 0, 0, 0, .88); }
SKIN(earth_s) {
    D n = sin(q.x * 3.1 + 2 * sin(q.y * 2.3 + 1)) + sin(q.y * 4.3 + 1.7 * sin(q.z * 3 + q.x * 2)) * .8 + .35 * sin(q.x * 11 + q.y * 9) * sin(q.z * 10), c = sin(q.y * 8 + 2.2 * sin(q.x * 3 + q.z)) + .6 * sin(q.x * 9 + q.y * 5);
    if (c > 1.12) SET(*l * 1.35 + .05, 4); else if (n > .42) SET(*l * 1.15 + .02, 1); else SET(*l * .5, 3);
}
SDF(ufo) { return min2(sm(ell(p, 0, .32, 0, 1.30, .17, 1.30), ell(p, 0, .22, 0, .72, .2, .72), .1), ell(p, 0, .48, 0, .50, .42, .50)); }
SKIN(ufo_s) { D r = hy(q.x, q.z), a = atan2(q.x, q.z); if (q.y > .52 && r < .52) SET(*l * .7 + .06, 3); else if (r > .98 && r < 1.22 && q.y > .25 && sin(a * 12) > .25) SET(1, 2); else *l = *l * .8 + .05; }
OVER(ufo_o) { D d = .08 - y; if (*m || d < 0 || fabs(x - .02) > .2 + d * .36) return; SET(cl((.62 - .42 * d) * (.75 + .3 * sin(y * 27)), .08, 1), 2); }
SDF(rocket) {
    D r = hy(p.x, p.z), prof = .30 * sqrt(max2(0, 1 - sq(p.y / (p.y > 0 ? .95 : 1.5)))), b = max2(r - prof, -.52 - p.y) * .7;
    for (int k = 0; k < 3; k++) { V q = ry(p, k * 2.0944 + .5); b = min2(b, .8 * max2(fabs(q.z) - .03, max2(max2(q.x - .56, -q.x), max2(q.y + .18 + .9 * (q.x - .2), -(q.y + .72 - .35 * (.56 - q.x)))))); }
    return b;
}
SKIN(rocket_s) { D w = hy(q.x, q.y - .3); if (q.z > 0 && w < .115) SET(1, 4); else if (q.z > 0 && w < .165) *l = .05; else if (q.y > .6 || hy(q.x, q.z) > .31) *m = 2; else if (fabs(q.y + .12) < .025) *l *= .2; }
OVER(rocket_o) { V q = rz(v(x, y - .12, 0), -.5); D d = -.54 - q.y; if (!*m && d > 0 && fabs(q.x) < .2 * (1 - d / .66) * (1 + .3 * sin(d * 30))) SET(cl(1.15 - d * 1.2, .2, 1), d < .22 ? 4 : 2); }
SDF(astro) {
    V a = ax(p); D d = min2(sph(p, 0, .24, 0, .62), min2(cap(a, v(.62, .22, 0), v(.70, .22, 0), .17, .17), cap(a, v(.42, .7, -.05), v(.5, .93, -.05), .03, .045)));
    d = sm(d, ell(p, 0, -.80, -.02, .88, .42, .5), .05); d = max2(d, -ell(p, 0, .24, .30, .45, .37, .37));
    return min2(d, min2(ell(p, 0, .24, .26, .42, .34, .33), box(p, 0, -.68, .45, .25, .13, .08, .03)));
}
SKIN(astro_s) {
    if (ell(q, 0, .24, .26, .42, .34, .33) < .012) { D g = fabs(q.x + .19 + .4 * (q.y - .3)); int s = sin(q.x * 41 + 3) * sin(q.y * 37 + 1) > .92; SET(g < .05 && q.y > .1 && q.y < .46 ? 1 : s ? .95 : .03 + .3 * cl(.12 - q.y, 0, 1), 2); }
    else if (q.z > .47 && q.y < -.5) { *m = 3; if (fabs(fract(q.x * 7) - .5) < .22 && fabs(q.y + .66) < .045) SET(1, 2); }
}

// ---- sky and land
OVER(sunset_o) {
    D r = hy(x, y - .2), d = -(y + .24);
    if (d < 0) { if (r < .76 && !(fabs(y - .33) < .022 || fabs(y - .16) < .036 || fabs(y + .02) < .05 || fabs(y + .19) < .055)) SET(cl(.42 + .62 * (y + .28), 0, 1), y > .33 ? 4 : y > .02 ? 2 : 1); return; }
    D w = sin(x * 7 / (d + .3) + 2.4 * sin(d * 27)) + sin(d * 58 + 1.5 * sin(x * 3)), g = exp(-sq(x / (.4 + d * .75)));
    if (w > .1 && g > .08) SET(cl(.18 + .75 * g * (w > .8) + .25 * g, 0, 1), g > .72 ? 2 : g > .4 ? 1 : 3); else if (d < .035) SET(.5, 3);
}
static D land(D x, D z) { static const D k[][4] = {{-.12, -.12, 1.42, 1.75}, {.52, .14, .92, 1.7}, {-.62, .26, .74, 1.7}, {.42, -.50, .95, 1.6}, {-.60, -.48, .80, 1.6}}; D h = .08; for (int i = 0; i < 5; i++) { D dx = x - k[i][0], dz = z - k[i][1], a = atan2(dz, dx), r = hy(dx, dz); h = max2(h, k[i][2] - r * k[i][3] * (1 + .16 * sin(a * 5 + i * 2) + .09 * sin(a * 11 + r * 7))); } return h - .62 + .02 * sin(x * 23 + z * 9) * sin(z * 27); }
SDF(mountain) { return max2((p.y - land(p.x, p.z)) * .42, max2(max2(fabs(p.x), fabs(p.z)) - .80, -.80 - p.y)); }
SKIN(mountain_s) { if (max2(fabs(q.x), fabs(q.z)) > .785 && k.y < .4) { SET(*l * (fabs(fract(q.y * 7 + .4 * sin(q.x * 5 + q.z * 4)) - .5) < .16 ? .4 : .8), 3); return; } if (q.y > .12 + .10 * sin(q.x * 19 + q.z * 13)) SET(*l * 1.25 + .06, 4); else if (q.y < -.50) SET(*l * (.6 + .6 * hash(floor(q.x * 13), floor(q.z * 13))), 1); else *m = 3; }
SDF(storm) {
    static const D c[][6] = {{-.5, .42, 0, .42, .30, .35}, {-.12, .62, 0, .42, .34, .4}, {.35, .52, .05, .42, .32, .38}, {.70, .36, 0, .32, .22, .3}, {0, .34, .12, .85, .2, .35}, {-.78, .32, 0, .26, .18, .25}, {.1, .45, .3, .3, .2, .2}, {-.35, .4, .3, .26, .18, .2}};
    D d = 9; for (int i = 0; i < 8; i++) d = sm(d, ell(p, c[i][0], c[i][1], c[i][2], c[i][3], c[i][4], c[i][5]), .03); return d + .02 * bump(p, 15);
}
SKIN(storm_s) { if (q.y < .26) SET(*l * .8 + .05, 3); }
OVER(storm_o) {
    static const D b[][2] = {{.12, .24}, {-.2, -.24}, {.03, -.22}, {-.22, -.96}, {.34, -.06}, {.11, -.08}, {.36, .24}}; int in = 0;
    for (int i = 0, j = 6; i < 7; j = i++) if ((b[i][1] > y) != (b[j][1] > y) && x < (b[j][0] - b[i][0]) * (y - b[i][1]) / (b[j][1] - b[i][1]) + b[i][0]) in ^= 1;
    if (in && y < .2) { SET(1, y > -.3 ? 2 : 4); return; }
    D u = x + y * .3, n = floor(u * 5.2); if (!*m && y < .1 && fabs(x) < .92 && fabs(fract(u * 5.2) - .5) < .10 && fract(y * 2.3 + n * .37) < .4) SET(.6, 5);
}
SDF(tree) {
    D f = min2(min2(ell(p, -.42, .42, 0, .46, .25, .4), ell(p, .12, .70, 0, .5, .27, .42)), min2(ell(p, .60, .30, .05, .42, .21, .36), ell(p, -.05, .40, .1, .34, .2, .3))) * .8 + .035 * bump(p, 14);
    D t = min2(cap(p, v(.12, -.62, 0), v(-.12, -.25, .02), .13, .095), min2(cap(p, v(-.12, -.25, .02), v(.14, .1, 0), .095, .07), min2(cap(p, v(.14, .1, 0), v(.1, .6, 0), .07, .04), min2(cap(p, v(-.05, -.15, 0), v(-.42, .3, 0), .06, .035), cap(p, v(.12, .02, 0), v(.55, .2, 0), .055, .03)))));
    D pot = min2(box(p, 0, -.80, 0, .62, .11, .36, .04), min2(box(p, 0, -.70, 0, .67, .03, .40, .02), min2(box(p, -.42, -.95, .1, .08, .05, .2, 0), box(p, .42, -.95, .1, .08, .05, .2, 0)))); return min2(f, min2(t, pot));
}
SKIN(tree_s) { if (q.y < -.66) *m = 3; else if (hy(q.x - (q.y < -.25 ? .1 - (q.y + .62) * .6 : 0), q.z) < .16 && q.y < .14) SET(*l * .9 + .05 * sin(q.y * 50), 2); }
SDF(cactus) {
    D a = atan2(p.z, p.x), d = cap(p, v(0, -.5, 0), v(0, .60, 0), .25, .24) - .025 * cos(a * 10), r = hy(p.x, p.z);
    d = min2(d, min2(cap(p, v(-.2, -.1, 0), v(-.56, -.02, 0), .115, .115), cap(p, v(-.56, -.02, 0), v(-.58, .4, 0), .125, .11) - .012 * cos(atan2(p.z, p.x + .57) * 7)));
    d = min2(d, min2(cap(p, v(.2, .08, 0), v(.52, .14, 0), .105, .105), cap(p, v(.52, .14, 0), v(.54, .54, 0), .115, .1) - .012 * cos(atan2(p.z, p.x - .53) * 7)));
    d = min2(d, .9 * max2(max2(r - (.36 + .16 * (p.y + .95)), -.95 - p.y), p.y + .52)); d = min2(d, max2(fabs(p.y + .52) - .05, r - .48));
    D fa = atan2(p.z, p.x); return min2(d * .9, ell(p, 0, .88, 0, .15 + .05 * cos(fa * 5), .09, .15 + .05 * cos(fa * 5)) * .7);
}
SKIN(cactus_s) { if (q.y > .82) SET(*l * 1.3 + .2, 4); else if (q.y < -.46) *m = 2; else *l *= .72 + .28 * cos(atan2(q.z, q.x) * 10); }
SDF(torii) {
    V a = ax(p); D cur = .10 * p.x * p.x, d = cap(a, v(.62, -.92, 0), v(.54, .62, 0), .085, .075);
    d = min2(d, box(v(p.x, p.y - cur, p.z), 0, .72, 0, 1.02, .07, .14, .02)); d = min2(d, box(v(p.x, p.y - cur, p.z), 0, .60, 0, .92, .045, .10, .01)); d = min2(d, box(p, 0, .26, 0, .78, .05, .07, .01));
    return min2(d, min2(box(p, 0, .43, 0, .07, .13, .05, 0), cyl(sub(a, v(.62, 0, 0)), .13, -.97, -.84)));
}
SKIN(torii_s) { *m = q.y > .66 ? 3 : 2; *l = *l * 1.05 + .06; }
OVER(torii_o) { if (*m) return; if (hy(x, y + .22) < .40 && y > -.55) SET(.30 + .45 * (y + .6), 1); if (y < -.60 && y > -.95) { D w = sin(x * 9 / (.3 - y - .6 + .4) + 9 * y) + sin(y * 60); if (w > .7 && fabs(x) < 1.0) SET(.45, 3); } }
SDF(lighthouse) {
    D r = hy(p.x, p.z), d = max2(r - (.26 - .10 * (p.y + .6)), max2(-.62 - p.y, p.y - .38)) * .9; d = min2(d, cyl(p, .24, .38, .44)); d = min2(d, cyl(p, .12, .44, .66)); d = min2(d, max2(r - (.92 - p.y) * .75, max2(.66 - p.y, p.y - .92)) * .7);
    d = min2(d, box(p, .42, -.52, .05, .20, .14, .16, .01)); D ro = max2(fabs(p.x - .42) * .8 + p.y + .20, fabs(p.z - .05) - .19) * .7; d = min2(d, max2(ro, -.40 - p.y));
    return min2(d, ell(p, .05, -.86, 0, .92, .28, .6) + .04 * bump(p, 9));
}
SKIN(lighthouse_s) { D r = hy(q.x, q.z); if (q.y > .44 && q.y < .66 && r < .13) SET(1, 4); else if (q.y > .6 || (q.x > .2 && q.y > -.42 && q.y < -.1 && r > .27)) *m = 3; else if (r < .30 && q.y > -.6 && q.y < .4) *m = fract((q.y + .62) * 2) < .5 ? 2 : 4; else if (q.y < -.55 && r > .3 && q.y < -.66) SET(*l * .6, 5); }
OVER(lighthouse_o) { if (*m) return; D d = x > 0 ? x - .1 : -x - .1, s = x > 0 ? .10 : .16; if (d > 0 && fabs(y - .55 - d * s * .5) < .03 + d * .14) SET(cl(.62 - d * .5, .05, 1), 4); if (y < -.84 && y > -.99 && sin(x * 13 + y * 50) > .2) SET(.45, 3); }
OVER(fire_o) {
    D fy = y + .62, w = .46 * pow(cl(1 - fy / 1.5, 0, 1), .75) * (1 - exp(-(fy + .1) * 7)), c = .10 * sin(fy * 5 + 1) * fy, e = fabs(x - c) + .09 * sin(fy * 12 + x * 9) * fy + .05 * sin(fy * 23 - x * 15);
    if (fy > -.02 && e < w) { D k = 1 - e / w, h = k * 1.5 - fy * .32; SET(cl(.40 + h * .7, .2, 1), h > .72 ? 4 : h > .22 ? 2 : 1); }
    if (!*m && fy > .5 && sin(x * 23 + 7 * sin(y * 6)) * sin(y * 19 + x * 5) > .93 && fabs(x) < .6) SET(.7, 2);
}
SDF(fire) { D d = 9; for (int k = 0; k < 3; k++) { V q = ry(p, k * 1.05 + .3); d = min2(d, cap(q, v(-.62, -.86, 0), v(.50, -.60, 0), .085, .075)); } return min2(d, min2(sph(p, -.75, -.88, .2, .11), min2(sph(p, .72, -.88, .25, .12), min2(sph(p, .05, -.90, .62, .11), sph(p, -.4, -.9, .55, .1))))); }
SKIN(fire_s) { *m = hy(q.x, q.z) > .56 && q.y < -.76 ? 5 : 3; *l = *l * .8 + .1; }

// ---- beings
SDF(skull) { p = ax(p); D d = ell(p, 0, .24, -.05, .80, .68, .72); d = sm(d, ell(p, .42, -.16, .3, .26, .2, .3), .1); d = sm(d, box(p, 0, -.62, .15, .36, .24, .32, .1), .14); d = max2(d, -ell(p, .33, .07, .62, .20, .185, .30)); return max2(d, -cap(p, v(0, -.10, .75), v(.05, -.24, .75), .03, .07)); }
SKIN(skull_s) { D a = fabs(q.x); if (sq((a - .33) / .2) + sq((q.y - .07) / .185) < .9 && q.z > 0) *l *= .10; if (a < .09 && q.y < -.06 && q.y > -.31 && q.z > .3) *l *= .15; if (q.y < -.55 && q.z > .1 && (fabs(fract(q.x / .15 + .5) - .5) < .12 || fabs(q.y + .69) < .028)) *l = 0; if (q.y > .3 && fabs(q.x - .28 - .06 * sin(q.y * 22)) < .012) *l *= .2; }
SDF(ghost) {
    D a = atan2(p.z, p.x), w = .62 + .05 * sin(a * 7) * cl(-p.y * 1.4, 0, 1), r = hy(p.x, p.z), b = max2(r - w, max2(p.y - .25, -.84 + .1 * sin(a * 7 + 1) - p.y)) * .8;
    b = sm(b, sph(p, 0, .27, 0, .62), .04); return sm(b, min2(cap(p, v(-.55, -.12, .2), v(-.90, .14, .3), .13, .1), cap(p, v(.55, -.12, .2), v(.90, .14, .3), .13, .1)), .06);
}
SKIN(ghost_s) { D a = fabs(q.x); if (q.z < 0) return; if (hy((a - .2) / .1, (q.y - .3) / .15) < 1) SET(hy(a - .17, q.y - .36) < .035 ? 1 : 0, 4); else if (hy(q.x / .09, (q.y + .02) / .11) < 1) *l = 0; else if (hy((a - .38) / .09, (q.y - .10) / .05) < 1) SET(.7, 2); }
SDF(cat) { V a = ax(p); D h = ell(p, 0, -.2, 0, .84, .64, .6), e = cap(a, v(.5, .12, .05), v(.72, .82, 0), .26, .02); e = max2(e, -cap(a, v(.5, .2, .34), v(.67, .68, .19), .17, .01)); h = sm(h, e, .06); return sm(h, ell(a, .13, -.47, .46, .19, .14, .16), .05); }
SKIN(cat_s) {
    D a = fabs(q.x), e = sq((a - .35) / .2) + sq((q.y + .1 - .25 * (a - .35)) / .16); if (q.z < 0) { *l *= .6; return; }
    if (e < 1) { SET(fabs(a - .35) < .05 && e < .8 ? 0 : hy(a - .29, q.y + .04) < .04 ? 1 : .85, fabs(a - .29) < .04 ? 4 : 2); return; } if (e < 1.5) { *l = .02; return; }
    if (a < .09 + .6 * (q.y + .36) && fabs(q.y + .36) < .07) SET(1, 2); else if (fabs(q.y + .55 - .3 * fabs(a - .13)) < .022 && a < .27) *l = 0; else if (q.y > .12 && a < .32 && fabs(fract(q.x * 5 + .5) - .5) < .12) *l *= .2; else *l = *l * .62 + .02;
}
OVER(cat_o) { D a = fabs(x); for (int i = -1; i < 2; i++) if (seg(a, y, .42, -.42 + i * .05, 1.03, -.36 + i * .17) < .012) SET(.9, 4); }
SDF(jelly) { D a = atan2(p.z, p.x); return .9 * max2(ell(p, 0, .32, 0, .80, .62, .80) - .012 * cos(a * 18), max2(.24 + .05 * cos(a * 9) - p.y, -ell(p, 0, .2, 0, .70, .5, .70))); }
SKIN(jelly_s) { D a = atan2(q.z, q.x); *l *= .70 + .30 * cos(a * 9); if (k.z < -.1) *l *= .4; if (q.y < .32) *m = 2; }
OVER(jelly_o) {
    static const D t[][5] = {{-.58, .022, .95, 0, 3}, {-.38, .05, 1.1, 1, 2}, {-.2, .022, 1.2, 2.3, 3}, {-.05, .065, 1.0, .6, 2}, {.13, .022, 1.25, 3.6, 3}, {.3, .05, 1.1, 4.2, 2}, {.55, .022, .9, 5.2, 3}}; D d = .27 - y; if (*m || d < 0) return;
    for (int i = 0; i < 7; i++) { D c = t[i][0] * (1 - .12 * d) + .07 * sin(d * 7 + t[i][3]) * cl(d * 2, 0, 1); if (d < t[i][2] && fabs(x - c) < t[i][1] * (1.15 - d * .5 / t[i][2]) + .006 * sin(d * 40)) SET(.9 - .6 * d / t[i][2], (int)t[i][4]); }
}
SDF(whale) {
    D d = ell(p, -.18, -.12, 0, .82, .48, .50); d = sm(d, cap(p, v(.35, -.1, 0), v(.86, .26, 0), .26, .07), .2); V q = ax(v(p.z, p.y, p.x)); D fl = ell(rz(v(p.x - .92, p.y - .38, 0), .5), 0, 0, 0, .09, .18, 9); (void)fl;
    d = sm(d, ell(rx(v(p.x - .92, p.y - .36, q.x - .22), .25), 0, 0, 0, .15, .05, .27), .05); return sm(d, ell(rz(rx(v(p.x + .15, p.y + .42, fabs(p.z) - .42), .5), .5), 0, 0, 0, .28, .05, .15), .04);
}
SKIN(whale_s) { if (hy(q.x + .62, q.y + .06) < .045 && q.z > 0) { SET(0, 4); return; } if (hy(q.x + .62, q.y + .06) < .085 && q.z > 0) { SET(1, 4); return; } if (q.y < -.20 - .10 * q.x) { SET(*l * .5 + .42 * (sin(q.y * 62) > -.2) + .05, 4); } else if (fabs(q.y + .19 + .10 * q.x) < .025 && q.x < .1) *l = 0; }
OVER(whale_o) { if (*m) return; D d = y - .37, a = fabs(x + .22); if (d > 0 && d < .5 && fabs(a - .30 * sqrt(d) * (1 - .1 * d)) < .035 + .02 * sin(y * 40)) SET(.8, 3); if (d > .1 && d < .55 && a < .02) SET(.6, 3); if (y < -.70 && y > -.95 && sin(x * 10 + 4 * sin(y * 30)) + sin(y * 52) > .7) SET(.45, 3); }
SDF(mush) { D d = max2(ell(p, 0, 0, 0, 1.02, .86, 1.02), .02 - p.y) - .03, s = sm(cap(p, v(0, .05, 0), v(0, -.7, 0), .23, .29), ell(p, 0, -.84, 0, .42, .12, .42), .1); return min2(d, min2(s, max2(hy(p.x, p.z) - .33 + .3 * (p.y + .28), fabs(p.y + .28) - .03))); }
SKIN(mush_s) {
    static const D s[][4] = {{.05, .55, .75, .27}, {-.62, .33, .55, .23}, {.68, .33, .55, .22}, {-.38, .85, .35, .19}, {.42, .86, .3, .17}, {.2, .12, .97, .12}, {-.3, .12, .95, .12}, {-.95, .12, .2, .14}, {.95, .15, .1, .12}};
    if (q.y > .045) { V u = norm(v(q.x / 1.02, q.y / .86, q.z / 1.02)); for (int i = 0; i < 9; i++) if (len(sub(u, norm(v(s[i][0], s[i][1], s[i][2])))) < s[i][3]) { SET(*l * .9 + .35, 4); return; } *l = *l * .55 + .02; *m = 1; } else { *m = 3; if (hy(q.x, q.z) > .36) *l = *l * .6 + .16 * (sin(atan2(q.z, q.x) * 44) > 0); }
}
SDF(eye) { return min2(sph(p, 0, 0, 0, .82), ell(p, 0, 0, .56, .36, .36, .32)); }
SKIN(eye_s) {
    D r = hy(q.x, q.y), a = atan2(q.y, q.x); if (q.z < 0) { *m = 2; return; }
    if (hy(q.x + .16, q.y - .17) < .075) { SET(1, 4); return; } if (r < .155) { SET(.02, 1); return; }
    if (r < .38) { SET(r > .345 ? .10 : cl(*l * (.75 + .45 * sin(a * 22 + 3 * sin(a * 5))) + .25 * (r < .22), .08, 1), r < .23 ? 2 : 1); return; }
    D w = a * 2.6 + .5 * sin(r * 13 + a * 3), h = fabs(fract(w) - .5), t = fabs(fract(w * 2 + r * 2.4) - .5); if (h < .045 * (r - .30) * 4 || (r > .55 && t < .07)) SET(*l * .8 + .05, 2); else SET(*l * 1.08, 4);
}

// ---- things
SDF(donut) { D a = atan2(p.z, p.x), r = sqrt(sq(hy(p.x, p.z) - .68) + p.y * p.y); return min2(r - .33, max2(r - .365, .02 + .09 * sin(a * 7) - p.y)) * .9; }
SKIN(donut_s) { D a = atan2(q.z, q.x), r = hy(q.x, q.z), b = sqrt(sq(r - .68) + q.y * q.y); if (b < .348) { *m = 3; *l = *l * .75; return; } D u = a * 6.2, w = r * 9; D i = floor(u), j = floor(w), h = fract(sin(i * 12.9 + j * 78.2) * 43758.5); if (q.y > .12 && h > .42 && hy(fract(u) - .5 + (fract(w) - .5) * (h - .7) * 2, (fract(w) - .5) * .5) < .19) SET(1, h > .8 ? 4 : 2); else *l *= .82; }
SDF(cube) { D d = box(p, 0, 0, 0, .64, .64, .64, .05), g = 9; for (int i = -1; i < 2; i += 2) { D c = i * .213; g = min2(g, min2(fabs(p.x - c), min2(fabs(p.y - c), fabs(p.z - c)))); } return max2(d, -max2(g - .022, -d - .05)); }
SKIN(cube_s) { D a = fabs(q.x), b = fabs(q.y), c = fabs(q.z), g = 9; static const int t[3][9] = {{1, 2, 1, 3, 1, 4, 1, 1, 2}, {3, 3, 4, 1, 3, 3, 2, 3, 3}, {2, 4, 2, 2, 2, 1, 3, 2, 2}}; int f = a > b && a > c ? 0 : b > c ? 1 : 2; D u = f == 0 ? q.z : q.x, w = f == 1 ? q.z : q.y; for (int i = -1; i < 2; i += 2) g = min2(g, min2(fabs(u - i * .213), fabs(w - i * .213))); *m = t[f][(int)cl(u / .427 + 1.5, 0, 2) + 3 * (int)cl(w / .427 + 1.5, 0, 2)]; if (g < .035) *l = 0; else *l = *l * .95 + .06; }
SDF(tape) { D d = max2(box(p, 0, 0, 0, 1.2, .76, .13, .06), -min2(hy(p.x + .48, p.y - .1), hy(p.x - .48, p.y - .1)) + .13); return min2(d, box(p, 0, -.66, .05, .72, .13, .12, .02)); }
SKIN(tape_s) {
    D r = min2(hy(q.x + .48, q.y - .1), hy(q.x - .48, q.y - .1)), a = q.x < 0 ? atan2(q.y - .1, q.x + .48) : atan2(q.y - .1, q.x - .48); if (q.z < .05) { *m = 3; return; }
    if (fabs(q.x) < .84 && fabs(q.y - .1) < .25) { if (r < .235) SET(r < .17 && sin(a * 6) > .2 ? .1 : 1, 4); else SET(q.x < -.05 && r < .42 ? .5 : .06, 2); }
    else if (fabs(q.x) < 1.04 && q.y > -.36 && q.y < .60) SET(q.y > .41 && fabs(q.y - .49) < .035 && q.x < .55 ? .15 : q.y < -.17 && fabs(q.y + .25) < .035 ? .3 : *l * .8 + .1, 1); else { *m = 3; *l = *l * .5 + .03; }
}
SDF(coffee) { D r = hy(p.x, p.z), y = p.y, c = max2(r - (.52 + .10 * (y + .4)), max2(-.82 - y, y - .12)); c = max2(c, -max2(r - .5, .02 - y)); D h = max2(sqrt(sq(hy(p.x - .6, y + .33) - .24) + p.z * p.z) - .07, .5 - r), s = max2(r - .86 + .1 * (y + .86), fabs(y + .87) - .03); return min2(min2(c * .9, h), s); }
SKIN(coffee_s) { D r = hy(q.x, q.z); if (r < .50 && q.y > -.05 && q.y < .06) SET(.14 + .5 * (sin(r * 30 + atan2(q.z, q.x) * 2) > .5), 2); else if (q.y < -.82) *m = 3; else if (fabs(q.y + .32) < .07 && r < .62 && q.x < .5) SET(*l * 1.05, 2); }
OVER(coffee_o) { if (*m) return; for (int i = 0; i < 3; i++) { D c = -.27 + i * .27 + .08 * sin(y * 8 + i * 1.7), t = cl((y - .2) * 3, 0, 1) * cl((1 - y) * 1.8, 0, 1), e = exp(-sq((x - c) / .035)) * t * .9; if (e > .08) SET(max2(*l, e), 5); } }
static V gem[25]; static D gemd[25]; static int gems;
SDF(diamond) { D d = -9; for (int i = 0; i < gems; i++) d = max2(d, dot(p, gem[i]) - gemd[i]); return d; }
SKIN(diamond_s) { D a = -9, b = -9; int i = 0; for (int j = 0; j < gems; j++) { D e = dot(q, gem[j]) - gemd[j]; if (e > a) b = a, a = e, i = j; else if (e > b) b = e; } if (a - b < .02) { SET(1, 4); return; } *l = cl(*l * .6 + .34 * (((i * 37) % 7) / 7.), 0, .8); *m = i % 3 == 0 ? 3 : i % 3 == 1 ? 1 : 3; }
SDF(heart) {
    D k = .98; V q = ax(mul(p, 1 / k)); D y = q.y - .62 * q.x * sqrt(max2(1.25 - q.x, .01)) + .10, d = (sqrt(q.x * q.x * .95 + y * y * 1.05 + q.z * q.z * 2.1) - .80) * .6;
    return d;
}
SKIN(heart_s) { *m = 2; if (hy((q.x + .38) / 1.3, q.y - .32) < .09 && q.z > 0) SET(1, 4); if (fabs(q.x - .05 - .10 * (fabs(fract(q.y * 2.2) - .5) * 4 - 1)) < .025 && q.z > 0) *l = .03; }
SDF(glass) { D r = hy(p.x, p.z), y = fabs(p.y), b = max2(fabs(r - (.07 + .46 * pow(cl(y / .68, 0, 1), 1.15))) - .025, y - .72) * .7; V a = ax(p); return min2(b, min2(max2(fabs(y - .80) - .07, r - .66), min2(cap(a, v(.56, -.75, .1), v(.56, .75, .1), .035, .035), 9))); }
SKIN(glass_s) { D y = fabs(q.y); if (y > .71) { *m = 2; if (fabs(y - .80) < .012) *l *= .3; } else if (fabs(q.x) > .54) *m = 2; else { *m = 3; *l *= .4; } }
OVER(glass_o) { D w = .07 + .46 * pow(cl(fabs(y) / .68, 0, 1), 1.15) - .055; if (fabs(x) < w && ((y > 0 && y < .38 + .05 * cos(x * 7)) || (y > -.70 && y < -.28 - .75 * fabs(x)))) SET(cl(.80 - .55 * x + .16 * sin(x * 43) * sin(y * 47), .2, 1), 1); else if (fabs(x) < .02 && y < .1 && y > -.4) SET(1, 1); }
SDF(crt) { D d = box(p, 0, .24, -.05, .88, .66, .42, .10); d = max2(d, -box(p, -.10, .26, .40, .60, .46, .10, .10)); d = min2(d, ell(p, -.10, .26, .10, .66, .52, .24)); d = min2(d, box(p, 0, -.50, -.05, .40, .10, .3, .03)); return min2(d, box(rx(v(p.x, p.y + .80, p.z - .25), .35), 0, 0, 0, .96, .06, .26, .03)); }
SKIN(crt_s) {
    if (fabs(q.x + .10) < .58 && fabs(q.y - .26) < .44 && q.z > .1) { D r = q.y * 9.2, i = floor(r), e = fract(sin(i * 17.3) * 91.7), u = q.x + .62; int on = fract(r) > .35 && u > .06 + .1 * (e > .5) && u < .2 + e * .75; SET(on ? 1 : .07, i == -1 ? 4 : e > .6 ? 2 : 1); return; }
    if (q.y < -.62) { *m = 3; if (k.y > .3 && (fabs(fract(q.x * 7) - .5) > .36 || fabs(fract((q.z) * 9) - .5) > .36)) *l *= .15; return; } *m = 3; if (q.x > .58 && q.z > .3) { if (hy(q.x - .70, q.y - .02) < .05) SET(1, 2); else if (q.y > .2 && fabs(fract(q.y * 9) - .5) < .2 && q.x < .79) *l *= .15; }
}
SDF(gameboy) { D d = box(p, 0, 0, 0, .62, .96, .13, .08); d = min2(d, min2(box(p, -.32, -.30, .13, .17, .055, .05, .01), box(p, -.32, -.30, .13, .055, .17, .05, .01))); return min2(d, min2(disc(p, .20, -.36, .13, .085, .05), disc(p, .43, -.26, .13, .085, .05))); }
SKIN(gameboy_s) {
    if (q.z < .1) { *m = 3; return; } if (q.z > .145) { *m = q.x < 0 ? 4 : 2; return; } D X = q.x, Y = q.y; *m = 3;
    if (fabs(X) < .52 && Y > .10 && Y < .86) { if (fabs(X) < .38 && Y > .19 && Y < .77) { D u = X * 13, w = (Y - .48) * 13; static const char *s[] = {"..#...#..", "...#.#...", "..#####..", ".##.#.##.", "#########", "#.#####.#", "#.#...#.#", "...#.#..."}; int i = (int)floor(4 - w), j = (int)floor(u + 4.5); SET(i >= 0 && i < 8 && j >= 0 && j < 9 && s[i][j] == '#' ? 1 : .13, 1); } else *l = *l * .25; }
    else if (Y < -.55 && X > .12 && fabs(fract((X + Y * .5) * 8) - .5) < .17) *l = .05; else if (fabs(Y + .62) < .03 && (fabs(X + .16) < .08 || fabs(X + .38) < .08)) *l = .1;
}
SDF(floppy) { D d = box(p, 0, 0, 0, .84, .84, .06, .04); d = max2(d, p.x + p.y - 1.52); return min2(d, box(p, .02, .58, .05, .46, .25, .05, .01)); }
SKIN(floppy_s) { if (q.z < .03) { *m = 3; return; } if (fabs(q.x - .02) < .455 && q.y > .33 && q.y < .83) { if (fabs(q.x - .22) < .09 && fabs(q.y - .57) < .17) SET(.03, 4); else SET(*l * .9 + .1, 4); return; } if (fabs(q.x) < .62 && q.y < .10) { SET(q.y > -.02 ? .95 : fabs(fract(q.y * 5.5) - .5) < .13 && fabs(q.x) < .5 ? .12 : *l * .75 + .12, q.y > -.02 ? 2 : 1); return; } *m = 3; *l *= .5; }
SDF(bulb) { D d = sm(sph(p, 0, .30, 0, .58), cap(p, v(0, -.1, 0), v(0, -.42, 0), .30, .22), .22), r = hy(p.x, p.z); return min2(d, min2(max2(r - .235 - .025 * sin(p.y * 48 + atan2(p.z, p.x)), max2(-.80 - p.y, p.y + .42)) * .7, ell(p, 0, -.82, 0, .16, .11, .16))); }
SKIN(bulb_s) { if (q.y < -.40) { *m = 3; return; } *m = 2; *l = *l * .32 + .05; }
OVER(bulb_o) { if (*m == 2) { D f = min2(fabs(y - .30 - .09 * sin(x * 28)) + (fabs(x) > .24) * 9, min2(seg(x, y, -.24, .30, -.09, -.38), seg(x, y, .24, .30, .09, -.38))); if (f < .03) SET(1, 4); else *l += .55 * exp(-sq(hy(x, y - .3) / .30)); } else if (!*m) { D a = atan2(y - .3, x), r = hy(x, y - .3); if (r > .70 && r < .90 && y > -.2 && fabs(fract(a * 12 / (2 * M_PI)) - .5) < .11) SET(.8, 4); } }
SDF(bomb) { D d = sph(p, -.10, -.22, 0, .68); V q = rz(sub(p, v(-.10, -.22, 0)), .62); d = min2(d, cyl(q, .20, .60, .80)); D t = cl((p.x - .34) / .4, 0, 1); (void)t; return min2(d, min2(cap(p, v(.36, .42, 0), v(.48, .62, 0), .035, .035), cap(p, v(.48, .62, 0), v(.70, .66, 0), .035, .035))); }
SKIN(bomb_s) { if (q.y > .40 && q.x > .3) *m = 4; else if (dot(sub(q, v(-.1, -.22, 0)), v(.58, .81, 0)) > .59) *m = 3; else { *l = *l * .55; if (hy(q.x + .38, q.y - .10) < .11 && q.z > 0) SET(1, 4); } }
OVER(bomb_o) { D a = atan2(y - .68, x - .78), r = hy(x - .78, y - .68), s = .09 + .15 * pow(fabs(cos(a * 4)), 6); if (r < s) SET(1, r < .08 ? 4 : 2); }
SDF(sword) { D w = .115 * cl((p.y - (-.98)) * 7, 0, 1), d = max2(fabs(p.x) + fabs(p.z) * 2.2 - w, max2(p.y - .42, -.98 - p.y)) * .4; d = min2(d, box(p, 0, .46, 0, .36, .05, .07, .02)); d = min2(d, min2(sph(p, .36, .46, 0, .075), sph(p, -.36, .46, 0, .075))); d = min2(d, cyl(p, .055 + .008 * sin(p.y * 60), .5, .86)); return min2(d, sph(p, 0, .91, 0, .09)); }
SKIN(sword_s) { if (q.y < .41) { SET(q.x < 0 ? 1 : .42, 4); if (fabs(q.x) < .022 && q.y > -.75) *l = .1; } else if (q.y > .52 && q.y < .85) *m = 3; else *m = 2; }
OVER(sword_o) { if (*m) return; D t = -.80 + .035 * sin(x * 9) - .25 * x * x; if (y < t && y > -.99) SET(.25 + .5 * (t - y < .06), 5); }
SDF(crown) { D a = atan2(p.z, p.x), r = hy(p.x, p.z), t = -.05 + .52 * fabs(fract(a * 5 / (2 * M_PI)) - .5) * 2, R = .72 + .12 * (p.y + .3), d = max2(fabs(r - R) - .035, max2(p.y - t, -.60 - p.y)) * .55; d = min2(d, max2(fabs(r - .70) - .07, fabs(p.y + .54) - .08)); for (int k = 0; k < 5; k++) { D b = k * 2 * M_PI / 5; d = min2(d, sph(p, .82 * cos(b), .53, .82 * sin(b), .085)); } return d; }
SKIN(crown_s) { D a = atan2(q.z, q.x); *m = 1; if (q.y > .44) SET(*l + .2, 4); else if (q.y < -.44 && hy(q.x, q.z) > .7 && fabs(fract(a * 10 / (2 * M_PI)) - .5) < .22) SET(*l * .5 + .5, 2); else if (hy(q.x, q.z) < .71 + .12 * (q.y + .3)) *l *= .4; }

// ---- helpers for the newer ones
static inline V off(V p, D x, D y, D z) { return v(p.x - x, p.y - y, p.z - z); }
static inline D b2(D x, D y, D a, D b, D r) { D i = fabs(x) - a + r, j = fabs(y) - b + r; return hy(max2(i, 0), max2(j, 0)) + min2(max2(i, j), 0) - r; }
static inline D ext(D d, D z, D h) { D k = fabs(z) - h; return min2(max2(d, k), 0) + hy(max2(d, 0), max2(k, 0)); }
static inline D taper(V p, D r0, D r1, D lo, D hi) { D t = cl((p.y - lo) / (hi - lo), 0, 1); return max2((hy(p.x, p.z) - (r0 + (r1 - r0) * t)) * .88, max2(lo - p.y, p.y - hi)); }
static inline D torz(V p, D x, D y, D z, D R, D r) { return hy(hy(p.x - x, p.y - y) - R, p.z - z) - r; }
static inline D tory(V p, D y, D R, D r) { return hy(hy(p.x, p.z) - R, p.y - y) - r; }
static inline D cylx(V p, D y, D z, D r, D lo, D hi) { return max2(hy(p.y - y, p.z - z) - r, max2(lo - p.x, p.x - hi)); }
static int pix(const char *const *s, int w, int h, D u, D t) { int i = (int)floor((1 - t) * h), j = (int)floor(u * w); return i >= 0 && j >= 0 && i < h && j < w && s[i][j] == '#'; }
static void smoke(D x, D y, D cx, D cy, D top, D wob, D *l, int *m) {
    D h = y - cy; if (h < 0 || y > top || (*m && *l > .55)) return;
    for (int i = 0; i < 2; i++) { D c = cx + wob * h * sin(h * 6.5 + i * 2.4) + (i - .5) * h * .22, e = exp(-sq((x - c) / (.026 + .05 * h))) * cl((top - y) * 2.2, 0, 1) * cl(h * 9, .3, 1) * .85; if (e > .12 && e > *l) SET(e, 5); }
}
static D cig(V p, V a, V b, D r0, D r1) { V d = sub(b, a), e = sub(p, a); D h = dot(e, d) / dot(d, d), t = cl(h, 0, 1); return max2(len(sub(e, mul(d, h))) - (r0 + (r1 - r0) * t), (fabs(h - .5) - .5) * len(d)) * .9; }
static D along(V p, V a, V b) { V d = sub(b, a); return dot(sub(p, a), d) / dot(d, d); }

// ---- smoke shop
#define JA v(-.62, -.02, .22)
#define JB v(.66, .16, .12)
SDF(joint) { D r = hy(p.x, p.z), d = max2(max2(r - .84 - .12 * (p.y + .6), -.78 - p.y), p.y + .28); d = max2(d, -ell(p, 0, -.10, 0, .74, .54, .74)); d = max2(d, -cap(p, v(.62, -.24, .1), v(1, -.18, .1), .12, .12)); for (int i = 0; i < 3; i++) d = min2(d, sph(p, -.2 + .22 * i, -.56, -.1 + .13 * (i % 2), .11 + .03 * bump(p, 25))); return min2(d, cig(p, JA, JB, .105, .062)); }
SKIN(joint_s) { if (cig(q, JA, JB, .105, .062) < .012) { D h = along(q, JA, JB); if (h < .10 + .02 * sin(q.y * 60)) SET(h < .05 ? 1 : .9, 2); else if (h < .16) SET(*l * .25, 5); else if (h > .84) SET(*l * .9, 2); else SET(*l * (fabs(fract(h * 4 + q.y * 1.5) - .5) < .06 ? .6 : 1.15), 4); } else if (hy(q.x, q.z) < .62 && q.y > -.66) SET(*l * .8, 5); else *m = 3; }
OVER(joint_o) { smoke(x, y, -.64, .06, .98, .10, l, m); }
SDF(spliffs) { V a = rz(p, .62), b = rz(off(p, 0, 0, -.16), -.62); return min2(cig(a, v(0, -.95, 0), v(0, .72, 0), .075, .165), cig(b, v(0, -.95, 0), v(0, .72, 0), .075, .165)); }
SKIN(spliffs_s) { V a = rz(q, .62), b = rz(off(q, 0, 0, -.16), -.62), c = cig(a, v(0, -.95, 0), v(0, .72, 0), .075, .165) < .02 ? a : b; D w = atan2(c.x, c.z); if (c.y > .705) SET(.65 + .35 * bump(c, 40), 2); else if (c.y > .60 + .03 * sin(w * 7)) SET(*l * .3, 5); else if (c.y < -.62) SET(*l * (fabs(fract(w * 1.6 + c.y) - .5) < .1 ? .4 : 1), 2); else SET(*l * (fabs(fract(c.y * 1.5 + w * .35) - .5) < .035 ? .45 : 1.1), 4); }
OVER(spliffs_o) { smoke(x, y, -.46, .62, 1, .16, l, m); smoke(x, y, .46, .62, 1, .16, l, m); }
static D leaf2(D x, D y, D *vein) {
    static const D a[] = {0, .62, 1.22, 1.88}, L[] = {1.26, 1.06, .74, .40}; D best = 9; y += .38; x = fabs(x); *vein = 9;
    for (int i = 0; i < 4; i++) { D s = sin(a[i]), c = cos(a[i]), t = (x * s + y * c) / L[i], u = x * c - y * s; if (t < 0 || t > 1) { best = min2(best, hy(x - s * L[i] * cl(t, 0, 1), y - c * L[i] * cl(t, 0, 1))); continue; } D w = .135 * L[i] * pow(sin(M_PI * pow(t, .8)), .9) * (1 - .30 * fract(t * 9 + fabs(u) * 3)), d = fabs(u) - w; if (d < best) best = d, *vein = min2(fabs(u), .012 + .6 * fabs(fract(t * 9 - fabs(u) * 9) - .5) * .2); }
    return best;
}
SDF(leaf) { D k, d = leaf2(p.x, p.y, &k), z = p.z - .10 * cos(p.x * 3) + .05 * sin(p.y * 5); return min2(ext(d, z, .035) * .5, cap(p, v(0, -.38, .08), v(.06, -.95, .0), .03, .035)); }
SKIN(leaf_s) { D e; leaf2(q.x, q.y, &e); if (q.y < -.45 && fabs(q.x) < .09) *m = 2; else *l *= e < .018 ? .35 : .85 + .3 * (q.x > 0 ? 0 : 1); }
SDF(bong) { D r = hy(p.x, p.z), d = sph(p, 0, -.50, 0, .40); d = max2(d, -.86 - p.y); d = sm(d, max2(r - .135, max2(-.4 - p.y, p.y - .88)), .08); d = max2(d, -max2(r - .10, .55 - p.y)); d = min2(d, tory(p, .88, .135, .035)); d = min2(d, tory(p, -.86, .33, .05)); d = min2(d, tory(p, .02, .14, .035)); d = min2(d, cap(p, v(.25, -.42, .1), v(.60, -.02, .16), .045, .045)); V q = rz(off(p, .64, .04, .16), .7); return min2(d, max2(taper(q, .05, .14, -.06, .14), -ell(q, 0, .16, 0, .1, .1, .1))); }
SKIN(bong_s) { D r = hy(q.x, q.z); if (q.x > .5 && q.y > -.1) { SET(q.y > .08 && *l > .25 ? 1 : *l, 2); return; } if (q.y < -.44 && r > .1 && q.y > -.83) { SET(*l * (sin(q.y * 60 + 3 * sin(q.x * 9)) > .6 ? 1.2 : .7), 3); if (hash(floor(q.x * 14), floor(q.y * 14)) > .84) SET(.95, 4); } else if (fabs(q.y + .44) < .03 && r > .2) SET(.95, 4); else { *m = 1; if (q.y > .1 && q.y < .8 && fabs(fract(q.y * 5 + atan2(q.x, q.z) * .32) - .5) < .13) SET(*l * 1.2, 2); } }
OVER(bong_o) { smoke(x, y, 0, .86, 1, .2, l, m); smoke(x, y, .72, .16, .9, .12, l, m); }
SDF(grinder) { D a = atan2(p.z, p.x), r = hy(p.x, p.z), k = .012 * cos(a * 40), d = max2(r - .60 - k, fabs(p.y + .48) - .22); d = max2(d, -max2(r - .50, -.40 - p.y)); for (int i = 0; i < 9; i++) { D b = i * 2.4, R = .13 + .036 * i; d = min2(d, box(ry(off(p, R * cos(b), -.33, R * sin(b)), b), 0, 0, 0, .035, .09, .035, 0)); } V q = rz(off(p, .42, .28, -.45), -.95); return min2(d, max2(hy(q.x, q.z) - .60 - .012 * cos(atan2(q.z, q.x) * 40), fabs(q.y) - .11)) * .9; }
SKIN(grinder_s) { D r = hy(q.x, q.z); if (r < .49 && q.y > -.42 && q.y < -.2) *m = k.y > .7 && q.y > -.27 ? 4 : 3; else if (r < .5 && q.y < -.3 && k.y > .5) SET(*l * (.5 + .5 * hash(floor(q.x * 22), floor(q.z * 22))), 1); else if (q.y < -.26) { *m = 3; if (fabs(q.y + .48) < .02) *l *= .2; } else { V c = rz(off(q, .42, .28, -.45), -.95); *m = 3; if (c.y < -.08 && hy(c.x, c.z) < .5) { D e, d = leaf2(c.x * 2, c.z * -2, &e); if (d < 0) SET(*l * 1.2 + .15, 1); else *l *= .6; } } }
SDF(papers) { D d = box(rx(p, 0), 0, -.42, .05, .78, .07, .36, .01); V q = rx(off(p, 0, -.36, -.30), -.35); d = min2(d, box(q, 0, .40, 0, .78, .42, .025, .01)); d = min2(d, box(rx(off(p, 0, -.30, .22), -.55), 0, 0, 0, .74, .012, .24, 0)); return min2(d, cig(p, v(-.7, -.42, .62), v(.55, -.42, .70), .10, .055)); }
SKIN(papers_s) { if (cig(q, v(-.7, -.42, .62), v(.55, -.42, .70), .10, .055) < .012) { SET(*l, q.x > .33 ? 2 : 4); return; } if (q.y > -.12) { D e, d = leaf2(q.x * 1.9, (q.y - .28) * 2.4 + .1, &e); if (d < 0) SET(*l * 1.1 + .1, 4); else if (fabs(fabs(q.x) - .68) < .025) SET(1, 2); else *l *= .8; } else if (k.y > .5 && q.z > -.1) SET(*l * 1.1, 4); }
SDF(lava) { D r = hy(p.x, p.z), y = p.y, d = max2((r - (.36 - .19 * fabs(y - .02) / .55 * (y > .02 ? 1.05 : .45))) * .85, max2(-.42 - y, y - .62)); d = min2(d, taper(p, .15, .10, .62, .92)); d = min2(d, taper(p, .19, .30, -.66, -.42)); return min2(d, taper(p, .44, .19, -.95, -.66)); }
SKIN(lava_s) { if (q.y > .62 || q.y < -.42) { *m = 3; return; } D f = 0; static const D b[][3] = {{0, -.34, .24}, {.06, -.05, .13}, {-.09, .18, .10}, {.03, .42, .11}, {-.12, -.16, .06}, {.10, .28, .05}}; for (int i = 0; i < 6; i++) f += sq(b[i][2]) / (sq(q.x - b[i][0]) + sq(q.y - b[i][1]) + .001); if (f > 1) SET(cl(.55 + .25 * f - .3 * (q.x + .2), .4, 1), f > 2.6 ? 4 : 2); else SET(.10 + *l * .30, 1); }
OVER(lava_o) { if (!*m) { D g = .34 * exp(-sq(x / .55) - sq((y - .05) / .75)); if (g > .10) SET(g, 1); } }

SDF(smoker) { D d = skull(p); return min2(d, cig(p, v(.10, -.50, .42), v(.62, -.62, .98), .05, .075)); }
SKIN(smoker_s) { V a = v(.10, -.50, .42), b = v(.62, -.62, .98); if (cig(q, a, b, .05, .075) < .012) { D h = along(q, a, b); SET(h > .9 ? 1 : h > .82 ? .2 : *l * 1.2, h > .9 ? 2 : 4); return; } D e = hy((fabs(q.x) - .33) / .2, (q.y - .07) / .185); if (e < .42 && q.z > 0) { SET(.95, 2); return; } skull_s(q, k, l, m); }
OVER(smoker_o) { smoke(x, y, .60, -.38, .98, .13, l, m); }
SDF(smiley) { D d = disc(p, 0, .12, 0, .78, .13) - .05; for (int i = 0; i < 6; i++) { static const D x[] = {-.6, -.36, -.12, .16, .40, .62}, y[] = {-.72, -.95, -.80, -.98, -.74, -.9}; d = sm(d, cap(p, v(x[i], -.2, .02), v(x[i], y[i], .02), .085, .075 + .02 * (i % 2)), .07); } return d; }
SKIN(smiley_s) { D a = fabs(q.x) - .27, y = q.y - .32; if (q.z < .05) { *l *= .7; *m = 2; return; } *m = 2; if (min2(fabs(a - y), fabs(a + y)) < .045 && max2(fabs(a), fabs(y)) < .15) { *l = 0; return; } D r = hy(q.x, q.y - .16); if (fabs(r - .48) < .045 && q.y < .0) *l = 0; if (q.y < -.27 && q.y > -.52 && q.x > .05 && q.x < .27) SET(fabs(q.x - .16) < .015 ? .2 : *l * 1.1 + .1, 1); }
SDF(yinyang) { return disc(p, 0, 0, 0, .88, .10) - .05; }
SKIN(yinyang_s) { D x = q.x, y = q.y, r = hy(x, y); int w = x < 0; D a = hy(x, y - .42), b = hy(x, y + .42); if (a < .42) w = 1; if (b < .42) w = 0; if (a < .12) w = 0; if (b < .12) w = 1; if (r > .86) { SET(*l, 1); return; } if (w) SET(*l * 1.1 + .05, 4); else SET(*l * .28, 1); }
SDF(peace) { D d = torz(p, 0, 0, 0, .80, .095); d = min2(d, cap(p, v(0, -.8, 0), v(0, .8, 0), .085, .085)); V a = ax(p); return min2(d, cap(a, v(0, 0, 0), v(.57, -.57, 0), .085, .085)); }
SKIN(peace_s) { D n = atan2(q.y, q.x); int f = hash(floor(n * 4), floor(hy(q.x, q.y) * 5)) > .55; *m = f ? 2 : 1; *l *= .85 + .2 * bump(q, 20); }

// ---- the street
SDF(spray) { D r = hy(p.x, p.z), d = cyl(p, .34, -.92, .38); d = min2(d, taper(p, .33, .15, .38, .54)); d = min2(d, tory(p, .38, .335, .03)); d = min2(d, tory(p, -.90, .335, .035)); d = min2(d, cyl(p, .09, .5, .62)); d = min2(d, cyl(p, .135, .62, .84) - .01); (void)r; return max2(d, -cylx(p, .75, 0, .035, -.3, -.08)); }
SKIN(spray_s) { D a = atan2(q.x, q.z); if (q.y > .56) *m = 4; else if (q.y > .36) *m = 3; else if (q.y < -.86) *m = 3; else { D w = .16 * sin(a * 2.2 + .6); if (q.y > .20) SET(*l, 2); else if (fabs(q.y + .30 - w) < .17) { SET(*l * 1.15, 4); if (fabs(q.y + .30 - w - .09 * sin(a * 11)) < .035) SET(*l * .3, 2); } else if (fabs(fract(a * 2.4) - .5) < .10 && q.y < -.3 && q.y > -.75 + .2 * sin(a * 9)) SET(*l * 1.1, 4); } }
OVER(spray_o) { D d = -.18 - x; if (*m || d < 0) return; D w = .05 + d * .55, e = fabs(y - .76 + .05 * d) / w; if (e < 1 && hash(floor(x * 40), floor(y * 19)) < (1.05 - e) * (1.05 - d * .75)) SET(cl(1 - d * .7, .3, 1) * (1 - .5 * e), 2); }
SDF(sneaker) {
    D z = p.z, w = .27 - .05 * cl(p.x, 0, 1), so = ext(b2(p.x + .02, z, .93, w + .04, .24), p.y + .60, .11); D u = sm(ell(p, -.52, -.42, 0, .42, .30, w), ell(p, .12, -.32, 0, .80, .34, w), .1);
    u = sm(u, box(rz(off(p, .46, .12, 0), -.05), 0, 0, 0, .37, .50, w - .01, .2), .12); u = max2(u, -.55 - p.y); u = max2(u, p.y - .56); u = max2(u, -box(p, .47, .55, 0, .27, .5, w - .09, .14)); D t = box(rz(off(p, .10, .46, 0), .22), 0, 0, 0, .05, .26, .14, .04); return min2(min2(so, u), t) * .9;
}
SKIN(sneaker_s) { if (q.y < -.49) { SET(*l * (fabs(q.y + .58) < .02 ? .3 : 1), q.y < -.49 && fabs(q.y + .58) < .02 ? 2 : 4); return; } if (q.x < -.62 && q.y < -.2) { *m = 4; return; } D s = q.x * .78 + q.y * -.62; if (q.x > -.42 && q.x < .22 && q.y > .15 + (q.x - .1) * .95 - .20 && q.y < .62) { SET(*l * (fabs(fract((q.x + q.y * .6) * 6.5) - .5) < .24 ? 1.2 : .25), 4); return; } if (q.z > .1 && hy(q.x - .52, q.y - .20) < .15) { D a = atan2(q.y - .20, q.x - .52); SET(hy(q.x - .52, q.y - .2) < .07 + .06 * cos(a * 5 - 1.5) ? .1 : 1, 4); return; } if (fabs(q.x - .82) < .04) *l *= .3; if (fabs(s - .32) < .02 && q.y < .1) *l *= .4; }
SDF(snapback) { D d = max2(ell(p, 0, -.18, 0, .68, .74, .72), -.18 - p.y); d = min2(d, sph(p, 0, .57, 0, .06)); V q = off(p, 0, -.20 + .22 * p.x * p.x, .62); D b = max2(ell(q, 0, 0, 0, .64, .5, .66), fabs(q.y) - .028); return min2(d, b * .8); }
SKIN(snapback_s) { if (q.y < -.05 && hy(q.x, q.z) > .72) { SET(*l * (fabs(fract(hy(q.x, q.z - .62) * 11) - .5) < .12 ? .7 : 1), k.y < 0 ? 5 : 2); return; } D a = atan2(q.x, q.z); if (q.y > .53) { *m = 2; return; } if (fabs(a) < .42 && q.y > .0 && q.y < .36) { static const char *const s[] = {"#..#..#", "#######", "#.#.#.#", "#######", "..###..", ".#.#.#."}; SET(pix(s, 7, 6, a / .84 + .5, q.y / .36) ? *l * 1.2 + .25 : *l * .4, 4); return; } if (fabs(fract(a * 6 / (2 * M_PI)) - .5) < .02) *l *= .3; if (fabs(fract(a * 6 / (2 * M_PI) + .5) - .5) < .03 && fabs(q.y - .36) < .04) *l = 0; }
SDF(boombox) { D d = box(p, 0, -.18, 0, 1.0, .50, .22, .05); d = max2(d, -disc(p, -.60, -.24, .22, .31, .05)); d = max2(d, -disc(p, .60, -.24, .22, .31, .05)); V a = ax(p); d = min2(d, sph(p, -.60, -.24, .14, .12)); d = min2(d, sph(p, .60, -.24, .14, .12)); d = min2(d, box(p, 0, .60, 0, .80, .04, .06, .03)); d = min2(d, box(a, .78, .45, 0, .04, .17, .06, .02)); d = min2(d, cap(p, v(.70, .32, -.15), v(.98, .95, -.15), .018, .012)); for (int i = 0; i < 5; i++) d = min2(d, box(p, -.24 + i * .12, .34, .1, .045, .04, .05, .01)); return d; }
SKIN(boombox_s) { D r = min2(hy(q.x - .6, q.y + .24), hy(q.x + .6, q.y + .24)); *m = 3; if (q.z < .08) return; if (r < .30) { SET(r < .12 ? *l : *l * (sin(r * 70) > 0 ? 1 : .35), r < .12 ? 4 : 1); return; } if (r < .36) { SET(*l + .15, 2); return; } if (fabs(q.x) < .23 && q.y < -.05 && q.y > -.55) { D e = min2(hy(q.x - .1, q.y + .3), hy(q.x + .1, q.y + .3)); SET(e < .055 ? 1 : fabs(q.x) < .2 && q.y > -.5 && q.y < -.12 ? .10 : *l, e < .055 ? 2 : 4); return; } if (q.y > .08 && q.y < .24) SET(fract(q.x * 9) < .7 && q.y < .11 + .13 * hash(floor(q.x * 9), 3) ? 1 : .1, 2); }
SDF(skate) { p = rz(p, .62); D y = p.y, bend = .22 * sq(max2(fabs(y) - .62, 0) * 2.2), d = ext(b2(p.x, y, .27, .97, .26), p.z + bend * -1 + .02, .03); for (int i = -1; i < 2; i += 2) { d = min2(d, box(p, 0, i * .56, .10, .10, .06, .09, .01)); d = min2(d, cylx(p, i * .56, .17, .04, -.3, .3)); d = min2(d, min2(cylx(p, i * .56, .19, .115, -.33, -.19), cylx(p, i * .56, .19, .115, .19, .33)) - .01); } return d * .9; }
SKIN(skate_s) { V p = rz(q, .62); if (p.z > .06) { *m = fabs(p.x) > .17 ? 4 : 3; if (fabs(p.x) > .325 && hy(fabs(p.y) - .56, p.z - .19) < .05) *l *= .2; return; } if (fabs(p.y) < .40) { D w = fabs(p.x + .10 * (fabs(fract(p.y * 2.6) - .5) * 4 - 1)); SET(w < .06 ? 1 : w < .11 ? .1 : *l, w < .06 ? 4 : 2); } else SET(*l * (fract((p.y + p.x) * 7) < .5 ? .5 : 1), 1); }
static D die(V q, D h, D *pip) {
    static const D g = .5; D a = fabs(q.x), b = fabs(q.y), c = fabs(q.z), u, w; int n; if (a > b && a > c) u = q.y, w = q.z, n = q.x > 0 ? 3 : 4; else if (b > c) u = q.x, w = q.z, n = q.y > 0 ? 5 : 2; else u = q.x, w = q.y, n = q.z > 0 ? 6 : 1; u /= h; w /= h; D d = 9;
    if (n & 1) d = hy(u, w); if (n > 1) d = min2(d, min2(hy(u - g, w - g), hy(u + g, w + g))); if (n > 3) d = min2(d, min2(hy(u - g, w + g), hy(u + g, w - g))); if (n == 6) d = min2(d, min2(hy(u, w - g), hy(u, w + g))); *pip = d; return box(q, 0, 0, 0, h, h, h, h * .22) + .05 * h * (d < .19);
}
#define DIE1 ry(off(p, -.44, -.26, .1), .55)
#define DIE2 ry(rx(off(p, .56, -.32, -.1), M_PI / 2), -.35)
SDF(dice) { D k; return min2(die(DIE1, .42, &k), die(rz(ry(off(p, .55, -.34, -.15), -.35), M_PI / 2), .34, &k)) * .85; }
SKIN(dice_s) { V p = q; D a, b, d = die(DIE1, .42, &a), e = die(rz(ry(off(p, .55, -.34, -.15), -.35), M_PI / 2), .34, &b); *m = d < e ? 1 : 2; if ((d < e ? a : b) < .20) SET(*l * .12, 4); else *l = *l * 1.05 + .03; }
SDF(knuckles) { D d = 9, h = 9; for (int i = 0; i < 4; i++) { D x = -.63 + .42 * i, y = .22 + .10 * (i == 1 || i == 2); d = sm(d, hy(p.x - x, p.y - y) - .275, .05); h = min2(h, hy(p.x - x, p.y - y) - .155); } d = sm(d, b2(p.x, p.y + .46, .52, .13, .12), .02); d = min2(d, min2(b2(p.x - .34, p.y + .2, .075, .2, .02), b2(p.x + .34, p.y + .2, .075, .2, .02))); return ext(max2(d, -h), p.z, .10) - .035; }
SKIN(knuckles_s) { *m = 3; *l = *l * 1.1 + .02; if (q.z > .1 && fabs(q.y + .46) < .05 && fabs(q.x) < .42) { static const char *const s[] = {".##..#..#.####", "#....#..#....#", "#.##.####...#.", "#..#.#..#..#..", ".##..#..#.####"}; if (pix(s, 14, 5, (q.x + .42) / .84, (q.y + .51) / .1)) *l *= .2; } }
SDF(revolver) {
    D d = cylx(p, .34, 0, .085, -.98, .02); d = min2(d, cylx(p, .20, 0, .05, -.80, .02)); d = min2(d, box(p, -.92, .44, 0, .05, .04, .02, .01)); d = min2(d, box(p, .22, .26, 0, .30, .21, .075, .03)); D c = cylx(p, .27, 0, .205, -.04, .34), a = atan2(p.y - .27, p.z); c = max2(c, -(hy(hy(p.y - .27, p.z) - .22, 0) * 1 + .02 * 0 - .05 + .06 * (cos(a * 6) < .55) + 9 * (p.x > .20))); d = min2(d, c); d = sm(d, cap(p, v(.50, .10, 0), v(.80, -.62, 0), .115, .165), .06); d = max2(d, -max2(hy(p.y - .34, p.z) - .045, p.x + .7));
    d = min2(d, torz(p, .28, -.06, 0, .16, .028)); d = min2(d, cap(p, v(.30, .04, 0), v(.24, -.12, 0), .03, .02)); return min2(d, cap(p, v(.50, .36, 0), v(.68, .56, 0), .045, .03));
}
SKIN(revolver_s) { if (q.x > .46 && q.y < .08 && -q.y * .42 + .42 < q.x) { SET(*l * (fabs(fract((q.x + q.y) * 9) - .5) + fabs(fract((q.x - q.y) * 9) - .5) < .35 ? .5 : 1), 2); if (hy(q.x - .64, q.y + .24) < .05) SET(1, 4); } else { *m = 3; if (q.x > -.04 && q.x < .34 && fabs(q.y - .27) < .2 && q.z > .07) *m = 1; } }
SDF(zippo) { D d = box(p, -.05, -.42, 0, .36, .48, .15, .05); d = min2(d, box(p, -.05, .14, 0, .22, .16, .10, .02)); V q = rz(off(p, .33, .10, 0), -1.75); D h = box(q, -.36, .20, 0, .36, .24, .15, .05); h = max2(h, -box(q, -.36, .04, 0, .31, .28, .11, .02)); d = min2(d, h); return min2(d, max2(hy(p.x + .32, p.y - .16) - .085, fabs(p.z) - .06)); }
SKIN(zippo_s) { if (q.y > -.02 && q.x < .2 && fabs(q.z) < .11) { SET(hy(fract(q.x * 9) - .5, (fract(q.y * 7) - .5)) < .28 ? 0 : *l, 4); return; } *m = 3; if (q.y < .06 && q.z > .1) { D x = q.x + .05, y = q.y + .42; D e, d = leaf2(x * 3.1, y * 2.9 + .05, &e); (void)e; if (d < 0) SET(*l * .5 + .5, 2); } }
OVER(zippo_o) { D fy = y - .24, w = .19 * pow(cl(1 - fy / .74, 0, 1), .8) * (1 - exp(-(fy + .05) * 14)), c = -.05 + .06 * sin(fy * 9) * fy, e = fabs(x - c) + .03 * sin(fy * 21); if (fy > -.02 && e < w) { D k = 1 - e / w; SET(cl(.55 + k * .6, 0, 1), k > .5 && fy < .4 ? 4 : 2); } }
SDF(chain) {
    D d = 9, px = 0, py = 0; for (int i = 0; i <= 18; i++) { D t = -1 + i / 9., x = t * .74, y = -.28 + 1.22 * pow(fabs(t), 1.7); if (i) { D mx = (x + px) / 2, my = (y + py) / 2, a = atan2(y - py, x - px); V q = rz(off(p, mx, my, 0), a); if (i & 1) q = v(q.x, q.z, q.y); D k = hy(hy(max2(fabs(q.x) - .045, 0), q.y) - .055, q.z) - .026; d = min2(d, k); } px = x; py = y; }
    d = min2(d, torz(p, 0, -.34, 0, .06, .02)); return min2(d, min2(disc(p, 0, -.66, 0, .30, .045) - .015, torz(p, 0, -.66, .05, .29, .03)));
}
SKIN(chain_s) { *m = 2; if (q.y < -.38) { static const char *const s[] = {"...#...", ".#####.", "#..#...", "#..#...", ".#####.", "...#..#", "...#..#", ".#####.", "...#..."}; if (hy(q.x, q.y + .66) < .25 && q.z > .03) SET(pix(s, 7, 9, (q.x + .16) / .32, (q.y + .86) / .40) ? 1 : *l * .35, pix(s, 7, 9, (q.x + .16) / .32, (q.y + .86) / .40) ? 4 : 2); } else *l = *l * 1.1 + .05; }
SDF(switchblade) { p = rz(p, .72); D b = max2(max2(fabs(p.x) - .11, p.y - .98), max2(.05 - p.y, (p.x + .11) * .9 + (p.y - .98) * .42)); D d = ext(b, p.z, .012 + .012 * cl(.1 - p.x, 0, 1)) * .8; d = min2(d, box(p, 0, .06, 0, .22, .035, .07, .02)); D h = box(p, .02 * sin(p.y * 4), -.45, 0, .125, .50, .07, .05); return min2(d, h); }
SKIN(switchblade_s) { V p = rz(q, .72); if (p.y > .10) { SET(p.x > .05 ? 1 : *l * .8 + .1, 4); if (fabs(p.x - .03) < .012) *l = .2; } else if (p.y > .02) *m = 3; else { *m = 2; if (hy(p.x, p.y + .15) < .035 || hy(p.x, p.y + .8) < .035) SET(1, 4); else if (hy(p.x, p.y + .42) < .05) SET(*l * .3, 4); else *l *= .75 + .35 * (fabs(p.x) > .07); } }
SDF(headphones) { V a = ax(p); D d = max2(hy(hy(p.x, p.y - .02) - .72, max2(fabs(p.z) - .09, 0)) - .045, -.05 - p.y); d = min2(d, max2(hy(hy(p.x, p.y - .02) - .66, max2(fabs(p.z) - .08, 0)) - .035, .30 - p.y)); d = min2(d, box(a, .74, -.12, 0, .04, .22, .05, .02)); d = min2(d, max2(hy(p.y + .32, p.z) - .36, fabs(a.x - .72) - .11) - .03); return min2(d, hy(hy(p.y + .32, p.z) - .25, a.x - .54) - .11); }
SKIN(headphones_s) { D a = fabs(q.x), r = hy(q.y + .32, q.z); if (a < .62 && q.y < .1) SET(*l * .55, 5); else if (a > .82 && r < .38) SET(r < .17 ? *l * 1.2 : fabs(r - .25) < .03 ? .1 : *l, r < .17 ? 2 : 1); else if (q.y > .3 && hy(q.x, q.y) < .70) *m = 2; else *m = 3; }
SDF(turntable) { D r = hy(p.x + .20, p.z), d = box(p, 0, -.22, 0, 1.0, .12, .74, .05); d = min2(d, max2(r - .62, fabs(p.y + .06) - .04)); d = min2(d, max2(r - .02, fabs(p.y) - .08)); d = min2(d, cyl(off(p, .74, 0, -.46), .13, -.12, .06)); d = min2(d, cap(p, v(.74, .08, -.46), v(.62, .06, .22), .026, .026)); d = min2(d, cap(p, v(.62, .06, .22), v(.34, .02, .38), .026, .03)); d = min2(d, box(p, .30, .01, .40, .08, .04, .05, .01)); return min2(d, min2(box(p, .84, -.08, .30, .045, .03, .22, .01), cyl(off(p, -.86, 0, .60), .07, -.12, -.05))); }
SKIN(turntable_s) { D r = hy(q.x + .20, q.z), a = atan2(q.z, q.x + .2); if (r < .62 && q.y > -.09 && q.y < 0 && k.y > .5) { if (r < .2) SET(r < .03 ? 0 : *l * (a > .2 && a < 1.2 ? .3 : 1.1), 2); else { D s = pow(fabs(cos(a - .9)), 14); SET(.13 + .16 * (sin(r * 90) > .2) + .75 * s, s > .35 ? 4 : 1); } return; } if (q.y > -.02 && r > .3) { *m = 4; return; } if (q.y > -.09 && q.x > .75) { *m = 2; return; } *m = 3; if (k.y > .5) *l *= .8; }
SDF(mic) { p = rz(p, .70); D d = sph(p, 0, .54, 0, .36); d = max2(d, -(fabs(p.y - .54) < .0) * 1.); d = min2(d, tory(p, .50, .355, .045)); d = min2(d, taper(p, .20, .30, .12, .26)); d = min2(d, taper(p, .115, .20, -.95, .12)); return min2(d, box(p, 0, -.20, .15, .045, .10, .05, .02)); }
SKIN(mic_s) { q = rz(q, .70); if (q.y > .24 && hy(q.x, q.z) < .37 && fabs(q.y - .5) > .05) { D a = atan2(q.x, q.z); SET(*l * (fabs(fract(a * 3.2 + q.y * 5) - .5) < .16 || fabs(fract(a * 3.2 - q.y * 5) - .5) < .16 ? 1.15 : .35), 4); } else if (q.y > .1) *m = 2; else if (q.z > .16 && fabs(q.y + .2) < .1) *m = 2; else { *m = 3; *l *= .8; } }
SDF(speaker) { D d = box(p, 0, 0, 0, .55, .92, .42, .04); d = max2(d, -max2(hy(p.x, p.y + .30) - .43 + .8 * (.42 - p.z), .16 - p.z)); d = max2(d, -max2(hy(p.x, p.y - .50) - .23 + .8 * (.42 - p.z), .28 - p.z)); d = min2(d, sph(p, 0, -.30, .16, .15)); d = min2(d, sph(p, 0, .50, .26, .08)); return min2(d, min2(torz(p, 0, -.30, .42, .44, .025), torz(p, 0, .50, .42, .24, .02))); }
SKIN(speaker_s) { D r = hy(q.x, q.y + .30), s = hy(q.x, q.y - .5); *m = 3; if (q.z < .41 && fabs(q.x) > .5) { *l *= .8; return; } if (r < .42) SET(r < .15 ? *l * 1.1 + .1 : *l * (sin(r * 55) > .1 ? .9 : .45), r < .15 ? 2 : 1); else if (s < .22) SET(*l + .05, s < .08 ? 2 : 1); else if (r < .475 || s < .27) SET(*l + .1, 4); else *l *= .55; }
SDF(cone) { D d = taper(p, .47, .07, -.78, .90); return min2(d, box(p, 0, -.84, 0, .66, .06, .66, .05)); }
SKIN(cone_s) { if (q.y < -.77) { SET(*l * .8, 2); return; } D k_ = q.y; *m = (k_ > -.42 && k_ < -.10) || (k_ > .22 && k_ < .48) ? 4 : 2; if (*m == 4) *l *= 1.1; }
SDF(hydrant) { D d = cyl(p, .30, -.80, .34); V q = p; d = min2(d, max2(ell(p, 0, .36, 0, .35, .32, .35), .34 - p.y)); d = min2(d, cyl(p, .37, .30, .38) - .01); d = min2(d, cyl(p, .08, .6, .80)); d = min2(d, cyl(p, .42, -.92, -.80) - .01); d = min2(d, cylx(p, .06, 0, .155, -.50, .50)); d = min2(d, min2(cylx(p, .06, 0, .20, -.58, -.44), cylx(p, .06, 0, .20, .44, .58)) - .01); d = min2(d, disc(q, 0, -.06, .33, .19, .10)); d = min2(d, disc(q, 0, -.06, .42, .23, .05)); return min2(d, disc(q, 0, -.06, .50, .07, .05)); }
SKIN(hydrant_s) { D a = atan2(q.x, q.z); *m = 2; if (q.y > .30 && q.y < .39) *m = 4; else if (q.y < -.8 && hy(q.x, q.z) > .30 && fabs(fract(a * 1.3) - .5) < .12) *l *= .3; else if (q.z > .47 || fabs(q.x) > .56) *m = 4; else if (q.y > .4 && fabs(fract(a * 1.6) - .5) < .07) *l *= .5; }
SDF(traffic) { D d = box(p, 0, .10, 0, .32, .84, .20, .06); d = min2(d, box(p, 0, -.88, 0, .07, .14, .07, .01)); for (int i = -1; i < 2; i++) { D y = .10 + i * .52, r = hy(p.x, p.y - y); d = max2(d, -max2(r - .20, .15 - p.z)); d = min2(d, ell(p, 0, y, .12, .19, .19, .08)); d = min2(d, max2(max2(fabs(r - .23) - .022, y + .02 - p.y), max2(.18 - p.z, p.z - .46 - .15 * (p.y - y)))); } return d * .9; }
SKIN(traffic_s) { *m = 3; if (hy(q.x, q.z) > 0 && q.z > .1) for (int i = -1; i < 2; i++) { D r = hy(q.x, q.y - .10 - i * .52); if (r < .195 && q.z < .26) { if (i == 1) SET(1.05 - 1.2 * r, 2); else SET(*l * .55, i ? 1 : 4); return; } } *l *= .75; }
SDF(lamp) { D d = cap(p, v(.62, -.95, 0), v(.62, .60, 0), .045, .032); d = min2(d, cap(p, v(.62, .60, 0), v(.44, .82, 0), .032, .032)); d = min2(d, cap(p, v(.44, .82, 0), v(.02, .84, 0), .032, .032)); d = min2(d, max2(ell(p, -.14, .78, 0, .26, .13, .14), .76 - p.y)); return min2(d, cyl(off(p, .62, 0, 0), .10, -.95, -.72)); }
SKIN(lamp_s) { if (q.x < .1 && k.y < -.4) SET(1, 4); else *m = 3; }
OVER(lamp_o) { D d = .74 - y, r = fabs(x + .14); if ((!*m || *m == 5) && d > 0 && y > -.86 && r < .16 + d * .34) { D e = cl(.75 - d * .30, .05, 1) * cl(1.15 - r / (.16 + d * .34), 0, 1); if (e > *l) SET(e, 4); } if (d > 0 && r < .5 && hash(floor(x * 24), floor(y * 14)) > .985) SET(1, 2); }
static const D pipa_t[][2] = {{0, -.05}, {.08, -.25}, {-.10, -.45}, {.06, -.65}, {.28, -.78}, {.50, -.72}, {.74, -.84}, {.95, -.76}};
SDF(kite) { V q = rz(off(p, -.18, .34, 0), .22); D x = fabs(q.x), y = q.y, d = max2(x * .78 + (y > 0 ? y : -y * .84) * .62 - .40, -9); D b = ext(d, q.z - .10 * x * x, .012) * .8; b = min2(b, cap(q, v(0, -.78, .02), v(0, .64, .02), .014, .014)); for (int i = 0; i < 7; i++) { V a = v(pipa_t[i][0] - .02, pipa_t[i][1] - .22 + .24 * cl(1 - i * .3, 0, 1) * 0, 0), c = v(pipa_t[i + 1][0] - .02, pipa_t[i + 1][1] - .22 + 0, 0); a.y = max2(a.y, -.97); c.y = max2(c.y, -.97); b = min2(b, cap(p, a, c, .010, .010)); V o = mul(add(a, c), .5); b = min2(b, box(rz(sub(p, o), .5 + i * .7), 0, 0, 0, .075, .04, .008, 0)); } return b; }
SKIN(kite_s) { V p = rz(off(q, -.18, .34, 0), .22); if (q.y < -.34) { *m = fract(q.x * 3 + q.y * 5) > .5 ? 2 : 4; *l = *l + .2; return; } if (fabs(p.x) < .02 || fabs(p.y) < .025) { SET(*l * .3, 4); return; } int c = (p.x > 0) ^ (p.y > 0); *m = c ? 1 : 2; if (fabs(p.x) * .78 + (p.y > 0 ? p.y : -p.y * .84) * .62 < .14) *m = 4; }
OVER(kite_o) { if (!*m && seg(x, y, -.2, .3, -1.0, -.95) < .007 && fract(y * 7) < .7) SET(.4, 5); if (!*m && y > -.5) { D c = sin(x * 5 + 1) * .1 + .72, e = fabs(y - c); (void)e; } }
static void ico(V q, D *a, D *b) { const D g = 1.618034, s = 1 / hy(1, g); *a = *b = -9; for (int i = 0; i < 12; i++) { D u = i & 1 ? s : -s, w = (i & 2 ? g : -g) * s; V n = i < 4 ? v(0, u, w) : i < 8 ? v(u, w, 0) : v(w, 0, u); D d = dot(q, n); if (d > *a) *b = *a, *a = d; else if (d > *b) *b = d; } }
SDF(football) { return sph(p, 0, 0, 0, .80); }
SKIN(football_s) { D a, b; ico(norm(rx(q, .4)), &a, &b); if (a > .925) SET(*l * .22 + .02, 1); else if (a > .905 || a - b < .035) *l *= .25; else SET(*l * 1.1 + .02, 4); if (a > .905 && a <= .925) *m = 4; }
SDF(basketball) { return sph(p, 0, 0, 0, .82); }
SKIN(basketball_s) { V p = rz(q, .35); D c = fabs(p.x * p.x - .20 - .32 * p.y * p.y); *m = 2; if (fabs(p.x) < .025 || fabs(p.y) < .025 || c < .028) *l *= .10; else *l *= .88 + .2 * (hash(floor(p.x * 30), floor(p.y * 30)) > .5); }
SDF(glove) { D d = ell(p, -.08, .30, 0, .50, .50, .42); d = sm(d, ell(p, -.05, -.06, 0, .40, .40, .34), .12); d = sm(d, cap(p, v(.30, -.10, .16), v(.44, .34, .22), .14, .16), .035); d = sm(d, taper(p, .33, .28, -.90, -.35), .06); return max2(d, -cyl(p, .24, -1.2, -.8)); }
SKIN(glove_s) { *m = 2; if (q.y < -.44 && q.y > -.80) { SET(*l * (fabs(q.y + .62) < .03 ? .3 : 1.1), 4); } else if (fabs(q.x - .27 - .08 * q.y) < .025 && q.y > -.1 && q.y < .5 && q.z > .2) *l *= .3; else if (fabs(q.y - .34 + .3 * sq(q.x)) < .015 && q.x < .2) *l *= .45; }
#define BATP rz(p, .72)
SDF(bat) { V q = BATP; D t = cl((q.y + .95) / 1.9, 0, 1), r = .055 + .105 * pow(t, 1.6), d = max2((hy(q.x, q.z) - r) * .9, fabs(q.y) - .95) - .01; d = min2(d, ell(q, 0, -.95, 0, .10, .05, .10)); for (int i = 0; i < 9; i++) { D a = i * 2.4, y = .32 + .068 * i; V n = v(cos(a), .15, sin(a)); d = min2(d, cap(q, add(v(0, y, 0), mul(n, .1)), add(v(0, y, 0), mul(n, .30)), .014, .010)); } return min2(d, sph(p, -.52, -.62, .15, .25)); }
SKIN(bat_s) { V p = q, c = BATP; if (sph(p, -.52, -.62, .15, .25) < .01) { D x = p.x + .52, y = p.y + .62; SET(*l * 1.1, 4); if (fabs(fabs(x + .1 * y) - .17 + y * y * 1.6) < .022) SET(*l * .6, 2); return; } D r = hy(c.x, c.z); if (r > .055 + .105 * pow(cl((c.y + .95) / 1.9, 0, 1), 1.6) + .03 && c.y > 0) { *m = 4; *l += .15; return; } if (c.y < -.42) SET(*l * (fract(c.y * 11 + atan2(c.x, c.z) * .16) < .25 ? .3 : 1), 1); else SET(*l * (.82 + .18 * sin(c.x * 60 + c.y * 5)), 2); }
SDF(eightball) { return sph(p, 0, 0, 0, .84); }
SKIN(eightball_s) { V p = rx(ry(q, -.15), .12); D r = hy(p.x, p.y - .08); static const char *const s[] = {".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."}; if (p.z > 0 && r < .36) { if (pix(s, 5, 7, (p.x + .15) / .30, (p.y + .17) / .50)) SET(0, 4); else SET(*l * .75 + .3, 4); return; } SET(*l * .42 + (*l > .95) * .5, *l > .95 ? 4 : 1); }

// ---- food for the walk home
SDF(pizza) { D y = p.y, w = .62 * (y + .92) / 1.5, z = p.z + .10 * cos(y * 2.4), d = max2((fabs(p.x) - w) * .92, y - .60); D r = ext(d, z, .035) - .02; r = min2(r, cap(v(p.x, y - .62 - .05 * cos(p.x * 2), z), v(-.60, 0, 0), v(.60, 0, 0), .115, .115)); static const D c[][3] = {{-.2, .34, .15}, {.24, .20, .15}, {-.04, -.14, .145}, {.02, .50, .10}, {.06, -.52, .09}}; for (int i = 0; i < 5; i++) r = min2(r, disc(v(p.x, p.y, z), c[i][0], c[i][1], .06, c[i][2], .02) - .01); r = min2(r, cap(p, v(-.32, -.30, .02), v(-.33, -.56, .02), .055, .07)); r = min2(r, cap(p, v(.19, -.55, .02), v(.20, -.78, .02), .045, .06)); return r * .85; }
SKIN(pizza_s) { static const D c[][3] = {{-.2, .34, .15}, {.24, .20, .15}, {-.04, -.14, .145}, {.02, .50, .10}, {.06, -.52, .09}}; if (q.y > .52) { SET(*l * (.85 + .2 * bump(q, 13)), 3); return; } for (int i = 0; i < 5; i++) { D r = hy(q.x - c[i][0], q.y - c[i][1]); if (r < c[i][2] + .012) { SET(*l * (r > c[i][2] * .8 ? .6 : hash(floor(q.x * 20), floor(q.y * 12)) > .8 ? .5 : 1), 1); return; } } SET(*l * 1.05, 2); }
SDF(burger) { D a = atan2(p.z, p.x), r = hy(p.x, p.z), d = max2(ell(p, 0, .16, 0, .80, .58, .80), .16 - p.y) - .02; d = min2(d, max2(r - .88 - .05 * sin(a * 11), fabs(p.y - .08 - .05 * sin(a * 9)) - .03) * .6); d = min2(d, cyl(p, .80, -.24, -.02) - .03 + .012 * bump(p, 16)); d = min2(d, min2(box(ry(p, .5), 0, .0, 0, .70, .02, .70, .01), 9)); return min2(d, cyl(p, .72, -.60, -.34) - .06); }
SKIN(burger_s) { D r = hy(q.x, q.z), a = atan2(q.x, q.z); if (q.y > .14 && r < .83) { D u = a * 5, w = q.y * 9 + .5 * floor(u); if (hy((fract(u) - .5) * .6, fract(w) - .5) < .17 && q.y > .28) SET(*l * .5 + .55, 4); else SET(*l, 2); } else if (q.y > .025) SET(*l * 1.1 + .05, 1); else if (q.y > -.035 && r > .8) SET(*l + .15, 4); else if (q.y > -.29) SET(*l * .6, 3); else *m = 2; }

// ---- machines
SDF(orelhao) { D e = ell(p, 0, .36, 0, .62, .60, .56), d = max2(e, -(e + .07)); d = max2(d, -ell(p, 0, .16, .58, .50, .52, .56)); d = min2(d, box(p, 0, .28, -.22, .22, .30, .10, .03)); d = min2(d, cap(p, v(-.13, .42, -.06), v(-.13, .18, -.06), .045, .045)); d = min2(d, min2(sph(p, -.13, .44, -.05, .065), sph(p, -.13, .16, -.05, .065))); d = min2(d, cyl(off(p, 0, 0, -.30), .05, -.95, .2)); return min2(d, cyl(off(p, 0, 0, -.30), .16, -.95, -.90)) * .9; }
SKIN(orelhao_s) { if (fabs(q.x) < .24 && q.z > -.34 && q.z < .06 && q.y < .62 && q.y > -.05 && ell(q, 0, .36, 0, .52, .50, .46) < 0) { *l = *l * 1.2 + .12; *m = q.x < -.05 && q.z > -.12 ? 4 : 3; if (q.x > -.02 && q.z > -.14 && fabs(fract(q.x * 14) - .5) < .28 && fabs(fract(q.y * 12) - .5) < .28 && q.y < .36 && q.y > .08) SET(1, 2); return; } if (q.y < -.16 && hy(q.x, q.z + .3) < .2) { *m = 3; return; } if (ell(q, 0, .36, 0, .58, .56, .52) < 0) SET(*l * .6 + .02, 5); }
SDF(can) { D r = hy(p.x, p.z), d = cyl(p, .42, -.72, .66); d = min2(d, taper(p, .33, .42, -.88, -.72)); d = min2(d, taper(p, .42, .34, .66, .80)); d = min2(d, tory(p, .81, .34, .025)); d = max2(d, -cyl(p, .31, .76, 1)); (void)r; return min2(d, ext(b2(p.x + .02, p.z - .07, .07, .14, .06), p.y - .785, .012)); }
SKIN(can_s) { D a = atan2(q.x, q.z); if (q.y > .66 || q.y < -.72) { *m = 3; if (q.y > .70 && hy(q.x * 1.3, q.z - .17) < .10 && q.y < .775) *l = 0; return; } D w = q.y - .28 * sin(a * 1.6 + .5); if (fabs(w) < .10) SET(*l * 1.2, 4); else if (fabs(w) < .15) *l *= .3; else *m = w > 0 ? 1 : 2; if (hash(floor(a * 9), floor(q.y * 12)) > .93) SET(1, 4); }
SDF(guitar) { p = rz(p, -.42); D d = hy(p.x, p.y + .58) - .38; d = sm(d, hy(p.x, p.y + .14) - .27, .13); d = ext(d, p.z, .09) - .03; d = max2(d, -max2(hy(p.x, p.y + .28) - .115, .02 - p.z)); d = min2(d, box(p, 0, .32, .10, .055, .46, .035, .01)); d = min2(d, box(p, 0, .86, .08, .085, .13, .03, .01)); d = min2(d, box(p, 0, -.66, .12, .15, .03, .03, .01)); for (int i = 0; i < 3; i++) d = min2(d, cylx(p, .79 + i * .07, .07, .022, -.14, .14)); return d; }
SKIN(guitar_s) { q = rz(q, -.42); D r = hy(q.x, q.y + .28); if (q.y > .72) { *m = fabs(q.x) > .088 ? 4 : 3; return; } if (q.z > .115 && fabs(q.x) < .06 && q.y > -.14) { SET(*l * (fabs(fract(q.y * 8) - .5) < .07 ? 1.6 : .5), 4); return; } if (r < .115 && q.z < .1) { *l = 0; return; } if (fabs(q.x) < .045 && q.z > .1 && q.y > -.66 && fabs(fract(q.x * 33) - .5) < .2) { SET(1, 4); return; } if (r < .155) { *l *= .3; return; } if (q.z > .13) { *m = 3; return; } SET(*l * (q.z < .08 ? .6 : .92 + .1 * sin(q.x * 50 + sin(q.y * 6))), 2); }
SDF(gamepad) { V a = ax(p); D d = box(p, 0, .10, 0, .62, .30, .13, .12); d = sm(d, cap(a, v(.62, .10, 0), v(.74, -.52, .02), .25, .16), .1); d = min2(d, box(a, .55, .42, -.04, .20, .06, .08, .04)); d = min2(d, min2(disc(a, .27, -.16, .16, .145, .06), disc(a, .27, -.16, .24, .115, .025) - .02)); d = min2(d, min2(box(p, -.58, .16, .15, .17, .055, .06, .01), box(p, -.58, .16, .15, .055, .17, .06, .01))); for (int i = 0; i < 4; i++) d = min2(d, disc(p, .58 + .12 * cos(i * M_PI / 2), .16 + .12 * sin(i * M_PI / 2), .17, .055, .05)); return d; }
SKIN(gamepad_s) { D a = fabs(q.x), r = hy(q.x - .58, q.y - .16); *m = 1; if (q.z > .175 && r < .2) { *m = q.x > .64 ? 2 : q.y > .22 ? 4 : q.y < .1 ? 3 : 2; *l = *l * .8 + .25; return; } if (hy(a - .27, q.y + .16) < .15 && q.z > .13) { SET(*l * .55, 3); return; } if (q.x < -.38 && q.z > .175 && hy(q.x + .58, q.y - .16) < .19) { SET(*l * .5, 4); return; } if (hy(q.x, q.y - .18) < .07 && q.z > .1) SET(1, 2); else if (r < .23 && q.z > .1) *l *= .6; }
SDF(arcade) { D d = box(p, 0, -.52, -.02, .40, .43, .36, .02); d = min2(d, box(p, 0, .30, -.16, .40, .60, .22, .02)); d = min2(d, box(p, 0, .80, -.02, .42, .13, .36, .02)); d = min2(d, box(rx(off(p, 0, -.10, .30), .22), 0, 0, 0, .42, .05, .20, .02)); d = min2(d, cap(p, v(-.20, -.06, .32), v(-.22, .06, .34), .018, .018)); d = min2(d, sph(p, -.22, .08, .34, .05)); return min2(d, min2(cyl(off(p, .05, 0, .34), .04, -.1, -.02), cyl(off(p, .20, 0, .32), .04, -.1, -.02))); }
SKIN(arcade_s) { if (q.y > .68 && q.z > .3 && fabs(q.x) < .38) { static const char *const s[] = {"#.#.#.#.###.#.#", "###.#.#..#..###", ".#..###..#..#.#"}; SET(fract(q.x * 6) < .55 && fabs(q.y - .8) < .06 ? 1 : .35, 2); (void)s; return; } if (q.z > .04 && q.y > .02 && q.y < .66 && fabs(q.x) < .36 && q.z < .1) { static const char *const s[] = {"..#...#..", "...#.#...", "..#####..", ".##.#.##.", "#########", "#.#####.#", "#.#...#.#", "...#.#...", ".........", "....#....", "....#....", ".........", "...###...", "..#####.."}; int h = pix(s, 9, 14, (q.x + .28) / .56, (q.y - .07) / .55); SET(h ? 1 : .12, q.y < .2 ? 2 : 1); return; } if (q.y > -.08 && q.z > .2 && q.y < .15) { *m = q.x > 0 ? 4 : 2; *l += .1; return; } if (fabs(q.x) > .39) { *m = fabs(fract((q.y + q.z) * 1.6) - .5) < .16 ? 2 : 3; return; } *m = 3; if (q.z > .3 && q.y < -.35 && q.y > -.7 && fabs(q.x) < .18) *l *= fabs(fabs(q.x) - .08) < .03 && q.y > -.5 ? 1.8 : .4; }
SDF(phone) { D d = box(p, 0, -.10, 0, .38, .82, .13, .10); d = min2(d, cap(p, v(.24, .70, -.03), v(.24, .90, -.03), .065, .05)); for (int i = 0; i < 12; i++) d = min2(d, box(p, -.22 + .22 * (i % 3), -.30 - .15 * (i / 3), .13, .085, .045, .03, .03)); return d; }
SKIN(phone_s) { *m = 3; if (q.z > .1 && fabs(q.x) < .29 && q.y > .10 && q.y < .54) { static const char *const s[] = {"..........", ".#######..", ".......#..", "..######..", "..#.......", "..#.....#.", "..#####...", ".........."}; SET(fabs(q.x) > .27 || q.y < .12 || q.y > .52 ? .05 : pix(s, 10, 8, (q.x + .27) / .54, (q.y - .12) / .40) ? .08 : .85, 1); return; } if (q.z > .1 && fabs(q.y + .06) < .06 && fabs(q.x) < .16) { SET(*l, 2); return; } if (q.z > .135 && q.y < -.2) SET(*l * .7 + .3, 4); else if (q.y > .6 && q.z > .1 && fabs(q.x) < .1 && fabs(q.y - .63) < .02) *l = 0; else *l *= .8; }
SDF(robot) { V a = ax(p); D d = box(p, 0, .32, 0, .52, .40, .40, .10); d = min2(d, disc(a, .22, .38, .40, .15, .05) - .01); d = min2(d, box(a, .56, .32, 0, .06, .15, .15, .02)); d = min2(d, cap(p, v(0, .7, 0), v(0, .88, 0), .025, .025)); d = min2(d, sph(p, 0, .90, 0, .06)); d = min2(d, cyl(p, .16, -.2, 0)); d = min2(d, box(p, 0, -.60, 0, .62, .42, .32, .10)); return min2(d, sph(a, .74, -.42, 0, .19)); }
SKIN(robot_s) { D a = fabs(q.x); *m = 3; if (q.y > .84) { SET(1, 2); return; } if (q.y > -.08 && q.z > .36) { D r = hy(a - .22, q.y - .38); if (r < .155) { SET(r < .10 ? 1 - 2.5 * r : .05, 2); return; } if (q.y < .14 && q.y > .02 && a < .28) { SET(fabs(fract(q.x * 9) - .5) < .2 || fabs(q.y - .08) < .015 ? .05 : .8, 4); return; } } if (q.y < -.2 && q.z > .28) { if (hy(q.x + .28, q.y + .48) < .10) SET(1, 1); else if (q.x > 0 && q.x < .42 && q.y > -.62 && q.y < -.36) SET(fract(q.x * 12) < .6 && q.y < -.6 + .24 * hash(floor(q.x * 12), 1) ? 1 : .08, 2); } if (a > .56 && q.y < -.2) *m = 1; }
SDF(gasmask) { V a = ax(p); D d = ell(p, 0, .18, -.05, .58, .68, .52); d = sm(d, ell(p, 0, -.28, .22, .36, .38, .36), .1); V e = off(a, .27, .24, .40); e = ry(e, .30); D r = hy(e.x, e.y); d = min2(d, max2(r - .24, fabs(e.z) - .07) - .01); d = max2(d, -max2(r - .18, .04 - e.z)); V f = ry(rx(off(a, .34, -.46, .44), -.35), .75); d = min2(d, max2(hy(f.x, f.y) - .20, fabs(f.z) - .15) - .01); d = min2(d, disc(p, 0, -.36, .60, .13, .05)); return d * .85; }
SKIN(gasmask_s) { V a = ax(q), e = ry(off(a, .27, .24, .40), .30), f = ry(rx(off(a, .34, -.46, .44), -.35), .75); D r = hy(e.x, e.y), s = hy(f.x, f.y); if (r < .185 && e.z > -.1) { SET(fabs(e.x + e.y * .7 + .04) < .035 ? 1 : .12 + .4 * cl(e.y * 3, 0, 1), 2); return; } if (r < .26 && e.z > -.07 && e.z < .1) { *m = 4; return; } if (s < .215 && fabs(f.z) < .17) { *m = 1; if (f.z > .13) *l *= fabs(fract(s * 14) - .5) < .22 ? .3 : 1; else *l *= .8; return; } if (hy(q.x, q.y + .36) < .14 && q.z > .5) { SET(*l * (fabs(fract(q.y * 14) - .5) < .2 ? .3 : 1), 4); return; } *m = 3; *l *= .85; if (fabs(q.x) < .02 && q.y > .3) *l *= .4; }
SDF(satellite) { p = rz(p, .5); V a = ax(p); D d = box(p, 0, 0, 0, .20, .28, .20, .03); d = min2(d, box(a, .68, 0, 0, .38, .22, .015, 0)); d = min2(d, cylx(a, 0, 0, .025, 0, .32)); D c = max2(fabs(len(off(p, 0, -.70, 0)) - .32) - .018, -(p.y + .62) * 1.); (void)c; V q = off(p, 0, -.40, .12); D b = max2(fabs(len(off(q, 0, -.22, 0)) - .30) - .015, -.10 - q.y); d = min2(d, b); return min2(d, cap(p, v(0, .25, 0), v(0, .52, 0), .015, .015)) * .9; }
SKIN(satellite_s) { q = rz(q, .5); if (fabs(q.x) > .29) { D u = fabs(fract(q.x * 8) - .5), w = fabs(fract(q.y * 6.8 + .5) - .5); SET(u > .42 || w > .42 ? .95 : *l * .55 + .12, u > .42 || w > .42 ? 4 : 1); return; } *m = q.y < -.28 ? 4 : 2; if (q.y > -.28 && fabs(fract(q.y * 7) - .5) < .12) *l *= .4; }
SDF(car) { D x = p.x, y = p.y, z = p.z, d = box(p, 0, -.24, 0, .98, .20, .42, .06); D c = max2(max2(fabs(x - .08) - .56 + (y + .05) * .62, fabs(z) - .37 + (y + .05) * .25), max2(y - .30, -.1 - y)) * .8; d = min2(d, c - .02); d = max2(d, -min2(max2(hy(x + .60, y + .42) - .235, .2 - fabs(z)), max2(hy(x - .60, y + .42) - .235, .2 - fabs(z)))); V a = v(fabs(x) - .60, y + .42, fabs(z) - .34); d = min2(d, disc(a, 0, 0, 0, .20, .08) - .01); d = min2(d, box(p, .92, .06, 0, .10, .015, .42, .01)); d = min2(d, box(v(x, y, fabs(z)), .86, 0, .34, .03, .06, .02, 0)); return d; }
SKIN(car_s) { D wx = fabs(q.x) - .60, r = hy(wx, q.y + .42); if (r < .215 && fabs(q.z) > .24) { SET(r < .12 ? *l * (fabs(fract(atan2(q.y + .42, wx) * .8) - .5) < .2 ? .4 : 1.2) : *l * .30, r < .12 ? 4 : 5); return; } if (q.y > -.02 && q.y < .29 && q.x < .8) { if (fabs(q.x - .10) > .035 && k.y < .8) { SET(.12 + .7 * (fabs(fract((q.x + q.y) * 1.7) - .3) < .09), 3); return; } *m = 1; return; } if (q.x < -.93) { if (fabs(q.z) > .22 && q.y > -.28 && q.y < -.12) SET(1, 4); else if (fabs(q.z) < .2 && q.y > -.3) *l *= fabs(fract(q.y * 14) - .5) < .2 ? .2 : 1; } if (fabs(q.y + .17) < .025) { SET(1, 2); return; } if (fabs(q.y + .36) < .03 && fabs(q.z) > .38) *l *= .4; *m = 1; }
SDF(kombi) { V b = off(p, 0, 0, 0); D d = box(b, 0, -.02, 0, .94, .54, .44, .16); d = max2(d, -min2(hy(p.x + .56, p.y + .56), hy(p.x - .56, p.y + .56)) + .215 - 9 * (fabs(p.z) < .25)); V a = v(fabs(p.x) - .56, p.y + .56, fabs(p.z) - .35); d = min2(d, disc(a, 0, 0, 0, .185, .08) - .01); d = min2(d, box(p, 0, -.42, 0, .99, .045, .47, .03)); return min2(d, min2(sph(v(p.x, p.y, fabs(p.z)), -.92, -.16, .27, .095), box(p, 0, .53, 0, .70, .03, .36, .02))) * .9; }
SKIN(kombi_s) { D r = hy(fabs(q.x) - .56, q.y + .56); if (r < .20 && fabs(q.z) > .24) { SET(r < .10 ? *l * 1.2 : *l * .3, r < .10 ? 4 : 5); return; } if (fabs(q.y + .42) < .05) { *m = 4; return; } if (q.x < -.80 && hy(q.y + .16, fabs(q.z) - .27) < .11) { SET(1, 4); return; } int front = q.x < -.8; if (q.y > .12 && q.y < .38) { D u = front ? q.z * 2.4 + .5 : q.x * 2.6 + .5; if (fabs(fract(u) - .5) < .38) { SET(.12 + .75 * (fabs(fract((q.x + q.z + q.y) * 1.5) - .4) < .08), 3); return; } } D belt = front ? .06 - .55 * (.36 - fabs(q.z)) : .04; if (fabs(q.y - belt) < .028) { SET(1, 4); return; } *m = q.y > belt ? 4 : 2; if (*m == 4) *l *= .95; }
SDF(megaphone) { p = rz(p, -.25); D t = cl((-p.x + .35) / 1.15, 0, 1), r = hy(p.y - .15, p.z), R = .12 + .46 * pow(t, 1.5), d = max2(fabs(r - R) - .03, max2(-.80 - p.x, p.x - .35)) * .6; d = min2(d, cylx(p, .15, 0, .15, .30, .72)); d = min2(d, hy(hy(p.y - .15, p.z) - .58, p.x + .80) - .04); d = min2(d, cap(p, v(.42, .05, 0), v(.50, -.52, 0), .075, .075)); return min2(d, box(p, .40, -.16, .0, .03, .07, .04, .01)); }
SKIN(megaphone_s) { q = rz(q, -.25); D r = hy(q.y - .15, q.z); if (q.x > .28) { *m = q.y < 0 ? 3 : 2; return; } if (q.x < -.74 && r > .5) { *m = 2; return; } *m = 4; if (dot(v(0, q.y - .15, q.z), v(0, k.y, k.z)) < 0) SET(*l * .5, 5); }
OVER(megaphone_o) { if (*m) return; D u = -.86 - x * cos(.25) + y * sin(.25) * 0, a = atan2(y - .32, -x - .62), r = hy(y - .32, x + .62); (void)u; if (x < -.80 && fabs(a) < .75 && fabs(fract(r * 6.5) - .5) < .18) SET(.8, 2); }
SDF(cctv) { V q = rz(off(p, -.10, .16, 0), .22); D d = box(q, 0, 0, 0, .66, .22, .22, .05); d = min2(d, box(q, -.05, .25, 0, .76, .03, .28, .02)); d = min2(d, cylx(q, 0, 0, .17, -.76, -.6)); d = max2(d, -cylx(q, 0, 0, .13, -.9, -.70)); d = min2(d, sph(q, -.60, 0, 0, .14)); d = min2(d, cap(p, v(.15, 0, 0), v(.42, -.42, 0), .06, .06)); d = min2(d, cap(p, v(.42, -.42, 0), v(.86, -.42, 0), .06, .06)); return min2(d, box(p, .92, -.42, 0, .05, .28, .22, .02)); }
SKIN(cctv_s) { V p = rz(off(q, -.10, .16, 0), .22); if (p.x < -.62 && hy(p.y, p.z) < .135) { SET(hy(p.y - .05, p.z - .05) < .03 ? 1 : .05 + .5 * (hy(p.y, p.z) < .06), 2); return; } if (p.z > .2 && hy(p.x + .45, p.y + .08) < .05) { SET(1, 2); return; } *m = q.x > .3 && q.y < -.1 ? 3 : 4; if (p.y > .22) *m = 3; if (p.z > .2 && p.x > .1 && p.x < .5 && fabs(fract(p.y * 14) - .5) < .2 && fabs(p.y) < .13) *l *= .3; }
OVER(cctv_o) { if (*m || x > -.72) return; D d = -.72 - x, c = .02 - d * .22; if (fabs(y - c) < .06 + d * .55) SET(cl(.45 - d * .9, .06, .5), 2); }
SDF(trash) { D a = atan2(p.z, p.x), d = taper(p, .38 + .02 * cos(a * 18), .48 + .02 * cos(a * 18), -.92, .34); d = min2(d, tory(p, .34, .49, .035)); d = max2(d, -max2(hy(p.x, p.z) - .44, .1 - p.y)); V q = rz(off(p, .14, .58, 0), .28); d = min2(d, max2(ell(q, 0, 0, 0, .55, .17, .55), -q.y)); d = min2(d, tory(q, 0, .54, .03)); d = min2(d, torz(q, 0, .19, 0, .09, .025)); return min2(d, box(rz(off(p, -.34, .42, .10), .5), 0, 0, 0, .10, .16, .10, .03)) * .85; }
SKIN(trash_s) { *m = 3; if (q.y > .28 && q.x < -.2 && hy(q.x, q.z) < .5 && q.y < .62) { *m = 2; return; } if (q.y > .45) return; if (q.z > .1 && q.y < .1 && q.y > -.65) { D a = atan2(q.x, q.z); static const char *const s[] = {"#...#.###.#..#", "##..#.#.#.#.#.", "#.#.#.#.#.##..", "#..##.#.#.#.#.", "#...#.###.#..#"}; if (pix(s, 14, 5, a / 1.7 + .5, (q.y + .55) / .5)) SET(*l * .6 + .4, 2); } if (fabs(q.y + .3) < .0) *l = 0; }

// ---- heavier stuff
SDF(katana) { V q = rz(p, .80); D x = q.x + .10 * q.y * q.y - .05, y = q.y, b = max2(fabs(x) - .05 * cl((.99 - y) * 9, 0, 1), max2(-.38 - y, y - .97)), d = ext(b, q.z - .08, .012) * .8; D x2 = x; d = min2(d, max2(hy(x2, (q.z - .08)) - .052, max2(-.97 - y, y + .42))); d = min2(d, ext(hy(x2, 0) - .13, y + .40, .022)); d = max2(d, -9); V s = rz(p, -.80); D xs = s.x - .10 * s.y * s.y + .05; return min2(d, max2(hy(xs, (s.z + .10) * .8) - .058, fabs(s.y) - .92) * .9); }
SKIN(katana_s) { V p = rz(q, .80), s = rz(q, -.80); if (q.z < .0 || (fabs(s.x - .10 * s.y * s.y + .05) < .075 && q.z < .02)) { SET(*l * .8, fabs(s.y - .5) < .10 ? 2 : 1); if (fabs(s.y - .5) < .10) *l *= fract(s.y * 25) < .5 ? .6 : 1.2; return; } if (p.y > -.375) { D x = p.x + .10 * p.y * p.y - .05; SET(x < 0 ? 1 : .48 + .1 * sin(p.y * 40), 4); return; } if (p.y > -.43) { *m = 2; *l += .1; return; } D x = p.x + .10 * p.y * p.y - .05; SET(*l * (fabs(fract(p.y * 9 + x * 5) - .5) < .16 || fabs(fract(p.y * 9 - x * 5) - .5) < .16 ? 1.2 : .3), 2); }
SDF(handcuffs) { D d = 9; for (int i = -1; i < 2; i += 2) { V q = ry(off(p, i * .56, .12 * i, 0), i * .25); d = min2(d, ext(fabs(hy(q.x, q.y) - .335) - .045, q.z, .05) - .015); d = min2(d, box(rz(q, i * .3), -i * .33, -.16, 0, .13, .13, .09, .03)); } for (int i = 0; i < 4; i++) { V q = off(p, -.15 + i * .10, -.20 + .03 * (i == 1 || i == 2) * -1 + .02 * i, 0); if (i & 1) q = v(q.x, q.z, q.y); d = min2(d, hy(hy(max2(fabs(q.x) - .035, 0), q.y) - .045, q.z) - .02); } return d * .95; }
SKIN(handcuffs_s) { *m = 3; *l = *l * 1.1 + .03; for (int i = -1; i < 2; i += 2) { V p = rz(ry(off(q, i * .56, .12 * i, 0), i * .25), i * .3); if (hy(p.x + i * .33, p.y + .13) < .03 || (fabs(p.x + i * .33) < .012 && fabs(p.y + .17) < .05)) *l = 0; } if (fabs(q.x) < .24) *m = 4; }
SDF(padlock) { D d = box(p, 0, -.38, 0, .56, .46, .22, .10); D s = p.y > .36 ? hy(hy(p.x, p.y - .36) - .34, p.z) - .085 : min2(hy(fabs(p.x) - .34, p.z) - .085, 9); d = min2(d, max2(s, -.1 - p.y)); return max2(d, -min2(disc(p, 0, -.32, .22, .09, .12), box(p, 0, -.48, .22, .035, .14, .12, 0))); }
SKIN(padlock_s) { if (q.y > .09) { *m = 3; return; } *m = 2; if (q.z < .205 && hy(q.x, q.y + .38) < .26) { *l *= .15; return; } if (fabs(fabs(q.y + .38) - .37) < .02) *l *= .4; if (hy(fabs(q.x) - .43, fabs(q.y + .38) - .30) < .035) SET(1, 4); }
SDF(key) { p = rz(p, .85); D d = torz(p, 0, .62, 0, .25, .07); for (int i = 0; i < 3; i++) d = min2(d, torz(p, .27 * cos(M_PI / 2 + i * 2.094), .62 + .27 * sin(M_PI / 2 + i * 2.094), 0, .08, .035)); d = min2(d, cap(p, v(0, .35, 0), v(0, -.92, 0), .062, .062)); d = min2(d, min2(cyl(p, .10, .22, .30), cyl(p, .10, .10, .15))); return min2(d, min2(box(p, .16, -.82, 0, .14, .055, .035, .01), min2(box(p, .13, -.62, 0, .11, .05, .035, .01), box(p, .27, -.75, 0, .035, .11, .035, .01)))); }
SKIN(key_s) { *m = 2; *l = *l * 1.1 + .03; q = rz(q, .85); if (q.y < .32 && q.y > .08) *m = 4; }
static D wad(V p) { D r = box(p, 0, 0, 0, .62, .17, .30, .03); return min2(r, box(p, 0, 0, 0, .11, .185, .315, .02)); }
#define W1 ry(off(p, 0, -.52, 0), .10)
#define W2 ry(off(p, .04, -.18, .02), -.25)
#define W3 ry(off(p, -.05, .16, 0), .35)
SDF(cash) { return min2(wad(W1), min2(wad(W2), wad(W3))); }
SKIN(cash_s) { V p = q, a = W1, b = W2, c = W3, w = wad(c) < .01 ? c : wad(b) < .01 ? b : a; if (fabs(w.x) < .115) { SET(*l * 1.1 + .05, 2); return; } if (fabs(w.y) < .165) { SET(*l * (fabs(fract(w.y * 17) - .5) < .22 ? .45 : 1), 4); return; } if (k.y > .5) { D e = fabs(fabs(w.x) - .36); SET(*l * (fabs(w.z) > .24 || fabs(w.x) > .56 ? 1 : hy(e, w.z) < .11 ? 1.1 : .5), hy(e, w.z) < .11 ? 4 : 1); } }
SDF(coin) { D d = disc(p, 0, 0, 0, .82, .10) - .02; d = max2(d, -max2(hy(p.x, p.y) - .68, .07 - p.z)); D a = atan2(p.y, p.x) - M_PI / 2, r = hy(p.x, p.y), t = fabs(fract(a * 5 / (2 * M_PI)) - .5) * 2; return min2(d, max2(r - .24 - .30 * pow(t, 1.6), fabs(p.z) - .105)) * .8; }
SKIN(coin_s) { D r = hy(q.x, q.y); *m = 2; if (r > .80) *l *= fabs(fract(atan2(q.y, q.x) * 9) - .5) < .2 ? .35 : 1; else if (q.z > .095 && r < .6) SET(*l * 1.1 + .1, 4); else if (r < .68) *l *= .55; }
SDF(tomb) { D d = ext(max2(p.y > .30 ? hy(p.x, p.y - .30) - .52 : fabs(p.x) - .52, -.90 - p.y), p.z, .13) - .02; d = min2(d, box(p, 0, -.84, 0, .68, .09, .26, .03)); d = min2(d, ell(p, 0, -.94, .55, .5, .13, .42) + .02 * bump(p, 18)); return d + .008 * bump(p, 13); }
SKIN(tomb_s) { *m = 3; if (q.z > .1 && q.y > -.7 && q.y < .8 && q.z < .2) { static const char *const s[] = {"###..#..###.", "#..#.#..#..#", "###..#..###.", "#.#..#..#...", "#..#.#..#..."}; if (pix(s, 12, 5, (q.x + .36) / .72, (q.y - .12) / .36)) { *l = 0; return; } if (fabs(q.y + .06) < .02 && fabs(q.x) < .3) *l *= .2; if (fabs(q.x - .26 - .08 * sin(q.y * 17)) < .012 && q.y < -.05) *l *= .15; } if (q.y < -.86 || q.z > .3) SET(*l * 1.1, 1); }
SDF(chess) { D d = taper(p, .44, .40, -.95, -.80) - .02; d = min2(d, taper(p, .36, .20, -.78, -.60)); d = min2(d, taper(p, .20, .13, -.62, .05)); d = min2(d, tory(p, .08, .16, .055)); d = min2(d, tory(p, .18, .13, .04)); d = min2(d, taper(p, .13, .27, .18, .55)); d = min2(d, max2(ell(p, 0, .55, 0, .27, .12, .27), .55 - p.y)); d = min2(d, min2(box(p, 0, .80, 0, .045, .17, .04, .01), box(p, 0, .83, 0, .13, .045, .04, .01))); return d * .9; }
SKIN(chess_s) { *m = q.y > .64 || fabs(q.y - .08) < .06 || fabs(q.y + .79) < .03 ? 2 : 1; }
SDF(ring) { D d = torz(p, 0, -.28, 0, .52, .085); d = min2(d, taper(off(p, 0, .24, 0), .10, .24, 0, .20)); return min2(d, diamond(mul(off(p, 0, .60, 0), 2.35)) / 2.35); }
SKIN(ring_s) { if (diamond(mul(off(q, 0, .60, 0), 2.35)) < .03) { diamond_s(mul(off(q, 0, .60, 0), 2.35), k, l, m); *l += .12; } else *m = 2; }
OVER(ring_o) { D a = fabs(x - .52), b = fabs(y - .86); if (a * b < .0012 && a + b < .16) SET(1, 4); a = fabs(x + .55); b = fabs(y - .62); if (a * b < .0009 && a + b < .11) SET(.9, 4); }
SDF(shades) { V a = ax(p); D r = b2(a.x - .50, p.y + .04 * a.x, .40, .25, .10); r = max2(r, -(p.y + .30) - .0 * a.x + .5 * max2(a.x - .72, 0) - .02); D z = p.z + .22 * a.x * a.x; D d = ext(r, z, .035) - .015; d = min2(d, ext(b2(p.x, p.y - .12, .16, .05, .03), z, .035)); return min2(d, cap(a, v(.90, .10, -.20), v(.86, .06, -.98), .035, .035)) * .85; }
SKIN(shades_s) { D a = fabs(q.x), r = b2(a - .50, q.y + .04 * a, .40, .25, .10); if (r < -.045 && q.z + .22 * a * a > .02) { D g = (q.y + .25) / .5; SET(.07 + .55 * sq(cl(1 - g, 0, 1)) + (fabs(fract((q.x - q.y * .6) * 2.2) - .5) < .06 ? .7 : 0), 2); } else *m = 1; }

// ---- beasts
SDF(snake) {
    D d = tory(p, -.76, .64, .17); d = min2(d, tory(off(p, .03, 0, 0), -.48, .52, .155)); d = min2(d, tory(off(p, 0, 0, -.02), -.22, .39, .14)); d = sm(d, cap(p, v(.30, -.14, .12), v(.12, .22, -.10), .13, .12), .05); d = sm(d, cap(p, v(.12, .22, -.10), v(0, .54, .12), .12, .12), .06); d = sm(d, ell(p, 0, .60, .26, .20, .13, .27), .06); return min2(d, cap(p, v(.70, -.80, .2), v(.96, -.84, .42), .09, .01));
}
SKIN(snake_s) { if (q.y > .48 && q.z > .1) { D a = fabs(q.x); if (hy(a - .13, q.y - .67) < .045) { SET(1, 2); if (a > .125 && a < .14) *l = 0; return; } if (fabs(q.y - .56) < .012 && q.z > .25) { *l = 0; return; } } D a = atan2(q.z, q.x), u = a * 7, w = q.y * 13; if (q.y > -.05) { u = q.y * 12; w = atan2(q.x, q.z) * 2; } int s = fabs(fract(u) - .5) + fabs(fract(w) - .5) < .34; *m = s ? 2 : 1; *l *= s ? 1.1 : .85; }
OVER(snake_o) { if (seg(x, y, .0, .47, -.02, .33) < .013 || seg(x, y, -.02, .33, -.08, .27) < .012 || seg(x, y, -.02, .33, .04, .27) < .012) SET(1, 2); }
SDF(spider) { V a = ax(p); D d = ell(p, 0, .22, -.12, .33, .40, .36); d = min2(d, ell(p, 0, -.24, .05, .22, .20, .22)); d = min2(d, ell(p, 0, -.44, .10, .13, .12, .13)); static const D L[4][4] = {{.62, -.62, .42, -.96}, {.78, -.22, .92, -.70}, {.78, .24, .97, .02}, {.58, .52, .80, .92}}; for (int i = 0; i < 4; i++) { V s = v(.14, -.30 + .06 * i, .05), kn = v(L[i][0], L[i][1], .32), e = v(L[i][2], L[i][3], -.05); d = min2(d, min2(cap(a, s, kn, .038, .032), cap(a, kn, e, .032, .012))); } return min2(d, cap(p, v(0, .55, -.1), v(0, 1.4, -.1), .008, .008)); }
SKIN(spider_s) { D a = fabs(q.x); if (q.y > .6 && a < .03) { *m = 5; return; } if (q.y > -.1 && a < .32 && q.z > -.1) { D w = fabs(q.y - .20); if (a < .03 + w * .9 && w < .17) { SET(*l * .5 + .5, 2); return; } } if (q.y < -.40 && a < .12 && hy(a - .05, q.y + .46) < .03) { SET(1, 4); return; } *m = a > .3 && fabs(fract(q.y * 5) - .5) < .12 ? 2 : 1; }
SDF(pigeon) { D d = ell(rz(off(p, .06, -.12, 0), .45), 0, 0, 0, .56, .36, .33); d = sm(d, cap(p, v(-.28, .10, 0), v(-.40, .48, 0), .20, .15), .12); d = sm(d, sph(p, -.42, .58, 0, .185), .05); d = min2(d, cap(p, v(-.58, .55, 0), v(-.74, .49, 0), .05, .018)); d = sm(d, box(rz(off(p, .72, -.44, 0), .52), 0, 0, 0, .30, .04, .14, .03), .06); d = min2(d, ell(rz(off(p, .16, -.10, .28), .50), 0, 0, 0, .46, .22, .09)); V a = v(p.x, p.y, fabs(p.z) - .13); d = min2(d, cap(a, v(-.02, -.42, 0), v(-.04, -.86, 0), .032, .028)); d = min2(d, min2(cap(a, v(-.04, -.88, 0), v(-.24, -.91, .06), .026, .015), cap(a, v(-.04, -.88, 0), v(-.22, -.91, -.08), .026, .015))); return min2(d, cig(p, v(-.70, .47, .05), v(-.96, .40, .12), .024, .030)); }
SKIN(pigeon_s) { if (cig(q, v(-.70, .47, .05), v(-.96, .40, .12), .024, .030) < .01) { SET(q.x < -.91 ? 1 : *l * .5 + .5, q.x < -.91 ? 2 : 4); return; } if (q.x < -.58 && q.y > .40) { SET(*l, 5); return; } D e = hy(q.x + .46, q.y - .62); if (q.z > 0 && e < .06) { SET(e < .025 ? 0 : 1, 2); return; } if (q.y < -.42 && fabs(q.x + .1) < .2) { *m = 2; return; } if (q.y > .02 && q.y < .38 && q.x < -.1) { SET(*l * (.7 + .5 * (sin(q.y * 30 + q.x * 14) > 0)), sin(q.y * 9 + q.x * 5) > 0 ? 1 : 2); return; } V p = rz(off(q, .16, -.10, .28), .50); *m = 3; if (q.z > .22 && (fabs(p.x - .10 - p.y * .4) < .045 || fabs(p.x - .28 - p.y * .4) < .04)) SET(*l * .3, 5); }
OVER(pigeon_o) { smoke(x, y, -.95, .44, 1, .10, l, m); }
SDF(shark) { D x = p.x, d = ell(p, -.12, 0, 0, .78, .29, .27); d = sm(d, cap(p, v(.30, .0, 0), v(.84, .05, 0), .16, .045), .12); d = min2(d, ext(max2(max2(-(x + .22) * .95 + (p.y - .2) * .62, x - .26 + (p.y - .2) * .1 - .02), .15 - p.y) , p.z, .02) * .8 + 9 * (p.y > .72)); V t = off(p, .82, .05, 0); d = min2(d, ext(max2(fabs(t.x - .42 * fabs(t.y)) - .10 + .14 * fabs(t.y), fabs(t.y + -.06) - .42), p.z, .018) * .75); V a = v(x, p.y, fabs(p.z)); d = sm(d, cap(a, v(-.22, -.14, .20), v(.12, -.46, .46), .10, .03), .04); V mo = rz(off(p, -.72, -.17, 0), .30); return max2(d, -box(mo, 0, 0, 0, .26, .055, .5, .04)); }
SKIN(shark_s) { D e = hy(q.x + .56, q.y - .07); V p = rz(off(q, -.72, -.17, 0), .30); if (q.z > 0 && e < .04) { *l = 0; return; } if (q.z > 0 && fabs(p.x) < .29 && fabs(p.y) < .10) { if (fabs(p.y) > .02 && fabs(fract(p.x * 15) - .5) < (fabs(p.y) - .01) * 7) { SET(1, 4); return; } if (fabs(p.y) < .05) { SET(.10, 2); return; } } if (q.x > -.38 && q.x < -.18 && fabs(q.y) < .13 && fabs(fract(q.x * 17) - .5) < .14) { *l *= .15; return; } *m = q.y < -.04 - .03 * sin(q.x * 9) && fabs(q.x) < .75 && fabs(q.z) < .27 ? 4 : 3; }
OVER(shark_o) { if (*m) return; if (y < -.62 && y > -.97 && sin(x * 9 + 4 * sin(y * 24)) + sin(y * 46) > .8) SET(.55, 3); if (hash(floor(x * 17), floor(y * 9)) > .985) SET(.6, 5); }
SDF(rose) { V b = off(p, 0, .46, 0); D r = hy(b.x, b.z), a = atan2(b.z, b.x), s = fract((a + 2.2 * r * 5 - b.y * 2.4) / (2 * M_PI) * 2.0), d = ell(b, 0, 0, 0, .44, .40, .44) + .055 * s; d = max2(d, -(r - .30 + .9 * max2(.42 - b.y, 0)) * 0 - 9); d = min2(d, ell(b, 0, -.30, 0, .24, .16, .24)); d = min2(d, min2(cap(p, v(0, .15, 0), v(.05, -.35, 0), .038, .038), cap(p, v(.05, -.35, 0), v(-.03, -.96, 0), .038, .038))); d = min2(d, ell(rz(off(p, .30, -.24, .05), .55), 0, 0, 0, .28, .115, .035)); d = min2(d, ell(rz(off(p, -.27, -.48, .05), -.5), 0, 0, 0, .26, .105, .035)); return min2(d, min2(cap(p, v(.04, -.12, 0), v(.13, -.06, .02), .03, .004), cap(p, v(0, -.70, 0), v(.10, -.64, .02), .03, .004))) * .6; }
SKIN(rose_s) { if (q.y < .14 && hy(q.x, q.z) < .5 && !(ell(off(q, 0, .46, 0), 0, 0, 0, .46, .42, .46) < .02 && q.y > .16)) { *m = 1; if (fabs(q.x) > .08) { V p = q.x > 0 ? rz(off(q, .30, -.24, .05), .55) : rz(off(q, -.27, -.48, .05), -.5); if (fabs(p.y) < .012) *l *= .3; } return; } V b = off(q, 0, .46, 0); D r = hy(b.x, b.z), a = atan2(b.z, b.x), s = fract((a + 2.2 * r * 5 - b.y * 2.4) / (2 * M_PI) * 2.0); SET(*l * (s < .10 || s > .92 ? .25 : 1.1), 2); }
SDF(horns) { D d = box(p, 0, -.28, 0, .33, .30, .13, .11); d = sm(d, cap(p, v(0, -.5, 0), v(0, -.98, 0), .19, .20), .08); d = sm(d, cap(p, v(-.25, -.05, 0), v(-.36, .78, -.02), .10, .085), .03); d = sm(d, cap(p, v(.26, -.08, 0), v(.42, .62, -.02), .09, .075), .03); d = min2(d, cap(p, v(-.085, .04, .02), v(-.075, .06, .16), .105, .10)); d = min2(d, cap(p, v(-.075, .06, .17), v(-.06, -.20, .19), .10, .09)); d = min2(d, cap(p, v(.10, .02, .02), v(.10, .03, .15), .10, .095)); d = min2(d, cap(p, v(.10, .03, .16), v(.09, -.20, .18), .095, .085)); return min2(d, min2(cap(p, v(-.36, -.38, .08), v(-.22, -.24, .24), .11, .09), cap(p, v(-.22, -.24, .24), v(.08, -.20, .29), .09, .08))); }
SKIN(horns_s) { *m = 4; if (q.y < -.70 && q.y > -.90) { SET(*l * (fabs(fract(atan2(q.x, q.z) * 2.4) - .5) < .2 && q.y < -.75 && q.y > -.85 ? 1.5 : .4), 2); return; } if (hy(q.x + .355, q.y - .76) < .075 && q.z > .02) { SET(*l * .8, 1); return; } if (hy(q.x - .415, q.y - .61) < .065 && q.z > .02) SET(*l * .8, 1); }
SDF(alien) { V a = ax(p); D d = ell(p, 0, .34, 0, .62, .56, .54); d = sm(d, ell(p, 0, -.20, .12, .32, .46, .32), .22); d = sm(d, cap(p, v(0, -.5, -.08), v(0, -.85, -.1), .13, .15), .08); d = min2(d, ell(p, 0, -1.02, -.1, .62, .22, .3)); V e = rz(off(a, .27, .10, .42), -.62); d = max2(d, -ell(e, 0, 0, 0, .15, .255, .16)); d = min2(d, ell(rz(off(a, .27, .10, .36), -.62), 0, 0, 0, .15, .255, .16)); return min2(d, cig(p, v(.06, -.45, .36), v(.44, -.54, .74), .032, .045)); }
SKIN(alien_s) { if (cig(q, v(.06, -.45, .36), v(.44, -.54, .74), .032, .045) < .01) { D h = along(q, v(.06, -.45, .36), v(.44, -.54, .74)); SET(h > .88 ? 1 : *l * .4 + .5, h > .88 ? 2 : 4); return; } V e = rz(off(ax(q), .27, .10, .36), -.62); if (ell(e, 0, 0, 0, .15, .255, .16) < .012) { SET(hy(q.x < 0 ? e.x - .03 : e.x + .03, e.y - .09) < .05 ? 1 : .04 + .22 * cl(-e.y * 3, 0, 1), 2); return; } if (fabs(q.y + .45) < .013 && fabs(q.x) < .13 && q.z > .2) *l = 0; if (hy(fabs(q.x) - .035, q.y + .24) < .015 && q.z > .2) *l = 0; if (q.y < -.88) *m = 3; }
OVER(alien_o) { smoke(x, y, .47, -.44, .98, .12, l, m); }
SDF(duck) { D d = ell(p, .10, -.42, 0, .66, .40, .46); d = sm(d, cap(p, v(.55, -.35, 0), v(.86, -.02, 0), .20, .05), .1); d = sm(d, sph(p, -.30, .30, 0, .40), .08); d = min2(d, sm(ell(p, -.74, .22, 0, .20, .055, .17), ell(p, -.70, .16, 0, .15, .05, .13), .02)); return sm(d, ell(rz(v(p.x - .20, p.y + .34, fabs(p.z) - .42), .25), 0, 0, 0, .36, .20, .10), .03); }
SKIN(duck_s) { if (q.x < -.60 && q.y < .30 && q.y > .05 && hy(q.x + .3, q.y - .3) > .36) { SET(*l * (fabs(q.y - .185) < .012 ? .2 : 1.1), 1); return; } D e = hy(q.x + .46, q.y - .40); *m = 2; if (q.z > 0 && e < .075) SET(hy(q.x + .48, q.y - .43) < .025 ? 1 : 0, 4); }
OVER(duck_o) { if (y > -.60) return; D w = sin(x * 8 + 3 * sin(y * 22)) + sin(y * 48); if (y < -.66 + .03 * sin(x * 9)) SET(w > .5 ? .7 : .16, 3); if (y < -.97) *l = 0; }

// ---- weird
SDF(pyramid) { D y = p.y, a = max2(fabs(p.x), fabs(p.z)); D d = max2(a * .80 + y * .60 - .20 + .012 * (fract(y * 7) < .12), max2(-.80 - y, y - .10)); V q = off(p, 0, .14, 0); return min2(d, max2(a * .80 + q.y * .60 - .20 , max2(.17 - y, y - .9))) * .9; }
SKIN(pyramid_s) { if (q.y > .155) { D x = fabs(q.x) > fabs(q.z) ? q.z : q.x; D e = hy(x / .11, (q.y - .27) / .055); SET(e < .45 ? 0 : e < 1 ? 1 : *l * .7 + .3, e < 1 ? 4 : 2); return; } D x = fabs(q.x) > fabs(q.z) ? q.z : q.x, r = floor(q.y * 7); *m = 2; if (fract(q.y * 7) < .14 || fabs(fract(x * 4 + .5 * fmod(r + 20, 2)) - .5) < .035) *l *= .3; else *l *= .8 + .3 * hash(floor(x * 4 + .5 * fmod(r + 20, 2)), r); }
OVER(pyramid_o) { if (*m) return; D a = atan2(y - .36, x), r = hy(x, y - .36); if (r > .42 && r < .95 && y > .15 && fabs(fract(a * 16 / (2 * M_PI)) - .5) < .10) SET(.9 - .6 * (r - .42), 4); }
SDF(candle) { D a = atan2(p.z, p.x), d = cyl(p, .24, -.80, .22) - .02; d = max2(d, -ell(p, 0, .26, 0, .17, .10, .17)); for (int i = 0; i < 6; i++) { D b = i * 1.05 + .3, h = .05 - .13 * (i * 7 % 5); d = sm(d, cap(p, v(.25 * cos(b), .20, .25 * sin(b)), v(.27 * cos(b), h, .27 * sin(b)), .045, .06), .04); } (void)a; d = min2(d, cap(p, v(0, .15, 0), v(.02, .34, 0), .014, .014)); d = min2(d, max2(ell(p, 0, -.76, 0, .66, .16, .66), -ell(p, 0, -.66, 0, .60, .14, .60))); return min2(d, torz(p, .72, -.74, 0, .12, .03)); }
SKIN(candle_s) { D r = hy(q.x, q.z); if (r > .36 || q.y < -.80) { *m = 3; return; } if (r < .03 && q.y > .2) { *l = .1; return; } SET(*l * .85 + .45 * cl((q.y + .35) * 1.2, 0, 1), 4); }
OVER(candle_o) { D fy = y - .24, w = .125 * pow(cl(1 - fy / .62, 0, 1), .75) * (1 - exp(-(fy + .03) * 16)), e = fabs(x - .02 - .04 * sin(fy * 8) * fy); if (fy > -.02 && e < w) SET(1 - .3 * e / w, e < w * .55 && fy < .36 ? 4 : 2); else if (!*m) { D g = .42 * exp(-sq(x / .42) - sq((y - .46) / .40)); if (g > .10) SET(g, 2); } }
SDF(hockey) { D d = ell(p, 0, .04, 0, .66, .88, .50); d = max2(d, -ell(p, 0, .04, -.12, .60, .82, .50)); V a = ax(p); D h = ell(v(a.x, p.y, 0), .25, .20, 0, .145, .10, 1); static const D o[][2] = {{.0, .62}, {.16, .54}, {.30, .46}, {.44, .10}, {.46, -.06}, {.10, -.28}, {.24, -.30}, {.0, -.44}, {.16, -.48}, {.08, -.64}}; for (int i = 0; i < 10; i++) h = min2(h, hy(a.x - o[i][0], p.y - o[i][1]) - .042); return max2(d, -max2(h, -p.z)); }
SKIN(hockey_s) { D a = fabs(q.x); if (q.z < .02 || dot(q, k) < 0) { SET(*l * .15, 5); return; } *m = 4; D t = q.y - .72; if (a < .10 + t * .5 && q.y > .56 && q.y < .9) SET(*l, 2); if (a > .34 && a < .60 && fabs(q.y + .14 - (a - .34) * .4) < .06 * (a - .30) * 5) SET(*l, 2); }

// ---- y2k, bitch
SDF(flip) { V q = rx(off(p, 0, -.06, .0), -.28); D d = box(off(p, 0, -.50, .0), 0, 0, 0, .40, .44, .09, .09); d = min2(d, box(q, 0, .50, 0, .40, .46, .075, .09)); d = min2(d, cylx(p, -.05, .01, .085, -.36, .36)); d = min2(d, cap(q, v(.28, .92, -.04), v(.28, 1.06, -.04), .05, .04)); for (int i = 0; i < 12; i++) d = min2(d, box(p, -.22 + .22 * (i % 3), -.42 - .125 * (i / 3), .09, .085, .04, .025, .025)); return min2(d, torz(p, 0, -.24, .09, .075, .02)); }
SKIN(flip_s) { V p = rx(off(q, 0, -.06, .0), -.28); *m = 3; if (q.y > .06) { if (p.z > .06 && fabs(p.x) < .29 && p.y > .20 && p.y < .82) { D x = p.x, y = p.y - .50; if (fabs(x) > .265 || fabs(y) > .285) { *l = .04; return; } if (y > .20) { SET(fract(x * 13) < .55 && x < -.02 ? .1 : .95, 4); return; } D r = hy(x * 1.1, y + .04); D h = fabs(x) * .9 + (y + .06) * .5; (void)h; SET(r < .15 && r > .10 ? 1 : r < .05 ? 1 : .22 + .3 * (y + .3), r < .15 ? 2 : 1); } else *l *= .9; return; } if (q.z > .095 && q.y < -.36) { SET(*l * .6 + .42, 4); return; } if (hy(q.x, q.y + .24) < .11 && q.z > .07) { SET(*l + .1, 2); return; } if (q.z > .07 && fabs(q.y + .24) < .05 && fabs(fabs(q.x) - .24) < .06) SET(*l, 1); }
SDF(cd) { D d = disc(p, 0, 0, 0, .86, .018) - .008; return max2(d, .12 - hy(p.x, p.y)); }
SKIN(cd_s) { D r = hy(q.x, q.y), a = atan2(q.y, q.x); if (r < .17) { SET(*l * .6, 5); return; } if (r < .29) { SET(*l * .4 + .1, 4); return; } if (r > .83) { SET(*l, 4); return; } D s = pow(fabs(cos(a - .85)), 22), t = pow(fabs(cos(a - 1.15)), 14), u = pow(fabs(cos(a - .50)), 14); D b = max2(s, max2(t * .85, u * .85)); SET(cl(.20 + .06 * sin(r * 70) + b * .85, 0, 1), s > .5 ? 4 : t > u && t > .12 ? 2 : u > .12 ? 3 : 1); }
SDF(beanie) { D a = atan2(p.z, p.x), d = max2(ell(p, 0, -.10, 0, .64, .82, .62) - .012 * cos(a * 26), -.24 - p.y); d = min2(d, max2(fabs(hy(p.x, p.z) - .60) - .08 - .014 * cos(a * 26), fabs(p.y + .36) - .19) - .02); return min2(d * .8, sph(p, 0, .80, 0, .17) + .025 * bump(p, 26)); }
SKIN(beanie_s) { if (q.y > .66) { *m = 2; return; } D a = atan2(q.x, q.z); if (q.y < -.15) { *m = 2; *l *= .75 + .25 * cos(a * 26); if (q.z > 0 && fabs(a) < .30 && fabs(q.y + .36) < .13) { static const char *const s[] = {".#####.", "#######", "#..#..#", "#..#..#", "###.###", ".#####.", ".#.#.#."}; SET(pix(s, 7, 7, a / .6 + .5, (q.y + .49) / .26) ? 1 : .08, 4); } return; } D w = q.y - .20 - .07 * (fabs(fract(a * 1.9) - .5) * 4 - 1); if (fabs(w) < .055) SET(*l * 1.1 + .05, 4); else if (fabs(w - .20) < .035) SET(*l, 2); else *l *= .7 + .3 * cos(a * 26); }
SDF(rv) { D x = p.x, y = p.y, z = p.z, d = box(p, .14, .08, 0, .82, .44, .40, .07); d = min2(d, box(p, -.62, .33, 0, .34, .19, .39, .08)); d = min2(d, box(p, -.70, -.22, 0, .24, .15, .37, .06)); V a = v(min2(fabs(x + .58), fabs(x - .52)), y + .40, fabs(z) - .32); d = max2(d, -max2(hy(a.x, a.y) - .185, -a.z - .1)); d = min2(d, disc(a, 0, 0, 0, .155, .07) - .01); return min2(min2(d, box(p, .1, .55, 0, .16, .05, .14, .02)), box(p, .14, -.32, 0, .80, .04, .38, .02)); }
SKIN(rv_s) { D r = hy(min2(fabs(q.x + .58), fabs(q.x - .52)), q.y + .40); if (r < .168 && fabs(q.z) > .2) { SET(r < .08 ? *l * 1.2 : *l * .3, r < .08 ? 4 : 5); return; } if (q.x < -.78 && q.y > -.12 && q.y < .14) { SET(.15 + .7 * (fabs(fract((q.z + q.y) * 2) - .5) < .1), 3); return; } if (q.x < -.92 && fabs(fabs(q.z) - .25) < .07 && fabs(q.y + .20) < .06) { SET(1, 4); return; } *m = 4; if (q.z > .38) { if (q.y > .06 && q.y < .32 && (fabs(q.x - .02) < .17 || fabs(q.x - .74) < .13)) { SET(.14 + .7 * (fabs(fract((q.x + q.y) * 2.4) - .5) < .1), 3); return; } if (fabs(q.x - .40) < .135 && q.y < .36) { if (fabs(q.x - .40) > .11 || q.y > .33) *l *= .3; else if (hy(q.x - .47, q.y + .02) < .02) *l = 0; else if (q.y > .12 && q.y < .27 && fabs(q.x - .4) < .07) SET(.15, 3); return; } D w = q.y + .10 + (q.x < -.3 ? .20 * (-.3 - q.x) * -1 : 0); if (fabs(w) < .045) SET(*l, 2); else if (fabs(w + .10) < .03) SET(*l, 1); } }
OVER(rv_o) { if (*m && *m != 5) return; if (hy(x - .66, y - .74) < .19 && !*m) SET(1, 2); if (!*m) { smoke(x, y, .07, .66, 1.0, .5, l, m); } }
SDF(flask) { D r = hy(p.x, p.z), y = p.y, d = max2((r - (.13 + .56 * pow(cl((.28 - y) / 1.08, 0, 1), .95))) * .8, max2(-.82 - y, y - .74)) - .02; d = min2(d, tory(p, .76, .15, .035)); return max2(d, -max2(r - .10, .45 - y)); }
SKIN(flask_s) { D r = hy(q.x, q.z), y = q.y; if (y > .70) { *m = 4; return; } if (y < -.18 + .03 * sin(q.x * 9)) { D b = 9; static const D u[][3] = {{-.2, -.6, .07}, {.1, -.42, .05}, {.28, -.66, .06}, {-.05, -.70, .04}, {-.28, -.38, .04}, {.05, -.27, .035}}; for (int i = 0; i < 6; i++) b = min2(b, fabs(hy(q.x - u[i][0], y - u[i][1]) - u[i][2])); SET(b < .014 && q.z > 0 ? 1 : cl(*l * .75 + .18, 0, .9), b < .014 && q.z > 0 ? 4 : 1); return; } if (fabs(y + .16) < .03) { SET(1, 1); return; } SET(*l * .34 + (*l > .9 ? .5 : 0) + .02, 3); if (q.z > 0 && q.x > .02 && q.x < .16 && fabs(fract(y * 8) - .5) < .10 && y < .3) SET(.9, 4); (void)r; }
OVER(flask_o) { smoke(x, y, 0, .74, 1, .5, l, m); }
SDF(crystals) { static const D c[][7] = {{0, -.1, 0, .05, 0, .24, .92}, {-.34, -.35, .1, .45, .1, .18, .60}, {.36, -.32, .05, -.50, .1, .17, .62}, {-.12, -.5, .38, .15, -.5, .14, .38}, {.24, -.52, .36, -.28, -.55, .13, .34}, {-.62, -.6, .12, .85, 0, .11, .36}, {.64, -.62, .1, -.9, 0, .11, .34}}; D d = 9; for (int i = 0; i < 7; i++) { V q = ry(rx(rz(off(p, c[i][0], -.75, c[i][2]), -c[i][3]), c[i][4]), i * .7); D h = c[i][6] * 1.62, a = max2(fabs(q.x), fabs(q.x) * .5 + fabs(q.z) * .866), r = c[i][5]; d = min2(d, max2(max2(a - r, a * .80 + (q.y - h) * .60), -.1 - q.y)); } return max2(min2(d, ell(p, 0, -.80, 0, .86, .16, .62) + .03 * bump(p, 10)), -.90 - p.y); }
SKIN(crystals_s) { if (q.y < -.68 && k.y > .2) { SET(*l * .8, 5); return; } D f = fract(q.x * 1.7 + q.y * .6 + k.x * 1.3 + k.z * .9); *m = 3; *l = cl(*l * (.70 + .5 * f) + (f > .86 ? .35 : 0) + .05, 0, 1); if (f > .86) *m = 4; else if (k.x > .5) *m = 1; }
OVER(crystals_o) { static const D s[][3] = {{-.50, .52, .15}, {.56, .34, .12}, {.28, .86, .10}}; for (int i = 0; i < 3; i++) { D a = fabs(x - s[i][0]), b = fabs(y - s[i][1]); if (a * b < .0010 && a + b < s[i][2]) SET(1, 4); } }
SDF(flame) { return skull(mul(off(p, 0, -.22, 0), 1.28)) / 1.28; }
SKIN(flame_s) { V p = mul(off(q, 0, -.22, 0), 1.28); if (hy((fabs(p.x) - .33) / .2, (p.y - .07) / .185) < .45 && p.z > 0) { SET(1, 2); return; } skull_s(p, k, l, m); *m = 4; }
OVER(flame_o) { if (*m && *l > .02) return; D b = -9, z = 0; static const D t[][4] = {{0, 1.0, .30, .1}, {-.30, .86, .24, 1.2}, {.32, .92, .24, 2.4}, {-.58, .60, .22, 3.1}, {.60, .66, .22, 4.2}, {-.72, .16, .18, 5}, {.74, .20, .18, .7}}; for (int i = 0; i < 7; i++) { D h = (y + .62) / (t[i][1] + .62); if (h < 0 || h > 1) continue; D c = t[i][0] * (.62 + .38 * h) + .09 * sin(h * 6 + t[i][3]) * h, w = t[i][2] * pow(1 - h, .75) * (1.1 - .3 * exp(-h * 9)), e = 1 - fabs(x - c) / w; if (e > b) b = e, z = h; } if (b > 0) SET(cl(.35 + b * .9 - z * .15, .2, 1), b > .62 ? 4 : b > .22 ? 2 : 1); }
SDF(star) { D a = atan2(p.x, p.y), r = hy(p.x, p.y), t = fabs(fract(a * 5 / (2 * M_PI)) - .5) * 2, R = .36 + .58 * pow(t, 1.5), f = 1 - cl(r / R, 0, 1); D s = max2(r - R, fabs(p.z) - .03 - .26 * f) * .55; return s; }
SKIN(star_s) { D h = .5 + .5 * k.y; *m = h > .62 ? 4 : h > .42 ? 3 : 1; *l = cl(*l * .5 + (h > .62 ? .5 * h : h > .48 ? .06 : .35 * h) , 0, 1); }
OVER(star_o) { static const D s[][3] = {{-.72, .72, .18}, {.78, -.62, .15}}; for (int i = 0; i < 2; i++) { D a = fabs(x - s[i][0]), b = fabs(y - s[i][1]); if (a * b < .0011 && a + b < s[i][2]) SET(1, 4); } }
SDF(tama) { D d = ell(p, 0, -.06, 0, .66, .78, .24); d = max2(d, -box(p, 0, .08, .30, .33, .30, .14, .04)); for (int i = -1; i < 2; i++) d = min2(d, disc(p, i * .24, -.46 - .06 * (i == 0), .17, .075, .05) - .01); d = min2(d, torz(p, 0, .80, 0, .08, .025)); for (int i = 0; i < 4; i++) { V q = off(p, .10 + .10 * i, .90 - .03 * i * i, 0); if (i & 1) q = v(q.x, q.z, q.y); d = min2(d, torz(q, 0, 0, 0, .055, .018)); } return d; }
SKIN(tama_s) { if (q.y > .74) { *m = 4; return; } if (q.z > .02 && fabs(q.x) < .33 && fabs(q.y - .08) < .30) { static const char *const s[] = {"..........", "..#....#..", "..######..", ".########.", ".#.####.#.", ".########.", ".###..###.", "..######..", "..#....#..", ".........."}; SET(pix(s, 10, 10, (q.x + .30) / .60, (q.y + .19) / .54) ? .06 : .78, 4); return; } if (q.y < -.36 && q.z > .19) { SET(*l + .1, 4); return; } D e = max2(fabs(q.x) - .33, fabs(q.y - .08) - .30); if (e < .09 && q.z > 0) *m = 2; else { *m = 1; if (hash(floor(q.x * 9), floor(q.y * 6)) > .86) SET(*l, 2); } }
static D wing(D x, D y, D *e) { D a = atan2(y + .02, x), r = hy(x, y + .02), R = a > -.12 ? .30 + .74 * pow(fabs(sin((a + .12) * 1.55 + .18)), .8) * (a < 1.35) : .28 + .48 * pow(fabs(sin((-a - .12) * 1.7 + .1)), .7) * (a > -1.45); *e = r / R; return (r - R) * .6; }
SDF(butterfly) { V a = ax(p); V q = ry(a, .42); D e, d = ext(wing(q.x, q.y, &e), q.z, .014); d = min2(d, ell(p, 0, -.06, .03, .055, .34, .07)); d = min2(d, sph(p, 0, .32, .04, .07)); return min2(d, min2(cap(a, v(.02, .36, .05), v(.17, .66, .12), .013, .011), sph(a, .18, .68, .12, .028))) * .8; }
SKIN(butterfly_s) { V a = ax(q), w = ry(a, .42); if (a.x < .075 || (a.x < .22 && q.y > .33 && q.z > .04)) { *m = 4; return; } D e; wing(w.x, w.y, &e); D n = atan2(w.y + .02, w.x); if (e > .86) { SET(fabs(fract(n * 4) - .5) < .16 && e < .97 ? 1 : *l * .22, 4); return; } if (fabs(fract(n * 2.2) - .5) < .05) { *l *= .2; return; } if (hy(w.x - .50, w.y - .42) < .10 || hy(w.x - .36, w.y + .38) < .08) { SET(1, 4); return; } *l = *l * .9 + .10; *m = e > .52 ? 1 : 2; }
SDF(barbed) { D d = heart(mul(p, 1.12)) / 1.12; for (int i = -1; i < 2; i++) { V q = rz(off(p, 0, i * .36 + .02, 0), .26 * (i ? i : 1)); D R = i == -1 ? .44 : i ? .74 : .78, a = atan2(q.z, q.x); d = min2(d, (hy(hy(q.x, q.z * 1.45) - R, q.y + .018 * sin(a * 24)) - .026) * .65); } return d; }
SKIN(barbed_s) { *m = 2; if (heart(mul(q, 1.12)) / 1.12 > .012) SET(*l + .2, 4); }
OVER(barbed_o) { for (int i = -1; i < 2; i++) for (int j = -1; j < 2; j++) { D R = i == -1 ? .22 : .42, cx = j * R, cy = i * .36 + .04 + cx * -.27 * (i ? i : 1) - .05; if (seg(x, y, cx - .04, cy - .075, cx + .04, cy + .075) < .013 || seg(x, y, cx + .05, cy - .06, cx - .05, cy + .06) < .013) SET(1, 4); } }
SDF(hoodie) { D d = ell(p, 0, .28, -.04, .52, .62, .50); d = sm(d, ell(p, 0, .72, -.12, .24, .22, .26), .12); d = max2(d, -ell(p, 0, .20, .42, .34, .46, .36)); d = sm(d, ell(p, 0, -.88, -.05, .96, .50, .46), .10); V a = ax(p); return min2(d, min2(cap(a, v(.17, -.38, .42), v(.19, -.80, .46), .024, .024), sph(p, 0, .18, -.02, .32))); }
SKIN(hoodie_s) { if (sph(q, 0, .18, -.02, .32) < .012) { SET(0, 5); D a = fabs(q.x) - .125; if (hy(a / 1.5, q.y - .22) < .035) SET(1, 2); return; } if (ell(q, 0, .20, .42, .34, .46, .36) < .02) { SET(*l * .45, 5); return; } if (fabs(fabs(q.x) - .18) < .032 && q.y < -.36 && q.y > -.83 && q.z > .38) { SET(*l * 1.1 + .1, 4); return; } *m = 1; if (q.y < -.55 && fabs(q.x) < .025) *l *= .3; }
OVER(hoodie_o) { D h = seg(x, y, .04, -.03, .24, -.09); if (h < .02) SET(x > .215 ? 1 : .85, x > .215 ? 2 : 4); smoke(x, y, .25, -.06, .98, .12, l, m); }

typedef struct { const char *name; D (*f)(V); void (*s)(V, V, D *, int *); void (*o)(D, D, D *, int *); D a, b, c, zoom, up, amb; int stars; V light; D floor; } Art;
#define L0 {-.6, .65, .6}
static const Art arts[] = {
    {"saturn", saturn, saturn_s, 0, .36, 0, .32, .76, 0, .04, 9, L0}, {"moon", moon, 0, 0, 0, 0, 0, 1.03, 0, .015, 8, {-1, .35, .2}}, {"blackhole", 0, 0, hole_o, .stars = 9}, {"galaxy", 0, 0, galaxy_o, .stars = 9},
    {"earth", earth, earth_s, 0, .2, .5, .3, 1.04, 0, .03, 8, {-.8, .5, .45}}, {"ufo", ufo, ufo_s, ufo_o, .32, 0, -.1, .80, 0, .16, 8, {-.35, .75, .75}}, {"rocket", rocket, rocket_s, rocket_o, 0, 0, -.5, .98, .12, .09, 9, L0}, {"astronaut", astro, astro_s, 0, 0, -.15, 0, 1, 0, .06, 8, L0},
    {"sunset", 0, 0, sunset_o, .stars = 4}, {"mountain", mountain, mountain_s, 0, .42, .62, 0, .82, .02, .08, 6, {-.75, .55, .35}}, {"storm", storm, storm_s, storm_o, 0, 0, 0, 1, 0, .08, 0, {-.5, .9, .5}}, {"bonsai", tree, tree_s, 0, 0, .1, 0, 1, 0, .06, 0, L0, -1.0},
    {"cactus", cactus, cactus_s, 0, .12, 0, 0, .98, 0, .06, 0, L0, -0.95}, {"torii", torii, torii_s, torii_o, 0, -.25, 0, .97, 0, .10, 3, L0, -0.98}, {"lighthouse", lighthouse, lighthouse_s, lighthouse_o, .1, 0, 0, 1, 0, .08, 7, L0}, {"campfire", fire, fire_s, fire_o, .25, 0, 0, 1, .03, .10, 4, {0, .9, .5}, -0.98},
    {"skull", skull, skull_s, 0, 0, -.22, 0, 1.02, .03, .09, 0, L0}, {"ghost", ghost, ghost_s, 0, 0, -.2, 0, 1, .02, .10, 5, L0}, {"cat", cat, cat_s, cat_o, 0, 0, 0, 1.02, 0, .10, 0, L0}, {"jellyfish", jelly, jelly_s, jelly_o, -.12, 0, 0, 1, 0, .12, 6, L0},
    {"whale", whale, whale_s, whale_o, .1, .25, 0, .98, 0, .08, 0, {-.4, .85, .5}}, {"mushroom", mush, mush_s, 0, -.14, 0, 0, .98, 0, .14, 0, L0, -0.95}, {"eye", eye, eye_s, 0, .06, .16, 0, 1.03, 0, .07, 0, L0},
    {"donut", donut, donut_s, 0, .85, 0, .35, 1.02, 0, .07, 0, L0}, {"cube", cube, cube_s, 0, .55, .72, 0, .98, 0, .12, 0, {-.55, .8, .5}}, {"tape", tape, tape_s, 0, .1, .3, -.12, .82, 0, .08, 0, L0}, {"coffee", coffee, coffee_s, coffee_o, .42, 0, 0, .95, 0, .06, 0, L0, -0.9},
    {"diamond", diamond, diamond_s, 0, .32, 0, 0, 1.12, .1, .06, 6, L0}, {"heart", heart, heart_s, 0, 0, .28, 0, 1.03, .04, .06, 0, L0}, {"hourglass", glass, glass_s, glass_o, 0, 0, 0, 1.08, 0, .09, 0, L0, -0.87}, {"terminal", crt, crt_s, 0, .16, .30, 0, .98, .06, .08, 0, L0, -0.87},
    {"gameboy", gameboy, gameboy_s, 0, .1, .35, -.12, .98, 0, .09, 0, L0}, {"floppy", floppy, floppy_s, 0, .15, .35, -.1, 1.02, 0, .08, 0, L0}, {"bulb", bulb, bulb_s, bulb_o, 0, 0, 0, 1, 0, .08, 0, L0},
    {"bomb", bomb, bomb_s, bomb_o, 0, 0, 0, 1, 0, .05, 0, L0, -0.9}, {"sword", sword, sword_s, sword_o, 0, .25, .22, 1, 0, .10, 5, L0}, {"crown", crown, crown_s, 0, .30, .2, 0, 1.05, 0, .08, 5, L0},
    {"joint", joint, joint_s, joint_o, .42, .15, 0, .98, .02, .10, 0, L0, -.78},
    {"spliffs", spliffs, spliffs_s, spliffs_o, .1, .2, 0, .98, -.02, .08, 0, L0},
    {"leaf", leaf, leaf_s, 0, .15, .3, 0, .98, .0, .10, 0, L0},
    {"bong", bong, bong_s, bong_o, .2, -.15, 0, .98, 0, .10, 0, L0, -.9},
    {"grinder", grinder, grinder_s, 0, .62, .1, 0, .98, .10, .07, 0, L0, -.70},
    {"papers", papers, papers_s, 0, .5, .3, 0, 1, .06, .08, 0, L0, -.52},
    {"lavalamp", lava, lava_s, lava_o, .12, 0, 0, .98, 0, .10, 0, L0, -.95},
    {"smokingskull", smoker, smoker_s, smoker_o, .02, -.28, 0, 1, .03, .08, 0, L0},
    {"smiley", smiley, smiley_s, 0, .05, .25, 0, .98, 0, .10, 0, L0},
    {"yinyang", yinyang, yinyang_s, 0, .2, .45, 0, 1.02, 0, .08, 4, L0},
    {"peace", peace, peace_s, 0, .15, .5, 0, 1.02, 0, .08, 0, L0},
    {"spraycan", spray, spray_s, spray_o, .22, .1, -.12, .96, 0, .08, 0, L0, -.93},
    {"sneaker", sneaker, sneaker_s, 0, .22, .30, 0, .96, .02, .09, 0, L0, -.71},
    {"snapback", snapback, snapback_s, 0, .30, -.60, 0, 1.0, .0, .08, 0, L0, -.45},
    {"boombox", boombox, boombox_s, 0, .18, .28, 0, .90, -.02, .08, 0, L0, -.68},
    {"skateboard", skate, skate_s, 0, .1, .35, 0, .96, 0, .08, 0, L0},
    {"dice", dice, dice_s, 0, .52, .1, 0, 1.10, .22, .08, 0, L0, -.68},
    {"knuckles", knuckles, knuckles_s, 0, .15, .30, .1, .98, .05, .08, 0, L0},
    {"revolver", revolver, revolver_s, 0, .05, .22, 0, .98, .0, .08, 0, L0},
    {"lighter", zippo, zippo_s, zippo_o, .15, .25, 0, .98, .02, .08, 0, L0, -.9},
    {"chain", chain, chain_s, 0, .05, .15, 0, .98, .02, .10, 0, L0},
    {"switchblade", switchblade, switchblade_s, 0, .1, .25, 0, .96, 0, .09, 0, L0},
    {"headphones", headphones, headphones_s, 0, .12, .55, 0, .98, -.02, .08, 0, L0},
    {"turntable", turntable, turntable_s, 0, .80, .15, 0, .92, .08, .08, 0, L0, -.34},
    {"mic", mic, mic_s, 0, .1, .2, 0, .98, .02, .08, 0, L0},
    {"speaker", speaker, speaker_s, 0, .18, .42, 0, .96, 0, .08, 0, L0, -.92},
    {"cone", cone, cone_s, 0, .30, .3, 0, .96, 0, .08, 0, L0, -.9},
    {"hydrant", hydrant, hydrant_s, 0, .20, .35, 0, .98, .04, .08, 0, L0, -.93},
    {"trafficlight", traffic, traffic_s, 0, .02, .42, 0, 1, 0, .08, 5, L0},
    {"streetlight", lamp, lamp_s, lamp_o, .28, .2, 0, .98, .02, .08, 5, L0, -.95},
    {"kite", kite, kite_s, kite_o, .05, .2, 0, 1, 0, .14, 4, L0},
    {"football", football, football_s, 0, .3, .3, 0, 1.0, .02, .08, 0, L0, -.80},
    {"basketball", basketball, basketball_s, 0, .3, .3, 0, 1.0, .02, .07, 0, L0, -.82},
    {"boxingglove", glove, glove_s, 0, .1, -.25, .1, 1.0, .10, .08, 0, L0},
    {"bat", bat, bat_s, 0, .1, .2, 0, .96, 0, .09, 0, L0},
    {"eightball", eightball, eightball_s, 0, .25, 0, 0, 1.0, 0, .06, 0, L0, -.84},
    {"pizza", pizza, pizza_s, 0, .1, .25, .15, 1.02, .08, .10, 0, L0},
    {"burger", burger, burger_s, 0, .22, 0, 0, 1.0, .02, .08, 0, L0, -.66},
    {"orelhao", orelhao, orelhao_s, 0, .12, .38, 0, .98, .0, .11, 4, L0, -.95},
    {"can", can, can_s, 0, .30, .1, -.1, .98, 0, .08, 0, L0, -.88},
    {"guitar", guitar, guitar_s, 0, .1, .2, 0, .98, -.02, .09, 0, L0},
    {"gamepad", gamepad, gamepad_s, 0, .1, .25, 0, .98, .05, .08, 0, L0},
    {"arcade", arcade, arcade_s, 0, .2, .52, 0, .98, 0, .10, 0, L0, -.95},
    {"phone", phone, phone_s, 0, .12, .40, .1, .98, .0, .09, 0, L0},
    {"robot", robot, robot_s, 0, .1, .30, 0, .98, .02, .08, 0, L0},
    {"gasmask", gasmask, gasmask_s, 0, .08, .25, 0, 1.02, .02, .08, 0, L0},
    {"satellite", satellite, satellite_s, 0, .3, .35, 0, .94, 0, .10, 9, L0},
    {"car", car, car_s, 0, .30, -.52, 0, .92, .18, .09, 0, L0, -.62},
    {"kombi", kombi, kombi_s, 0, .22, -.55, 0, .92, .08, .09, 0, L0, -.75},
    {"megaphone", megaphone, megaphone_s, megaphone_o, .1, -.45, 0, .98, -.05, .09, 0, L0},
    {"cctv", cctv, cctv_s, cctv_o, .0, -.45, 0, .96, .02, .08, 0, L0},
    {"trashcan", trash, trash_s, 0, .25, .1, 0, .98, .03, .08, 0, L0, -.92},
    {"katana", katana, katana_s, 0, .05, .2, 0, .98, 0, .10, 0, L0},
    {"handcuffs", handcuffs, handcuffs_s, 0, .10, .1, 0, 1.0, 0, .08, 0, L0},
    {"padlock", padlock, padlock_s, 0, .1, .35, 0, 1.02, 0, .08, 0, L0},
    {"key", key, key_s, 0, .1, .3, 0, .98, 0, .09, 0, L0},
    {"cash", cash, cash_s, 0, .52, .45, 0, 1.05, .16, .08, 0, L0, -.69},
    {"coin", coin, coin_s, 0, .12, .55, 0, 1.02, 0, .08, 4, L0},
    {"tombstone", tomb, tomb_s, 0, .22, .35, 0, .98, .04, .08, 6, L0, -.94},
    {"chess", chess, chess_s, 0, .22, .3, 0, .98, 0, .08, 0, L0, -.95},
    {"ring", ring, ring_s, ring_o, .12, .4, 0, .98, 0, .08, 0, L0, -.88},
    {"shades", shades, shades_s, 0, .15, .40, 0, .98, 0, .09, 0, L0},
    {"snake", snake, snake_s, snake_o, .30, -.25, 0, .98, .08, .08, 0, L0, -.93},
    {"spider", spider, spider_s, 0, .1, .25, 0, .98, .0, .09, 0, L0},
    {"pigeon", pigeon, pigeon_s, pigeon_o, .1, -.12, 0, .98, 0, .09, 0, L0, -.92},
    {"shark", shark, shark_s, shark_o, .1, .22, 0, .98, 0, .09, 0, L0},
    {"rose", rose, rose_s, 0, .28, 0, 0, .98, -.02, .09, 0, L0},
    {"rockhand", horns, horns_s, 0, .05, .15, 0, .98, .05, .08, 0, L0},
    {"alien", alien, alien_s, alien_o, .05, -.20, 0, 1.0, .02, .08, 6, L0},
    {"duck", duck, duck_s, duck_o, .15, .25, 0, 1.0, .08, .09, 0, L0},
    {"pyramid", pyramid, pyramid_s, pyramid_o, .28, .52, 0, .92, 0, .08, 6, L0, -.80},
    {"candle", candle, candle_s, candle_o, .25, 0, 0, .98, .02, .06, 0, L0, -.9},
    {"hockeymask", hockey, hockey_s, 0, .06, .32, 0, 1.02, -.02, .08, 0, L0},
    {"flipphone", flip, flip_s, 0, .10, .42, .08, .98, -.06, .10, 0, L0},
    {"cd", cd, cd_s, 0, .30, .42, 0, 1.0, 0, .08, 0, L0},
    {"beanie", beanie, beanie_s, 0, .14, .25, 0, .98, 0, .08, 0, L0, -.56},
    {"rv", rv, rv_s, rv_o, .20, -.42, 0, .92, .04, .09, 0, L0, -.57},
    {"flask", flask, flask_s, flask_o, .18, 0, 0, .98, 0, .08, 0, L0, -.86},
    {"crystals", crystals, crystals_s, crystals_o, .25, .2, 0, .98, .06, .10, 0, L0, -.90},
    {"flameskull", flame, flame_s, flame_o, .02, -.18, 0, 1, 0, .10, 0, L0},
    {"star", star, star_s, star_o, .05, .30, .15, .98, 0, .10, 0, L0},
    {"tamagotchi", tama, tama_s, 0, .10, .32, .10, .98, 0, .10, 0, L0},
    {"butterfly", butterfly, butterfly_s, 0, .22, .25, 0, .96, -.02, .12, 0, L0},
    {"barbedheart", barbed, barbed_s, barbed_o, .05, .20, 0, 1.0, .03, .07, 0, L0},
    {"hoodie", hoodie, hoodie_s, hoodie_o, .05, -.18, 0, 1.0, 0, .08, 0, L0},
};
enum { ARTS = sizeof arts / sizeof *arts };

static inline V turn(const Art *A, V p) { return ry(rx(rz(p, A->c), -A->a), A->b); }
static D at(const Art *A, V p) { return A->f(turn(A, p)); }

static D shade(const Art *A, V p, V n, V L) { D sh = 1; for (D s = .03; s < 2;) { D d = at(A, add(p, add(mul(n, .012), mul(L, s)))); if (d < .001) return 0; sh = min2(sh, 10 * d / s); s += cl(d, .02, .16); } return sh; }
static D occl(const Art *A, V p, V n) { D ao = 0; for (int i = 1; i < 6; i++) ao += (i * .06 - at(A, add(p, mul(n, i * .06)))) / (1 << i); return cl(1 - 3.2 * ao, .12, 1); }

static void ray(const Art *A, D x, D y, D *l, int *m) {
    *l = 0, *m = 0;
    if (A->f) {
        const D far = 5; V o = v(0, 0, far), d = norm(sub(v(x / A->zoom, y / A->zoom - A->up, 0), o)), L = norm(A->light), p = o; D t = far - 1.7, end = far + 1.8, floor = 1e9; int hit = 0;
        V up = rx(v(0, 1, 0), A->a); if (A->floor < 0) { D k = dot(d, up); if (k < -.01) floor = (A->floor - dot(o, up)) / k; }
        for (int i = 0; i < 170 && t < end && t < floor + .02; i++) { p = add(o, mul(d, t)); D e = at(A, p); if (e < .0018) { hit = 1; break; } t += min2(e, .25) * .82; }
        if (hit) {
            const D e = .003; V n = norm(v(at(A, add(p, v(e, 0, 0))) - at(A, sub(p, v(e, 0, 0))), at(A, add(p, v(0, e, 0))) - at(A, sub(p, v(0, e, 0))), at(A, add(p, v(0, 0, e))) - at(A, sub(p, v(0, 0, e)))));
            D diff = cl(dot(n, L), 0, 1), sh = diff > 0 ? shade(A, p, n, L) : 0, ao = occl(A, p, n), face = cl(-dot(n, d), 0, 1), spec = pow(cl(dot(n, norm(sub(L, d))), 0, 1), 30) * .5;
            if (A->floor < 0) ao *= .55 + .45 * cl((dot(p, up) - A->floor) * 3.5, 0, 1);
            *l = (A->amb + .06 * dot(n, up)) * ao + (.90 * diff + spec) * sh * (.45 + .55 * ao); *m = 1; if (*l < .015) *l = .015;
            if (A->s) A->s(turn(A, p), turn(A, n), l, m);
            D back = cl(dot(n, norm(v(.80, .22, -.50))) * 1.5, 0, 1) * pow(1 - face, 1.3) * 1.15 * ao; if (back > *l) *l = back, *m = *m == 3 ? 2 : 3;
        } else if (floor < 1e8) {
            p = add(o, mul(d, floor)); V q = rx(p, -A->a); D r = hy(q.x / 1.12, q.z / 1.05), f = cl((1 - r) * 3.2, 0, 1);
            if (f > 0) { *l = max2((.34 * shade(A, p, up, L) + .035) * occl(A, p, up) * f, .012); *m = 5; }
        }
    }
    if (A->o) A->o(x, y, l, m);
    *l = cl(*l, 0, 1);
}

// Glyphs measured from the terminal font, matched by weight and by shape.
static const char CH[] = " .,:;-_~=+*/|()<>^'\"coCO#%@&uTLJ7mwvx";
enum { GN = sizeof CH - 1 };
static D gb[GN][SY][SX], gm[GN], peakv;
static int fcmp(const void *a, const void *b) { return (*(D *)a > *(D *)b) - (*(D *)a < *(D *)b); }
static void glyphs(const char *font) {
    FT_Library lib; FT_Face face; if (FT_Init_FreeType(&lib) || FT_New_Face(lib, font, 0, &face)) { fprintf(stderr, "no font\n"); exit(1); }
    enum { K = 8 }; FT_Set_Pixel_Sizes(face, 0, 100); FT_Load_Char(face, '0', FT_LOAD_NO_HINTING); D adv = face->glyph->advance.x / 64., px = 100 * SX * K / adv; FT_Set_Pixel_Sizes(face, 0, (int)(px + .5));
    D as = face->size->metrics.ascender / 64., de = -face->size->metrics.descender / 64.; int base = (int)((SY * K - (as + de)) / 2 + as); static D all[GN * SX * SY]; int na = 0;
    for (int g = 0; g < GN; g++) {
        static D b[SY][SX]; memset(b, 0, sizeof b); FT_Load_Char(face, CH[g], FT_LOAD_RENDER | FT_LOAD_NO_HINTING); FT_GlyphSlot s = face->glyph;
        for (unsigned j = 0; j < s->bitmap.rows; j++) for (unsigned i = 0; i < s->bitmap.width; i++) { int X = s->bitmap_left + (int)i, Y = base - s->bitmap_top + (int)j; if (X >= 0 && Y >= 0 && X < SX * K && Y < SY * K) b[Y / K][X / K] += s->bitmap.buffer[j * s->bitmap.pitch + i] / 255. / (K * K); }
        for (int y = 0; y < SY; y++) for (int x = 0; x < SX; x++) { D t = 0, w = 0; gm[g] += b[y][x] / (SX * SY); for (int j = -3; j < 4; j++) for (int i = -3; i < 4; i++) { D k = exp(-(i * i + j * j) / 2.4); w += k; if (y + j >= 0 && y + j < SY && x + i >= 0 && x + i < SX) t += k * b[y + j][x + i]; } all[na++] = gb[g][y][x] = t / w; }
    }
    qsort(all, na, sizeof(D), fcmp); peakv = all[(int)(na * .992)];
}

static unsigned rs; static unsigned rnd(unsigned n) { rs = rs * 1664525u + 1013904223u; return (rs >> 8) % n; }
static D lum[H][W]; static int mat[H][W];
static void draw(const Art *A, const char *dir) {
    #pragma omp parallel for schedule(dynamic, 4)
    for (int j = 0; j < H; j++) for (int i = 0; i < W; i++) {
        D s = 0, best = -1, tw[6] = {0}; int bm = 0;
        for (int b = 0; b < AA; b++) for (int a = 0; a < AA; a++) { D l; int m; ray(A, ((i + (a + .5) / AA) / W * 2 - 1) * COLS * ASP / ROWS, 1 - (j + (b + .5) / AA) / H * 2, &l, &m); if (m) s += l, tw[m] += l + .01; }
        for (int m = 1; m < 6; m++) if (tw[m] > best && tw[m] > 0) best = tw[m], bm = m;
        lum[j][i] = pow(s / (AA * AA), .85); mat[j][i] = bm;
    }
    static const D step[] = {.17, .34, .60, 1, 1}; char c[ROWS][COLS + 1]; int tone[ROWS][COLS] = {{0}}, lev[ROWS][COLS] = {{0}}; D top = gm[strchr(CH, '@') - CH];
    for (int r = 0; r < ROWS; r++) for (int q = 0; q < COLS; q++) {
        D mean = 0, var = 0, tw[6] = {0}; c[r][q] = ' ';
        for (int y = 0; y < SY; y++) for (int x = 0; x < SX; x++) { D l = lum[r * SY + y][q * SX + x]; int m = mat[r * SY + y][q * SX + x]; mean += l; var += l * l; if (m) tw[m] += l + .01; }
        mean /= SX * SY; var = sqrt(max2(var / (SX * SY) - mean * mean, 0)); if (mean < .022) continue;
        D hi = 0; int hn = 0, lv = 0; for (int y = 0; y < SY; y++) for (int x = 0; x < SX; x++) { D l = lum[r * SY + y][q * SX + x]; if (l >= mean) hi += l, hn++; }
        hi /= hn; while (lv < 3 && hi > step[lv] * .80) lv++; if (hi > .90) lv = 4; D gain = 1 / step[lv]; mean = min2(mean * gain, 1); var *= gain; lev[r][q] = lv;
        D w = cl(var * 5, 0, 1), best = 9; int bg = 0;
        for (int g = 0; g < GN; g++) {
            D sh = 0; for (int y = 0; y < SY; y++) for (int x = 0; x < SX; x++) sh += sq(gb[g][y][x] / peakv - min2(lum[r * SY + y][q * SX + x] * gain, 1));
            int al = strchr("coCOuTLJ7mwvx", CH[g]) != 0, blob = strchr("#%@&*=+-:. ", CH[g]) != 0; D cost = sq(gm[g] / top - mean) + .95 * w * sh / (SX * SY) + (blob ? 0 : (al ? .03 : .013) + .06 * (1 - w)) + (g == 0) * .02; if (cost < best) best = cost, bg = g;
        }
        c[r][q] = CH[bg]; if (bg) for (int m = 1; m < 6; m++) if (tw[m] > tw[tone[r][q]]) tone[r][q] = m;
    }
    rs = 7; for (const char *s = A->name; *s; s++) rs = rs * 31 + *s;
    for (int n = 0, tries = 0; n < A->stars && tries < 3000; tries++) { int r = rnd(ROWS), q = rnd(COLS), ok = 1; for (int y = r - 1; y < r + 2; y++) for (int x = q - 2; x < q + 3; x++) if (y >= 0 && x >= 0 && y < ROWS && x < COLS && c[y][x] != ' ') ok = 0; if (ok) c[r][q] = "..'+.*"[rnd(6)], tone[r][q] = rnd(5) < 3 ? 5 : 4, lev[r][q] = 1 + rnd(3), n++; }
    char path[4096]; snprintf(path, sizeof path, "%s/%s.txt", dir, A->name); FILE *f = fopen(path, "w"); if (!f) { perror(path); exit(1); }
    int a = 0, b = ROWS - 1, used; for (; a < ROWS; a++) { used = 0; for (int q = 0; q < COLS; q++) used |= c[a][q] != ' '; if (used) break; } for (; b > a; b--) { used = 0; for (int q = 0; q < COLS; q++) used |= c[b][q] != ' '; if (used) break; }
    for (int r = a; r <= b; r++) { int cur = 0, end = COLS; while (end && c[r][end - 1] == ' ') end--; for (int q = 0; q < end; q++) { if (c[r][q] != ' ' && tone[r][q] * 10 + lev[r][q] != cur) fprintf(f, "{%d}", cur = tone[r][q] * 10 + lev[r][q]); fputc(c[r][q], f); } fputc('\n', f); }
    fclose(f);
}

int main(int n, char **a) {
    if (n < 3) { fprintf(stderr, "art font.ttf folder [name...]\n"); return 1; }
    glyphs(a[1]);
    for (int k = 0; k < 8; k++) { D t = k * M_PI / 4 + .2; gem[gems] = norm(v(cos(t) * .78, -.62, sin(t) * .78)), gemd[gems++] = .5; gem[gems] = norm(v(cos(t + .39) * .6, .8, sin(t + .39) * .6)), gemd[gems++] = .62; gem[gems] = v(cos(t), 0, sin(t)), gemd[gems++] = .86; }
    gem[gems] = v(0, 1, 0), gemd[gems++] = .44;
    for (int i = 0; i < ARTS; i++) { int want = n == 3; for (int k = 3; k < n; k++) want |= !strcmp(a[k], arts[i].name); if (want) draw(&arts[i], a[2]); }
}
