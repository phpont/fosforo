// The drop-down terminal, without starting a shell, niri msg or kitten for it.
// fosforo-drop             the key: asks the interface to open or close it
// fosforo-drop state       1 when it is showing
// fosforo-drop flip <0|1>  toggles it and returns once it is no longer in that state
#define _GNU_SOURCE
#include <fcntl.h>
#include <limits.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>

static int dial(const char *path, bool hidden) {
    struct sockaddr_un a = {.sun_family = AF_UNIX};
    size_t n = path ? strlen(path) : 0;
    if (!n || n + hidden >= sizeof a.sun_path) return -1;
    memcpy(a.sun_path + hidden, path, n);
    int s = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (s < 0) return -1;
    struct timeval t = {.tv_sec = 1};
    setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, &t, sizeof t);
    setsockopt(s, SOL_SOCKET, SO_SNDTIMEO, &t, sizeof t);
    if (connect(s, (struct sockaddr *)&a, offsetof(struct sockaddr_un, sun_path) + hidden + n + !hidden)) { close(s); return -1; }
    return s;
}

static bool say(int s, const char *b, size_t n) {
    while (n) {
        ssize_t w = send(s, b, n, MSG_NOSIGNAL);
        if (w <= 0) return false;
        b += w;
        n -= w;
    }
    return true;
}

// 1 showing, 0 hidden in the background layer or not started, -1 if niri didn't answer.
static int showing(void) {
    static char b[1 << 17];
    size_t n = 0;
    ssize_t r;
    int s = dial(getenv("NIRI_SOCKET"), false);
    if (s < 0) return -1;
    if (say(s, "\"Layers\"\n", 9))
        while (n < sizeof b - 1 && (r = read(s, b + n, sizeof b - 1 - n)) > 0)
            if (b[(n += r) - 1] == '\n') break;
    close(s);
    b[n] = 0;
    if (!n || b[n - 1] != '\n' || strncmp(b, "{\"Ok\"", 5)) return -1;
    char *p = strstr(b, "\"fosforo-drop\""), *end = p ? strchr(p, '}') : NULL;
    if (!end) return 0;
    *end = 0;
    return strstr(p, "\"Top\"") || strstr(p, "\"Overlay\"");
}

static void quote(FILE *f, const char *s) {
    putc('"', f);
    for (; *s; s++) {
        if (*s == '"' || *s == '\\') fprintf(f, "\\%c", *s);
        else if ((unsigned char)*s < 32) fprintf(f, "\\u%04x", *s);
        else putc(*s, f);
    }
    putc('"', f);
}

// What the kitten ends up sending. The running terminal tells its own arguments, so they always match its version and quick.conf.
static bool knock(void) {
    char name[64], path[64], args[16384];
    snprintf(name, sizeof name, "kitty-ipc-%d-panel-quick-access", (int)getuid());
    int s = dial(name, true);
    if (s < 0) return false;
    struct ucred who;
    socklen_t len = sizeof who;
    bool ok = !getsockopt(s, SOL_SOCKET, SO_PEERCRED, &who, &len) && who.uid == getuid();
    snprintf(path, sizeof path, "/proc/%d/cmdline", ok ? (int)who.pid : 0);
    int f = ok ? open(path, O_RDONLY | O_CLOEXEC) : -1;
    ssize_t n = f < 0 ? 0 : read(f, args, sizeof args - 1);
    if (f >= 0) close(f);
    ok = false;
    if (n > 0 && n < (ssize_t)sizeof args - 1) {
        args[n] = 0;
        char *msg = NULL, *a = args;
        size_t size = 0;
        FILE *m = open_memstream(&msg, &size);
        if (!m) { close(s); return false; }
        fputs("{\"cmd\":\"new_instance\",\"session_data\":\"\",\"session_arg\":\"\",\"session_path\":\"\",\"args\":[", m);
        while (a < args + n && strcmp(a, "panel")) a += strlen(a) + 1;
        for (bool first = true; a < args + n; a += strlen(a) + 1, first = false) {
            if (!first) putc(',', m);
            quote(m, a);
            if (!strcmp(a, "--toggle-visibility")) ok = true;
        }
        fputs("],\"cwd\":\"/\",\"environ\":{},\"cmdline_args_for_open\":[],\"notify_on_os_window_death\":null}", m);
        fclose(m);
        ok = ok && say(s, msg, size);
        free(msg);
    }
    close(s);
    return ok;
}

// Started by niri, so the terminal outlives the interface.
static bool start(void) {
    static const char ask[] = "{\"Action\":{\"Spawn\":{\"command\":[\"fosforo-term\",\"--drop\"]}}}\n";
    char b[256];
    int s = dial(getenv("NIRI_SOCKET"), false);
    if (s < 0) return false;
    ssize_t n = say(s, ask, sizeof ask - 1) ? read(s, b, sizeof b - 1) : 0;
    close(s);
    return n > 4 && !strncmp(b, "{\"Ok\"", 5);
}

static bool changed(int was, int ms) {
    for (int i = 0; i < ms; i++) {
        int now = showing();
        if (now >= 0 && now != was) return true;
        nanosleep(&(struct timespec){.tv_nsec = 1000000}, NULL);
    }
    return false;
}

int main(int argc, char **argv) {
    const char *cmd = argc > 1 ? argv[1] : "";
    if (!*cmd) {
        char path[PATH_MAX];
        snprintf(path, sizeof path, "%s/fosforo-drop.sock", getenv("XDG_RUNTIME_DIR") ?: "");
        return dial(path, false) < 0;
    }
    if (!strcmp(cmd, "state")) {
        int on = showing();
        if (on >= 0) printf("%d\n", on);
        return on < 0;
    }
    if (!strcmp(cmd, "flip")) {
        int was = argc > 2 ? atoi(argv[2]) : showing();
        if (knock() && changed(was, 400)) return 0;
        return !(start() && changed(was, 1500));
    }
    fputs("usage: fosforo-drop [state | flip <0|1>]\n", stderr);
    return 2;
}
