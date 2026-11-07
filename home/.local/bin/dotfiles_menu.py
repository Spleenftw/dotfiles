"""Shared native Wayland menu for desktop controls."""
import os
from pathlib import Path
import shutil
import subprocess
import sys


def menu(rows, prompt, free_text=False):
    binary = shutil.which("wofi") or str(Path.home() / ".local/bin/wofi")
    command = [binary, "--dmenu", "--conf", "/dev/null", "--cache-file", "/dev/null",
               "--style", str(Path.home() / ".config/dotfiles/generated/wofi.css"),
               "--width", "620", "--height", "420", "--hide-scroll", "--insensitive",
               "--prompt", prompt]
    if free_text:
        command.append("--exec-search")
    result = subprocess.run(command, input="\n".join(rows), text=True, capture_output=True,
                            env={**os.environ, "GDK_BACKEND": "wayland"})
    if result.stderr.strip():
        print(result.stderr, file=sys.stderr)
    return result.stdout.rstrip("\n") if result.returncode == 0 else None

