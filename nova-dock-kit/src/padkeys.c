/*
 * padkeys - controller combos for Android system functions (root).
 *
 * Hold the modifier button and press another button to run a command.
 * Everything is set in /data/adb/padkeys/padkeys.conf, which is reloaded
 * automatically when it changes. Use padkeys-setup.sh to edit it
 * interactively.
 *
 * Usage:
 *   padkeys                 run the background service
 *   padkeys --list          list connected controllers
 *   padkeys --learn-one N   wait up to N seconds for one button press and
 *                           print its name (or "none")
 *   padkeys --learn         print every button press until Ctrl+C
 *
 * It only reads input; games still see every button press.
 */
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#ifndef CONF
#define CONF "/data/adb/padkeys/padkeys.conf"
#endif
#define MAX_DEV 16
#define MAX_BIND 32
#define RESCAN_MS 2000

/* Pseudo-codes for the D-pad when it is reported as a hat axis */
#define HAT_UP    0x10000
#define HAT_DOWN  0x10001
#define HAT_LEFT  0x10002
#define HAT_RIGHT 0x10003

struct name { const char *n; int code; const char *hint; };
static const struct name names[] = {
    {"BTN_SOUTH", BTN_SOUTH, "A"},
    {"BTN_EAST", BTN_EAST, "B"},
    {"BTN_NORTH", BTN_NORTH, "X on most pads"},
    {"BTN_WEST", BTN_WEST, "Y on most pads"},
    {"BTN_TL", BTN_TL, "LB"},
    {"BTN_TR", BTN_TR, "RB"},
    {"BTN_TL2", BTN_TL2, "LT click"},
    {"BTN_TR2", BTN_TR2, "RT click"},
    {"BTN_SELECT", BTN_SELECT, "View/Select"},
    {"BTN_START", BTN_START, "Menu/Start"},
    {"BTN_MODE", BTN_MODE, "Home/Guide"},
    {"BTN_THUMBL", BTN_THUMBL, "L3"},
    {"BTN_THUMBR", BTN_THUMBR, "R3"},
    {"BTN_C", BTN_C, "extra"},
    {"BTN_Z", BTN_Z, "extra"},
    {"BTN_TRIGGER_HAPPY1", BTN_TRIGGER_HAPPY1, "extra/paddle"},
    {"BTN_TRIGGER_HAPPY2", BTN_TRIGGER_HAPPY2, "extra/paddle"},
    {"BTN_TRIGGER_HAPPY3", BTN_TRIGGER_HAPPY3, "extra/paddle"},
    {"BTN_TRIGGER_HAPPY4", BTN_TRIGGER_HAPPY4, "extra/paddle"},
    {"HAT_UP", HAT_UP, "D-pad Up"},
    {"HAT_DOWN", HAT_DOWN, "D-pad Down"},
    {"HAT_LEFT", HAT_LEFT, "D-pad Left"},
    {"HAT_RIGHT", HAT_RIGHT, "D-pad Right"},
    {NULL, 0, NULL}
};

static const char *code_name(int code, char *buf, size_t len)
{
    for (int i = 0; names[i].n; i++)
        if (names[i].code == code)
            return names[i].n;
    snprintf(buf, len, "CODE_%d", code);
    return buf;
}

static const char *code_hint(int code)
{
    for (int i = 0; names[i].n; i++)
        if (names[i].code == code)
            return names[i].hint;
    return "";
}

static int parse_code(const char *s)
{
    for (int i = 0; names[i].n; i++)
        if (strcmp(names[i].n, s) == 0)
            return names[i].code;
    if (strncmp(s, "CODE_", 5) == 0)
        return atoi(s + 5);
    return -1;
}

/* ---------- config ---------- */

struct bind { int code; char cmd[160]; };
static struct bind binds[MAX_BIND];
static int nbind = 0;
static int modifier = BTN_SELECT;
static char devfilter[128] = "";   /* empty = any controller */
static time_t conf_mtime = 0;

static char *trim(char *s)
{
    while (*s == ' ' || *s == '\t')
        s++;
    char *e = s + strlen(s);
    while (e > s && (e[-1] == '\n' || e[-1] == '\r' || e[-1] == ' ' || e[-1] == '\t'))
        *--e = 0;
    return s;
}

static void load_conf(void)
{
    struct stat st;
    if (stat(CONF, &st) != 0) {
        conf_mtime = 0;
        return;
    }
    if (st.st_mtime == conf_mtime)
        return;
    conf_mtime = st.st_mtime;

    FILE *f = fopen(CONF, "r");
    if (!f)
        return;
    nbind = 0;
    modifier = BTN_SELECT;
    devfilter[0] = 0;
    char line[256];
    while (fgets(line, sizeof(line), f)) {
        char *l = trim(line);
        if (*l == 0 || *l == '#')
            continue;
        char *eq = strchr(l, '=');
        if (!eq)
            continue;
        *eq = 0;
        char *k = trim(l), *v = trim(eq + 1);
        if (strcmp(k, "device") == 0) {
            snprintf(devfilter, sizeof(devfilter), "%s",
                     strcmp(v, "any") == 0 ? "" : v);
        } else if (strcmp(k, "modifier") == 0) {
            int c = parse_code(v);
            if (c >= 0)
                modifier = c;
        } else if (nbind < MAX_BIND && *v) {
            int c = parse_code(k);
            if (c >= 0) {
                binds[nbind].code = c;
                snprintf(binds[nbind].cmd, sizeof(binds[nbind].cmd), "%s", v);
                nbind++;
            }
        }
    }
    fclose(f);
    printf("config loaded: %d combos, device=%s\n", nbind,
           devfilter[0] ? devfilter : "any");
}

/* ---------- devices ---------- */

struct dev { int fd; char path[300]; char name[128]; int mod, hatx, haty; };
static struct dev devs[MAX_DEV];
static int ndev = 0;

#define BPL (sizeof(long) * 8)
#define TEST_BIT(b, a) ((a[(b) / BPL] >> ((b) % BPL)) & 1)

static int is_gamepad(int fd)
{
    unsigned long keys[KEY_MAX / BPL + 1];
    memset(keys, 0, sizeof(keys));
    if (ioctl(fd, EVIOCGBIT(EV_KEY, sizeof(keys)), keys) < 0)
        return 0;
    return TEST_BIT(BTN_SOUTH, keys) && TEST_BIT(BTN_EAST, keys);
}

static void drop(int i)
{
    printf("removed %s (%s)\n", devs[i].path, devs[i].name);
    close(devs[i].fd);
    devs[i] = devs[--ndev];
}

static void close_all(void)
{
    while (ndev)
        drop(ndev - 1);
}

static void rescan(int use_filter, int quiet)
{
    DIR *d = opendir("/dev/input");
    if (!d)
        return;
    struct dirent *e;
    while ((e = readdir(d)) && ndev < MAX_DEV) {
        if (strncmp(e->d_name, "event", 5) != 0)
            continue;
        char path[300];
        snprintf(path, sizeof(path), "/dev/input/%s", e->d_name);
        int seen = 0;
        for (int i = 0; i < ndev; i++)
            if (strcmp(devs[i].path, path) == 0)
                seen = 1;
        if (seen)
            continue;
        int fd = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (fd < 0)
            continue;
        char name[128] = "";
        ioctl(fd, EVIOCGNAME(sizeof(name)), name);
        if (!is_gamepad(fd) ||
            (use_filter && devfilter[0] && strstr(name, devfilter) == NULL)) {
            close(fd);
            continue;
        }
        struct dev *v = &devs[ndev++];
        memset(v, 0, sizeof(*v));
        v->fd = fd;
        snprintf(v->path, sizeof(v->path), "%s", path);
        snprintf(v->name, sizeof(v->name), "%s", name);
        if (!quiet)
            printf("added %s (%s)\n", path, name);
    }
    closedir(d);
}

/* Turn a raw event into a button press code, or -1. Tracks hat state. */
static int press_code(struct dev *v, struct input_event *ev)
{
    if (ev->type == EV_KEY && ev->value == 1) {
        /* Some controllers send the D-pad as buttons; treat them the same
         * as a hat D-pad so one setting works for every controller. */
        switch (ev->code) {
        case BTN_DPAD_UP:    case KEY_UP:    return HAT_UP;
        case BTN_DPAD_DOWN:  case KEY_DOWN:  return HAT_DOWN;
        case BTN_DPAD_LEFT:  case KEY_LEFT:  return HAT_LEFT;
        case BTN_DPAD_RIGHT: case KEY_RIGHT: return HAT_RIGHT;
        }
        return ev->code;
    }
    if (ev->type == EV_ABS && (ev->code == ABS_HAT0X || ev->code == ABS_HAT0Y)) {
        int *last = ev->code == ABS_HAT0X ? &v->hatx : &v->haty;
        int was = *last;
        *last = ev->value;
        if (ev->value == 0 || ev->value == was)
            return -1;
        if (ev->code == ABS_HAT0X)
            return ev->value < 0 ? HAT_LEFT : HAT_RIGHT;
        return ev->value < 0 ? HAT_UP : HAT_DOWN;
    }
    return -1;
}

static void run(const char *cmd)
{
    if (fork() == 0) {
        execl("/system/bin/sh", "sh", "-c", cmd, (char *)NULL);
        _exit(127);
    }
}

/* Wait for events on all devices; calls fn for each. Returns 0 on timeout. */
static int pump(int timeout_ms, int (*fn)(struct dev *, struct input_event *))
{
    struct pollfd pfd[MAX_DEV];
    for (int i = 0; i < ndev; i++) {
        pfd[i].fd = devs[i].fd;
        pfd[i].events = POLLIN;
        pfd[i].revents = 0;
    }
    int r = poll(pfd, ndev, timeout_ms);
    if (r <= 0)
        return 0;
    for (int i = ndev - 1; i >= 0; i--) {
        if (pfd[i].revents & (POLLERR | POLLHUP | POLLNVAL)) {
            drop(i);
            continue;
        }
        if (!(pfd[i].revents & POLLIN))
            continue;
        struct input_event evs[64];
        ssize_t n = read(devs[i].fd, evs, sizeof(evs));
        if (n < 0) {
            if (errno != EAGAIN && errno != EINTR)
                drop(i);
            continue;
        }
        for (size_t k = 0; k < n / sizeof(struct input_event); k++)
            if (fn(&devs[i], &evs[k]))
                return 1;
    }
    return 1;
}

/* ---------- modes ---------- */

static int service_event(struct dev *v, struct input_event *ev)
{
    if (ev->type == EV_KEY && ev->code == modifier) {
        v->mod = (ev->value != 0);
        return 0;
    }
    if (modifier >= HAT_UP && ev->type == EV_ABS) {
        /* modifier on the D-pad isn't supported; just track state */
        press_code(v, ev);
        return 0;
    }
    int c = press_code(v, ev);
    if (c < 0 || !v->mod)
        return 0;
    for (int i = 0; i < nbind; i++)
        if (binds[i].code == c)
            run(binds[i].cmd);
    return 0;
}

static int learned = -1;
static int learn_event(struct dev *v, struct input_event *ev)
{
    int c = press_code(v, ev);
    if (c < 0)
        return 0;
    learned = c;
    return 1;
}

static int print_event(struct dev *v, struct input_event *ev)
{
    int c = press_code(v, ev);
    if (c >= 0) {
        char buf[32];
        printf("%-20s %-18s %s\n", code_name(c, buf, sizeof(buf)),
               code_hint(c), v->name);
    }
    return 0;
}

int main(int argc, char **argv)
{
    setvbuf(stdout, NULL, _IOLBF, 0);

    if (argc > 1 && strcmp(argv[1], "--list") == 0) {
        rescan(0, 1);
        for (int i = 0; i < ndev; i++)
            printf("%d|%s|%s\n", i + 1, devs[i].path, devs[i].name);
        return 0;
    }

    if (argc > 1 && strcmp(argv[1], "--learn-one") == 0) {
        int secs = argc > 2 ? atoi(argv[2]) : 10;
        rescan(0, 1);
        /* drain anything already queued */
        for (int i = 0; i < 50 && pump(0, learn_event); i++)
            learned = -1;
        learned = -1;
        time_t end = time(NULL) + secs;
        while (learned < 0 && time(NULL) < end)
            pump(250, learn_event);
        char buf[32];
        printf("%s\n", learned < 0 ? "none" : code_name(learned, buf, sizeof(buf)));
        return 0;
    }

    if (argc > 1 && strcmp(argv[1], "--learn") == 0) {
        rescan(0, 0);
        printf("Press buttons (Ctrl+C to stop)\n");
        for (;;) {
            pump(RESCAN_MS, print_event);
            rescan(0, 0);
        }
    }

    signal(SIGCHLD, SIG_IGN);
    printf("padkeys started\n");
    load_conf();
    char lastfilter[128];
    snprintf(lastfilter, sizeof(lastfilter), "%s", devfilter);
    for (;;) {
        load_conf();
        if (strcmp(lastfilter, devfilter) != 0) {
            /* device setting changed: reopen with the new filter */
            close_all();
            snprintf(lastfilter, sizeof(lastfilter), "%s", devfilter);
        }
        rescan(1, 0);
        pump(RESCAN_MS, service_event);
    }
}
