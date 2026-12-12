"""Terminal screensaver: the retro ASCII planet turning in the theme's colours, until any key.

    python3 screensaver.py <palette file> <theme>      (bin/screensaver.sh runs it full screen in kitty)
"""
import math, os, select, shutil, sys, termios, time, tty

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ascii_planet as ap  # noqa: E402


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def frame(p, key, phase, cols, rows):
    """One screen as a string: planet layers merged (ring over land over sea), centred."""
    r = max(4, min((cols - 2) / 4.4, (rows - 2) / 2.06))
    sea, land, ring, C, R = ap.planet(phase, r)
    sea_c, land_c = (rgb(p[k]) for k in ap.PLANET.get(key, ("COOL", "ACCENT")))
    ring_c = rgb(p["FG"])
    top, left = max(0, (rows - R) // 2), max(0, (cols - C) // 2)
    out = ["\033[H"] + ["\033[K\n"] * top
    for y in range(min(R, rows)):
        line, cur = [" " * left], None
        for x in range(min(C, cols - left)):
            for layer, col in ((ring, ring_c), (land, land_c), (sea, sea_c)):
                ch = layer[y][x] if x < len(layer[y]) else " "
                if ch != " ":
                    break
            else:
                ch, col = " ", None
            if col and col != cur:
                line.append("\033[38;2;%d;%d;%dm" % col); cur = col
            line.append(ch)
        out.append("".join(line) + "\033[K\n")
    return "".join(out) + "\033[J"


def main():
    pal_path, key = sys.argv[1:3]
    p = ap.palette(pal_path)
    bg = rgb(ap.deep(p["BG"]))
    fd = sys.stdin.fileno()
    old = termios.tcgetattr(fd)
    sys.stdout.write("\033[?1049h\033[?25l\033]11;#%02x%02x%02x\007\033[2J" % bg)
    try:
        tty.setcbreak(fd)
        t0 = time.monotonic()
        while not select.select([sys.stdin], [], [], 0)[0]:
            cols, rows = shutil.get_terminal_size()
            phase = ap.START + (time.monotonic() - t0) * 2 * math.pi / 40   # one turn every 40 s
            sys.stdout.write(frame(p, key, phase, cols, rows - 1))
            sys.stdout.flush()
            time.sleep(1 / 12)
    except KeyboardInterrupt:
        pass
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)
        sys.stdout.write("\033[0m\033]111\007\033[?25h\033[?1049l")
        sys.stdout.flush()


if __name__ == "__main__":
    if sys.argv[1:2] == ["test"]:  # self-check: a frame fits the screen and has every layer
        pal = {"BG": "#13233A", "FG": "#F3E6C8", "COOL": "#6FA8C7", "ACCENT2": "#E9B44C"}
        s = frame(pal, "orbit", ap.START, 120, 40)
        assert s.count("\n") <= 40 and "38;2;111;168;199" in s and "38;2;243;230;200" in s, "bad frame"
        print("ok")
    else:
        main()
