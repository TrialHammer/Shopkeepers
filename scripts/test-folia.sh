#!/usr/bin/env bash
# Run the two-region Shopkeepers regression on a disposable Folia server.
set -euo pipefail

if [[ $# != 2 ]]; then
  echo "Usage: $0 /path/to/prepared/folia.jar /path/to/Shopkeepers.jar" >&2
  exit 2
fi

root_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
folia_jar=$(realpath "$1")
shopkeepers_jar=$(realpath "$2")
prepared_dir=$(dirname "$folia_jar")
test -s "$folia_jar"
test -s "$shopkeepers_jar"
if [[ ! -d "$prepared_dir/libraries" ]] || ! grep -Eq '^eula=true[[:space:]]*$' "$prepared_dir/eula.txt"; then
  echo "Use a Folia JAR in a previously initialized server directory with libraries/ and eula=true." >&2
  exit 2
fi

test_dir=$(mktemp -d "${TMPDIR:-/tmp}/shopkeepers-folia-test.XXXXXXXX")
echo "Folia test logs: $test_dir"
cleanup_server_copy() {
  python3 - "$test_dir" <<'PY'
from pathlib import Path
import shutil
import sys

folder = Path(sys.argv[1])
for name in ("libraries", "cache", "versions", "world", "world_nether", "world_the_end"):
    shutil.rmtree(folder / name, ignore_errors=True)
(folder / "folia.jar").unlink(missing_ok=True)
PY
}
trap cleanup_server_copy EXIT
mkdir -p "$test_dir/plugins/bStats" "$test_dir/classes"
mkdir -p "$test_dir/plugins/Shopkeepers"
cp "$folia_jar" "$test_dir/folia.jar"
cp "$shopkeepers_jar" "$test_dir/plugins/Shopkeepers.jar"
cp "$prepared_dir/eula.txt" "$test_dir/eula.txt"
cp -a "$prepared_dir/libraries" "$test_dir/libraries"
for cache_dir in cache versions; do
  if [[ -d "$prepared_dir/$cache_dir" ]]; then
    cp -a "$prepared_dir/$cache_dir" "$test_dir/$cache_dir"
  fi
done

classpath="$test_dir/plugins/Shopkeepers.jar"
while IFS= read -r -d '' library; do
  classpath+=":$library"
done < <(find "$test_dir/libraries" -type f -name '*.jar' -print0)

if [[ -n "${JAVA_HOME:-}" ]]; then
  export PATH="$JAVA_HOME/bin:$PATH"
fi
javac -classpath "$classpath" -d "$test_dir/classes" "$root_dir/tests/folia/ShopkeepersRegression.java"
cp "$root_dir/tests/folia/plugin.yml" "$test_dir/classes/"
jar --create --file "$test_dir/plugins/ShopkeepersRegression.jar" -C "$test_dir/classes" .
printf 'enabled: false\n' > "$test_dir/plugins/bStats/config.yml"
unzip -p "$shopkeepers_jar" config.yml |
  sed 's/^config-version: 12$/config-version: 11/; s/^enable-metrics: true$/enable-metrics: false/' \
  > "$test_dir/plugins/Shopkeepers/config.yml"
cp "$test_dir/plugins/Shopkeepers/config.yml" "$test_dir/legacy-config.yml"
cat > "$test_dir/server.properties" <<'PROPERTIES'
server-ip=127.0.0.1
server-port=0
online-mode=false
enable-status=false
level-type=minecraft:flat
generate-structures=false
view-distance=3
simulation-distance=3
PROPERTIES

cd "$test_dir"
python3 "$root_dir/tests/folia/run.py"
