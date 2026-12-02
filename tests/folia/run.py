import os
from pathlib import Path
import re
import subprocess
import time


def verify_config_upgrade(proc, log):
    config = Path("plugins/Shopkeepers/config.yml")
    original = config.read_bytes()
    assert b"config-version: 12" in original
    legacy = Path("legacy-config.yml").read_bytes()
    assert any(file.read_bytes() == legacy for file in config.parent.glob("config.yml.upgrade-*.bak"))
    malformed = b"invalid: ["
    try:
        config.write_bytes(malformed)
        proc.stdin.write("shopkeepers reload\n")
        proc.stdin.flush()
        deadline = time.monotonic() + 10
        while proc.poll() is None and time.monotonic() < deadline:
            if "Configuration reload rejected" in log.read_text(errors="replace"):
                break
            time.sleep(0.2)
        else:
            raise RuntimeError(f"Malformed config reload was not rejected, see {log.resolve()}")
        assert config.read_bytes() == malformed
    finally:
        config.write_bytes(original)


for restart in ("false", "true"):
    path = Path("restart.log" if restart == "true" else "create.log")
    with path.open("w") as log:
        proc = subprocess.Popen(
            [os.environ.get("JAVA", "java"), "-Xms512M", "-Xmx2G", "-XX:ActiveProcessorCount=8", "-jar", "folia.jar", "--nogui"],
            stdin=subprocess.PIPE, stdout=log, stderr=subprocess.STDOUT, text=True,
            env=dict(os.environ, SHOPKEEPERS_RESTART=restart),
        )
        try:
            deadline = time.monotonic() + 60
            while proc.poll() is None and time.monotonic() < deadline:
                content = path.read_text(errors="replace")
                if "REGRESSION ALL PASS" in content or "REGRESSION FAILED" in content:
                    break
                time.sleep(0.3)
            if proc.poll() is None:
                if restart == "false" and "REGRESSION ALL PASS" in content:
                    verify_config_upgrade(proc, path)
                proc.stdin.write("stop\n")
                proc.stdin.flush()
                proc.wait(timeout=25)
        finally:
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=8)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait()
    content = path.read_text(errors="replace")
    for line in content.splitlines():
        if any(marker in line for marker in ("REGRESSION", "Shopkeeper 1", "Shopkeeper 2", "IllegalStateException", "UnsupportedOperationException")):
            print(line, flush=True)
    if (proc.returncode != 0 or "REGRESSION ALL PASS" not in content
            or "REGRESSION FAILED" in content
            or re.search(r"Error during (spawning|despawning)!|Error occurred while (enabling|disabling) Shopkeepers|Thread failed main thread check", content)):
        print("\n".join(content.splitlines()[-65:]))
        raise RuntimeError(f"Folia regression failed, see {path.resolve()}")
