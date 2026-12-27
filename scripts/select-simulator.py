#!/usr/bin/env python3
"""Print the UDID of an available simulator, preferring recent devices."""

import json
import subprocess
import sys

kind = sys.argv[1] if len(sys.argv) > 1 else "phone"
groups = {
    # 6.1 英寸。名字要完全相等，避免配到 Pro / Plus。
    "phone": ["iPhone 16", "iPhone 15", "iPhone 14", "iPhone 17"],
    "se": ["iPhone SE (3rd generation)", "iPhone SE (2nd generation)", "iPhone 16e"],
    "max": ["iPhone 16 Pro Max", "iPhone 15 Pro Max", "iPhone 14 Pro Max", "iPhone 17 Pro Max"],
    "ipad": [
        "iPad Pro 13-inch (M4)",
        "iPad Pro 11-inch (M4)",
        "iPad Air 13-inch (M2)",
        "iPad Air 11-inch (M2)",
        "iPad (10th generation)",
        "iPad Pro (12.9-inch) (6th generation)",
    ],
}
preferred = groups.get(kind, groups["phone"])
prefix = "iPad" if kind == "ipad" else "iPhone"

raw = subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"])
data = json.loads(raw)
devices = []
for runtime, items in data.get("devices", {}).items():
    if "iOS" not in runtime:
        continue
    for device in items:
        name = device.get("name", "")
        if device.get("isAvailable") and name.startswith(prefix):
            devices.append((name, device["udid"], runtime))

if not devices:
    sys.stderr.write(f"No available {prefix} simulators.\n")
    sys.exit(1)

for wanted in preferred:
    for name, udid, runtime in devices:
        if name == wanted:
            print(udid)
            sys.exit(0)

if kind == "ipad" and devices:
    print(devices[0][1])
    sys.exit(0)

names = ", ".join(sorted({name for name, _, _ in devices}))
sys.stderr.write(f"No simulator for {kind}. Available: {names}\n")
sys.exit(1)
