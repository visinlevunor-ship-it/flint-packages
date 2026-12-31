/* flint-settings.h: what `pkg config PROGRAM set ...` chose, for programs in C (dwm and st use it).
 *
 * The settings are KEY VALUE lines in ~/.config/flint/PROGRAM, or else /etc/flint/settings/PROGRAM: numbers, colors as #rrggbb, gradients as
 * two or more colors and an angle. pkg sends SIGURG when they change. */
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define FS_STOPS 8

typedef struct {
	int n;                    /* colors; 0: it is none */
	float rgb[FS_STOPS][3];   /* 0 to 255 */
	float angle;              /* degrees: 0 left to right, 90 top to bottom */
} FsGradient;

static struct { char key[32], value[480]; } fs_table[32];
static int fs_count;
static volatile sig_atomic_t fs_changed;
static int fs_pipe[2] = { -1, -1 };

static void
fs_onsignal(int sig)
{
	int e = errno;

	(void)sig;
	fs_changed = 1;
	if (fs_pipe[1] >= 0 && write(fs_pipe[1], "", 1) < 0) { /* full: it is awake already */ }
	errno = e;
}

/* From now on SIGURG sets fs_changed, and makes the returned descriptor readable. */
static int
fs_watch(void)
{
	struct sigaction sa;
	int i;

	if (fs_pipe[0] < 0 && !pipe(fs_pipe))
		for (i = 0; i < 2; i++) {
			fcntl(fs_pipe[i], F_SETFL, O_NONBLOCK);
			fcntl(fs_pipe[i], F_SETFD, FD_CLOEXEC);
		}
	memset(&sa, 0, sizeof sa);
	sa.sa_handler = fs_onsignal;
	sa.sa_flags = SA_RESTART;
	sigemptyset(&sa.sa_mask);
	sigaction(SIGURG, &sa, NULL);
	return fs_pipe[0];
}

/* Whether the settings changed since the last time this was asked */
static int
fs_news(void)
{
	char b[64];

	while (fs_pipe[0] >= 0 && read(fs_pipe[0], b, sizeof b) > 0);
	if (!fs_changed)
		return 0;
	fs_changed = 0;
	return 1;
}

static void
fs_load(const char *program)
{
	char path[1024], line[600];
	const char *home = getenv("HOME");
	FILE *f;

	fs_count = 0;
	if (!home || snprintf(path, sizeof path, "%s/.config/flint/%s", home, program) >= (int)sizeof path)
		return;
	if (!(f = fopen(path, "r"))) { /* nothing chosen: what flint-install was told, for everybody */
		snprintf(path, sizeof path, "/etc/flint/settings/%s", program);
		if (!(f = fopen(path, "r")))
			return;
	}
	while (fs_count < (int)(sizeof fs_table / sizeof *fs_table) && fgets(line, sizeof line, f)) {
		line[strcspn(line, "\n")] = 0;
		if (sscanf(line, "%31[^ #] %479[^\n]", fs_table[fs_count].key, fs_table[fs_count].value) == 2)
			fs_count++;
	}
	fclose(f);
}

static const char *
fs_get(const char *key, const char *otherwise)
{
	int i;

	for (i = 0; i < fs_count; i++)
		if (!strcmp(fs_table[i].key, key))
			return fs_table[i].value;
	return otherwise;
}

static int
fs_number(const char *key, int least, int most, int otherwise)
{
	const char *v = fs_get(key, NULL);
	char *end;
	long n = v ? strtol(v, &end, 10) : 0;

	return v && end != v && n >= least && n <= most ? (int)n : otherwise;
}

static FsGradient
fs_gradient(const char *v)
{
	FsGradient g;
	unsigned int c;
	int used;

	memset(&g, 0, sizeof g);
	while (*v == ' ')
		v++;
	while (*v == '#' && g.n < FS_STOPS) {
		used = 0;
		if (sscanf(v, "#%6x%n", &c, &used) != 1 || used != 7) {
			g.n = 0;
			return g;
		}
		g.rgb[g.n][0] = c >> 16 & 255;
		g.rgb[g.n][1] = c >> 8 & 255;
		g.rgb[g.n++][2] = c & 255;
		v += used;
		while (*v == ' ')
			v++;
	}
	if (*v)
		g.angle = atof(v);
	return g;
}

/* A setting's color as #rrggbb (a gradient's first), into buf, which holds the default until then */
static void
fs_color(const char *key, char buf[8])
{
	FsGradient g = fs_gradient(fs_get(key, buf));

	if (g.n)
		snprintf(buf, 8, "#%02x%02x%02x", (int)g.rgb[0][0], (int)g.rgb[0][1], (int)g.rgb[0][2]);
}

/* part (0 to 1) of b mixed into a */
static void
fs_mix(char out[8], const char *a, const char *b, float part)
{
	FsGradient x = fs_gradient(a), y = fs_gradient(b);
	int i, c[3];

	for (i = 0; i < 3; i++)
		c[i] = x.rgb[0][i] + (y.rgb[0][i] - x.rgb[0][i]) * part + .5f;
	snprintf(out, 8, "#%02x%02x%02x", c[0], c[1], c[2]);
}

/* Is it a light color, so that text on it has to be dark? */
static int
fs_bright(const char *v)
{
	FsGradient g = fs_gradient(v);

	return g.rgb[0][0] * .3f + g.rgb[0][1] * .59f + g.rgb[0][2] * .11f > 128;
}

/* The gradient's color at (x, y) of a w by h area, as 0xrrggbb. A little noise hides the steps
 * between neighboring colors, which are visible on big areas. */
static uint32_t
fs_at(const FsGradient *g, float x, float y, float w, float h)
{
	float a = g->angle * 3.14159265f / 180, dx = cosf(a), dy = sinf(a);
	float len = fabsf(w * dx) + fabsf(h * dy), t, k, v;
	uint32_t n, out = 0;
	int i, s;

	t = g->n < 2 || len <= 0 ? 0 : ((x + .5f - w / 2) * dx + (y + .5f - h / 2) * dy) / len + .5f;
	t = (t < 0 ? 0 : t > 1 ? 1 : t) * (g->n - 1);
	s = (int)t;
	if (s > g->n - 2)
		s = g->n > 1 ? g->n - 2 : 0;
	k = g->n > 1 ? t - s : 0;
	n = ((uint32_t)x * 73856093u) ^ ((uint32_t)y * 19349663u);
	n = (n ^ n >> 13) * 1274126177u;
	for (i = 0; i < 3; i++) {
		v = g->rgb[s][i] + (g->n > 1 ? (g->rgb[s + 1][i] - g->rgb[s][i]) * k + ((n >> 16 & 255) / 256.f - .5f) : 0) + .5f;
		out = out << 8 | (uint32_t)(v < 0 ? 0 : v > 255 ? 255 : v);
	}
	return out;
}

#ifdef FS_X11
/* 0xrrggbb as this display's pixel value */
static unsigned long
fs_pixel(Visual *vis, uint32_t c)
{
	unsigned long mask[3] = { vis->red_mask, vis->green_mask, vis->blue_mask }, low, out = 0;
	int i;

	if (mask[0] == 0xff0000 && mask[1] == 0xff00 && mask[2] == 0xff)
		return c;
	for (i = 0; i < 3; i++) { /* 15 or 16 bits, or another order */
		low = mask[i] & -mask[i];
		out |= (unsigned long)((c >> (16 - 8 * i) & 255) / 255. * (mask[i] / low) + .5) * low;
	}
	return out;
}

/* Draw gradient g, as it looks spread over w by h, into the part (x0, y0, pw, ph) of d. From wrapx and wrapy on
 * a point counts as w or h less, and shift moves the whole thing (see fs_border). */
static void
fs_draw(Display *dpy, Drawable d, GC gc, Visual *vis, int depth, const FsGradient *g, int x0, int y0, int pw, int ph,
        int w, int h, int wrapx, int wrapy, int shift)
{
	int rows, y, i, j, px, py;
	uint32_t c;
	XImage *im;

	if (pw <= 0 || ph <= 0 || vis->class != TrueColor)
		return;
	for (y = 0; y < ph; y += rows) {
		rows = ph - y < 64 ? ph - y : 64;
		if (!(im = XCreateImage(dpy, vis, depth, ZPixmap, 0, NULL, pw, rows, 32, 0)))
			return;
		if (!(im->data = malloc((size_t)im->bytes_per_line * rows))) {
			XDestroyImage(im);
			return;
		}
		for (j = 0; j < rows; j++)
			for (i = 0; i < pw; i++) {
				px = x0 + i;
				py = y0 + y + j;
				px = (wrapx && px >= wrapx ? px - w : px) + shift;
				py = (wrapy && py >= wrapy ? py - h : py) + shift;
				c = fs_at(g, px, py, w, h);
				XPutPixel(im, i, j, fs_pixel(vis, c));
			}
		XPutImage(dpy, d, gc, im, 0, 0, x0, y0 + y, pw, rows);
		XDestroyImage(im);
	}
}

/* A window border in gradient g, for a window of w by h inside. X lays border pixels out from the window's
 * inner corner and repeats the pixmap, so what is left of and above the window sits at the pixmap's far end. */
static void
fs_border(Display *dpy, Window win, const FsGradient *g, int w, int h, int bw)
{
	XWindowAttributes wa;
	Pixmap p;
	GC gc;
	int W = w + 2 * bw, H = h + 2 * bw;

	if (bw <= 0 || !XGetWindowAttributes(dpy, win, &wa) || wa.depth < 15)
		return;
	p = XCreatePixmap(dpy, win, W, H, wa.depth);
	gc = XCreateGC(dpy, p, 0, NULL);
	fs_draw(dpy, p, gc, wa.visual, wa.depth, g, w, 0, 2 * bw, H, W, H, w + bw, h + bw, bw);
	fs_draw(dpy, p, gc, wa.visual, wa.depth, g, 0, h, W, 2 * bw, W, H, w + bw, h + bw, bw);
	XSetWindowBorderPixmap(dpy, win, p);
	XFreeGC(dpy, gc);
	XFreePixmap(dpy, p);
}

/* The wallpaper: a color or gradient, or the picture pkg unpacked into ~/.cache/flint/wallpaper ("FLINTPIC",
 * width and height as 32-bit numbers, low byte first, then red, green, blue bytes). It fills the whole
 * area; what does not fit is cut off evenly. */
static void
fs_wallpaper(Display *dpy, Window root, Drawable d, int x, int y, int w, int h, const char *value)
{
	XWindowAttributes wa;
	FsGradient g = fs_gradient(value);
	char path[1024];
	unsigned char head[16], *pic = NULL, *a, *b;
	const char *home = getenv("HOME");
	uint32_t pw = 0, ph = 0, c;
	float scale, fx, fy, kx, ky;
	int i, j, k, x1, y1;
	FILE *f = NULL;
	XImage *im;
	GC gc;

	XGetWindowAttributes(dpy, root, &wa);
	gc = XCreateGC(dpy, d, 0, NULL);
	if (g.n) {
		fs_draw(dpy, d, gc, wa.visual, wa.depth, &g, x, y, w, h, w, h, 0, 0, 0);
		XFreeGC(dpy, gc);
		return;
	}
	if (home && snprintf(path, sizeof path, "%s/.cache/flint/wallpaper", home) < (int)sizeof path)
		f = fopen(path, "rb");
	if (f && fread(head, 1, 16, f) == 16 && !memcmp(head, "FLINTPIC", 8)) {
		pw = head[8] | head[9] << 8 | head[10] << 16 | (uint32_t)head[11] << 24;
		ph = head[12] | head[13] << 8 | head[14] << 16 | (uint32_t)head[15] << 24;
		if (pw && ph && pw <= 16384 && ph <= 16384 && (pic = malloc((size_t)pw * ph * 3)) && fread(pic, 3, (size_t)pw * ph, f) != (size_t)pw * ph) {
			free(pic);
			pic = NULL;
		}
	}
	if (f)
		fclose(f);
	if (pic && wa.depth >= 24 && (im = XCreateImage(dpy, wa.visual, wa.depth, ZPixmap, 0, NULL, w, 1, 32, 0))) {
		im->data = malloc(im->bytes_per_line);
		scale = (float)pw / w < (float)ph / h ? (float)pw / w : (float)ph / h;
		for (j = 0; im->data && j < h; j++) {
			fy = (ph - h * scale) / 2 + (j + .5f) * scale - .5f;
			fy = fy < 0 ? 0 : fy > ph - 1 ? ph - 1 : fy;
			ky = fy - (int)fy;
			y1 = (int)fy + 1 < (int)ph ? (int)fy + 1 : (int)fy;
			for (i = 0; i < w; i++) {
				fx = (pw - w * scale) / 2 + (i + .5f) * scale - .5f;
				fx = fx < 0 ? 0 : fx > pw - 1 ? pw - 1 : fx;
				kx = fx - (int)fx;
				x1 = (int)fx + 1 < (int)pw ? (int)fx + 1 : (int)fx;
				a = pic + ((size_t)(int)fy * pw) * 3;
				b = pic + ((size_t)y1 * pw) * 3;
				for (c = 0, k = 0; k < 3; k++)
					c = c << 8 | (uint32_t)((a[(int)fx * 3 + k] * (1 - kx) + a[x1 * 3 + k] * kx) * (1 - ky)
					                       + (b[(int)fx * 3 + k] * (1 - kx) + b[x1 * 3 + k] * kx) * ky + .5f);
				XPutPixel(im, i, 0, fs_pixel(wa.visual, c));
			}
			XPutImage(dpy, d, gc, im, 0, 0, x, y + j, w, 1);
		}
		XDestroyImage(im);
	}
	free(pic);
	XFreeGC(dpy, gc);
}
#endif
