#!/usr/bin/env python3
"""External walk driver for the App Review screen recording.

Drives the installed app on the iOS simulator from OUTSIDE the app with
idb (tap / swipe / accessibility describe), while the workflow records
with `xcrun simctl io recordVideo`. No integration test runs inside the
app, so the recording contains no test banners, no debug overlays and no
host mouse cursor -- it starts on the Home Screen, taps the app icon,
and walks: home/banks -> free question + explanation -> locked/Pro
boundary -> paywall (and welcome offer) -> Settings/language.

Pacing is deliberately human: varied reading holds and slow swipes.
"""
import json
import os
import subprocess
import sys
import time

UDID = os.environ["UDID"]


def run(cmd, timeout=60):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def idb(*args, timeout=60):
    r = run(["idb", "--udid", UDID, *args], timeout=timeout)
    if r.returncode != 0:
        # Older fb-idb wants --udid after the subcommand.
        r2 = run(["idb", *args, "--udid", UDID], timeout=timeout)
        if r2.returncode == 0:
            return r2
    return r


def describe():
    r = idb("ui", "describe-all", timeout=90)
    if r.returncode != 0:
        print("describe failed:", r.stdout[-300:], r.stderr[-300:], flush=True)
        return []
    try:
        data = json.loads(r.stdout)
    except Exception:
        # describe-all may print one JSON object per line.
        data = []
        for line in r.stdout.splitlines():
            line = line.strip()
            if line.startswith("{"):
                try:
                    data.append(json.loads(line))
                except Exception:
                    pass
    if isinstance(data, dict):
        data = data.get("elements", [data])
    return data


def label_of(e):
    return (e.get("AXLabel") or e.get("label") or e.get("AXValue") or "").strip()


def frame_of(e):
    f = e.get("frame") or {}
    return (float(f.get("x", 0)), float(f.get("y", 0)),
            float(f.get("width", 0)), float(f.get("height", 0)))


def center(e):
    x, y, w, h = frame_of(e)
    return x + w / 2, y + h / 2


def find(elements, text, contains=False):
    out = []
    for e in elements:
        lab = label_of(e)
        if (text in lab) if contains else (lab == text):
            x, y, w, h = frame_of(e)
            if w > 0 and h > 0:
                out.append(e)
    return out


def screen_size(elements):
    w = h = 0
    for e in elements:
        x, y, fw, fh = frame_of(e)
        w = max(w, x + fw)
        h = max(h, y + fh)
    return (w or 440), (h or 956)


def hold(sec):
    time.sleep(sec)


def tap_xy(x, y, settle=1.2, what=""):
    print(f"STEP tap {what} at {x:.0f},{y:.0f}", flush=True)
    r = idb("ui", "tap", str(int(x)), str(int(y)))
    if r.returncode != 0:
        print("tap failed:", r.stdout[-200:], r.stderr[-200:], flush=True)
    hold(settle)


def tap_label(text, settle=1.4, contains=False, timeout=20):
    deadline = time.time() + timeout
    while time.time() < deadline:
        els = describe()
        hits = find(els, text, contains)
        if hits:
            x, y = center(hits[0])
            tap_xy(x, y, settle=settle, what=text)
            return True
        hold(0.7)
    print(f"STEP tap-missing: {text}", flush=True)
    return False


def wait_label(text, contains=False, timeout=25):
    deadline = time.time() + timeout
    while time.time() < deadline:
        if find(describe(), text, contains):
            print(f"STEP visible: {text}", flush=True)
            return True
        hold(0.7)
    print(f"STEP TIMEOUT waiting for: {text}", flush=True)
    return False


def swipe_up(elements=None, dist=380, duration=0.95):
    w, h = screen_size(elements or describe())
    x = w / 2
    y1 = h * 0.68
    print(f"STEP swipe up {dist} over {duration}s", flush=True)
    r = idb("ui", "swipe", "--duration", str(duration),
            str(int(x)), str(int(y1)), str(int(x)), str(int(y1 - dist)))
    if r.returncode != 0:
        r = idb("ui", "swipe", str(int(x)), str(int(y1)),
                str(int(x)), str(int(y1 - dist)), "--duration", str(duration))
    hold(1.1)


def swipe_down(dist=480, duration=0.9):
    w, h = screen_size(describe())
    x = w / 2
    y1 = h * 0.32
    print(f"STEP swipe down {dist} over {duration}s", flush=True)
    idb("ui", "swipe", "--duration", str(duration),
        str(int(x)), str(int(y1)), str(int(x)), str(int(y1 + dist)))
    hold(1.1)


def tap_visible(text, settle=1.6, contains=False):
    """Slow-scroll until the label is comfortably in the viewport, tap it."""
    for _ in range(8):
        els = describe()
        w, h = screen_size(els)
        hits = find(els, text, contains)
        if hits:
            x, y = center(hits[0])
            if 130 < y < h - 190:
                hold(1.3)  # let scroll momentum die
                tap_xy(x, y, settle=settle, what=text)
                return True
        swipe_up(els, dist=280, duration=0.8)
        hold(0.6)
    print(f"STEP tap-visible FAILED: {text}", flush=True)
    return False


def log_plans(where):
    els = describe()
    plans = [p for p in ["Weekly", "Monthly", "Yearly", "Lifetime"]
             if find(els, p)]
    prices = sorted({label_of(e) for e in els if "$" in label_of(e)})
    print(f"PAYWALL {where} plans={plans} prices={prices} "
          f"welcome={bool(find(els, 'One-time welcome offer'))}", flush=True)


def main():
    # Start on the Home Screen and tap the app icon, like a person.
    idb("ui", "button", "HOME")
    hold(2.0)
    els = describe()
    print("STEP springboard labels:",
          [label_of(e) for e in els if label_of(e)][:25], flush=True)
    if not tap_label("Series 7 & 63", settle=0.5, timeout=15):
        # Icon label may differ; fall back to launching by bundle id.
        print("STEP icon not found, launching by bundle id", flush=True)
        run(["xcrun", "simctl", "launch", UDID,
             "com.roidnet.series7series63"])
    if not wait_label("Ready for your exam?", timeout=40):
        print("FATAL home not reached", flush=True)
        return 1

    # 1) Home and the category banks.
    hold(3.4)
    swipe_up(dist=420, duration=1.0)
    hold(2.6)
    swipe_up(dist=400, duration=0.9)
    hold(2.4)

    # Practice banks: free summary + per-bank free/Pro lock rows.
    tap_label("Practice", settle=1.8)
    wait_label("Free ", contains=True, timeout=15)
    hold(3.2)
    swipe_up(dist=400, duration=1.0)
    hold(3.0)
    swipe_up(dist=330, duration=0.85)
    hold(2.2)
    swipe_down(dist=520, duration=0.9)
    hold(1.0)
    swipe_down(dist=520, duration=0.95)
    hold(1.4)

    # 2) Open a free bank, answer one question, read the explanation.
    tap_visible("Capital Markets", settle=1.8)
    hold(1.2)
    tap_visible("All questions", settle=2.4)
    if not wait_label("Question 1 of", contains=True, timeout=10):
        print("STEP quiz retry", flush=True)
        tap_visible("All questions", settle=2.4)
        if not wait_label("Question 1 of", contains=True, timeout=10):
            print("FATAL quiz did not open", flush=True)
            return 1
    hold(4.6)

    els = describe()
    w, h = screen_size(els)
    check = find(els, "Check")
    check_y = center(check[0])[1] if check else h - 120
    choices = []
    for e in els:
        x, y, fw, fh = frame_of(e)
        lab = label_of(e)
        if fw > w * 0.62 and 170 < y < check_y - 50 and lab \
                and not lab.startswith("Question "):
            choices.append((y, e))
    choices.sort(key=lambda t: t[0])
    print("STEP choice candidates:",
          [(round(y), label_of(e)[:40]) for y, e in choices], flush=True)
    # First wide element is the question text; choices follow it.
    pick = choices[2] if len(choices) >= 3 else (choices[-1] if choices else None)
    if pick is None:
        print("FATAL no answer choices found", flush=True)
        return 1
    x, y = center(pick[1])
    tap_xy(x, y, settle=1.9, what="answer choice")
    tap_label("Check", settle=2.0)
    if not wait_label("Explanation", timeout=12):
        print("FATAL explanation did not appear", flush=True)
        return 1
    hold(2.8)
    swipe_up(dist=360, duration=0.95)
    hold(4.4)
    swipe_up(dist=290, duration=0.85)
    hold(2.8)

    # Leave the session.
    if not tap_label("Back", settle=1.8, timeout=6):
        tap_xy(28, 108, settle=1.8, what="back fallback")
    hold(1.4)
    if find(describe(), "End session"):
        tap_label("End session", settle=2.0)
    hold(1.6)

    # 3) Locked/limit boundary: today's free mock is used, so starting
    # another full mock shows the limit and opens the paywall.
    tap_label("Exam", settle=1.9)
    wait_label("Exam simulator", timeout=15)
    hold(3.0)
    tap_label("Full mock exam", settle=2.8)

    # 4) Paywall with the real plans, then the welcome offer on close.
    if not (wait_label("free mock exam", contains=True, timeout=12)
            or wait_label("Unlock everything for your exam", timeout=8)):
        print("FATAL paywall did not open", flush=True)
        return 1
    hold(5.2)
    log_plans("main")
    swipe_up(dist=420, duration=1.0)
    hold(3.6)
    log_plans("main-scrolled")
    swipe_down(dist=520, duration=0.95)
    hold(2.6)
    if find(describe(), "Monthly"):
        tap_label("Monthly", settle=1.9)
    tap_label("Close", settle=2.4)
    if wait_label("One-time welcome offer", timeout=8):
        hold(4.4)
        log_plans("welcome")
        swipe_up(dist=380, duration=0.95)
        hold(3.2)
        swipe_down(dist=460, duration=0.9)
        hold(2.0)
        tap_label("Close", settle=2.2)
    hold(1.6)

    # 5) Settings and the language picker (English -> Arabic -> English).
    tap_label("Settings", settle=1.9)
    wait_label("Language", timeout=15)
    hold(3.6)
    tap_label("English", settle=2.2)
    hold(1.6)
    if find(describe(), "العربية"):
        tap_label("العربية", settle=2.6)
        hold(3.2)
        tap_label("العربية", settle=2.2)
        hold(1.3)
        if find(describe(), "English"):
            tap_label("English", settle=2.6)
    hold(2.2)
    swipe_up(dist=420, duration=1.0)
    hold(3.6)
    print("STEP walk complete", flush=True)
    hold(2.6)
    return 0


if __name__ == "__main__":
    sys.exit(main())
