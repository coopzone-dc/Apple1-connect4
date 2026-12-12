#!/usr/bin/env python3
"""Convert a flat Apple-1 RAM image into WozMon hex input."""
import pathlib
import sys

source, destination = map(pathlib.Path, sys.argv[1:3])
origin = int(sys.argv[3], 0) if len(sys.argv) > 3 else 0x1000
data = source.read_bytes()
lines = []
for offset in range(0, len(data), 16):
    address = origin + offset
    values = " ".join(f"{byte:02X}" for byte in data[offset:offset + 16])
    lines.append(f"{address:04X}: {values}")
lines.append(f"{origin:04X}R")
destination.write_text("\r".join(lines) + "\r")
