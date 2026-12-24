#!/usr/bin/env python3
# FerOS: выбор пресета установки (full/anonymity/gaming).
# Читает /proc/cmdline (feros_preset=...) или /etc/feros/preset (live-сессия),
# подкладывает пакеты в packageOperations для модуля packages и пишет метку в целевую систему.
import re
from pathlib import Path
import libcalamares
from libcalamares.utils import target_env_call

PRESETS_CONF = Path("/etc/calamares/presets.conf")
DEFAULT_PRESET = "full"


def read_preset():
    try:
        cmdline = Path("/proc/cmdline").read_text(encoding="utf-8", errors="ignore")
        m = re.search(r"(?:^|\s)feros_preset=([a-z]+)", cmdline)
        if m:
            return m.group(1)
    except OSError:
        pass
    marker = Path("/etc/feros/preset")
    if marker.exists():
        val = marker.read_text(encoding="utf-8", errors="ignore").strip()
        if val:
            return val
    return DEFAULT_PRESET


def parse_presets():
    presets = {}
    default = DEFAULT_PRESET
    cur = None
    if not PRESETS_CONF.exists():
        return presets, default
    for line in PRESETS_CONF.read_text(encoding="utf-8", errors="ignore").splitlines():
        line = line.strip()
        if line.startswith("- id:"):
            cur = line.split(":", 1)[1].strip()
            presets[cur] = []
        elif line.startswith("packages_from:"):
            m = re.search(r"\[(.*)\]", line)
            if m and cur:
                for name in m.group(1).split(","):
                    f = Path("/etc/calamares") / name.strip().strip('"\'')
                    if f.exists():
                        for pkg in f.read_text(encoding="utf-8", errors="ignore").splitlines():
                            pkg = pkg.strip()
                            if pkg and not pkg.startswith("#"):
                                presets[cur].append(pkg)
        elif line.startswith("default:"):
            default = line.split(":", 1)[1].strip()
    return presets, default


def pretty_name():
    return "FerOS preset"


def run():
    presets, default = parse_presets()
    preset = read_preset()
    if preset not in presets:
        preset = default
    pkgs = sorted(set(presets.get(preset, [])))
    libcalamares.utils.debug("FerOS preset: %s (%d packages)" % (preset, len(pkgs)))
    if pkgs:
        ops = libcalamares.globalstorage.value("packageOperations") or []
        ops.append({"try_install": pkgs})
        libcalamares.globalstorage["packageOperations"] = ops
    try:
        target_env_call(["mkdir", "-p", "/etc/feros"])
        target_env_call(["sh", "-c", "echo '%s' > /etc/feros/preset" % preset])
    except Exception as e:
        libcalamares.utils.warning("Cannot write /etc/feros/preset: %s" % e)
    return None
