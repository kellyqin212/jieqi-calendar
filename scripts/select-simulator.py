#!/usr/bin/env python3
"""Print the UDID of an available iPhone simulator, preferring recent devices."""

import json
import subprocess
import sys

kind = sys.argv[1] if len(sys.argv) > 1 else "phone"
groups = {
    # 6.1 英寸。名字要完全相等，避免配到 Pro / Plus。
    "phone": ["iPhone 16", "iPhone 15", "iPhone 14", "iPhone 17"],
    "se": ["iPhone SE (3rd generation)", "iPhone SE (2nd generation)", "iPhone 16e"],
    # 6.9 英寸是 1320×2868。先选 16 / 17 Pro Max，避免落到 6.7 英寸。
    "max": ["iPhone 16 Pro Max", "iPhone 17 Pro Max", "iPhone 15 Pro Max", "iPhone 14 Pro Max"],
}
preferred = groups.get(kind, groups["phone"])

raw = subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"])
data = json.loads(raw)
devices = []
for runtime, items in data.get("devices", {}).items():
    if "iOS" not in runtime:
        continue
    for device in items:
        name = device.get("name", "")
        if device.get("isAvailable") and name.startswith("iPhone"):
            devices.append((name, device["udid"], runtime))

if not devices:
    sys.stderr.write("No available iPhone simulators.\n")
    sys.exit(1)

for wanted in preferred:
    for name, udid, runtime in devices:
        if name == wanted:
            print(udid)
            sys.exit(0)

names = ", ".join(sorted({name for name, _, _ in devices}))
sys.stderr.write(f"No simulator for {kind}. Available: {names}\n")
sys.exit(1)
