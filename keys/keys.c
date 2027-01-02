// cheatsheet [word]: shortcuts and commands, in the colours of the wallpaper.
// cc -O2 -o ../bin/fosforo-keys keys.c
#define _GNU_SOURCE
#include <ctype.h>
#include <errno.h>
#include <fnmatch.h>
#include <limits.h>
#include <locale.h>
#include <poll.h>
#include <signal.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>
#include <wchar.h>

enum { MAXBINDS = 512, MAXITEMS = 1024, MAXCATS = 48, DECODE_MS = 220 };
enum { ACCENT, ACCENT2, ACCENT3, TEXT, DIM, LINE, RAISED, SOFT, COLOURS };

typedef struct { char *mods, *key, *title, *act; bool used, wheel; } Bind;
typedef struct { char *keys, *text, *more; int cat; bool cmd; } Item;
typedef struct { char *icon, *name; int hits; } Cat;
typedef struct { char *s; size_t n, cap; } Str;

static Bind binds[MAXBINDS];
static Item items[MAXITEMS];
static Cat cats[MAXCATS];
static int nbinds, nitems, ncats;
static char repo[PATH_MAX], *home, *shellrc;

static unsigned ink[COLOURS] = {0xffb454, 0xff8f40, 0xe6c07b, 0xf0e6d2, 0x9a8f7a, 0x4a4438, 0x2a2620, 0x4a3518};
static const char *ink_name[COLOURS] = {"accent", "accent2", "accent3", "text", "dim", "line", "raised", "accent_soft"};

static void *must(void *p) { if (!p) { perror("cheatsheet"); exit(1); } return p; }
static char *copy(const char *s) { return must(strdup(s)); }

static void put(Str *b, const char *s, size_t n) {
    if (b->n + n + 1 > b->cap) b->s = must(realloc(b->s, b->cap = (b->n + n + 1) * 2));
    memcpy(b->s + b->n, s, n);
    b->s[b->n += n] = 0;
}
static void puts_(Str *b, const char *s) { put(b, s, strlen(s)); }
__attribute__((format(printf, 2, 3))) static void addf(Str *b, const char *f, ...) {
    char t[512];
    va_list a;
    va_start(a, f);
    int n = vsnprintf(t, sizeof t, f, a);
    va_end(a);
    if (n > 0) put(b, t, n < (int)sizeof t ? n : (int)sizeof t - 1);
}

static char *slurp(const char *path) {
    FILE *f = fopen(path, "r");
    if (!f) return NULL;
    Str b = {0};
    char t[8192];
    size_t n;
    put(&b, "", 0);
    while ((n = fread(t, 1, sizeof t, f))) put(&b, t, n);
    fclose(f);
    return b.s;
}

static char *trim(char *s) {
    while (isspace((unsigned char)*s)) s++;
    char *e = s + strlen(s);
    while (e > s && isspace((unsigned char)e[-1])) *--e = 0;
    return s;
}

// Next character and how many cells it takes.
static int step(const char *s, int *cells) {
    wchar_t w;
    mbstate_t st = {0};
    size_t n = mbrtowc(&w, s, MB_CUR_MAX, &st);
    if (n == (size_t)-1 || n == (size_t)-2 || !n) { *cells = 1; return 1; }
    int c = wcwidth(w);
    *cells = c < 0 ? 1 : c;
    return n;
}
static int width(const char *s) {
    int w = 0, c;
    while (*s) s += step(s, &c), w += c;
    return w;
}

static const char *skip(const char *p) {
    for (;;) {
        while (isspace((unsigned char)*p) || *p == ';') p++;
        if (p[0] != '/' || p[1] != '/') return p;
        while (*p && *p != '\n') p++;
    }
}

static const char *word(const char *p, Str *out) {
    if (*p == '"') {
        for (p++; *p && *p != '"'; p++) {
            if (*p == '\\' && p[1]) p++;
            put(out, p, 1);
        }
        return *p ? p + 1 : p;
    }
    while (*p && !isspace((unsigned char)*p) && !strchr("{};=\"", *p)) put(out, p++, 1);
    return p;
}

static const char *nice_key(const char *k) {
    static const char *map[][2] = {
        {"Left", "←"}, {"Right", "→"}, {"Up", "↑"}, {"Down", "↓"}, {"Return", "Enter"}, {"Page_Down", "PgDn"}, {"Page_Up", "PgUp"},
        {"BracketLeft", "["}, {"BracketRight", "]"}, {"Comma", ","}, {"Period", "."}, {"Minus", "-"}, {"Equal", "="}, {"Apostrophe", "'"},
        {"Slash", "/"}, {"Escape", "Esc"}, {"Delete", "Del"}, {"Print", "PrtSc"}, {"WheelScrollDown", "Wheel_↓"}, {"WheelScrollUp", "Wheel_↑"},
        {"WheelScrollLeft", "Wheel_←"}, {"WheelScrollRight", "Wheel_→"},
        {"XF86AudioRaiseVolume", "Vol_up"}, {"XF86AudioLowerVolume", "Vol_down"}, {"XF86AudioMute", "Mute"}, {"XF86AudioMicMute", "Mic_mute"},
        {"XF86AudioPlay", "Play"}, {"XF86AudioStop", "Stop"}, {"XF86AudioPrev", "Prev"}, {"XF86AudioNext", "Next"},
        {"XF86MonBrightnessUp", "Light_up"}, {"XF86MonBrightnessDown", "Light_down"}};
    for (size_t i = 0; i < sizeof map / sizeof *map; i++)
        if (!strcmp(k, map[i][0])) return map[i][1];
    return strncmp(k, "XF86", 4) ? k : k + 4;
}

static void read_binds(const char *path) {
    char *text = slurp(path), *at = text ? strstr(text, "binds {") : NULL;
    while (at && at > text && at[-1] != '\n') at = strstr(at + 1, "binds {");
    if (!at) { free(text); return; }
    for (const char *p = skip(at + 7); *p && *p != '}' && nbinds < MAXBINDS; p = skip(p)) {
        bool off = p[0] == '/' && p[1] == '-';
        if (off) p = skip(p + 2);
        Str key = {0}, title = {0}, act = {0};
        const char *from = p;
        p = word(p, &key);
        while (*(p = skip(p)) && *p != '{') {
            Str name = {0}, val = {0};
            const char *was = p;
            p = word(p, &name);
            if (*p == '=') p = word(p + 1, &val);
            if (p == was) p++;
            if (name.s && val.s && !strcmp(name.s, "hotkey-overlay-title") && strcmp(val.s, "null")) puts_(&title, val.s);
            free(name.s), free(val.s);
        }
        if (*p == '{') p++;
        while (*(p = skip(p)) && *p != '}') {
            const char *was = p;
            if (act.n) put(&act, " ", 1);
            p = word(p, &act);
            if (p == was) p++;
        }
        if (*p) p++;
        if (p == from) break;
        if (!off && key.n && act.n) {
            Str mods = {0};
            char *last = strrchr(key.s, '+');
            puts_(&mods, "");
            if (last) {
                *last = 0;
                for (char *save, *m = strtok_r(key.s, "+", &save); m; m = strtok_r(NULL, "+", &save))
                    addf(&mods, "%s+", !strcmp(m, "Mod") ? "Super" : m);
            }
            last = last ? last + 1 : key.s;
            // The same key again replaces the first one, like in niri.
            Bind *b = binds;
            while (b < binds + nbinds && (strcmp(b->key, nice_key(last)) || strcmp(b->mods, mods.s))) b++;
            if (b == binds + nbinds) nbinds++;
            *b = (Bind){mods.s, copy(nice_key(last)), title.s, act.s, false, !strncmp(last, "WheelScroll", 11)};
        } else free(title.s), free(act.s);
        free(key.s);
    }
    free(text);
}

static bool matches(const Bind *b, const char *want) {
    if (b->title && !strcmp(b->title, want)) return true;
    if (!strncmp(b->act, "spawn", 5)) return !b->title || strchr(want, ' ') ? strstr(b->act, want) != NULL : false;
    return !fnmatch(want, b->act, 0);
}

// The nth key of every action goes together: arrows first, then h j k l.
static char *bound_keys(char *wants, bool wheel) {
    enum { MAXWANT = 8, MAXHIT = 16 };
    Bind *hit[MAXWANT][MAXHIT];
    int count[MAXWANT] = {0}, n = 0, most = 0;
    for (char *save, *w = strtok_r(wants, ",", &save); w && n < MAXWANT; w = strtok_r(NULL, ",", &save), n++) {
        w = trim(w);
        for (int i = 0; i < nbinds && count[n] < MAXHIT; i++)
            if (!binds[i].used && binds[i].wheel == wheel && matches(&binds[i], w)) {
                binds[i].used = true;
                hit[n][count[n]++] = &binds[i];
            }
        if (count[n] > most) most = count[n];
    }
    if (!most) return NULL;
    Str out = {0};
    if (n == 1 && most > 3) {
        bool digits = true;
        for (int i = 0; i < most; i++) digits &= isdigit((unsigned char)*hit[0][i]->key) && !strcmp(hit[0][i]->mods, hit[0][0]->mods);
        if (digits) {
            addf(&out, "%s%s_to_%s", hit[0][0]->mods, hit[0][0]->key, hit[0][most - 1]->key);
            return out.s;
        }
    }
    const char *mods = NULL;
    for (int i = 0; i < most; i++) {
        bool open = false;
        for (int w = 0; w < n; w++) {
            if (i >= count[w]) continue;
            Bind *b = hit[w][i];
            bool same = mods && !strcmp(mods, b->mods);
            if (open && same && *mods) addf(&out, "_%s", !strncmp(b->key, "Wheel_", 6) ? b->key + 6 : b->key);
            else addf(&out, "%s%s%s", out.n ? " / " : "", same ? "" : b->mods, b->key);
            mods = b->mods;
            open = true;
        }
    }
    return out.s;
}

static bool exists(const char *cmd) {
    char name[128], path[PATH_MAX], probe[160];
    snprintf(name, sizeof name, "%.*s", (int)strcspn(cmd, " "), cmd);
    if (shellrc) {
        const char *forms[] = {"\nalias %s=", "\n    alias %s=", "\n%s ()", "\n%s()"};
        for (int i = 0; i < 4; i++) {
            snprintf(probe, sizeof probe, forms[i], name);
            if (strstr(shellrc, probe)) return true;
        }
    }
    for (const char *p = getenv("PATH"); p && *p;) {
        int n = strcspn(p, ":");
        snprintf(path, sizeof path, "%.*s/%s", n, p, name);
        if (!access(path, X_OK)) return true;
        p += n + (p[n] == ':');
    }
    snprintf(path, sizeof path, "%s/.local/bin/%s", home, name);
    return !access(path, X_OK);
}

static int section(char *icon, char *name) {
    for (int i = 0; i < ncats; i++)
        if (!strcasecmp(cats[i].name, name)) return i;
    if (ncats == MAXCATS) return ncats - 1;
    cats[ncats] = (Cat){icon, name, 0};
    return ncats++;
}

static void add(int cat, char *keys, char *text, char *more, bool cmd) {
    if (nitems < MAXITEMS) items[nitems++] = (Item){keys, text, more, cat, cmd};
}

static void read_sheet(const char *path) {
    char *text = slurp(path);
    int cat = -1;
    for (char *save, *l = text ? strtok_r(text, "\n", &save) : NULL; l; l = strtok_r(NULL, "\n", &save)) {
        l = trim(l);
        if (!*l || !strncmp(l, "# ", 2)) continue;
        char *end = *l == '[' ? strrchr(l, ']') : NULL;
        if (end && !strstr(l, " | ")) {
            *end = 0;
            char *need = trim(end + 1), *name = strchr(++l, ' ');
            if (*need && !exists(need)) { cat = -1; continue; }
            if (name) *name++ = 0; else name = l, l = "·";
            cat = section(l, trim(name));
            continue;
        }
        if (cat < 0) continue;
        char *what = strstr(l, " | "), *more = NULL;
        if (!what) continue;
        *what = 0, what += 3;
        if ((more = strstr(what, " | "))) *more = 0, more = trim(more + 3);
        l = trim(l), what = trim(what);
        bool tagged = l[1] == ' ' && l[2];
        if (tagged && (*l == '=' || *l == '%')) {
            char *keys = bound_keys(l + 2, *l == '%');
            if (keys) add(cat, keys, what, more, false);
        } else if (tagged && *l == '$') {
            if (exists(l + 2)) add(cat, trim(l + 2), what, more, true);
        } else add(cat, l, what, more, false);
    }
}

static void leftovers(void) {
    for (int i = 0; i < nbinds; i++) {
        if (binds[i].used) continue;
        Str k = {0};
        addf(&k, "%s%s", binds[i].mods, binds[i].key);
        char *what = copy(binds[i].title ? binds[i].title : binds[i].act);
        if (!binds[i].title && strncmp(what, "spawn", 5))
            for (char *c = what; *c; c++) if (*c == '-') *c = ' ';
        *what = toupper((unsigned char)*what);
        add(section("󰌌", "Other"), k.s, what, binds[i].act, false);
    }
}

static void load(void) {
    char path[PATH_MAX + 64];
    ssize_t n = readlink("/proc/self/exe", repo, sizeof repo - 1);
    repo[n > 0 ? n : 0] = 0;
    for (int i = 0; i < 2; i++) { char *s = strrchr(repo, '/'); if (s) *s = 0; }
    home = getenv("HOME");
    if (!home) home = "";
    snprintf(path, sizeof path, "%s/.zshrc", home);
    Str rc = {0};
    char *mine = slurp(path);
    if (mine) {
        addf(&rc, "\n"), puts_(&rc, mine);
        if (strstr(mine, "home/zshrc")) {
            snprintf(path, sizeof path, "%s/home/zshrc", repo);
            char *base = slurp(path);
            if (base) puts_(&rc, base), free(base);
        }
        free(mine);
    }
    shellrc = rc.s;
    snprintf(path, sizeof path, "%s/niri/config.kdl", repo);
    read_binds(path);
    snprintf(path, sizeof path, "%s/.config/fosforo/niri.kdl", home);
    read_binds(path);
    snprintf(path, sizeof path, "%s/keys/sheet.txt", repo);
    read_sheet(path);
    snprintf(path, sizeof path, "%s/.config/fosforo/cheatsheet.txt", home);
    read_sheet(path);
    leftovers();
    int kept = 0;
    for (int c = 0; c < ncats; c++) {
        int have = 0;
        for (int i = 0; i < nitems; i++) have += items[i].cat == c;
        if (!have) continue;
        for (int i = 0; i < nitems; i++) if (items[i].cat == c) items[i].cat = kept;
        cats[kept++] = cats[c];
    }
    ncats = kept;
}

static bool palette(void) {
    static struct timespec seen;
    char path[PATH_MAX];
    struct stat st;
    snprintf(path, sizeof path, "%s/.local/state/fosforo/palette.json", home);
    if (stat(path, &st) || (st.st_mtim.tv_sec == seen.tv_sec && st.st_mtim.tv_nsec == seen.tv_nsec)) return false;
    char *t = slurp(path);
    if (!t) return false;
    seen = st.st_mtim;
    for (int i = 0; i < COLOURS; i++) {
        char key[32];
        snprintf(key, sizeof key, "\"%s\"", ink_name[i]);
        char *p = strstr(t, key), *h = p ? strchr(p, '#') : NULL;
        if (h) ink[i] = strtoul(h + 1, NULL, 16) & 0xffffff;
    }
    free(t);
    return true;
}

static Str out;
static struct termios before;
static int W, H, cat, sel, top, view[MAXITEMS + MAXCATS], nview, hits, list_x, list_y, list_h, side_w;
static char query[128], flash[160];
static bool typing, raw;
static double born, flash_until;
static volatile sig_atomic_t resized;

static double now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1e3 + t.tv_nsec / 1e6;
}
static void fg(int c) { addf(&out, "\e[38;2;%u;%u;%um", ink[c] >> 16, ink[c] >> 8 & 255, ink[c] & 255); }
static void bg(int c) { addf(&out, "\e[48;2;%u;%u;%um", ink[c] >> 16, ink[c] >> 8 & 255, ink[c] & 255); }
static void plain(void) { puts_(&out, "\e[0m"); }
static void go(int x, int y) { addf(&out, "\e[%d;%dH", y + 1, x + 1); }
static void spaces(int n) { while (n-- > 0) put(&out, " ", 1); }

static unsigned blend(double t) {
    int a = t < 0.5 ? ACCENT : ACCENT2, b = t < 0.5 ? ACCENT2 : ACCENT3;
    unsigned r = 0;
    t = t < 0.5 ? t * 2 : t * 2 - 1;
    for (int s = 0; s <= 16; s += 8) {
        double x = ink[a] >> s & 255, y = ink[b] >> s & 255;
        r |= (unsigned)(x + (y - x) * t) << s;
    }
    return r;
}

static int cut(const char *s, int room) {
    int w = width(s), used = 0, c;
    if (room <= 0) return 0;
    if (w <= room) { puts_(&out, s); return w; }
    while (*s) {
        int n = step(s, &c);
        if (used + c > room - 1) break;
        put(&out, s, n);
        s += n, used += c;
    }
    puts_(&out, "…");
    return used + 1;
}

// Text that settles out of noise, like the titles of the panels.
static int decode(const char *s, int room, int row) {
    static const char *noise[] = {"░", "▒", "▓", "#", "%", "&", "*", "╳", "┼", "▚"};
    double p = (now() - born - row * 6) / DECODE_MS;
    int w = width(s), used = 0, c;
    if (p >= 1) return cut(s, room);
    if (w > room) w = room;
    int clear = p < 0 ? 0 : p * w;
    while (*s && used < w) {
        int n = step(s, &c);
        if (used < clear || *s == ' ') put(&out, s, n), used += c;
        else puts_(&out, noise[(used * 7 + row * 3 + (int)((now() - born) / 35)) % 10]), used++;
        s += n;
    }
    return used;
}

static void cap(const char *s, int n, bool mod, bool on, int *w) {
    char t[64];
    snprintf(t, sizeof t, "%.*s", n, s);
    for (char *c = t; *c; c++) if (*c == '_') *c = ' ';
    *w += width(t) + (mod ? 0 : 2);
    if (!out.s) return;
    fg(mod ? on ? ACCENT2 : DIM : on ? TEXT : ACCENT);
    if (mod) { puts_(&out, t); return; }
    bg(on ? SOFT : RAISED);
    addf(&out, "\e[1m %s \e[0m", t);
}

static int draw_keys(const Item *it, bool on, bool draw) {
    int w = 0;
    Str kept = out;
    if (!draw) out = (Str){0};
    if (it->cmd) {
        w = width(it->keys);
        for (const char *p = it->keys; draw && *p; ) {
            size_t n = *p == '<' ? strcspn(p, ">") + 1 : strcspn(p, "<");
            if (n > strlen(p)) n = strlen(p);
            if (*p == '<') fg(DIM); else { fg(on ? ACCENT : ACCENT2); if (on) puts_(&out, "\e[1m"); }
            put(&out, p, n);
            plain();
            p += n;
        }
    } else for (const char *p = it->keys; *p; ) {
        if (!strncmp(p, "/ ", 2) && p > it->keys && p[2]) {
            if (draw) fg(DIM), puts_(&out, "· "), plain();
            w += 2, p += 2;
            continue;
        }
        size_t n = strcspn(p, " ");
        const char *end = p + n;
        while (p < end) {
            const char *plus = memchr(p + 1, '+', end - p - 1);
            if (plus && plus + 1 == end) plus = NULL;
            bool mod = plus != NULL;
            cap(p, (plus ? plus : end) - p, mod, on, &w);
            p = plus ? plus + 1 : end;
            if (mod) { if (draw) put(&out, " ", 1); w++; }
        }
        if (*p == ' ') { if (draw) put(&out, " ", 1); w++, p++; }
    }
    if (!draw) out = kept;
    return w;
}

static bool found(const Item *it) {
    char hay[1024], q[sizeof query];
    snprintf(hay, sizeof hay, "%s %s %s %s", it->keys, it->text, it->more ? it->more : "", cats[it->cat].name);
    snprintf(q, sizeof q, "%s", query);
    for (char *save, *w = strtok_r(q, " ", &save); w; w = strtok_r(NULL, " ", &save))
        if (!strcasestr(hay, w)) return false;
    return true;
}

// Negative rows are section titles.
static void filter(void) {
    nview = hits = 0;
    for (int c = 0; c < ncats; c++) cats[c].hits = 0;
    for (int c = 0; c < ncats; c++) {
        bool titled = false;
        for (int i = 0; i < nitems; i++) {
            if (items[i].cat != c || !found(&items[i])) continue;
            cats[c].hits++, hits++;
            if (!*query && c != cat) continue;
            if (*query && !titled) view[nview++] = -1 - c, titled = true;
            view[nview++] = i;
        }
    }
    top = 0;
    sel = nview && view[0] < 0 ? 1 : 0;
}

static void move(int by) {
    int dir = by < 0 ? -1 : 1, to = sel;
    for (int left = abs(by); left; ) {
        int next = to + dir;
        while (next >= 0 && next < nview && view[next] < 0) next += dir;
        if (next < 0 || next >= nview) break;
        to = next, left--;
    }
    sel = to;
    if (sel == 1 && view[0] < 0) top = 0;
}

static void pick(int c) {
    cat = (c + ncats) % ncats;
    *query = 0, typing = false;
    filter();
    born = now();
}

static void hop(int by) {
    if (!*query) { pick(cat + by); return; }
    int c = nview ? items[view[sel]].cat : 0;
    for (int i = 1; i <= ncats; i++) {
        int t = ((c + by * i) % ncats + ncats) % ncats;
        if (!cats[t].hits) continue;
        for (int r = 0; r < nview; r++) if (view[r] == -1 - t) { sel = r + 1; top = r; return; }
    }
}

static const char *logo[3][10] = {
    {"┌─┐", "┬ ┬", "┌─┐", "┌─┐", "┌┬┐", "┌─┐", "┬ ┬", "┌─┐", "┌─┐", "┌┬┐"},
    {"│  ", "├─┤", "├┤ ", "├─┤", " │ ", "└─┐", "├─┤", "├┤ ", "├┤ ", " │ "},
    {"└─┘", "┴ ┴", "└─┘", "┴ ┴", " ┴ ", "└─┘", "┴ ┴", "└─┘", "└─┘", " ┴ "}};

static void paint_logo(int x, int y, bool tall) {
    for (int r = 0; r < (tall ? 3 : 1); r++) {
        go(x, y + r);
        for (int i = 0; i < 10; i++) {
            unsigned c = blend(i / 9.0);
            addf(&out, "\e[1;38;2;%u;%u;%um", c >> 16, c >> 8 & 255, c & 255);
            if (tall) addf(&out, "%s%s", logo[r][i], W >= 72 ? " " : ""); else put(&out, "cheatsheet" + i, 1);
        }
        plain();
    }
}

static int wrap(const char *s, int x, int y, int room, int lines) {
    for (int l = 0; l < lines && *s; l++) {
        int used = 0, c, fit = 0, n = 0;
        while (s[n]) {
            int k = step(s + n, &c);
            if (used + c > room) break;
            used += c, n += k;
            if (!s[n] || s[n] == ' ') fit = n;
        }
        if (!fit) fit = n ? n : 1;
        go(x, y + l);
        if (l == lines - 1 && s[fit]) { cut(s, room); return lines; }
        put(&out, s, fit);
        s += fit;
        while (*s == ' ') s++;
    }
    return lines;
}

static void draw(void) {
    out.n = 0;
    puts_(&out, "\e[?2026h\e[0m\e[H");
    for (int y = 0; y < H; y++) { go(0, y); puts_(&out, "\e[K"); }
    bool tall = H >= 20;
    int pad = W >= 60 ? 2 : 1, names = 0;
    for (int c = 0; c < ncats; c++) if (width(cats[c].name) > names) names = width(cats[c].name);
    side_w = W >= 84 ? names + 10 : 0;
    list_y = tall ? 5 : 2;
    list_h = H - list_y - (H >= 14 ? 5 : 1);
    if (list_h < 1) list_h = 1;
    list_x = side_w ? pad + side_w + 3 : pad;
    int list_w = W - list_x - pad;

    paint_logo(pad + 1, tall ? 1 : 0, tall && W >= 34);
    char note[96];
    if (*query) snprintf(note, sizeof note, "%d of %d", hits, nitems);
    else snprintf(note, sizeof note, "%d entries", cats[cat].hits);
    int right = W >= 60 ? 30 : W - 14, rx = W - pad - right;
    if (typing || *query) {
        int room = right - width(note) - 4, w = width(query);
        const char *q = query;
        for (int c; w > room && *q; ) q += step(q, &c), w -= c;
        go(rx, tall ? 2 : 0);
        fg(ACCENT), puts_(&out, "▸ "), fg(TEXT), puts_(&out, q);
        if (typing) fg(ACCENT), puts_(&out, "█");
    }
    go(W - pad - width(note), tall ? 2 : 0);
    fg(DIM), puts_(&out, note);

    for (int c = 0; side_w && c < ncats && c < list_h; c++) {
        bool on = *query ? nview && items[view[sel]].cat == c : c == cat, empty = !cats[c].hits;
        char n[8];
        snprintf(n, sizeof n, "%d", cats[c].hits);
        go(pad, list_y + c);
        fg(ACCENT), puts_(&out, on ? "▸ " : "  ");
        fg(on ? ACCENT : empty ? LINE : ACCENT3), addf(&out, "%s  ", cats[c].icon);
        if (on) puts_(&out, "\e[1m");
        fg(on ? ACCENT : empty ? LINE : TEXT), puts_(&out, cats[c].name), plain();
        spaces(side_w - 5 - width(cats[c].name) - width(n));
        fg(on ? ACCENT : empty ? LINE : DIM), puts_(&out, n), plain();
    }
    for (int y = 0; side_w && y < list_h; y++) go(pad + side_w + 1, list_y + y), fg(LINE), puts_(&out, "│");
    if (!side_w && !*query) {
        go(pad, list_y - 1);
        fg(DIM), puts_(&out, "‹ "), fg(ACCENT), addf(&out, "\e[1m%s %s", cats[cat].icon, cats[cat].name);
        plain(), fg(DIM), addf(&out, " › %d/%d", cat + 1, ncats);
    }

    int keys_w = 0;
    bool tight = false;
    for (int r = 0; r < nview; r++) if (view[r] >= 0) {
        int w = draw_keys(&items[view[r]], false, false);
        if (w > keys_w) keys_w = w;
    }
    if (sel < top) top = sel;
    if (sel >= top + list_h) top = sel - list_h + 1;
    if (top > 0 && top > nview - list_h) top = nview > list_h ? nview - list_h : 0;
    for (int r = top; r < nview && r < top + list_h; r++) {
        int y = r - top;
        go(list_x, list_y + y);
        if (view[r] < 0) {
            Cat *c = &cats[-1 - view[r]];
            fg(ACCENT3), addf(&out, "%s %s ", c->icon, c->name), fg(LINE);
            for (int i = width(c->name) + 3; i < list_w - 1; i++) puts_(&out, "─");
            continue;
        }
        Item *it = &items[view[r]];
        bool on = r == sel;
        int room = list_w - 3, kw = draw_keys(it, on, false);
        fg(ACCENT), puts_(&out, on ? "▸ " : "  ");
        if (kw > room) { fg(on ? ACCENT : ACCENT2); cut(it->keys, room); continue; }
        draw_keys(it, on, true);
        int gap = keys_w + 3 <= room / 2 + 8 ? keys_w - kw + 3 : 2;
        spaces(gap);
        fg(on ? ACCENT : TEXT);
        if (on) puts_(&out, "\e[1m");
        if (on) tight = width(it->text) > room - kw - gap;
        decode(it->text, room - kw - gap, y);
        plain();
    }
    if (!nview) go(list_x + 2, list_y), fg(DIM), puts_(&out, "nothing here with that name");
    if (nview > list_h) {
        int bar = list_h * list_h / nview, at = top * (list_h - (bar ? bar : 1)) / (nview - list_h);
        if (bar < 1) bar = 1;
        for (int y = 0; y < list_h; y++) {
            bool on = y >= at && y < at + bar;
            go(W - 1, list_y + y), fg(on ? ACCENT : LINE), puts_(&out, on ? "┃" : "│");
        }
    }

    Item *it = nview ? &items[view[sel]] : NULL;
    if (H >= 14) {
        go(pad, H - 5), fg(LINE);
        for (int i = pad; i < W - pad; i++) puts_(&out, i == pad + side_w + 1 && side_w ? "┴" : "─");
        if (it) {
            char full[700];
            snprintf(full, sizeof full, "%s%s%s", tight ? it->text : "", tight && it->more ? ". " : "", it->more ? it->more : "");
            fg(DIM);
            wrap(full, pad + 2, H - 4, W - 2 * pad - 4, 2);
        }
    }
    go(pad + 2, H - 1);
    if (now() < flash_until) fg(ACCENT), cut(flash, W - pad - 3);
    else {
        const char *hint[][2] = {{"↑↓", "move"}, {"←→", "section"}, {"/", "search"}, {"↵", "copy command"},
                                 {"esc", *query || typing ? "clear" : "close"}};
        int x = pad + 2;
        bool first = true;
        for (int i = 0; i < 5; i++) {
            if (i == 3 && !(it && it->cmd)) continue;
            int w = width(hint[i][0]) + width(hint[i][1]) + 1 + (first ? 0 : 4);
            if (x + w > W - pad) break;
            if (!first) fg(LINE), puts_(&out, " ── ");
            fg(ACCENT2), puts_(&out, hint[i][0]), fg(DIM), addf(&out, " %s", hint[i][1]);
            x += w, first = false;
        }
    }
    puts_(&out, "\e[0m\e[?2026l");
    for (size_t at = 0; at < out.n; ) {
        ssize_t n = write(1, out.s + at, out.n - at);
        if (n < 0 && errno != EINTR) break;
        if (n > 0) at += n;
    }
}

static void leave(void) {
    if (!raw) return;
    raw = false;
    static const char bye[] = "\e[?1006l\e[?1000l\e[?25h\e[?1049l";
    if (write(1, bye, sizeof bye - 1) < 0) {}
    tcsetattr(0, TCSAFLUSH, &before);
}
static void killed(int s) { leave(); _exit(128 + s); }
static void on_resize(int s) { (void)s; resized = 1; }

static void measure(void) {
    struct winsize w;
    resized = 0;
    if (ioctl(1, TIOCGWINSZ, &w) || !w.ws_col) w.ws_col = 80, w.ws_row = 24;
    W = w.ws_col, H = w.ws_row;
}

static void copy_command(void) {
    static const char abc[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    if (!nview || !items[view[sel]].cmd) return;
    char cmd[256];
    snprintf(cmd, sizeof cmd, "%s", items[view[sel]].keys);
    char *arg = strchr(cmd, '<');
    if (arg) *arg = 0;
    size_t n = strlen(cmd);
    printf("\e]52;c;");
    for (size_t i = 0; i < n; i += 3) {
        unsigned v = 0;
        for (size_t k = i; k < i + 3; k++) v = v << 8 | (k < n ? (unsigned char)cmd[k] : 0);
        printf("%c%c%c%c", abc[v >> 18], abc[v >> 12 & 63], i + 1 < n ? abc[v >> 6 & 63] : '=', i + 2 < n ? abc[v & 63] : '=');
    }
    printf("\a");
    fflush(stdout);
    snprintf(flash, sizeof flash, "copied: %.140s", cmd);
    flash_until = now() + 1500;
}

static void mouse(int b, int x, int y, bool down) {
    if (b == 64) move(-3);
    else if (b == 65) move(3);
    else if (b == 0 && down && y >= list_y && y < list_y + list_h) {
        int r = y - list_y;
        if (side_w && x < list_x - 1) {
            if (r < ncats) pick(r);
        } else if (top + r < nview && view[top + r] >= 0) sel = top + r;
    }
}

static void rubout(void) {
    size_t n = strlen(query);
    while (n && (query[n - 1] & 0xC0) == 0x80) n--;
    if (n) query[n - 1] = 0;
    else typing = false;
    filter();
}

// One key from the buffer. Returns its length, 0 to quit.
static int key(const char *s, int n) {
    int page = list_h > 2 ? list_h - 1 : 1;
    if (s[0] == '\e' && n > 2 && (s[1] == '[' || s[1] == 'O')) {
        int e = 2;
        while (e < n && (s[e] < 0x40 || s[e] > 0x7e)) e++;
        if (e == n) return n;
        int b, x, y;
        if (s[2] == '<' && sscanf(s + 3, "%d;%d;%d", &b, &x, &y) == 3) { mouse(b, x - 1, y - 1, s[e] == 'M'); return e + 1; }
        switch (s[e]) {
            case 'A': move(-1); break;
            case 'B': move(1); break;
            case 'C': hop(1); break;
            case 'D': case 'Z': hop(-1); break;
            case 'H': move(-nview); break;
            case 'F': move(nview); break;
            case '~':
                if (s[2] == '5') move(-page);
                if (s[2] == '6') move(page);
                if (s[2] == '1') move(-nview);
                if (s[2] == '4') move(nview);
        }
        return e + 1;
    }
    if (s[0] == '\e') {
        if (n > 1) return 2;
        if (!*query && !typing) return 0;
        pick(cat);
        return 1;
    }
    switch (s[0]) {
        case 3: return 0;
        case '\t': hop(1); return 1;
        case 127: case 8: if (*query || typing) typing = true, rubout(); return 1;
        case 21: *query = 0; filter(); return 1;
        case '\r': case '\n': if (typing) typing = false; else copy_command(); return 1;
    }
    if (typing) {
        size_t have = strlen(query);
        if ((unsigned char)s[0] >= 32 && have + 1 < sizeof query) {
            query[have] = s[0], query[have + 1] = 0;
            filter();
        }
        return 1;
    }
    switch (s[0]) {
        case 'q': return 0;
        case '/': typing = true; break;
        case 'j': move(1); break;
        case 'k': move(-1); break;
        case 'h': hop(-1); break;
        case 'l': hop(1); break;
        case 'g': move(-nview); break;
        case 'G': move(nview); break;
        case 4: move(page / 2 + 1); break;
    }
    return 1;
}

static void tui(void) {
    if (tcgetattr(0, &before)) { perror("cheatsheet"); exit(1); }
    struct termios t = before;
    cfmakeraw(&t);
    raw = true;
    atexit(leave);
    tcsetattr(0, TCSAFLUSH, &t);
    struct sigaction dead = {.sa_handler = killed}, size = {.sa_handler = on_resize};
    sigaction(SIGTERM, &dead, NULL), sigaction(SIGHUP, &dead, NULL), sigaction(SIGINT, &dead, NULL);
    sigaction(SIGWINCH, &size, NULL);
    printf("\e[?1049h\e[?25l\e[?1000h\e[?1006h\e[2J");
    fflush(stdout);
    measure();
    born = now();
    draw();
    for (;;) {
        bool moving = now() - born < DECODE_MS + H * 6 + 60, flashing = now() < flash_until;
        struct pollfd p = {0, POLLIN, 0};
        int got = poll(&p, 1, moving ? 30 : flashing ? 200 : 1000);
        if (got > 0) {
            char b[1024];
            ssize_t n = read(0, b, sizeof b - 1);
            if (n <= 0) return;
            b[n] = 0;
            for (int at = 0; at < n; ) {
                int used = key(b + at, n - at);
                if (!used) return;
                at += used;
            }
        }
        if (resized) measure(), got = 1;
        if (palette() || got > 0 || moving || flashing) draw();
    }
}

static void print(void) {
    int last = -1, wide = 0;
    for (int i = 0; i < nitems; i++) if (found(&items[i]) && width(items[i].keys) > wide) wide = width(items[i].keys);
    for (int c = 0; c < ncats; c++)
        for (int i = 0; i < nitems; i++) {
            if (items[i].cat != c || !found(&items[i])) continue;
            if (last != c) printf("%s%s\n", last < 0 ? "" : "\n", cats[c].name);
            last = c;
            char *k = copy(items[i].keys);
            if (!items[i].cmd) for (char *p = k; *p; p++) if (*p == '_') *p = ' ';
            printf("  %s%*s  %s\n", k, wide - width(k), "", items[i].text);
            free(k);
        }
}

int main(int argc, char **argv) {
    if (!setlocale(LC_CTYPE, "") || MB_CUR_MAX < 2) setlocale(LC_CTYPE, "C.UTF-8");
    if (argc > 1 && (!strcmp(argv[1], "-h") || !strcmp(argv[1], "--help"))) {
        puts("usage: cheatsheet [word...]\n"
             "Opens the list of shortcuts and commands, filtered if you give it a word.\n"
             "Piped, it prints plain text: cheatsheet | grep -i tab\n"
             "Your own entries go in ~/.config/fosforo/cheatsheet.txt, same format as keys/sheet.txt.");
        return 0;
    }
    for (int i = 1; i < argc; i++) {
        size_t n = strlen(query);
        snprintf(query + n, sizeof query - n, "%s%s", n ? " " : "", argv[i]);
    }
    load();
    if (!nitems) { fprintf(stderr, "cheatsheet: no sheet.txt in %s/keys\n", repo); return 1; }
    if (!isatty(0) || !isatty(1)) { print(); return 0; }
    palette();
    filter();
    tui();
    return 0;
}
