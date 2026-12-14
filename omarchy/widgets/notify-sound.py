"""Retro Orbit notification beep for Omarchy: plays sounds/notification.ogg for each new
notification, as the swaync hook does on plain Arch. Run by Service.qml for as long as the
orbit.widgets plugin is on. Quiet while Do Not Disturb is on, for low-urgency notices
(Omarchy's own status pop-ups are low) and with ~/.config/retro-orbit/.sounds-off.
  python3 notify-sound.py         listen (reads dbus-monitor)
  python3 notify-sound.py test    check the parser"""
import os
import re
import signal
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
SOUND = HERE / "sounds" / "notification.ogg"
HOME = Path.home()
DND = HOME / ".local/state/omarchy/notifications/quiet.json"
OFF = HOME / ".config/retro-orbit/.sounds-off"


def calls(lines):
    """Yield (strings, urgency) for each Notify call in dbus-monitor's output."""
    cur = None
    want_urgency = False
    for line in lines:
        if "member=Notify" in line and line.startswith("method call"):
            cur = {"strings": [], "urgency": 1}
            continue
        if cur is None:
            continue
        s = line.strip()
        if s.startswith("string ") and len(cur["strings"]) < 4 and line.startswith("   string"):
            cur["strings"].append(s[8:-1])
        elif s == 'string "urgency"':
            want_urgency = True
        elif want_urgency and s.startswith("variant"):
            m = re.search(r"byte (\d)", s)
            if m:
                cur["urgency"] = int(m.group(1))
            want_urgency = False
        elif line.startswith("   int32"):   # expire timeout: the call's last argument
            yield cur["strings"], cur["urgency"]
            cur = None


def quiet(urgency):
    if urgency == 0 or OFF.exists():
        return True
    try:
        return bool(re.search(r'"dnd"\s*:\s*true', DND.read_text()))
    except OSError:
        return False


def main():
    signal.signal(signal.SIGCHLD, signal.SIG_IGN)   # finished pw-play children are reaped, not left as zombies
    mon = subprocess.Popen(["dbus-monitor", "--session",
                            "type='method_call',interface='org.freedesktop.Notifications',member='Notify'"],
                           stdout=subprocess.PIPE, text=True)
    for _strings, urgency in calls(mon.stdout):
        if not quiet(urgency) and SOUND.is_file():
            subprocess.Popen(["pw-play", str(SOUND)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def self_test():
    sample = """method call time=1.0 sender=:1.9 -> destination=org.freedesktop.Notifications serial=7 path=/org/freedesktop/Notifications; interface=org.freedesktop.Notifications; member=Notify
   string "notify-send"
   uint32 0
   string ""
   string "Hello"
   string "body"
   array [
   ]
   array [
      dict entry(
         string "urgency"
         variant             byte 0
      )
   ]
   int32 -1
method call time=2.0 sender=:1.9 -> destination=org.freedesktop.Notifications serial=8 path=/org/freedesktop/Notifications; interface=org.freedesktop.Notifications; member=Notify
   string "app"
   uint32 0
   string ""
   string "Second"
   string ""
   array [
   ]
   array [
   ]
   int32 5000
""".splitlines(True)
    got = list(calls(sample))
    assert got == [(["notify-send", "", "Hello", "body"], 0), (["app", "", "Second", ""], 1)], got
    print("ok")


if __name__ == "__main__":
    self_test() if sys.argv[1:] == ["test"] else main()
