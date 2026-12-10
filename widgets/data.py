#!/usr/bin/env python3
"""Data for the Retro Orbit desktop widgets. Prints one JSON object.

  data.py mission    install date (first line of /var/log/pacman.log)
  data.py weather    Open-Meteo forecast for the waybar-weather location
  data.py calendar   events from the iCal link in ~/.config/retro-orbit/calendar.url

Standard library only. Errors come back as {"error": "..."} so the widget can say so.
"""
import json
import re
import sys
import urllib.request
from datetime import date, datetime, timedelta, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

HOME = Path.home()
WEATHER_DIR = HOME / ".config/waybar-weather"
CAL_URL_FILE = HOME / ".config/retro-orbit/calendar.url"


def fetch(url, timeout=15):
    req = urllib.request.Request(url, headers={"User-Agent": "retro-orbit-widgets"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read().decode("utf-8", "replace")


def first_value(path):
    """First non-comment, non-blank line of a waybar-weather text file."""
    for line in path.read_text().splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            return line
    return ""


# ---------------------------------------------------------------- mission
def mission():
    try:
        first = Path("/var/log/pacman.log").open().readline()
        return {"launch": first[1:11]}
    except OSError as e:
        return {"error": str(e)}


# ---------------------------------------------------------------- weather
# WMO weather code -> (label, Nerd Font Material Design weather glyph)
SUN, PARTLY, CLOUD, FOG = "\U000f0599", "\U000f0595", "\U000f0590", "\U000f0591"
DRIZZLE, RAIN, SNOW, STORM = "\U000f0597", "\U000f0596", "\U000f0598", "\U000f0593"
WMO = {0: ("Clear", SUN), 1: ("Mostly clear", PARTLY), 2: ("Partly cloudy", PARTLY),
       3: ("Overcast", CLOUD), 45: ("Fog", FOG), 48: ("Freezing fog", FOG)}
for c in (51, 53, 55, 56, 57):
    WMO[c] = ("Drizzle", DRIZZLE)
for c in (61, 63, 65, 66, 67, 80, 81, 82):
    WMO[c] = ("Rain", RAIN)
for c in (71, 73, 75, 77, 85, 86):
    WMO[c] = ("Snow", SNOW)
for c in (95, 96, 99):
    WMO[c] = ("Thunderstorm", STORM)


def compass(deg):
    return ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][round(deg / 45) % 8]


def weather():
    try:
        lat, lon = [float(x) for x in first_value(WEATHER_DIR / "geolocation.txt").split(",")[:2]]
    except (OSError, ValueError):
        return {"error": "No location in ~/.config/waybar-weather/geolocation.txt"}
    try:
        city = first_value(WEATHER_DIR / "cityname.txt")
    except OSError:
        city = ""
    imperial = False
    try:
        imperial = bool(re.search(r'(?m)^\s*units\s*=\s*"imperial"', (WEATHER_DIR / "config.toml").read_text()))
    except OSError:
        pass
    url = ("https://api.open-meteo.com/v1/forecast"
           f"?latitude={lat:.3f}&longitude={lon:.3f}"
           "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,wind_direction_10m"
           "&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=6&timezone=auto"
           + ("&temperature_unit=fahrenheit&wind_speed_unit=mph" if imperial else "&wind_speed_unit=kmh"))
    try:
        d = json.loads(fetch(url))
    except Exception as e:  # network down, API error: show it on the card
        return {"error": f"Weather unavailable ({e.__class__.__name__})"}
    cur, day = d["current"], d["daily"]
    label, icon = WMO.get(cur["weather_code"], ("—", CLOUD))
    forecast = []
    for i in range(1, min(6, len(day["time"]))):
        flabel, ficon = WMO.get(day["weather_code"][i], ("—", CLOUD))
        forecast.append({"day": date.fromisoformat(day["time"][i]).strftime("%a").upper(),
                         "icon": ficon, "label": flabel, "hi": round(day["temperature_2m_max"][i])})
    return {
        "city": city.upper(), "temp": round(cur["temperature_2m"]), "feels": round(cur["apparent_temperature"]),
        "label": label, "icon": icon, "humidity": round(cur["relative_humidity_2m"]),
        "wind": f'{round(cur["wind_speed_10m"])} {"mph" if imperial else "km/h"} {compass(cur["wind_direction_10m"])}',
        "hi": round(day["temperature_2m_max"][0]), "lo": round(day["temperature_2m_min"][0]),
        "forecast": forecast,
    }


# ---------------------------------------------------------------- calendar
def parse_ics(text):
    """VEVENTs as (start datetime or date, all_day, summary).
    shortcut: recurring events (RRULE) show only their first date; use a CalDAV
    sync such as vdirsyncer + khal if repeats matter."""
    text = re.sub(r"\r?\n[ \t]", "", text)  # unfold continuation lines
    local = datetime.now().astimezone().tzinfo
    events = []
    for block in re.findall(r"BEGIN:VEVENT(.*?)END:VEVENT", text, re.S):
        m = re.search(r"(?m)^DTSTART([^:\n]*):(\S+)", block)
        if not m:
            continue
        params, value = m.groups()
        s = re.search(r"(?m)^SUMMARY[^:\n]*:(.*)$", block)
        summary = s.group(1).strip().replace(r"\,", ",").replace(r"\;", ";") if s else "(no title)"
        try:
            if "VALUE=DATE" in params or len(value) == 8:
                events.append((date(int(value[:4]), int(value[4:6]), int(value[6:8])), True, summary))
                continue
            dt = datetime.strptime(value[:15], "%Y%m%dT%H%M%S")
            if value.endswith("Z"):
                dt = dt.replace(tzinfo=timezone.utc)
            else:
                tz = re.search(r"TZID=([^;:]+)", params)
                dt = dt.replace(tzinfo=ZoneInfo(tz.group(1)) if tz else local)
            events.append((dt.astimezone(local), False, summary))
        except (ValueError, KeyError):
            continue
    return events


def calendar():
    try:
        url = CAL_URL_FILE.read_text().strip()
    except OSError:
        url = ""
    if not url:
        return {"configured": False, "days": [], "today": []}
    try:
        events = parse_ics(fetch(url, timeout=20))
    except Exception as e:
        return {"configured": True, "error": f"Calendar unavailable ({e.__class__.__name__})", "days": [], "today": []}
    today = date.today()
    lo, hi = today - timedelta(days=62), today + timedelta(days=93)
    days, agenda = set(), []
    for start, all_day, summary in events:
        d = start if all_day else start.date()
        if lo <= d <= hi:
            days.add(d.isoformat())
        if d == today:
            agenda.append(("00:00" if all_day else start.strftime("%H:%M"), "ALL DAY" if all_day else start.strftime("%H:%M"), summary))
    agenda.sort()
    return {"configured": True, "days": sorted(days),
            "today": [{"time": t, "title": s} for _, t, s in agenda]}


def self_test():
    ics = ("BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\nDTSTART;VALUE=DATE:20261209\r\nSUMMARY:All\\, day\r\nEND:VEVENT\r\n"
           "BEGIN:VEVENT\r\nDTSTART:20261209T150000Z\r\nSUMMARY:Long title\r\n  continued\r\nEND:VEVENT\r\n"
           "BEGIN:VEVENT\r\nDTSTART;TZID=America/Chicago:20261210T090000\r\nSUMMARY:TZ\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n")
    ev = parse_ics(ics)
    assert len(ev) == 3, ev
    assert ev[0] == (date(2026, 12, 9), True, "All, day"), ev[0]
    assert ev[1][2] == "Long title continued" and ev[1][0].tzinfo is not None, ev[1]
    assert ev[2][0].astimezone(timezone.utc).hour == 15, ev[2]
    assert compass(0) == "N" and compass(315) == "NW" and compass(359) == "N"
    print("ok")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "test":
        self_test()
        sys.exit(0)
    fn = {"mission": mission, "weather": weather, "calendar": calendar}.get(cmd)
    if not fn:
        sys.exit(__doc__)
    print(json.dumps(fn(), ensure_ascii=False))
