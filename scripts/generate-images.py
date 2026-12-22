#!/usr/bin/env python3
"""Sintetik test PNG rasmlarini yaratadi (faqat standart kutubxona).
Ishlatish: python scripts/generate-images.py test-data/images
"""
import os
import struct
import sys
import zlib


def png(path, w, h, pixel):
    raw = b"".join(
        b"\x00" + b"".join(bytes(pixel(x, y)) for x in range(w)) for y in range(h)
    )

    def chunk(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

    data = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )
    with open(path, "wb") as f:
        f.write(data)


out = sys.argv[1] if len(sys.argv) > 1 else "test-data/images"
os.makedirs(out, exist_ok=True)
png(os.path.join(out, "gradient.png"), 128, 128, lambda x, y: (x * 2, y * 2, 128))
png(
    os.path.join(out, "checker.png"),
    96,
    96,
    lambda x, y: (255, 255, 255) if (x // 12 + y // 12) % 2 else (20, 20, 20),
)
png(
    os.path.join(out, "stripes.png"),
    160,
    80,
    lambda x, y: ((x * 3) % 256, 80, (y * 5) % 256),
)
