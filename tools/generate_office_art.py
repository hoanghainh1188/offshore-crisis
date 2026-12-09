"""Generate CC0 top-down pixel-art PNG assets for Offshore Crisis in game/assets/art/.

Pure Python (stdlib only: struct + zlib) so it runs anywhere with zero dependencies.
All generated sprites are dedicated to the public domain (CC0 1.0).
"""

import pathlib
import struct
import zlib

OUT_DIR = pathlib.Path(__file__).resolve().parent.parent / "game" / "assets" / "art"


def write_png(path: pathlib.Path, width: int, height: int, pixels: list[list[tuple[int, int, int, int]]]) -> None:
    raw = bytearray()
    for y in range(height):
        raw.append(0)  # filter type 0
        for x in range(width):
            r, g, b, a = pixels[y][x]
            raw.extend((r, g, b, a))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), level=9)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    path.write_bytes(png)


def blank(w: int, h: int, color: tuple[int, int, int, int] = (0, 0, 0, 0)) -> list[list[tuple[int, int, int, int]]]:
    return [[color for _ in range(w)] for _ in range(h)]


def fill_rect(px: list[list[tuple[int, int, int, int]]], x0: int, y0: int, w: int, h: int,
              color: tuple[int, int, int, int]) -> None:
    max_y, max_x = len(px), len(px[0])
    for y in range(max(0, y0), min(max_y, y0 + h)):
        for x in range(max(0, x0), min(max_x, x0 + w)):
            px[y][x] = color


def border_rect(px: list[list[tuple[int, int, int, int]]], x0: int, y0: int, w: int, h: int,
                color: tuple[int, int, int, int]) -> None:
    fill_rect(px, x0, y0, w, 1, color)
    fill_rect(px, x0, y0 + h - 1, w, 1, color)
    fill_rect(px, x0, y0, 1, h, color)
    fill_rect(px, x0 + w - 1, y0, 1, h, color)


def make_floor() -> None:
    # 32x32 warm tiled office carpet/wood-tile pattern
    base = (224, 216, 198, 255)
    alt = (218, 210, 191, 255)
    seam = (204, 195, 176, 255)
    px = blank(32, 32, base)
    fill_rect(px, 0, 0, 16, 16, alt)
    fill_rect(px, 16, 16, 16, 16, alt)
    fill_rect(px, 0, 15, 32, 1, seam)
    fill_rect(px, 0, 31, 32, 1, seam)
    fill_rect(px, 15, 0, 1, 32, seam)
    fill_rect(px, 31, 0, 1, 32, seam)
    write_png(OUT_DIR / "floor.png", 32, 32, px)


def make_walls() -> None:
    wall = (74, 80, 94, 255)
    top_hi = (96, 104, 120, 255)
    trim = (48, 52, 64, 255)
    seam = (62, 68, 80, 255)

    wh = blank(640, 16, wall)
    fill_rect(wh, 0, 0, 640, 3, top_hi)
    fill_rect(wh, 0, 13, 640, 3, trim)
    for x in range(0, 640, 32):
        fill_rect(wh, x, 3, 1, 10, seam)
    write_png(OUT_DIR / "wall_h.png", 640, 16, wh)

    wv = blank(16, 360, wall)
    fill_rect(wv, 0, 0, 3, 360, top_hi)
    fill_rect(wv, 13, 0, 3, 360, trim)
    for y in range(0, 360, 32):
        fill_rect(wv, 3, y, 10, 1, seam)
    write_png(OUT_DIR / "wall_v.png", 16, 360, wv)


def make_entrance_door() -> None:
    px = blank(48, 8, (0, 0, 0, 0))
    fill_rect(px, 0, 0, 48, 8, (112, 82, 52, 255))
    fill_rect(px, 2, 1, 44, 6, (176, 136, 82, 255))
    fill_rect(px, 10, 2, 28, 4, (152, 114, 68, 255))
    write_png(OUT_DIR / "entrance_door.png", 48, 8, px)


def make_desk_base(w: int, h: int, top: tuple[int, int, int, int],
                   edge: tuple[int, int, int, int], outline: tuple[int, int, int, int]) -> list[list[tuple[int, int, int, int]]]:
    px = blank(w, h, top)
    border_rect(px, 0, 0, w, h, outline)
    fill_rect(px, 1, 1, w - 2, 2, (min(255, top[0] + 18), min(255, top[1] + 15), min(255, top[2] + 12), 255))
    fill_rect(px, 1, h - 3, w - 2, 2, edge)
    return px


def draw_monitor(px: list[list[tuple[int, int, int, int]]], x: int, y: int) -> None:
    fill_rect(px, x, y, 14, 6, (38, 44, 56, 255))
    fill_rect(px, x + 1, y + 1, 12, 4, (110, 175, 205, 255))
    fill_rect(px, x + 5, y + 6, 4, 2, (58, 64, 76, 255))
    # keyboard
    fill_rect(px, x + 2, y + 9, 10, 4, (220, 222, 226, 255))
    fill_rect(px, x + 3, y + 10, 8, 2, (165, 170, 180, 255))


def make_furniture() -> None:
    wood = (164, 122, 84, 255)
    wood_edge = (122, 88, 58, 255)
    outline = (68, 48, 32, 255)

    # DevDesks (140x24)
    dev = make_desk_base(140, 24, wood, wood_edge, outline)
    draw_monitor(dev, 18, 4)
    draw_monitor(dev, 62, 4)
    draw_monitor(dev, 104, 4)
    # coffee mug
    fill_rect(dev, 44, 12, 4, 4, (236, 236, 232, 255))
    fill_rect(dev, 45, 13, 2, 2, (92, 56, 36, 255))
    write_png(OUT_DIR / "dev_desks.png", 140, 24, dev)

    # QaDesk (100x24)
    qa = make_desk_base(100, 24, wood, wood_edge, outline)
    draw_monitor(qa, 16, 4)
    draw_monitor(qa, 44, 4)
    # QA checklist pad
    fill_rect(qa, 72, 6, 12, 11, (242, 240, 230, 255))
    fill_rect(qa, 74, 8, 8, 1, (80, 150, 100, 255))
    fill_rect(qa, 74, 11, 8, 1, (140, 145, 155, 255))
    fill_rect(qa, 74, 14, 6, 1, (140, 145, 155, 255))
    write_png(OUT_DIR / "qa_desk.png", 100, 24, qa)

    # CenterTable (96x32)
    tbl = make_desk_base(96, 32, (176, 134, 92, 255), (130, 96, 64, 255), outline)
    # papers and sticky notes
    fill_rect(tbl, 18, 8, 16, 12, (245, 242, 234, 255))
    fill_rect(tbl, 20, 11, 10, 1, (150, 155, 165, 255))
    fill_rect(tbl, 20, 14, 12, 1, (150, 155, 165, 255))
    fill_rect(tbl, 54, 10, 7, 7, (248, 224, 120, 255))
    fill_rect(tbl, 64, 14, 7, 7, (170, 222, 242, 255))
    write_png(OUT_DIR / "center_table.png", 96, 32, tbl)

    # CoffeeCounter (88x24)
    cof = make_desk_base(88, 24, (132, 96, 72, 255), (96, 68, 50, 255), (56, 38, 28, 255))
    # espresso machine
    fill_rect(cof, 12, 4, 18, 14, (64, 70, 82, 255))
    fill_rect(cof, 14, 6, 14, 5, (190, 198, 210, 255))
    fill_rect(cof, 17, 13, 4, 4, (238, 238, 234, 255))
    # sink
    fill_rect(cof, 54, 5, 20, 12, (186, 194, 204, 255))
    fill_rect(cof, 56, 7, 16, 8, (140, 152, 166, 255))
    write_png(OUT_DIR / "coffee_counter.png", 88, 24, cof)

    # ComtorDesk (88x24)
    com = make_desk_base(88, 24, wood, wood_edge, outline)
    draw_monitor(com, 18, 4)
    # glossary binder + tea cup
    fill_rect(com, 48, 6, 11, 12, (82, 124, 168, 255))
    fill_rect(com, 50, 8, 7, 2, (235, 232, 220, 255))
    fill_rect(com, 68, 9, 5, 5, (236, 236, 228, 255))
    fill_rect(com, 69, 10, 3, 3, (124, 168, 96, 255))
    write_png(OUT_DIR / "comtor_desk.png", 88, 24, com)


def make_character(filename: str, hair: tuple[int, int, int, int],
                   shirt: tuple[int, int, int, int], accent: tuple[int, int, int, int],
                   height: int = 16) -> None:
    # 12x15 (player) or 12x16 (NPC) top-down pixel-art character with 1px dark outline
    px = blank(12, height, (0, 0, 0, 0))
    ink = (34, 34, 44, 255)
    skin = (240, 204, 172, 255)
    pants = (56, 62, 78, 255)
    # head outline + hair + face
    fill_rect(px, 2, 0, 8, 6, ink)
    fill_rect(px, 3, 1, 6, 3, hair)
    fill_rect(px, 3, 4, 6, 2, skin)
    px[4][4] = ink
    px[4][7] = ink
    # torso / shirt
    fill_rect(px, 1, 6, 10, 6, ink)
    fill_rect(px, 2, 7, 8, 4, shirt)
    fill_rect(px, 5, 7, 2, 3, accent)
    # legs
    leg_h = height - 12
    fill_rect(px, 2, 12, 8, leg_h, ink)
    fill_rect(px, 3, 12, 2, max(1, leg_h - 1), pants)
    fill_rect(px, 7, 12, 2, max(1, leg_h - 1), pants)
    write_png(OUT_DIR / filename, 12, height, px)


def make_objects() -> None:
    ink = (42, 44, 54, 255)

    # DocumentShelf (16x40)
    shelf = blank(16, 40, (128, 96, 68, 255))
    border_rect(shelf, 0, 0, 16, 40, (66, 46, 30, 255))
    for y in (9, 19, 29):
        fill_rect(shelf, 1, y, 14, 2, (82, 58, 38, 255))
    colors = [(196, 82, 72, 255), (78, 136, 188, 255), (218, 180, 74, 255), (96, 164, 112, 255)]
    for row, y in enumerate((2, 12, 22, 32)):
        for i in range(4):
            fill_rect(shelf, 2 + i * 3, y, 2, 6, colors[(row + i) % len(colors)])
    write_png(OUT_DIR / "document_shelf.png", 16, 40, shelf)

    # PcTerminal (16x16)
    pc = blank(16, 16, (0, 0, 0, 0))
    fill_rect(pc, 1, 1, 14, 14, (78, 86, 102, 255))
    border_rect(pc, 1, 1, 14, 14, ink)
    fill_rect(pc, 3, 2, 10, 7, (36, 42, 52, 255))
    fill_rect(pc, 4, 3, 8, 5, (92, 204, 186, 255))
    fill_rect(pc, 3, 11, 10, 3, (216, 220, 228, 255))
    write_png(OUT_DIR / "pc_terminal.png", 16, 16, pc)

    # MeetingScreen (8x64)
    scr = blank(8, 64, (40, 46, 58, 255))
    border_rect(scr, 0, 0, 8, 64, (24, 28, 36, 255))
    fill_rect(scr, 2, 4, 4, 56, (108, 190, 214, 255))
    fill_rect(scr, 3, 10, 2, 16, (168, 228, 242, 255))
    write_png(OUT_DIR / "meeting_screen.png", 8, 64, scr)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    make_floor()
    make_walls()
    make_entrance_door()
    make_furniture()
    make_character("player.png", (42, 44, 58, 255), (62, 122, 212, 255), (218, 232, 248, 255), 15)
    make_character("npc_linh.png", (44, 34, 36, 255), (206, 98, 68, 255), (242, 226, 210, 255))
    make_character("npc_trang.png", (46, 38, 54, 255), (178, 82, 148, 255), (240, 222, 234, 255))
    make_character("npc_minh.png", (52, 48, 44, 255), (72, 162, 182, 255), (226, 242, 246, 255))
    make_character("npc_hana.png", (92, 62, 42, 255), (202, 152, 78, 255), (246, 238, 216, 255))
    make_objects()
    print(f"generated {len(list(OUT_DIR.glob('*.png')))} PNGs in {OUT_DIR}")


if __name__ == "__main__":
    main()
