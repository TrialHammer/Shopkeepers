import os
from pathlib import Path
import re
import subprocess
import time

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
