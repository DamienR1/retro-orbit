"""Add Retro Orbit's rows to the Omarchy menu: Setup → Retro Orbit (location, calendar,
Proxmox) and the blackout and desktop widgets under Trigger → Toggle. They sit between two marker lines at
the top of the user's menu extension file, which this rewrites on every run.
  python3 menu-entries.py ~/.config/omarchy/extensions/omarchy-menu.jsonc"""
import os
import re
import sys

MARK = re.compile(r"  // Retro Orbit \(install-omarchy\.sh.*?// end Retro Orbit\n", re.S)


def block(setup):
    return f"""  // Retro Orbit (install-omarchy.sh rewrites this block)
  "setup.retro-orbit": {{"icon":"\U000F059F","label":"Retro Orbit","aliases":["retro-orbit"]}},
  "setup.retro-orbit.location": {{"icon":"\U000F034E","label":"Location","action":"{setup} location"}},
  "setup.retro-orbit.calendar": {{"icon":"\U000F00ED","label":"Calendar","action":"{setup} calendar"}},
  "setup.retro-orbit.proxmox": {{"icon":"\U000F048B","label":"Proxmox","action":"{setup} proxmox"}},
  "trigger.toggle.blackout-on": {{"icon":"\U000F0F65","label":"Black Behind Windows On","when":"[[ $({setup} blackout status) != on ]]","action":"{setup} blackout on"}},
  "trigger.toggle.blackout-off": {{"icon":"\U000F0F65","label":"Black Behind Windows Off","when":"[[ $({setup} blackout status) == on ]]","action":"{setup} blackout off"}},
  "trigger.toggle.widgets-on": {{"icon":"\U000F0570","label":"Desktop Widgets On","when":"[[ $({setup} widgets status) != on ]]","action":"{setup} widgets on"}},
  "trigger.toggle.widgets-off": {{"icon":"\U000F0570","label":"Desktop Widgets Off","when":"[[ $({setup} widgets status) == on ]]","action":"{setup} widgets off"}},
  "trigger.toggle.widgets-edit": {{"icon":"\U000F03EB","label":"Edit Desktop Widgets","when":"[[ $({setup} widgets status) == on ]]","action":"omarchy-shell orbit-widgets toggle"}},
  // end Retro Orbit
"""


def merged(text, setup):
    text = MARK.sub("", text)
    i = text.index("{") + 1
    return text[:i] + "\n" + block(setup) + text[i:].lstrip("\n")


def self_test():
    once = merged("{\n  // a comment\n}\n", "/h/orbit-setup")
    assert merged(once, "/h/orbit-setup") == once   # a rerun replaces, never duplicates
    assert once.count('"setup.retro-orbit"') == 1 and once.rstrip().endswith("}")


if __name__ == "__main__":
    self_test()
    path = sys.argv[1]
    text = open(path, encoding="utf-8").read() if os.path.exists(path) else "{\n}\n"
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w", encoding="utf-8").write(merged(text, os.path.expanduser("~/.local/bin/orbit-setup")))
