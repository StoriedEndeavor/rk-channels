import os
import struct
import zlib
import zipfile

# 5x7 bitmap font for crisp text rendering on Roku icons & posters
FONT_5X7 = {
    "M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
    "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "V": ["10001", "10001", "10001", "10001", "01010", "01010", "00100"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
    "I": ["01110", "00100", "00100", "00100", "00100", "00100", "01110"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
    "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
    " ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
}


def draw_rect(canvas, width, height, x0, y0, x1, y1, rgb):
    r, g, b = rgb
    for y in range(max(0, y0), min(height, y1)):
        row = canvas[y]
        for x in range(max(0, x0), min(width, x1)):
            idx = 1 + x * 3
            row[idx] = r
            row[idx + 1] = g
            row[idx + 2] = b


def draw_text(canvas, width, height, text, start_x, start_y, scale, rgb):
    cursor_x = start_x
    for ch in text.upper():
        glyph = FONT_5X7.get(ch, FONT_5X7[" "])
        for gy, row_bits in enumerate(glyph):
            for gx, bit in enumerate(row_bits):
                if bit == "1":
                    draw_rect(
                        canvas,
                        width,
                        height,
                        cursor_x + gx * scale,
                        start_y + gy * scale,
                        cursor_x + (gx + 1) * scale,
                        start_y + (gy + 1) * scale,
                        rgb,
                    )
        cursor_x += 6 * scale


def save_png(filename, width, height, canvas):
    raw_data = b"".join(bytes(r) for r in canvas)

    def make_chunk(chunk_type, data):
        chunk = struct.pack(">I", len(data)) + chunk_type + data
        crc = zlib.crc32(chunk_type + data) & 0xFFFFFFFF
        return chunk + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    idat = zlib.compress(raw_data, 9)

    png_bytes = (
        b"\x89PNG\r\n\x1a\n"
        + make_chunk(b"IHDR", ihdr)
        + make_chunk(b"IDAT", idat)
        + make_chunk(b"IEND", b"")
    )

    os.makedirs(os.path.dirname(filename), exist_ok=True)
    with open(filename, "wb") as f:
        f.write(png_bytes)


def create_branded_png(filename, width, height, bg_rgb, accent_rgb, label_text="MYTV", sub_text=""):
    """Generates a sharp 24-bit PNG with a TV screen graphic and crisp pixel-font typography."""
    r_bg, g_bg, b_bg = bg_rgb
    canvas = []
    for y in range(height):
        row = bytearray([0])
        # Subtle vertical gradient
        factor = 0.85 + 0.3 * (1.0 - y / max(1, height))
        r = min(255, int(r_bg * factor))
        g = min(255, int(g_bg * factor))
        b = min(255, int(b_bg * factor))
        for _ in range(width):
            row.extend((r, g, b))
        canvas.append(row)

    # Top and bottom accent bars + border
    bar_h = max(6, height // 14)
    border = max(3, width // 80)
    draw_rect(canvas, width, height, 0, 0, width, bar_h, accent_rgb)
    draw_rect(canvas, width, height, 0, height - bar_h, width, height, accent_rgb)
    draw_rect(canvas, width, height, 0, 0, border, height, accent_rgb)
    draw_rect(canvas, width, height, width - border, 0, width, height, accent_rgb)

    # Draw TV monitor frame in the center-top area
    tv_w = int(width * 0.62)
    tv_h = int(height * 0.56)
    tv_x = (width - tv_w) // 2
    tv_y = (height - tv_h) // 2 - int(height * 0.04)

    # Outer TV bezel
    draw_rect(canvas, width, height, tv_x, tv_y, tv_x + tv_w, tv_y + tv_h, accent_rgb)
    bezel = max(3, width // 70)
    draw_rect(
        canvas,
        width,
        height,
        tv_x + bezel,
        tv_y + bezel,
        tv_x + tv_w - bezel,
        tv_y + tv_h - bezel,
        (15, 23, 42),
    )

    # TV Stand base
    stand_w = tv_w // 3
    stand_h = max(3, height // 35)
    neck_w = max(6, tv_w // 12)
    draw_rect(
        canvas,
        width,
        height,
        (width - neck_w) // 2,
        tv_y + tv_h,
        (width + neck_w) // 2,
        tv_y + tv_h + stand_h * 2,
        accent_rgb,
    )
    draw_rect(
        canvas,
        width,
        height,
        (width - stand_w) // 2,
        tv_y + tv_h + stand_h * 2,
        (width + stand_w) // 2,
        tv_y + tv_h + stand_h * 3,
        accent_rgb,
    )

    # Live red recording dot in top-left of TV screen
    dot_s = max(4, width // 45)
    draw_rect(
        canvas,
        width,
        height,
        tv_x + bezel * 2 + 4,
        tv_y + bezel * 2 + 4,
        tv_x + bezel * 2 + 4 + dot_s,
        tv_y + bezel * 2 + 4 + dot_s,
        (239, 68, 68),
    )

    # Center text inside TV screen
    if label_text:
        char_count = len(label_text)
        max_text_w = tv_w - bezel * 4
        scale = max(1, min(tv_h // 11, max_text_w // max(1, char_count * 6)))
        text_w = char_count * 6 * scale - scale
        text_h = 7 * scale
        tx = tv_x + (tv_w - text_w) // 2
        ty = tv_y + (tv_h - text_h) // 2 - (scale if sub_text else 0)
        # Drop shadow
        draw_text(canvas, width, height, label_text, tx + max(1, scale // 3), ty + max(1, scale // 3), scale, (0, 0, 0))
        draw_text(canvas, width, height, label_text, tx, ty, scale, (255, 255, 255))

        if sub_text:
            sub_scale = max(1, scale // 2)
            sub_w = len(sub_text) * 6 * sub_scale - sub_scale
            sx = tv_x + (tv_w - sub_w) // 2
            sy = ty + text_h + sub_scale * 2
            draw_text(canvas, width, height, sub_text, sx, sy, sub_scale, accent_rgb)

    save_png(filename, width, height, canvas)


def build_assets_and_zip(root_dir):
    images_dir = os.path.join(root_dir, "images")
    os.makedirs(images_dir, exist_ok=True)

    # MyTvPro App Icons (Exact Roku Developer Portal dimensions), Splash Screens, and Section Posters
    assets = [
        ("icon_focus_hd.png", 290, 218, (15, 23, 42), (56, 189, 248), "MYTVPRO", "LIVE"),
        ("icon_focus_sd.png", 214, 144, (15, 23, 42), (56, 189, 248), "MYTVPRO", "LIVE"),
        ("icon_side_hd.png", 108, 69, (15, 23, 42), (56, 189, 248), "MYTVPRO", ""),
        ("icon_side_sd.png", 80, 46, (15, 23, 42), (56, 189, 248), "MYTVPRO", ""),
        ("splash_fhd.png", 1920, 1080, (15, 23, 42), (56, 189, 248), "MYTVPRO", "LIVE"),
        ("splash_hd.png", 1280, 720, (15, 23, 42), (56, 189, 248), "MYTVPRO", "LIVE"),
        ("splash_sd.png", 720, 480, (15, 23, 42), (56, 189, 248), "MYTVPRO", "LIVE"),
        ("channel_nntv.png", 320, 180, (6, 78, 59), (52, 211, 153), "NNTV", "LIVE"),
        ("channel_volga.png", 320, 180, (12, 74, 110), (56, 189, 248), "VOLGA", "TV"),
        ("channel_volga24.png", 320, 180, (30, 58, 138), (96, 165, 250), "VOLGA", "24"),
        ("channel_nn24.png", 320, 180, (127, 29, 29), (248, 113, 113), "NN 24", "LIVE"),
        ("webcam_novinki.png", 320, 180, (15, 118, 110), (45, 212, 191), "CAMS", "NN"),
        ("webcam_dodo.png", 320, 180, (154, 52, 18), (251, 146, 60), "CAMS", "LIVE"),
        ("webcam_city.png", 320, 180, (88, 28, 135), (192, 132, 252), "CITY", "CAMS"),
        ("webcam_us.png", 320, 180, (146, 64, 14), (251, 191, 36), "USA", "CAMS"),
        ("channel_nl.png", 320, 180, (194, 65, 12), (251, 146, 60), "NL TV", "LIVE"),
        ("channel_fr.png", 320, 180, (30, 58, 138), (96, 165, 250), "FR TV", "LIVE"),
    ]

    for name, w, h, bg, ac, lbl, sub in assets:
        path = os.path.join(images_dir, name)
        create_branded_png(path, w, h, bg, ac, lbl, sub)
        print(f"Generated {path} ({w}x{h}) [{lbl}]")

    # Build the Roku installable zip archive
    zip_path = os.path.join(root_dir, "MyTvPro_Roku.zip")
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as zf:
        zf.write(os.path.join(root_dir, "manifest"), "manifest")
        if os.path.exists(os.path.join(root_dir, "feeds_config.json")):
            zf.write(os.path.join(root_dir, "feeds_config.json"), "feeds_config.json")
        for folder in ["source", "components", "images"]:
            folder_path = os.path.join(root_dir, folder)
            for dirpath, _, filenames in os.walk(folder_path):
                for f in filenames:
                    full_path = os.path.join(dirpath, f)
                    rel_path = os.path.relpath(full_path, root_dir).replace("\\", "/")
                    zf.write(full_path, rel_path)
    print(f"Created Roku package: {zip_path}")


if __name__ == "__main__":
    build_assets_and_zip(os.path.dirname(os.path.abspath(__file__)))
