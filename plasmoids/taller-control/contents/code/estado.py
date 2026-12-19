#!/usr/bin/env python3
"""
Taller · Centro de control — Helper liviano para Red/VPN, Teclado y Brillo.
"""
import json
import os
import re
import subprocess
import sys
from pathlib import Path

SHORTCUTS_PATH = Path.home() / ".config/taller-control/shortcuts.json"
DEFAULT_SHORTCUTS = [
    {"label": "Captura", "icon": "spectacle", "command": "spectacle -r"},
    {"label": "Terminal", "icon": "utilities-terminal", "command": "konsole"},
    {"label": "Archivos", "icon": "system-file-manager", "command": "dolphin"},
    {"label": "Monitor", "icon": "utilities-system-monitor", "command": "plasma-systemmonitor"},
]


def run(cmd, timeout=3):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return r.stdout.strip()
    except Exception:
        return ""


def get_network():
    wifi_radio = run(["nmcli", "radio", "wifi"]).lower() == "enabled"
    active_raw = run(["nmcli", "-t", "-f", "NAME,TYPE,DEVICE,STATE", "connection", "show", "--active"])
    all_raw = run(["nmcli", "-t", "-f", "NAME,TYPE,DEVICE", "connection", "show"])

    wifi_ssid = ""
    eth_name = ""
    active_vpns = set()

    for line in active_raw.splitlines():
        parts = line.split(":")
        if len(parts) < 4:
            continue
        name, ctype = parts[0], parts[1]
        if ctype == "802-11-wireless" and not wifi_ssid:
            wifi_ssid = name
        elif ctype == "802-3-ethernet" and not eth_name:
            eth_name = name
        elif ctype in ("vpn", "wireguard"):
            active_vpns.add(name)

    vpns = []
    seen = set()
    for line in all_raw.splitlines():
        parts = line.split(":")
        if len(parts) < 2:
            continue
        name, ctype = parts[0], parts[1]
        if ctype in ("vpn", "wireguard") and name not in seen:
            seen.add(name)
            vpns.append({"name": name, "active": name in active_vpns})

    return {
        "wifiEnabled": wifi_radio,
        "wifiSsid": wifi_ssid,
        "ethConnected": bool(eth_name),
        "ethName": eth_name,
        "vpnActive": len(active_vpns) > 0,
        "vpnName": next(iter(active_vpns), ""),
        "vpns": vpns,
    }


def short_layout(code, short_name):
    c = (code or "").lower()
    if c in ("latam", "es"):
        return "ES"
    if c == "us":
        return "US"
    if short_name:
        return short_name.upper()[:3]
    return c.upper()[:2] or "KB"


def get_keyboard():
    raw = run(["qdbus6", "--literal", "org.kde.keyboard", "/Layouts", "getLayoutsList"])
    cur_raw = run(["qdbus6", "org.kde.keyboard", "/Layouts", "getLayout"])
    cur = int(cur_raw) if cur_raw.isdigit() else 0

    layouts = []
    for m in re.finditer(r'\(sss\)\s*"([^"]*)",\s*"([^"]*)",\s*"([^"]*)"', raw):
        code, short_n, full_n = m.group(1), m.group(2), m.group(3)
        layouts.append({
            "code": code,
            "short": short_layout(code, short_n),
            "name": full_n or code.upper(),
        })

    current_short = layouts[cur]["short"] if 0 <= cur < len(layouts) else "US"
    return {
        "index": cur,
        "current": current_short,
        "layouts": layouts,
    }


def get_brightness():
    cur_s = run([
        "qdbus6",
        "org.kde.Solid.PowerManagement",
        "/org/kde/Solid/PowerManagement/Actions/BrightnessControl",
        "brightness",
    ])
    max_s = run([
        "qdbus6",
        "org.kde.Solid.PowerManagement",
        "/org/kde/Solid/PowerManagement/Actions/BrightnessControl",
        "brightnessMax",
    ])
    if cur_s.isdigit() and max_s.isdigit() and int(max_s) > 0:
        cur_v, max_v = int(cur_s), int(max_s)
        return {"available": True, "value": cur_v, "max": max_v, "percent": round(cur_v * 100 / max_v)}
    return {"available": False, "value": 0, "max": 100, "percent": 0}


def get_shortcuts():
    try:
        if not SHORTCUTS_PATH.is_file():
            SHORTCUTS_PATH.parent.mkdir(parents=True, exist_ok=True)
            SHORTCUTS_PATH.write_text(
                json.dumps(DEFAULT_SHORTCUTS, indent=2, ensure_ascii=False) + "\n",
                encoding="utf-8",
            )
        data = json.loads(SHORTCUTS_PATH.read_text(encoding="utf-8"))
        if isinstance(data, list):
            clean = []
            for item in data:
                if isinstance(item, dict) and item.get("label") and item.get("command"):
                    clean.append({
                        "label": str(item["label"]),
                        "icon": str(item.get("icon") or "system-run"),
                        "command": str(item["command"]),
                    })
            return clean
    except Exception:
        pass
    return DEFAULT_SHORTCUTS


def main():
    action = sys.argv[1] if len(sys.argv) > 1 else "status"

    if action == "toggle-wifi":
        cur = run(["nmcli", "radio", "wifi"]).lower() == "enabled"
        run(["nmcli", "radio", "wifi", "off" if cur else "on"], timeout=5)
    elif action == "toggle-vpn" and len(sys.argv) > 3:
        name = sys.argv[2]
        active = sys.argv[3] == "1"
        run(["nmcli", "connection", "down" if active else "up", name], timeout=8)
    elif action == "next-layout":
        run(["qdbus6", "org.kde.keyboard", "/Layouts", "switchToNextLayout"])
    elif action == "set-layout" and len(sys.argv) > 2 and sys.argv[2].isdigit():
        run(["qdbus6", "org.kde.keyboard", "/Layouts", "setLayout", sys.argv[2]])
    elif action == "set-brightness" and len(sys.argv) > 2:
        try:
            val = int(float(sys.argv[2]))
            run([
                "qdbus6",
                "org.kde.Solid.PowerManagement",
                "/org/kde/Solid/PowerManagement/Actions/BrightnessControl",
                "setBrightnessSilent",
                str(val),
            ])
        except Exception:
            pass
    elif action == "status":
        pass

    print(json.dumps({
        "net": get_network(),
        "kb": get_keyboard(),
        "bright": get_brightness(),
        "shortcuts": get_shortcuts(),
    }))


if __name__ == "__main__":
    main()
