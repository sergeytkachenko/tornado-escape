"""Малює обкладинку гри: хлопчик тікає від торнадо. Іконка 512x512 і мініатюра 1920x1080."""
import math
import random
import sys

import cairocffi as cairo


def rgb(ctx, r, g, b, a=1.0):
    ctx.set_source_rgba(r / 255, g / 255, b / 255, a)


def blob(ctx, cx, cy, r, color, a=1.0):
    rgb(ctx, *color, a)
    ctx.arc(cx, cy, r, 0, 2 * math.pi)
    ctx.fill()


def limb(ctx, pts, width, color, outline=(40, 30, 40), ow=None):
    """Товста лінія з округлими кінцями і темним контуром."""
    ow = ow if ow is not None else width * 0.16
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    for w, col in ((width + 2 * ow, outline), (width, color)):
        rgb(ctx, *col)
        ctx.set_line_width(w)
        ctx.move_to(*pts[0])
        for p in pts[1:]:
            ctx.line_to(*p)
        ctx.stroke()


def sky(ctx, W, H):
    g = cairo.LinearGradient(0, 0, 0, H * 0.7)
    g.add_color_stop_rgb(0.0, 0.10, 0.11, 0.20)
    g.add_color_stop_rgb(0.45, 0.24, 0.27, 0.40)
    g.add_color_stop_rgb(1.0, 0.62, 0.55, 0.50)
    ctx.set_source(g)
    ctx.rectangle(0, 0, W, H)
    ctx.fill()


def storm_clouds(ctx, W, H, rnd):
    for layer, (col, a) in enumerate((((28, 30, 50), 1.0), ((46, 50, 76), 1.0), ((66, 72, 100), 1.0))):
        y0 = H * (-0.03 + 0.06 * layer)
        n = max(8, int(16 * W / H / 1.78))
        for i in range(n + 1):
            cx = W * i / n + rnd.uniform(-0.02, 0.02) * W
            r = H * rnd.uniform(0.075, 0.115)
            blob(ctx, cx, y0 + rnd.uniform(-0.015, 0.02) * H, r, col, a)


def lightning(ctx, x, y, s):
    pts = [(0, 0), (-0.12, 0.30), (0.02, 0.30), (-0.14, 0.66), (0.20, 0.22), (0.05, 0.22), (0.16, 0)]
    for w, col, a in ((s * 0.20, (255, 240, 140), 0.25), (0, (255, 250, 200), 1.0)):
        rgb(ctx, *col, a)
        ctx.move_to(x + pts[0][0] * s, y + pts[0][1] * s)
        for px, py in pts[1:]:
            ctx.line_to(x + px * s, y + py * s)
        ctx.close_path()
        if w:
            ctx.set_line_width(w)
            ctx.set_line_join(cairo.LINE_JOIN_ROUND)
            ctx.stroke()
        else:
            ctx.fill()


def ground(ctx, W, H, hy, road_far_x, road_near):
    # далекі пагорби
    rgb(ctx, 52, 92, 62)
    ctx.move_to(0, hy)
    for i in range(0, 41):
        x = W * i / 40
        ctx.line_to(x, hy - H * 0.035 * (0.5 + 0.5 * math.sin(i * 0.55 + 1.0)) - H * 0.01)
    ctx.line_to(W, H)
    ctx.line_to(0, H)
    ctx.close_path()
    ctx.fill()
    g = cairo.LinearGradient(0, hy, 0, H)
    g.add_color_stop_rgb(0, 0.30, 0.58, 0.27)
    g.add_color_stop_rgb(1, 0.20, 0.44, 0.20)
    ctx.set_source(g)
    ctx.rectangle(0, hy, W, H - hy)
    ctx.fill()
    # дорога в перспективі
    fw = W * 0.012
    nx0, nx1 = road_near
    rgb(ctx, 92, 94, 104)
    ctx.move_to(road_far_x - fw, hy)
    ctx.line_to(road_far_x + fw, hy)
    ctx.line_to(nx1, H)
    ctx.line_to(nx0, H)
    ctx.close_path()
    ctx.fill()
    # розмітка
    rgb(ctx, 245, 245, 235)
    for k in range(7):
        t0 = (k / 7) ** 2.2
        t1 = ((k + 0.5) / 7) ** 2.2
        def at(t, off):
            y = hy + (H - hy) * t
            cx = road_far_x + ((nx0 + nx1) / 2 - road_far_x) * t
            half = (fw + ((nx1 - nx0) / 2 - fw) * t) * 0.06
            return cx + off * half, y
        ctx.move_to(*at(t0, -1))
        ctx.line_to(*at(t0, 1))
        ctx.line_to(*at(t1, 1))
        ctx.line_to(*at(t1, -1))
        ctx.close_path()
        ctx.fill()


def tree(ctx, x, y, s, lean):
    limb(ctx, [(x, y), (x + lean * s * 0.5, y - s)], s * 0.14, (96, 66, 44), ow=s * 0.03)
    for dx, dy, r in ((0, -1.15, 0.42), (-0.3, -0.95, 0.32), (0.32, -1.0, 0.34)):
        blob(ctx, x + (lean * 0.5 + dx + lean * 0.25) * s, y + dy * s, r * s * 1.08, (24, 54, 34))
        blob(ctx, x + (lean * 0.5 + dx + lean * 0.25) * s, y + dy * s, r * s, (46, 128, 62))


def house(ctx, x, y, s):
    rgb(ctx, 40, 30, 40)
    ctx.rectangle(x - 0.52 * s, y - 0.62 * s, 1.04 * s, 0.64 * s)
    ctx.fill()
    rgb(ctx, 236, 214, 170)
    ctx.rectangle(x - 0.48 * s, y - 0.58 * s, 0.96 * s, 0.58 * s)
    ctx.fill()
    rgb(ctx, 172, 58, 50)
    ctx.move_to(x - 0.62 * s, y - 0.56 * s)
    ctx.line_to(x, y - 1.05 * s)
    ctx.line_to(x + 0.62 * s, y - 0.56 * s)
    ctx.close_path()
    ctx.fill()
    rgb(ctx, 90, 150, 200)
    ctx.rectangle(x - 0.30 * s, y - 0.42 * s, 0.22 * s, 0.22 * s)
    ctx.fill()
    rgb(ctx, 110, 72, 48)
    ctx.rectangle(x + 0.08 * s, y - 0.36 * s, 0.2 * s, 0.36 * s)
    ctx.fill()


def tornado(ctx, cx, top, bottom, r_top, r_bot, rnd):
    h = bottom - top
    n = 90

    def center(t):
        return cx + r_top * 0.42 * math.sin(t * 3.4 + 0.4) * (0.25 + t)

    def radius(t):
        return r_bot + (r_top - r_bot) * (1 - t) ** 1.9

    # темний контур
    for i in range(n + 1):
        t = i / n
        ctx.save()
        ctx.translate(center(t), top + h * t)
        ctx.scale(radius(t) * 1.06 + h * 0.008, radius(t) * 0.30 + h * 0.012)
        rgb(ctx, 26, 26, 40)
        ctx.arc(0, 0, 1, 0, 2 * math.pi)
        ctx.fill()
        ctx.restore()
    # тіло з кільцями
    for i in range(n + 1):
        t = i / n
        band = 0.5 + 0.5 * math.sin(i * 0.9)
        base = 96 + 46 * band - 30 * t
        ctx.save()
        ctx.translate(center(t), top + h * t)
        ctx.scale(radius(t), radius(t) * 0.26)
        g = cairo.LinearGradient(-1, 0, 1, 0)
        g.add_color_stop_rgb(0.0, (base - 46) / 255, (base - 44) / 255, (base - 26) / 255)
        g.add_color_stop_rgb(0.55, (base + 34) / 255, (base + 36) / 255, (base + 50) / 255)
        g.add_color_stop_rgb(1.0, (base - 20) / 255, (base - 18) / 255, (base - 2) / 255)
        ctx.set_source(g)
        ctx.arc(0, 0, 1, 0, 2 * math.pi)
        ctx.fill()
        ctx.restore()
    # світлі смуги вітру
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for k in range(9):
        t = 0.06 + k * 0.10
        r = radius(t)
        ctx.save()
        ctx.translate(center(t), top + h * t)
        ctx.scale(r, r * 0.26)
        ctx.arc(0, 0, 0.82, math.pi * 0.10, math.pi * 0.78)
        ctx.restore()
        rgb(ctx, 232, 236, 246, 0.55)
        ctx.set_line_width(max(1.5, h * 0.008))
        ctx.stroke()
    # пил біля землі
    for _ in range(26):
        a = rnd.uniform(0, math.pi)
        d = rnd.uniform(0.2, 1.0)
        blob(ctx, center(1) + math.cos(a) * d * r_top * 0.75, bottom - math.sin(a) * d * h * 0.10 + h * 0.01,
             rnd.uniform(0.05, 0.11) * r_top * 1.4, (150, 128, 104), 0.55)
    for _ in range(14):
        a = rnd.uniform(0, math.pi)
        d = rnd.uniform(0.1, 0.8)
        blob(ctx, center(1) + math.cos(a) * d * r_top * 0.6, bottom - math.sin(a) * d * h * 0.07 + h * 0.012,
             rnd.uniform(0.04, 0.08) * r_top * 1.4, (196, 176, 150), 0.6)
    # уламки навколо вирви
    for _ in range(22):
        t = rnd.uniform(0.15, 0.95)
        side = rnd.choice((-1, 1))
        x = center(t) + side * radius(t) * rnd.uniform(0.9, 1.9)
        y = top + h * t + rnd.uniform(-0.02, 0.02) * h
        s = h * rnd.uniform(0.012, 0.028)
        ctx.save()
        ctx.translate(x, y)
        ctx.rotate(rnd.uniform(0, math.pi))
        col = rnd.choice(((120, 84, 52), (150, 60, 50), (70, 120, 70), (60, 60, 70), (200, 190, 170)))
        rgb(ctx, 30, 26, 34)
        ctx.rectangle(-s * 1.15, -s * 0.45, s * 2.3, s * 0.9)
        ctx.fill()
        rgb(ctx, *col)
        ctx.rectangle(-s, -s * 0.32, s * 2, s * 0.64)
        ctx.fill()
        ctx.restore()


def trophy(ctx, x, y, s):
    # сяйво
    g = cairo.RadialGradient(x, y - 0.5 * s, 0, x, y - 0.5 * s, 1.5 * s)
    g.add_color_stop_rgba(0, 1.0, 0.92, 0.45, 0.75)
    g.add_color_stop_rgba(1, 1.0, 0.92, 0.45, 0.0)
    ctx.set_source(g)
    ctx.arc(x, y - 0.5 * s, 1.5 * s, 0, 2 * math.pi)
    ctx.fill()
    dark = (120, 78, 10)
    gold = (255, 205, 50)
    light = (255, 238, 150)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)

    def shape(scale_col):
        col, grow = scale_col
        rgb(ctx, *col)
        # ручки
        ctx.set_line_width(0.11 * s + grow * 2)
        for sgn in (-1, 1):
            ctx.arc(x + sgn * 0.42 * s, y - 0.72 * s, 0.20 * s, 0, 2 * math.pi)
            ctx.stroke()
        # чаша
        ctx.move_to(x - 0.42 * s - grow, y - 1.0 * s - grow)
        ctx.line_to(x + 0.42 * s + grow, y - 1.0 * s - grow)
        ctx.curve_to(x + 0.42 * s + grow, y - 0.45 * s, x + 0.15 * s, y - 0.34 * s + grow, x, y - 0.34 * s + grow)
        ctx.curve_to(x - 0.15 * s, y - 0.34 * s + grow, x - 0.42 * s - grow, y - 0.45 * s, x - 0.42 * s - grow, y - 1.0 * s - grow)
        ctx.close_path()
        ctx.fill()
        # ніжка і підставка
        ctx.rectangle(x - 0.07 * s - grow, y - 0.36 * s, 0.14 * s + 2 * grow, 0.22 * s)
        ctx.fill()
        ctx.rectangle(x - 0.30 * s - grow, y - 0.16 * s - grow, 0.60 * s + 2 * grow, 0.16 * s + 2 * grow)
        ctx.fill()

    shape((dark, 0.045 * s))
    shape((gold, 0))
    rgb(ctx, *light)
    ctx.rectangle(x - 0.30 * s, y - 0.94 * s, 0.10 * s, 0.40 * s)
    ctx.fill()
    # зірочка
    rgb(ctx, 255, 255, 255, 0.95)
    sx, sy, r = x + 0.52 * s, y - 1.12 * s, 0.16 * s
    ctx.move_to(sx, sy - r)
    for k in range(1, 8):
        rr = r if k % 2 == 0 else r * 0.28
        a = -math.pi / 2 + k * math.pi / 4
        ctx.line_to(sx + math.cos(a) * rr, sy + math.sin(a) * rr)
    ctx.close_path()
    ctx.fill()


def boy(ctx, x, y, s):
    """Хлопчик біжить праворуч. (x, y) — стегно, s — масштаб (зріст близько 1.9 s)."""
    ctx.save()
    ctx.translate(x, y)
    ctx.scale(s, s)
    skin = (246, 196, 150)
    skin_d = (222, 168, 124)
    shirt = (232, 62, 58)
    shirt_d = (196, 44, 46)
    shorts = (52, 98, 200)
    shoe = (250, 250, 250)
    out = (44, 30, 40)
    ow = 0.035

    # тінь на землі
    rgb(ctx, 0, 0, 0, 0.28)
    ctx.save()
    ctx.translate(0.02, 0.86)
    ctx.scale(0.62, 0.09)
    ctx.arc(0, 0, 1, 0, 2 * math.pi)
    ctx.fill()
    ctx.restore()

    # дальня рука (махає вперед)
    limb(ctx, [(0.16, -0.50), (0.44, -0.36), (0.60, -0.60)], 0.13, skin_d, out, ow)
    limb(ctx, [(0.16, -0.50), (0.30, -0.43)], 0.17, shirt_d, out, ow)
    # дальня нога (відштовхується назад)
    limb(ctx, [(-0.02, 0.04), (-0.26, 0.30), (-0.60, 0.24)], 0.17, skin_d, out, ow)
    limb(ctx, [(-0.60, 0.24), (-0.70, 0.36)], 0.19, (214, 214, 220), out, ow)
    # тулуб
    limb(ctx, [(0.0, -0.04), (0.17, -0.50)], 0.40, shirt, out, ow)
    # біла смужка на футболці
    limb(ctx, [(0.03, -0.20), (0.11, -0.22)], 0.07, (255, 255, 255), (255, 255, 255), 0)
    # шорти
    limb(ctx, [(-0.03, -0.02), (0.04, 0.06)], 0.40, shorts, out, ow)
    # ближня нога (коліно вперед)
    limb(ctx, [(0.05, 0.10), (0.24, 0.16)], 0.21, shorts, out, ow)
    limb(ctx, [(0.24, 0.16), (0.40, 0.22), (0.34, 0.66)], 0.17, skin, out, ow)
    limb(ctx, [(0.33, 0.72), (0.52, 0.74)], 0.19, shoe, out, ow)
    limb(ctx, [(0.40, 0.76), (0.54, 0.77)], 0.05, (232, 62, 58), (232, 62, 58), 0)
    # ближня рука (махає назад)
    limb(ctx, [(0.15, -0.48), (-0.14, -0.32), (-0.30, -0.56)], 0.13, skin, out, ow)
    limb(ctx, [(0.15, -0.48), (0.0, -0.40)], 0.18, shirt, out, ow)

    # голова
    hx, hy, hr = 0.30, -0.92, 0.29
    blob(ctx, hx, hy, hr + ow, out)
    blob(ctx, hx, hy, hr, skin)
    # вухо
    blob(ctx, hx - 0.20, hy + 0.05, 0.075 + ow * 0.6, out)
    blob(ctx, hx - 0.20, hy + 0.05, 0.075, skin_d)
    # волосся: шапка зверху + пасма, які здуває вперед
    hair = (112, 66, 34)
    ctx.save()
    ctx.arc(hx, hy, hr + ow, 0, 2 * math.pi)
    ctx.clip()
    blob(ctx, hx - 0.10, hy - 0.22, 0.34, hair)
    ctx.restore()
    for (ax, ay), (bx, by), (cx_, cy_) in (
        ((-0.27, -0.12), (-0.17, -0.40), (-0.03, -0.27)),
        ((-0.10, -0.26), (0.05, -0.44), (0.15, -0.27)),
        ((0.06, -0.27), (0.27, -0.37), (0.26, -0.19)),
    ):
        for col, grow in ((out, ow), (hair, 0)):
            rgb(ctx, *col)
            ctx.move_to(hx + ax, hy + ay)
            ctx.line_to(hx + bx, hy + by)
            ctx.line_to(hx + cx_, hy + cy_)
            ctx.close_path()
            if grow:
                ctx.set_line_width(grow * 2)
                ctx.set_line_join(cairo.LINE_JOIN_ROUND)
                ctx.stroke_preserve()
            ctx.fill()
    # очі (дивиться назад на торнадо, наляканий)
    for ex, ey, er in ((0.33, -0.94, 0.085), (0.49, -0.93, 0.07)):
        blob(ctx, ex, ey, er + 0.018, out)
        blob(ctx, ex, ey, er, (255, 255, 255))
        blob(ctx, ex - 0.028, ey + 0.006, er * 0.48, (40, 30, 40))
        blob(ctx, ex - 0.045, ey - 0.015, er * 0.16, (255, 255, 255))
    # брови
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    rgb(ctx, *hair)
    ctx.set_line_width(0.035)
    ctx.move_to(0.25, -1.03)
    ctx.line_to(0.38, -1.07)
    ctx.stroke()
    ctx.move_to(0.45, -1.04)
    ctx.line_to(0.55, -1.01)
    ctx.stroke()
    # рот
    rgb(ctx, *out)
    ctx.save()
    ctx.translate(0.43, -0.76)
    ctx.scale(0.085, 0.075)
    ctx.arc(0, 0, 1, 0, 2 * math.pi)
    ctx.fill()
    ctx.restore()
    rgb(ctx, 230, 96, 110)
    ctx.save()
    ctx.translate(0.43, -0.735)
    ctx.scale(0.05, 0.035)
    ctx.arc(0, 0, 1, 0, 2 * math.pi)
    ctx.fill()
    ctx.restore()
    # крапельки поту
    for dx, dy, r in ((0.04, -1.20, 0.035), (-0.06, -1.10, 0.028)):
        rgb(ctx, 150, 214, 255)
        ctx.move_to(dx, dy - r * 2.2)
        ctx.curve_to(dx + r * 1.4, dy, dx + r, dy + r, dx, dy + r)
        ctx.curve_to(dx - r, dy + r, dx - r * 1.4, dy, dx, dy - r * 2.2)
        ctx.fill()
    ctx.restore()


def speed_lines(ctx, x, y, s):
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for dy, ln, off, a in ((-1.0, 0.9, 0.0, 0.8), (-0.62, 1.2, 0.15, 0.9), (-0.25, 0.8, 0.05, 0.75),
                           (0.12, 1.1, 0.2, 0.85), (0.48, 0.7, 0.1, 0.7)):
        rgb(ctx, 255, 255, 255, a)
        ctx.set_line_width(s * 0.045)
        ctx.move_to(x - (0.55 + off) * s, y + dy * s)
        ctx.line_to(x - (0.55 + off + ln) * s, y + dy * s)
        ctx.stroke()


def vignette(ctx, W, H):
    g = cairo.RadialGradient(W / 2, H / 2, min(W, H) * 0.45, W / 2, H / 2, max(W, H) * 0.75)
    g.add_color_stop_rgba(0, 0, 0, 0, 0)
    g.add_color_stop_rgba(1, 0, 0, 0, 0.35)
    ctx.set_source(g)
    ctx.rectangle(0, 0, W, H)
    ctx.fill()


def render(path, W, H, L):
    rnd = random.Random(7)
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    ctx = cairo.Context(surf)
    hy = H * L["horizon"]
    sky(ctx, W, H)
    tornado_bottom = hy + H * 0.02
    tx = W * L["tornado_x"]
    ground(ctx, W, H, hy, tx, (W * L["road_near"][0], W * L["road_near"][1]))
    for hx_, hs in L["houses"]:
        house(ctx, W * hx_, hy + H * 0.012, H * hs)
    for tx_, ts, lean in L["trees"]:
        tree(ctx, W * tx_, hy + H * 0.02, H * ts, lean)
    tornado(ctx, tx, H * 0.12, tornado_bottom, H * L["tornado_r"], H * 0.022, rnd)
    storm_clouds(ctx, W, H, rnd)
    lightning(ctx, W * L["bolt"][0], H * L["bolt"][1], H * L["bolt"][2])
    if L.get("trophy"):
        trophy(ctx, W * L["trophy"][0], H * L["trophy"][1], H * L["trophy"][2])
    bx, by, bs = W * L["boy"][0], H * L["boy"][1], H * L["boy"][2]
    speed_lines(ctx, bx, by, bs)
    boy(ctx, bx, by, bs)
    vignette(ctx, W, H)
    surf.write_to_png(path)


ICON = dict(horizon=0.60, tornado_x=0.28, tornado_r=0.27, road_near=(0.30, 1.05),
            bolt=(0.80, 0.13, 0.26), houses=[(0.62, 0.085)], trees=[(0.08, 0.10, -0.5)],
            trophy=(0.84, 0.50, 0.13), boy=(0.60, 0.66, 0.235))
THUMB = dict(horizon=0.60, tornado_x=0.25, tornado_r=0.30, road_near=(0.22, 0.92),
             bolt=(0.76, 0.13, 0.26), houses=[(0.47, 0.085), (0.92, 0.07)],
             trees=[(0.06, 0.10, -0.5), (0.41, 0.085, -0.6), (0.70, 0.09, -0.4), (0.97, 0.10, -0.4)],
             trophy=(0.84, 0.74, 0.17), boy=(0.56, 0.66, 0.24))

if __name__ == "__main__":
    out = sys.argv[1]
    render(f"{out}/tornado-icon.png", 512, 512, ICON)
    render(f"{out}/tornado-thumbnail.png", 1920, 1080, THUMB)
    print("ok")
