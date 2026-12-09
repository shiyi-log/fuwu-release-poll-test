#!/bin/bash
set -euo pipefail
version="${1:?version required}"
repo=shiyi-log/fuwu-release-poll-test
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
printf '%s\n' "$version" > "$out/VERSION"
git add VERSION
git diff --cached --quiet && exit 1
git commit -m "发布测试版本 $version"
git push origin main
revision=$(git rev-parse HEAD)
tar -czf "$out/package.tar.gz" VERSION
python3 - "$out" "$repo" "$version" "$revision" <<'PY'
import hashlib
import json
import sys
from pathlib import Path
root, repository, version, revision = sys.argv[1:]
root = Path(root)
name = "package.tar.gz"
data = (root / name).read_bytes()
digest = hashlib.sha256(data).hexdigest()
(root / "SHA256SUMS").write_text(f"{digest}  {name}\n")
manifest = {
    "schemaVersion": 1,
    "repository": repository,
    "version": version,
    "tag": f"v{version}",
    "revision": revision,
    "releaseId": f"test-v{version}",
    "draft": False,
    "prerelease": False,
    "assets": {"python": {"path": name, "size": len(data), "sha256": digest}},
}
(root / "manifest.json").write_text(json.dumps(manifest) + "\n")
PY
gh release create "v$version" "$out/manifest.json" "$out/SHA256SUMS" "$out/package.tar.gz" --repo "$repo" --target "$revision" --title "v$version" --notes "Synthetic Fuwu release polling fixture."
