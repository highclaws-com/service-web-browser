import json
import os
from pathlib import Path

from camouwolf import DefaultAddons, launch_options


browser = Path("/opt/camouwolf")
version = json.loads((browser / "version.json").read_text())["version"]
profile = Path("/home/neko/.config/chromium")
identity_file = profile / "camouwolf-identity.json"
identities = json.loads(identity_file.read_text()) if identity_file.exists() else {}
timezone_file = Path("/browser_egress/timezone")
timezone = timezone_file.read_text().strip() if timezone_file.exists() else None

options = launch_options(
    executable_path=browser / "camouwolf",
    os="windows",
    config={
        **identities.get(version, {}),
        "fonts": [],
        "window.devicePixelRatio": 1,
        "timezone": timezone or os.getenv("TZ") or "UTC",
    },
    virtual_display=os.environ["DISPLAY"],
    exclude_addons=[DefaultAddons.UBO],
    i_know_what_im_doing=True,
)
chunks = sorted(
    (int(name.rsplit("_", 1)[1]), value)
    for name, value in options["env"].items()
    if name.startswith("CAMOU_CONFIG_")
)
identity = json.loads("".join(value for _, value in chunks))
identity_file.write_text(json.dumps({version: identity}))

args = [
    options["executable_path"],
    "--window-position=0,0",
    f"--user-data-dir={profile}",
    "--no-first-run",
    "--no-default-browser-check",
    "--start-maximized",
    "--disable-dev-shm-usage",
    "--kiosk",
    "--remote-debugging-port=9222",
    "--remote-allow-origins=*",
    "--ignore-gpu-blocklist",
]

wg_ip = Path("/browser_egress/wg_ip")
if wg_ip.exists() and wg_ip.stat().st_size:
    args.extend([
        "--proxy-server=socks5://wireguard-server:1080",
        "--disable-quic",
        "--force-webrtc-ip-handling-policy=disable_non_proxied_udp",
    ])

os.execve(options["executable_path"], [*args, "about:blank"], options["env"])
