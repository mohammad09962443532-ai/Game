import base64
import os
from pathlib import Path

root = Path(__file__).resolve().parents[1]
encoded = os.environ.get("ANDROID_KEYSTORE_BASE64", "").strip()
password = os.environ.get("ANDROID_KEYSTORE_PASSWORD", "")
alias = os.environ.get("ANDROID_KEY_ALIAS", "habib-release")
if not all((encoded, password, alias)):
    raise SystemExit("Missing Android signing secrets. See UPDATE_GUIDE_FA.md")

keystore = root / "release.keystore"
keystore.write_bytes(base64.b64decode(encoded))
version_code = int((root / "version.txt").read_text(encoding="utf-8").strip())
if version_code < 1:
    raise SystemExit("version.txt must contain a positive integer")

preset = root / "export_presets.cfg"
content = preset.read_text(encoding="utf-8")
replacements = {
    'version/code=1': f'version/code={version_code}',
    'version/name="1.0.0"': f'version/name="1.{version_code - 1}.0"',
    'keystore/release=""': f'keystore/release="{keystore.as_posix()}"',
    'keystore/release_user=""': f'keystore/release_user="{alias}"',
    'keystore/release_password=""': f'keystore/release_password="{password}"',
}
for old, new in replacements.items():
    if old not in content:
        raise SystemExit(f"Expected export setting not found: {old}")
    content = content.replace(old, new, 1)
preset.write_text(content, encoding="utf-8")
print(f"Prepared signed release, versionCode={version_code}")
