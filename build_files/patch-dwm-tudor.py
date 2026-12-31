#!/usr/bin/env python3
"""Adapt the cloned dwm-tudor tree to an atomic image (run from the source root).

Removes the in-place updater and the distro installer buttons, which cannot work
on a read-only /usr. Every edit must match, otherwise the build fails.
"""
import re
import sys
from pathlib import Path


def sub(path, pattern, repl="", flags=re.M):
    p = Path(path)
    text, n = re.subn(pattern, repl, p.read_text(), count=1, flags=flags)
    if n != 1:
        sys.exit(f"patch failed, upstream changed: {path}: {pattern!r}")
    p.write_text(text)


UI = "scripts/dwm-controlcenter-ui"
CC = "scripts/dwm-controlcenter"

sub(UI, r'\("update", "Updates", "Get the latest dwm-tudor"\),\s*')
sub(UI, r"^ *\('Update dwm-tudor', .*\n")
sub(UI, r', \("update", self\.build_update\(\)\)')
sub(UI, r"^ *self\.up_run\.hide\(\)\n")
sub(UI, r'^ *if name == "update":\n.*self\.update_check\(\); return\n')
sub(UI, r"^ *# ── updater ──\n.*?(?=^ *# ── wallpaper picker ──)", flags=re.M | re.S)

sub(CC, r"\|update\|info\|", "|info|")
sub(CC, r'^ *\[ -z "\$\(installer_script\)" \] \|\| row installer .*\n')
sub(CC, r'^ *row installer "Install Missing Deps" ;;', "            ;;")

# Upstream hardcodes /usr/local, which is mutable state on atomic systems.
sub("dwm.desktop", r"/usr/local/bin/dwm-session", "/usr/bin/dwm-session")
sub("scripts/.xinitrc", r"/usr/local/bin/dwm-session", "/usr/bin/dwm-session")
# Scopes XDG settings (dwm-mimeapps.list, autostart filters) to this session.
sub("dwm.desktop", r"^Type=XSession$", "Type=XSession\nDesktopNames=dwm")
sub("scripts/autostart.sh", r"^dex -a ", "dex -a -e dwm ")

Path("scripts/dwm-update").unlink()
