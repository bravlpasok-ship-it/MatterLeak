"""Validate the actual binary manifest, native ABIs and APK signature with Android SDK tools."""
import argparse
import pathlib
import re
import subprocess
import zipfile


def output(command):
    # Windows SDK tools are .bat wrappers; Python invokes them through cmd as needed.
    result = subprocess.run(command, capture_output=True, text=True, check=True)
    return result.stdout


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("apk", type=pathlib.Path)
    parser.add_argument("--build-tools", required=True, type=pathlib.Path)
    parser.add_argument("--previous-apk", type=pathlib.Path,
                        help="Also require the previous APK's signing certificate for update installs")
    args = parser.parse_args()
    if not args.apk.is_file() or args.apk.stat().st_size == 0:
        raise SystemExit("Missing or empty APK")
    windows = __import__("os").name == "nt"
    aapt = str(args.build_tools / ("aapt.exe" if windows else "aapt"))
    signer = str(args.build_tools / ("apksigner.bat" if windows else "apksigner"))
    permissions = output([aapt, "dump", "permissions", str(args.apk)])
    print(permissions)
    names = re.findall(r"uses-permission(?:-sdk-\d+)?: name='([^']+)'", permissions)
    # AndroidX may declare a private signature-level receiver permission for this app.
    allowed = {"org.matterleak.prototype.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"}
    unexpected = set(names) - allowed
    if unexpected:
        raise SystemExit(f"Unexpected manifest permissions: {sorted(unexpected)}")
    badging = output([aapt, "dump", "badging", str(args.apk)])
    print(badging)
    if "sdkVersion:'26'" not in badging or "targetSdkVersion:'35'" not in badging:
        raise SystemExit("Expected min SDK 26 and target SDK 35")
    if "package: name='org.matterleak.prototype'" not in badging:
        raise SystemExit("Incorrect package ID")
    if "versionName='0.5.1'" not in badging or "versionCode='11'" not in badging:
        raise SystemExit("Expected version 0.5.1 / code 11")
    if "uses-gl-es: '0x30000'" not in badging or "android.hardware.screen.landscape" not in badging:
        raise SystemExit("Expected OpenGL ES 3.0 and landscape orientation")
    with zipfile.ZipFile(args.apk) as archive:
        names_in_apk = archive.namelist()
        for abi in ("arm64-v8a", "armeabi-v7a"):
            if f"lib/{abi}/libgodot_android.so" not in names_in_apk:
                raise SystemExit(f"Missing native library for {abi}")
        if "assets/project.binary" not in names_in_apk:
            raise SystemExit("Missing exported Godot project")
    signature = output([signer, "verify", "--verbose", "--print-certs", str(args.apk)])
    print(signature)
    if args.previous_apk:
        previous = output([signer, "verify", "--print-certs", str(args.previous_apk)])
        pattern = r"Signer #1 certificate SHA-256 digest: ([0-9a-f]+)"
        current_match = re.search(pattern, signature)
        previous_match = re.search(pattern, previous)
        if not current_match or not previous_match or current_match[1] != previous_match[1]:
            raise SystemExit("Signing certificate differs: this APK cannot update the previous build")
        print("PASS: signing certificate matches previous APK for update installation")
    print("PASS: signed APK, both ARM ABIs, SDK 26/35, package/version, no network or dangerous permissions")


if __name__ == "__main__":
    main()
