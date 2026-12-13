"""Run import, tests and main-scene smoke; catch Godot errors even with exit code 0."""
import argparse
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
ERROR = re.compile(r"SCRIPT ERROR:|(?:^|\n)ERROR:|Parse Error:|Shader compilation failed")


def run(engine, args):
    command = [engine, "--headless", "--path", str(ROOT), *args]
    result = subprocess.run(command, cwd=ROOT, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, timeout=180)
    print(result.stdout, flush=True)
    if result.returncode or ERROR.search(result.stdout):
        raise SystemExit(f"Godot validation failed: {' '.join(args)} (exit {result.returncode})")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="godot")
    args = parser.parse_args()
    version = subprocess.check_output([args.godot, "--version"], text=True).strip()
    if not version.startswith("4.5.1.stable."):
        raise SystemExit(f"Expected Godot 4.5.1 stable, received: {version}")
    run(args.godot, ["--editor", "--import", "--quit"])
    run(args.godot, ["--fixed-fps", "60", "--script", "res://tests/test_runner.gd"])
    run(args.godot, ["--fixed-fps", "60", "--script", "res://tests/update_tests.gd"])
    run(args.godot, ["--quit-after", "180"])
    for path in (ROOT / "scripts").rglob("*.gd"):
        if re.search(r"\b(HTTPRequest|HTTPClient|WebSocketPeer|ENetMultiplayerPeer|TCPServer|UDPServer|PacketPeerUDP|StreamPeerTCP)\b", path.read_text()):
            raise SystemExit(f"Unexpected network API in {path}")
    print("PASS: import, integration suite, main-scene smoke and runtime network API audit")


if __name__ == "__main__":
    main()
