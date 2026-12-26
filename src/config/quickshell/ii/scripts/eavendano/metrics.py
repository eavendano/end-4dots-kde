"""Local, read-only metrics for the II sidebar. One JSON record per sample."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import time


def read(path):
    try:
        return Path(path).read_text(errors="replace").strip()
    except OSError:
        return ""


def temperatures():
    cpu, drive = [], []
    for hw in Path("/sys/class/hwmon").glob("hwmon*"):
        name = read(hw / "name")
        if name not in ("coretemp", "k10temp", "zenpower", "nvme"):
            continue
        if name == "nvme" and "nvme0" not in hw.resolve().parts:
            continue
        for f in hw.glob("temp*_input"):
            label = read(f.with_name(f.name.replace("_input", "_label")))
            raw = read(f)
            if not raw.isdigit() or int(raw) > 150000:
                continue
            temp = int(raw) / 1000
            if name == "nvme":
                if label == "Composite" or f.name == "temp1_input":
                    drive.append(temp)
            elif label.startswith("Package") or label in ("Tdie", "Tctl") or not label:
                cpu.append(temp)
    return max(cpu, default=None), max(drive, default=None)


def top():
    rows = []
    for p in Path("/proc").glob("[0-9]*/status"):
        info = read(p)
        rss = re.search(r"^VmRSS:\s+(\d+)", info, re.M)
        name = re.search(r"^Name:\s+(.+)", info, re.M)
        if rss and name:
            rows.append((int(rss[1]), name[1], p.parent.name))
    return sorted(rows, reverse=True)[:5]


def gpu():
    try:
        output = subprocess.check_output([
            "nvidia-smi", "-i", "0",
            "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,power.draw",
            "--format=csv,noheader,nounits"], text=True, timeout=2,
            stderr=subprocess.DEVNULL)
    except (OSError, subprocess.SubprocessError):
        return []
    fields = output.strip().split(",")
    if len(fields) != 5:
        return []
    return [float(x) if re.fullmatch(r"\d+(\.\d+)?", x.strip()) else None for x in fields]


def counters():
    data = {}
    for line in read("/proc/net/dev").splitlines():
        dev, _, rest = line.partition(":")
        fields = rest.split()
        dev = dev.strip()
        if len(fields) >= 16 and Path("/sys/class/net", dev, "device").exists():
            data[dev] = (int(fields[0]), int(fields[8]))
    disk = read("/sys/block/nvme0n1/stat").split()
    if len(disk) >= 7:
        data["@disk"] = (int(disk[2])*512, int(disk[6])*512)
    return data


def rates(old, new, elapsed, disk):
    keys = [k for k in new if k in old and (k == "@disk") == disk]
    if not keys or elapsed <= 0:
        return []
    return [sum(max(0, new[k][i]-old[k][i]) for k in keys)/elapsed for i in (0, 1)]


def main():
    old, previous = {}, time.monotonic()
    row = {}
    tick = 0
    while True:
        now = time.monotonic()
        current = counters()
        row["net"] = rates(old, current, now-previous, False)
        row["io"] = rates(old, current, now-previous, True)
        old, previous = current, now
        row["cpuTemp"], row["nvmeTemp"] = temperatures()
        freq = [int(v) for p in Path("/sys/devices/system/cpu/cpufreq").glob("policy*/scaling_cur_freq")
                if (v := read(p)).isdigit()]
        row["ghz"] = sum(freq)/len(freq)/1e6 if freq else None
        if tick % 2 == 0:
            row["gpu"] = gpu()
            row["top"] = top()
        if tick % 15 == 0:
            total, used, free = shutil.disk_usage("/")
            row["disk"] = [total/1024, used/1024, free/1024]
        print(json.dumps(row), flush=True)
        if os.environ.get("II_METRICS_ONCE") == "1":
            break
        tick += 1
        time.sleep(max(0.2, 2-(time.monotonic()-now)))


if __name__ == "__main__":
    main()
