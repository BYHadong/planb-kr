#!/usr/bin/env python3
"""Generate PlanB KR app icons across Android, iOS, Web, Windows, and brand assets.

Renders at 2048x2048 supersampled resolution using pure Pillow vector math and
Lanczos-downsamples to every target size for razor-sharp edges at 16px..1024px.

Visual concept:
  Deep Korean Expressway Signpost Cobalt-Navy (#0A2558 -> #1252BA) background
  with a subtle translucent signpost border and a bold bifurcating highway route
  fork:
    - Pure white vertical entry trunk
    - Muted translucent straight ghost stub ending at a subtle icy raindrop/block dot (Plan A)
    - Active Plan B curve sweeping smoothly upward-right from white to luminous
      Amber-Gold (#FBBF24), terminating in a sharp directional navigation arrow chevron.
"""

from __future__ import annotations

import json
import math
import shutil
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SUPERSAMPLE = 2048

# Brand palette — Korean Expressway Signpost Cobalt-Navy + Amber-Gold
BG_DARK_NAVY = (0x0A, 0x25, 0x58)   # #0A2558
BG_MID_COBALT = (0x0D, 0x3B, 0x8E)  # #0D3B8E
BG_LIGHT_BLUE = (0x12, 0x52, 0xBA)  # #1252BA
BG_GLOW_CYAN = (0x25, 0x63, 0xEB)   # #2563EB

ROUTE_WHITE = (0xFF, 0xFF, 0xFF)
ROUTE_AMBER = (0xFB, 0xBF, 0x24)       # #FBBF24
ROUTE_AMBER_LIGHT = (0xFD, 0xE6, 0x8A) # #FDE68A
GHOST_STUB = (0xDB, 0xEA, 0xFE)        # #DBEAFE
RAINDROP_ICE = (0xBA, 0xE6, 0xFD)      # #BAE6FD

COPY_TARGET = Path(
    r"C:\Users\BYC-Laptop\.gemini\antigravity\brain"
    r"\efd82dac-329c-4a82-a8ad-7c25ee913e7f\emulator_screenshots_v2"
    r"\00_app_icon_512.png"
)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def lerp_color(
    c1: tuple[int, int, int],
    c2: tuple[int, int, int],
    t: float,
) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(round(lerp(c1[0], c2[0], t))),
        int(round(lerp(c1[1], c2[1], t))),
        int(round(lerp(c1[2], c2[2], t))),
    )


def cubic_bezier(
    p0: tuple[float, float],
    p1: tuple[float, float],
    p2: tuple[float, float],
    p3: tuple[float, float],
    t: float,
) -> tuple[float, float]:
    u = 1.0 - t
    x = (
        u * u * u * p0[0]
        + 3.0 * u * u * t * p1[0]
        + 3.0 * u * t * t * p2[0]
        + t * t * t * p3[0]
    )
    y = (
        u * u * u * p0[1]
        + 3.0 * u * u * t * p1[1]
        + 3.0 * u * t * t * p2[1]
        + t * t * t * p3[1]
    )
    return (x, y)


def cubic_bezier_tangent(
    p0: tuple[float, float],
    p1: tuple[float, float],
    p2: tuple[float, float],
    p3: tuple[float, float],
    t: float,
) -> tuple[float, float]:
    u = 1.0 - t
    dx = (
        3.0 * u * u * (p1[0] - p0[0])
        + 6.0 * u * t * (p2[0] - p1[0])
        + 3.0 * t * t * (p3[0] - p2[0])
    )
    dy = (
        3.0 * u * u * (p1[1] - p0[1])
        + 6.0 * u * t * (p2[1] - p1[1])
        + 3.0 * t * t * (p3[1] - p2[1])
    )
    length = math.hypot(dx, dy) or 1.0
    return (dx / length, dy / length)


def build_background(size: int = SUPERSAMPLE, signpost_border: bool = True) -> Image.Image:
    """Create crisp Cobalt-Navy diagonal gradient background with optional signpost frame."""
    grid = 256
    buf = bytearray(grid * grid * 3)
    idx = 0
    for y in range(grid):
        ny = y / (grid - 1)
        for x in range(grid):
            nx = x / (grid - 1)
            # Diagonal from top-left deep navy to bottom-right cobalt blue
            diag = max(0.0, min(1.0, 0.56 * nx + 0.58 * ny - 0.08))
            if diag < 0.5:
                base = lerp_color(BG_DARK_NAVY, BG_MID_COBALT, diag / 0.5)
            else:
                base = lerp_color(BG_MID_COBALT, BG_LIGHT_BLUE, (diag - 0.5) / 0.5)

            # Subtle luminescence near upper-right behind the active Plan B chevron
            dist_glow = math.hypot((nx - 0.72) * 1.1, (ny - 0.28) * 1.1)
            glow = max(0.0, 1.0 - dist_glow / 0.72) ** 2 * 0.26
            r = min(255, int(round(lerp(base[0], BG_GLOW_CYAN[0], glow))))
            g = min(255, int(round(lerp(base[1], BG_GLOW_CYAN[1], glow))))
            b = min(255, int(round(lerp(base[2], BG_GLOW_CYAN[2], glow))))

            # Soft ambient depth darkening along very bottom-left corner
            dist_corner = math.hypot(nx, ny - 1.0)
            shade = max(0.0, 1.0 - dist_corner / 0.65) ** 2 * 0.18
            r = int(round(r * (1.0 - shade)))
            g = int(round(g * (1.0 - shade)))
            b = int(round(b * (1.0 - shade)))

            buf[idx] = r
            buf[idx + 1] = g
            buf[idx + 2] = b
            idx += 3

    bg = Image.frombytes("RGB", (grid, grid), bytes(buf)).resize(
        (size, size), Image.Resampling.BICUBIC
    ).convert("RGBA")

    if signpost_border:
        overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        d = ImageDraw.Draw(overlay)

        # Ultra-subtle Korean expressway signpost guide geometry
        inset = int(round(size * 0.056))
        radius = int(round(size * 0.155))
        stroke = max(4, int(round(size * 0.017)))
        d.rounded_rectangle(
            [inset, inset, size - inset, size - inset],
            radius=radius,
            outline=(255, 255, 255, 48),
            width=stroke,
        )

        # Faint diagonal lane sheen stripe in upper-left background
        stripe = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        sd = ImageDraw.Draw(stripe)
        sd.polygon(
            [
                (int(size * -0.1), int(size * 0.35)),
                (int(size * 0.42), int(size * -0.1)),
                (int(size * 0.68), int(size * -0.1)),
                (int(size * -0.1), int(size * 0.61)),
            ],
            fill=(255, 255, 255, 10),
        )
        bg = Image.alpha_composite(bg, stripe)
        bg = Image.alpha_composite(bg, overlay)

    return bg


def draw_raindrop(
    draw: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    radius: float,
    fill: tuple[int, int, int, int],
    highlight: bool = True,
) -> None:
    """Draw a crisp geometric teardrop / raindrop centered visually around (cx, cy)."""
    # Place lower circular bulb below cy and tangent apex pointing straight up
    bulb_cy = cy + radius * 0.32
    apex_y = cy - radius * 1.48
    dist = bulb_cy - apex_y  # > radius
    sin_a = radius / dist
    cos_a = math.sqrt(max(0.0, 1.0 - sin_a * sin_a))
    left_pt = (cx - radius * cos_a, bulb_cy - radius * sin_a)
    right_pt = (cx + radius * cos_a, bulb_cy - radius * sin_a)

    # Circle bulb + tangent cone
    draw.ellipse(
        [cx - radius, bulb_cy - radius, cx + radius, bulb_cy + radius],
        fill=fill,
    )
    draw.polygon([(cx, apex_y), left_pt, right_pt], fill=fill)

    if highlight:
        # Subtle crisp white specular highlight (drawn onto solid alpha via composite color blend)
        hr = radius * 0.28
        hx = cx - radius * 0.34
        hy = bulb_cy + radius * 0.04
        # Keep identical alpha so background never bleeds through!
        draw.ellipse(
            [hx - hr * 0.70, hy - hr, hx + hr * 0.70, hy + hr],
            fill=(244, 250, 255, fill[3]),
        )


def render_route_fork(
    size: int = SUPERSAMPLE,
    scale_factor: float = 0.96,
    add_shadow: bool = True,
    add_glow: bool = True,
) -> Image.Image:
    """Render the transparent RGBA PlanB KR bifurcating highway route fork mark."""
    cx0, cy0 = size * 0.5, size * 0.5

    def pt(nx: float, ny: float) -> tuple[float, float]:
        return (
            cx0 + (nx - 0.5) * size * scale_factor,
            cy0 + (ny - 0.5) * size * scale_factor,
        )

    def sc(v: float) -> float:
        return v * size * scale_factor

    # Normalized mark coordinates carefully balanced around (0.50, 0.50)
    # Safe bounding circle radius in normalized units: ~0.39 (so scale_factor=0.68 => r=0.265 < 0.305!)
    trunk_x = 0.365
    trunk_bottom_y = 0.768
    split_start_y = 0.618

    # Active Plan B cubic Bezier (starts vertically tangent to trunk, exits ~42° NE)
    p0 = (trunk_x, split_start_y)
    p1 = (trunk_x, 0.440)
    p2 = (0.505, 0.395)
    p3 = (0.638, 0.282)

    active_w = sc(0.098)
    active_r = active_w * 0.5

    ghost_w = sc(0.072)
    ghost_r = ghost_w * 0.5
    ghost_start_y = 0.540
    ghost_end_y = 0.372

    # 1. Ghost Plan A stub + icy raindrop/block indicator
    ghost_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(ghost_layer)
    gs = pt(trunk_x, ghost_start_y)
    ge = pt(trunk_x, ghost_end_y)

    # Single clean uniform-alpha translucent ghost stub (no overlapping alpha seams!)
    stub_col = (*GHOST_STUB, 92)
    gd.ellipse([gs[0] - ghost_r, gs[1] - ghost_r, gs[0] + ghost_r, gs[1] + ghost_r], fill=stub_col)
    gd.rectangle([gs[0] - ghost_r, ge[1], gs[0] + ghost_r, gs[1]], fill=stub_col)
    gd.ellipse([ge[0] - ghost_r, ge[1] - ghost_r, ge[0] + ghost_r, ge[1] + ghost_r], fill=stub_col)

    # Raindrop / blocked Plan A dot cleanly separated above stub
    drop_pt = pt(trunk_x, 0.242)
    drop_r = sc(0.049)
    draw_raindrop(gd, drop_pt[0], drop_pt[1], drop_r, (*RAINDROP_ICE, 224), highlight=True)

    # 2. Active Plan B trunk + sweeping curve + sharp directional chevron arrowhead
    route_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    rd = ImageDraw.Draw(route_layer)

    # Trunk (vertical pure white)
    steps_trunk = 120
    for i in range(steps_trunk + 1):
        u = i / steps_trunk
        ny = lerp(trunk_bottom_y, split_start_y, u)
        px, py = pt(trunk_x, ny)
        rd.ellipse(
            [px - active_r, py - active_r, px + active_r, py + active_r],
            fill=(*ROUTE_WHITE, 255),
        )

    # Sweeping curve (white -> luminous Amber-Gold #FBBF24)
    steps_curve = 320
    for i in range(steps_curve + 1):
        t = i / steps_curve
        nx, ny = cubic_bezier(p0, p1, p2, p3, t)
        px, py = pt(nx, ny)
        # Hold crisp white through the split junction, then smooth ease to Amber-Gold
        ct = max(0.0, min(1.0, (t - 0.16) / 0.56))
        ct_smooth = ct * ct * (3.0 - 2.0 * ct)
        col = lerp_color(ROUTE_WHITE, ROUTE_AMBER, ct_smooth)
        rd.ellipse(
            [px - active_r, py - active_r, px + active_r, py + active_r],
            fill=(*col, 255),
        )

    # Navigation chevron arrowhead aligned to exact curve exit tangent at t=1.0
    tx, ty = cubic_bezier_tangent(p0, p1, p2, p3, 1.0)
    # Normal vector (perpendicular)
    nx_perp, ny_perp = -ty, tx
    anchor = pt(*p3)

    # Slightly tuck base behind P3 for zero seam, bold highway arrow proportions
    tip = (anchor[0] + tx * sc(0.145), anchor[1] + ty * sc(0.145))
    wing_back = -sc(0.056)
    wing_span = sc(0.128)
    notch_forward = -sc(0.012)

    left_wing = (
        anchor[0] + tx * wing_back + nx_perp * wing_span,
        anchor[1] + ty * wing_back + ny_perp * wing_span,
    )
    right_wing = (
        anchor[0] + tx * wing_back - nx_perp * wing_span,
        anchor[1] + ty * wing_back - ny_perp * wing_span,
    )
    notch = (
        anchor[0] + tx * notch_forward,
        anchor[1] + ty * notch_forward,
    )

    rd.polygon([tip, left_wing, notch, right_wing], fill=(*ROUTE_AMBER, 255))

    # Crisp subtle top-facet sheen along upper half of arrowhead for jewel-like precision
    sheen_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    shd = ImageDraw.Draw(sheen_layer)
    # Choose whichever wing faces upward (smaller y)
    upper_wing = left_wing if left_wing[1] < right_wing[1] else right_wing
    shd.polygon([tip, upper_wing, notch], fill=(*ROUTE_AMBER_LIGHT, 82))
    route_layer = Image.alpha_composite(route_layer, sheen_layer)

    # Subtle rounded white base highlight right on bottom trunk center (expressway anchor cue)
    anchor_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ad = ImageDraw.Draw(anchor_layer)
    # Compose base mark (ghost first so active route sits cleanly in front)
    mark = Image.alpha_composite(ghost_layer, route_layer)
    mark = Image.alpha_composite(mark, anchor_layer)

    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))

    # Soft amber bloom directly behind the arrow tip
    if add_glow:
        glow_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        gld = ImageDraw.Draw(glow_layer)
        glow_r = sc(0.16)
        gx, gy = (anchor[0] + tip[0]) * 0.5, (anchor[1] + tip[1]) * 0.5
        gld.ellipse([gx - glow_r, gy - glow_r, gx + glow_r, gy + glow_r], fill=(*ROUTE_AMBER, 70))
        glow_layer = glow_layer.filter(ImageFilter.GaussianBlur(radius=sc(0.08)))
        out = Image.alpha_composite(out, glow_layer)

    # Soft deep-navy drop shadow for physical elevation off the signboard
    if add_shadow:
        shadow_alpha = mark.getchannel("A").filter(ImageFilter.GaussianBlur(radius=sc(0.026)))
        shadow_alpha = shadow_alpha.point(lambda a: int(a * 0.34))
        shadow = Image.new("RGBA", (size, size), (0x04, 0x10, 0x2B, 0))
        shadow.putalpha(shadow_alpha)
        shadow_shifted = ImageChops.offset(shadow, int(round(sc(0.008))), int(round(sc(0.022))))
        out = Image.alpha_composite(out, shadow_shifted)

    out = Image.alpha_composite(out, mark)
    return out


def apply_rounded_mask(img: Image.Image, radius_ratio: float = 0.22) -> Image.Image:
    """Apply smooth antialiased rounded-corner mask to an RGBA image."""
    w, h = img.size
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    r = int(round(min(w, h) * radius_ratio))
    d.rounded_rectangle([0, 0, w - 1, h - 1], radius=r, fill=255)
    result = img.copy()
    existing_a = result.getchannel("A")
    combined_a = ImageChops.multiply(existing_a, mask)
    result.putalpha(combined_a)
    return result


def downsample(img: Image.Image, size: int, opaque_rgb: bool = False) -> Image.Image:
    """Lanczos downsample from supersampled master to exact square target size."""
    out = img.resize((size, size), Image.Resampling.LANCZOS)
    if opaque_rgb:
        bg = Image.new("RGB", (size, size), BG_DARK_NAVY)
        if out.mode == "RGBA":
            bg.paste(out, mask=out.getchannel("A"))
        else:
            bg.paste(out)
        return bg
    return out


def save_png(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, format="PNG", optimize=True)


def verify_safe_zone(fg_img: Image.Image, safe_radius_ratio: float, label: str) -> None:
    """Verify no visible pixel lies outside safe circle for adaptive / maskable icons."""
    alpha = fg_img.getchannel("A")
    bbox = alpha.getbbox()
    if bbox is None:
        raise ValueError(f"{label}: foreground image is empty!")
    w, h = fg_img.size
    cx, cy = w * 0.5, h * 0.5
    max_r = min(w, h) * safe_radius_ratio
    # Check bounding box corners + sample opaque perimeter points
    xs = range(bbox[0], bbox[2], max(1, (bbox[2] - bbox[0]) // 80))
    ys = range(bbox[1], bbox[3], max(1, (bbox[3] - bbox[1]) // 80))
    px = alpha.load()
    farthest = 0.0
    for y in ys:
        for x in xs:
            if px[x, y] > 40:  # ignore faint shadow blur tail
                d = math.hypot(x - cx, y - cy)
                if d > farthest:
                    farthest = d
    ratio = farthest / (min(w, h))
    print(f"  [safe-zone] {label}: farthest solid pixel r={ratio:.3f} (limit {safe_radius_ratio:.3f})")
    if farthest > max_r:
        raise AssertionError(
            f"{label}: content exceeds safe circle ({ratio:.3f} > {safe_radius_ratio:.3f})"
        )


def main() -> None:
    print("Rendering 2048x2048 supersampled master icons...")
    bg_bordered = build_background(SUPERSAMPLE, signpost_border=True)
    bg_plain = build_background(SUPERSAMPLE, signpost_border=False)

    # Full-bleed master (iOS, maskable base, favicon, windows)
    mark_full = render_route_fork(SUPERSAMPLE, scale_factor=0.92, add_shadow=True, add_glow=True)
    master_full_bleed = Image.alpha_composite(bg_bordered, mark_full)

    # Rounded-square master (Android legacy, Web standard icons, brand 512)
    master_rounded = apply_rounded_mask(master_full_bleed, radius_ratio=0.22)

    # Web maskable master (W3C 80% safe circle => r <= 0.40, no outer border near edge)
    mark_maskable = render_route_fork(SUPERSAMPLE, scale_factor=0.78, add_shadow=True, add_glow=True)
    master_maskable = Image.alpha_composite(bg_plain, mark_maskable)

    # Android Adaptive Foreground (108dp canvas; inner safe circle 66dp => 61% => r <= 0.305)
    # Use clean shadow-free-outside mark at scale_factor=0.68 so even soft glow stays well inside 66%!
    mark_adaptive_fg = render_route_fork(SUPERSAMPLE, scale_factor=0.68, add_shadow=False, add_glow=False)
    verify_safe_zone(mark_adaptive_fg, safe_radius_ratio=0.305, label="Android Adaptive FG (61% safe)")
    verify_safe_zone(mark_maskable, safe_radius_ratio=0.360, label="Web Maskable (72% safe)")

    # Crisp small-size favicon/ico variant (slightly bolder scale & no faint border clutter at 16-32px)
    mark_small = render_route_fork(SUPERSAMPLE, scale_factor=1.02, add_shadow=False, add_glow=True)
    master_small = apply_rounded_mask(Image.alpha_composite(bg_plain, mark_small), radius_ratio=0.21)

    # 1. Android Legacy Mipmaps (ic_launcher.png)
    android_legacy = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, px in android_legacy.items():
        out_path = ROOT / "android" / "app" / "src" / "main" / "res" / folder / "ic_launcher.png"
        src = master_small if px <= 48 else master_rounded
        save_png(downsample(src, px), out_path)
    print(f"Generated {len(android_legacy)} Android legacy mipmap icons.")

    # 2. Android Adaptive Foreground Mipmaps (ic_launcher_foreground.png, 108dp)
    android_adaptive = {
        "mipmap-mdpi": 108,
        "mipmap-hdpi": 162,
        "mipmap-xhdpi": 216,
        "mipmap-xxhdpi": 324,
        "mipmap-xxxhdpi": 432,
    }
    for folder, px in android_adaptive.items():
        out_path = (
            ROOT / "android" / "app" / "src" / "main" / "res" / folder / "ic_launcher_foreground.png"
        )
        save_png(downsample(mark_adaptive_fg, px), out_path)
    print(f"Generated {len(android_adaptive)} Android adaptive foreground icons.")

    # 3. iOS AppIcon.appiconset (read Contents.json, strictly opaque RGB)
    appicon_dir = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    contents_path = appicon_dir / "Contents.json"
    contents = json.loads(contents_path.read_text(encoding="utf-8"))
    ios_generated: dict[str, int] = {}
    for entry in contents["images"]:
        filename = entry["filename"]
        size_str = entry["size"].split("x")[0]
        scale_str = entry["scale"].replace("x", "")
        px = int(round(float(size_str) * float(scale_str)))
        if filename not in ios_generated:
            # For tiny <=40px iOS notification icons use slightly bolder mark without border noise
            src = Image.alpha_composite(bg_plain, mark_small) if px <= 40 else master_full_bleed
            img_rgb = downsample(src, px, opaque_rgb=True)
            assert img_rgb.mode == "RGB", f"iOS icon {filename} must be RGB, got {img_rgb.mode}"
            save_png(img_rgb, appicon_dir / filename)
            ios_generated[filename] = px
    print(f"Generated {len(ios_generated)} opaque RGB iOS AppIcon PNGs.")

    # 4. Web icons & favicon
    save_png(downsample(master_small, 32), ROOT / "web" / "favicon.png")
    save_png(downsample(master_rounded, 192), ROOT / "web" / "icons" / "Icon-192.png")
    save_png(downsample(master_rounded, 512), ROOT / "web" / "icons" / "Icon-512.png")
    save_png(downsample(master_maskable, 192, opaque_rgb=True), ROOT / "web" / "icons" / "Icon-maskable-192.png")
    save_png(downsample(master_maskable, 512, opaque_rgb=True), ROOT / "web" / "icons" / "Icon-maskable-512.png")
    print("Generated 5 Web icons (favicon + standard + maskable).")

    # 5. Windows multi-size ICO (16, 32, 48, 64, 128, 256)
    ico_sizes = [16, 32, 48, 64, 128, 256]
    ico_path = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
    ico_path.parent.mkdir(parents=True, exist_ok=True)
    ico_images = [
        downsample(master_small if s <= 48 else master_rounded, s) for s in ico_sizes
    ]
    ico_images[-1].save(
        ico_path,
        format="ICO",
        sizes=[(s, s) for s in ico_sizes],
        append_images=ico_images[:-1],
    )
    print(f"Generated Windows app_icon.ico with sizes {ico_sizes}.")

    # 6. Brand showcase icon (assets/brand/app-icon-512.png + report copy)
    brand_512 = ROOT / "assets" / "brand" / "app-icon-512.png"
    save_png(downsample(master_rounded, 512), brand_512)
    COPY_TARGET.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(brand_512, COPY_TARGET)
    print(f"Generated {brand_512} and copied to {COPY_TARGET}.")


if __name__ == "__main__":
    main()
