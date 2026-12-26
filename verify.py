"""Check the signed installable and the update channel's Android identity."""
import hashlib
import os
from pathlib import Path
import re
import subprocess
import sys
import zipfile

CERT = "3e87bef1ca0963b083affa67850a2791e838e783852417522d2ed901fa921153"
PACKAGE = "com.metrolist.music.debug"
NAME = "Metrolist-Custom-arm64.apk"
ROOT = Path(__file__).resolve().parent


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def verify(apk, tag, expected):
    match = re.fullmatch(r"v(\d+\.\d+\.\d+)-custom\.([1-9][0-9]{0,8})", tag)
    require(match and match[1] == (ROOT / "base-version").read_text().strip(), "Wrong upstream version")
    require(0 < apk.stat().st_size < 512 * 1024 * 1024, "Invalid APK size")
    with apk.open("rb") as blob:
        digest = hashlib.file_digest(blob, "sha256").hexdigest()
    require(digest == expected, "APK digest mismatch")
    tools = Path(os.environ["ANDROID_HOME"]) / "build-tools"
    sdk = max((p for p in tools.iterdir() if re.fullmatch(r"\d+\.\d+\.\d+", p.name)),
              key=lambda p: tuple(map(int, p.name.split("."))))
    def run(tool, *args):
        return subprocess.check_output([str(sdk / tool), *args, str(apk)], text=True)
    cert = run("apksigner", "verify", "--verbose", "--print-certs")
    signers = re.findall(r"^(?:V[\d.]+ )?Signer(?: #\d+)?:? certificate SHA-256 digest: ([0-9a-f]+)$", cert, re.M)
    require(re.search(r"^Number of signers: 1$", cert, re.M) and signers == [CERT], "Unexpected signer")
    run("zipalign", "-c", "-P", "16", "4")
    info = run("aapt", "dump", "badging")
    require(f"package: name='{PACKAGE}' versionCode='{match[2]}' versionName='{tag[1:]}'" in info, "Incorrect Android package or version")
    require("application-debuggable" not in info, "Debuggable build")
    with zipfile.ZipFile(apk) as z:
        native = [n for n in z.namelist() if n.startswith("lib/") and n.endswith(".so")]
        require({n.split('/')[1] for n in native} == {"arm64-v8a"}, "Unexpected ABIs")
        for lib in ("libmihomo-jni.so", "libclash.so"):
            require(z.getinfo("lib/arm64-v8a/" + lib).file_size > 0, "Empty Mihomo library")
        require(z.testzip() is None, "Invalid archive")
    print("Verified", tag, PACKAGE, digest)


def verify_candidate(original, signed):
    """Only signing metadata may differ from the tested APK."""
    def contents(path):
        with zipfile.ZipFile(path) as z:
            files = {}
            for entry in z.infolist():
                name = entry.filename
                if re.fullmatch(r"META-INF/(MANIFEST\.MF|[^/]+\.(SF|RSA|DSA|EC))", name, re.I):
                    continue
                require(name not in files, "Duplicate ZIP entry")
                with z.open(entry) as stream:
                    files[name] = hashlib.file_digest(stream, "sha256").digest()
            return files
    require(contents(original) == contents(signed), "Signed APK differs from the tested app")


if __name__ == "__main__":
    verify(Path(NAME), sys.argv[1], sys.argv[2])
    if len(sys.argv) > 3:
        verify_candidate(Path(sys.argv[3]), Path(NAME))
