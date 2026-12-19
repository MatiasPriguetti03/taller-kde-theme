#!/usr/bin/env python3
"""
Taller · Música — Lector de espectro en tiempo real para la barra.
Usa `cava` si está instalado; si todavía no está instalado, cae automáticamente
a un analizador real de 8 bandas sobre `@DEFAULT_MONITOR@` con `parec`.
Se apaga solo si pasan >6 s sin latido (cero procesos huérfanos).
"""
import fcntl
import math
import os
import shutil
import signal
import struct
import subprocess
import sys
import time

UID = os.getuid()
BASE = f"/dev/shm/taller-cava-{UID}"
LOCK_PATH = f"{BASE}.lock"
HB_PATH = f"{BASE}.hb"
OUT_PATH = f"{BASE}.txt"
TMP_PATH = f"{BASE}.tmp"
CONF_PATH = f"{BASE}.conf"
BARS = 8
HEARTBEAT_TTL = 6.5


def touch_hb():
    now = str(time.time())
    with open(HB_PATH, "w") as f:
        f.write(now)


def hb_alive():
    try:
        return (time.time() - os.path.getmtime(HB_PATH)) < HEARTBEAT_TTL
    except OSError:
        return False


def write_bars(vals):
    line = ";".join(str(max(0, min(100, int(v)))) for v in vals)
    with open(TMP_PATH, "w") as f:
        f.write(line)
    os.replace(TMP_PATH, OUT_PATH)


def run_cava():
    cava_bin = shutil.which("cava")
    if not cava_bin:
        return False

    for method in ("pipewire", "pulse"):
        conf = (
            "[general]\n"
            f"bars = {BARS}\n"
            "framerate = 24\n"
            "autosens = 1\n"
            "lower_cutoff_freq = 50\n"
            "higher_cutoff_freq = 12000\n"
            "[input]\n"
            f"method = {method}\n"
            "source = auto\n"
            "[output]\n"
            "method = raw\n"
            "raw_target = /dev/stdout\n"
            "data_format = ascii\n"
            "ascii_max_range = 100\n"
            "bar_delimiter = 59\n"
            "[smoothing]\n"
            "monstercat = 1\n"
            "waves = 0\n"
            "noise_reduction = 68\n"
        )
        with open(CONF_PATH, "w") as f:
            f.write(conf)

        proc = subprocess.Popen(
            [cava_bin, "-p", CONF_PATH],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            bufsize=1,
        )
        started = time.time()
        got_frame = False
        try:
            while proc.poll() is None:
                if not hb_alive():
                    proc.terminate()
                    return True
                line = proc.stdout.readline()
                if not line:
                    break
                parts = [p for p in line.strip().split(";") if p.isdigit()]
                if len(parts) >= BARS:
                    got_frame = True
                    write_bars([int(p) for p in parts[:BARS]])
        finally:
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=1)
                except subprocess.TimeoutExpired:
                    proc.kill()
        if got_frame or (time.time() - started) > 1.5:
            return True
    return False


def run_parec_fallback():
    parec = shutil.which("parec")
    if not parec:
        return
    rate = 16000
    n = 512
    # 8 bandas logarítmicas entre 70 Hz y 6000 Hz
    freqs = [75, 140, 260, 480, 900, 1650, 3000, 5600]
    coeffs = [2.0 * math.cos(2.0 * math.pi * f / rate) for f in freqs]
    hann = [0.5 - 0.5 * math.cos(2.0 * math.pi * i / (n - 1)) for i in range(n)]
    smooth = [0.0] * BARS
    peak = 12000.0

    proc = subprocess.Popen(
        [
            parec,
            "--raw",
            "--format=s16le",
            "--channels=1",
            f"--rate={rate}",
            "--latency-msec=40",
            "-d",
            "@DEFAULT_MONITOR@",
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
    )
    chunk_bytes = n * 2
    try:
        while proc.poll() is None:
            if not hb_alive():
                break
            raw = proc.stdout.read(chunk_bytes)
            if not raw or len(raw) < chunk_bytes:
                break
            samples = struct.unpack(f"<{n}h", raw)
            win = [samples[i] * hann[i] for i in range(n)]
            mags = []
            for c in coeffs:
                s0 = s1 = s2 = 0.0
                for x in win:
                    s0 = x + c * s1 - s2
                    s2 = s1
                    s1 = s0
                power = max(0.0, s1 * s1 + s2 * s2 - c * s1 * s2)
                mags.append(math.sqrt(power) / n)
            frame_max = max(mags) if mags else 0.0
            peak = max(350.0, peak * 0.96, frame_max * 1.15)
            out = []
            for i, m in enumerate(mags):
                # ligera compensación de agudos
                boost = 1.0 + i * 0.22
                v = min(100.0, (m * boost / peak) * 115.0)
                smooth[i] = smooth[i] * 0.45 + v * 0.55
                out.append(smooth[i])
            write_bars(out)
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=1)
            except subprocess.TimeoutExpired:
                proc.kill()


def daemon():
    lock_fd = open(LOCK_PATH, "w")
    try:
        fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return
    lock_fd.write(str(os.getpid()))
    lock_fd.flush()

    def _stop(_sig, _frm):
        write_bars([0] * BARS)
        sys.exit(0)

    signal.signal(signal.SIGTERM, _stop)
    signal.signal(signal.SIGINT, _stop)

    try:
        if not run_cava():
            run_parec_fallback()
    finally:
        write_bars([0] * BARS)


def pulse():
    touch_hb()
    if not os.path.exists(OUT_PATH):
        write_bars([0] * BARS)
    # Si ya hay un daemon activo con lock, solo devolvemos la ruta
    need_start = True
    try:
        with open(LOCK_PATH, "a+") as f:
            try:
                fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
                fcntl.flock(f, fcntl.LOCK_UN)
            except OSError:
                need_start = False
    except OSError:
        need_start = True

    if need_start:
        subprocess.Popen(
            [sys.executable, os.path.abspath(__file__), "daemon"],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    backend = "cava" if shutil.which("cava") else "parec"
    print(f"{OUT_PATH}|{backend}")


def stop():
    try:
        os.remove(HB_PATH)
    except OSError:
        pass
    write_bars([0] * BARS)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "pulse"
    if cmd == "daemon":
        daemon()
    elif cmd == "stop":
        stop()
    else:
        pulse()
