"""يرسم أيقونة التطبيق من هندسة الكرة نفسها المستخدمة في Softball.swift.

التشغيل: python3 Tools/make_icon.py   (يحتاج rsvg-convert)
"""
import json, math, pathlib, subprocess

OUT = pathlib.Path(__file__).resolve().parent.parent / "Daily/Resources/Assets.xcassets"
C, R, HALF, TILT = 1.5, 1.08, 41.8, -24
BALL = 372  # نصف قطر الكرة داخل مربع 1024


def svg(bg, core, side):
    """قلب الكرة بلون وجانباها بلون، وبينهما فراغ بلون الخلفية تعبره الغرز."""
    r = BALL
    parts = []
    for s in (-1, 1):
        cx = s * C * r
        parts.append(f'<circle cx="{cx}" cy="0" r="{R * r}" fill="{side}"/>')
        parts.append(f'<circle cx="{cx}" cy="0" r="{R * r}" fill="none" stroke="{bg}" stroke-width="40"/>')
        n = 6
        for i in range(n):
            a = math.radians(-HALF + 2 * HALF * (i + 0.5) / n + (0 if s < 0 else 180))
            skew = math.radians(3.6) * (1 if s < 0 else -1)
            x1, y1 = cx + math.cos(a) * (R * r - 40), math.sin(a) * (R * r - 40)
            x2, y2 = cx + math.cos(a + skew) * (R * r + 44), math.sin(a + skew) * (R * r + 44)
            parts.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" '
                         f'stroke="{bg}" stroke-width="25" stroke-linecap="round"/>')
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024">
<rect width="1024" height="1024" fill="{bg}"/>
<clipPath id="b"><circle r="{r}"/></clipPath>
<g transform="translate(512 512) rotate({TILT})"><g clip-path="url(#b)">
<circle r="{r}" fill="{core}"/>{"".join(parts)}</g></g></svg>'''


icon = OUT / "AppIcon.appiconset"
icon.mkdir(parents=True, exist_ok=True)
variants = {
    "icon": ("#171717", "#F2F56A", "#F7F7F3", None),
    "icon-dark": ("#171717", "#F2F56A", "#F7F7F3", "dark"),
    "icon-tinted": ("#000000", "#D8D8D8", "#FFFFFF", "tinted"),
}
images = []
for name, (bg, core, side, look) in variants.items():
    src = icon / f"{name}.svg"
    src.write_text(svg(bg, core, side))
    subprocess.run(["rsvg-convert", str(src), "-o", str(icon / f"{name}.png")], check=True)
    src.unlink()
    from PIL import Image
    Image.open(icon / f"{name}.png").convert("RGB").save(icon / f"{name}.png")
    entry = {"filename": f"{name}.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}
    if look:
        entry["appearances"] = [{"appearance": "luminosity", "value": look}]
    images.append(entry)
info = {"author": "xcode", "version": 1}
(icon / "Contents.json").write_text(json.dumps({"images": images, "info": info}, indent=2))
(OUT / "Contents.json").write_text(json.dumps({"info": info}, indent=2))


def color(name, light, dark):
    def c(h):
        return {"color-space": "srgb", "components": {
            "red": f"0x{h[0:2]}", "green": f"0x{h[2:4]}", "blue": f"0x{h[4:6]}", "alpha": "1.000"}}
    d = OUT / f"{name}.colorset"
    d.mkdir(exist_ok=True)
    (d / "Contents.json").write_text(json.dumps({"colors": [
        {"idiom": "universal", "color": c(light)},
        {"idiom": "universal", "color": c(dark), "appearances": [{"appearance": "luminosity", "value": "dark"}]},
    ], "info": info}, indent=2))


color("AccentColor", "171717", "F2F56A")
color("LaunchBackground", "F7F7F3", "171717")
