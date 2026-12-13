#!/usr/bin/env python3
"""External walk driver for the App Review screen recording (v2).

Drives the installed app on the iOS simulator from OUTSIDE with idb
tap/swipe while the workflow records with `simctl io recordVideo`.
No integration test runs inside the app: no test banners, no debug
overlays, no host cursor. Starts on the Home Screen, taps the app icon.

v1 lesson: `idb ui describe-all` takes seconds per call on this app's
semantics tree, so polling it made the walk crawl. This version drives
by fixed layout coordinates (iPhone Pro Max, 440x956 pt) with human
holds, and uses describe-all only at a few checkpoints (quiz choices,
paywall plans, language menu) with substring label matching.
"""
import json
import os
import subprocess
import sys
import time

UDID = os.environ["UDID"]
W, H = 440, 956


def run(cmd, timeout=90):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def idb(*args, timeout=90):
    # fb-idb wants --udid after the subcommand.
    return run(["idb", *args, "--udid", UDID], timeout=timeout)


def describe():
    r = idb("ui", "describe-all")
    if r.returncode != 0:
        print("describe failed:", (r.stdout + r.stderr)[-300:], flush=True)
        return []
    try:
        data = json.loads(r.stdout)
    except Exception:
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


def find(elements, text):
    """Substring match: AX labels are often composite
    ('Practice, tab, 2 of 5', 'Capital Markets, 34 questions')."""
    out = []
    for e in elements:
        if text in label_of(e):
            x, y, w, h = frame_of(e)
            if w > 0 and h > 0:
                out.append(e)
    return out


def hold(sec):
    time.sleep(sec)


def tap_xy(x, y, settle=1.3, what=""):
    print(f"STEP tap {what} at {x:.0f},{y:.0f}", flush=True)
    r = idb("ui", "tap", str(int(x)), str(int(y)))
    if r.returncode != 0:
        print("tap failed:", (r.stdout + r.stderr)[-200:], flush=True)
    hold(settle)


def swipe(dist, duration, up=True):
    x = W / 2
    y1 = H * 0.68 if up else H * 0.32
    y2 = y1 - dist if up else y1 + dist
    print(f"STEP swipe {'up' if up else 'down'} {dist} over {duration}s",
          flush=True)
    r = idb("ui", "swipe", "--duration", str(duration),
            str(int(x)), str(int(y1)), str(int(x)), str(int(y2)))
    if r.returncode != 0:
        print("swipe failed:", (r.stdout + r.stderr)[-200:], flush=True)
    hold(1.15)


# Tab bar (440pt wide, 5 tabs).
TAB = {"Home": (44, 914), "Practice": (132, 914), "Exam": (220, 914),
       "Review": (308, 914), "Settings": (396, 914)}


def checkpoint(text, timeout=30):
    """Poll describe (slow) until a label containing text appears."""
    deadline = time.time() + timeout
    while time.time() < deadline:
        els = describe()
        if find(els, text):
            print(f"STEP checkpoint visible: {text}", flush=True)
            return els
        hold(0.5)
    print(f"STEP checkpoint TIMEOUT: {text}", flush=True)
    return []


def log_plans(els, where):
    plans = [p for p in ["Weekly", "Monthly", "Yearly", "Lifetime"]
             if find(els, p)]
    prices = sorted({label_of(e) for e in els if "$" in label_of(e)})
    print(f"PAYWALL {where} plans={plans} prices={prices} "
          f"welcome={bool(find(els, 'One-time welcome offer'))}", flush=True)


def tap_from(els, text, settle=1.6):
    hits = find(els, text)
    if not hits:
        print(f"STEP tap-missing in checkpoint: {text}", flush=True)
        return False
    x, y = center(hits[0])
    tap_xy(x, y, settle=settle, what=text)
    return True


REC = None


def start_recording():
    global REC
    REC = subprocess.Popen(
        ["xcrun", "simctl", "io", UDID, "recordVideo", "--codec=h264",
         "/tmp/review_raw.mov"])
    hold(1.4)
    print(f"REC_START_EPOCH={time.time():.2f}", flush=True)
    print("STEP recording started", flush=True)


def stop_recording():
    if REC is not None:
        REC.send_signal(2)  # SIGINT finalizes the .mov
        try:
            REC.wait(timeout=30)
        except Exception:
            REC.kill()
    print("STEP recording stopped", flush=True)


def main():
    # Locate the app icon on the Home Screen BEFORE recording starts, so
    # the video opens on the springboard and taps the right icon.
    idb("ui", "button", "HOME")
    hold(1.8)
    els = describe()
    print("STEP springboard labels:",
          [label_of(e) for e in els if label_of(e)][:25], flush=True)
    icon = find(els, "Series 7")
    start_recording()
    if icon:
        x, y = center(icon[0])
        tap_xy(x, y, settle=0.4, what="app icon Series 7 & 63")
    else:
        print("STEP icon not found, launching by bundle id", flush=True)
        run(["xcrun", "simctl", "launch", UDID,
             "com.roidnet.series7series63"])
    hold(5.0)  # launch + splash; home is up long before AX answers
    els = describe()
    if not find(els, "Ready for your exam?"):
        els = checkpoint("Ready for your exam?", timeout=30)
    print(f"HOME_EPOCH={time.time():.2f}", flush=True)
    if not els:
        print("FATAL home not reached", flush=True)
        stop_recording()
        return 1

    # 1) Home and the category banks.
    hold(2.8)
    swipe(460, 0.85)
    hold(2.6)

    # Practice banks: free summary + per-bank free/Pro lock rows.
    tap_xy(*TAB["Practice"], settle=1.6, what="Practice tab")
    hold(2.9)
    swipe(430, 0.9)
    hold(2.8)

    # 2) Free question via Home Continue (same free practice session),
    # answer it and read the explanation.
    tap_xy(*TAB["Home"], settle=1.7, what="Home tab")
    swipe(620, 0.85, up=False)
    hold(1.1)
    tap_xy(220, 333, settle=2.4, what="Continue")
    els = checkpoint("Question 1 of", timeout=25)
    if not els:
        print("FATAL quiz did not open", flush=True)
        stop_recording()
        return 1
    hold(3.6)

    check = find(els, "Check")
    check_y = center(check[0])[1] if check else H - 120
    choices = []
    for e in els:
        x, y, fw, fh = frame_of(e)
        lab = label_of(e)
        if fw > W * 0.62 and 170 < y < check_y - 50 and lab \
                and not lab.startswith("Question "):
            choices.append((y, e))
    choices.sort(key=lambda t: t[0])
    print("STEP choice candidates:",
          [(round(y), label_of(e)[:40]) for y, e in choices], flush=True)
    pick = choices[2] if len(choices) >= 3 else (choices[-1] if choices else None)
    if pick is None:
        print("FATAL no answer choices found", flush=True)
        stop_recording()
        return 1
    x, y = center(pick[1])
    tap_xy(x, y, settle=1.9, what="answer choice")
    if check:
        cx, cy = center(check[0])
        tap_xy(cx, cy, settle=2.0, what="Check")
    els = checkpoint("Explanation", timeout=20)
    if not els:
        print("FATAL explanation did not appear", flush=True)
        stop_recording()
        return 1
    hold(2.2)
    swipe(400, 0.9)
    hold(4.0)

    # Leave the session (back arrow, then End session in the dialog).
    tap_xy(28, 108, settle=1.9, what="back")
    hold(1.2)
    els = describe()
    print("STEP quit dialog elements:",
          [(label_of(e)[:40], [round(v) for v in frame_of(e)])
           for e in els if label_of(e)], flush=True)
    exact = [e for e in els if label_of(e) == "End session"]
    if exact:
        x, y = center(exact[0])
        tap_xy(x, y, settle=2.0, what="End session exact")
    elif find(els, "End session"):
        # Dialog actions sit side by side; End session is the right one.
        tap_xy(332, 538, settle=2.0, what="End session dialog button")
    hold(1.5)
    els = describe()
    if find(els, "Question 1 of"):
        print("STEP still in quiz after End session, retrying back", flush=True)
        tap_xy(28, 108, settle=1.9, what="back retry")
        hold(1.2)
        els = describe()
        exact = [e for e in els if label_of(e) == "End session"]
        if exact:
            x, y = center(exact[0])
            tap_xy(x, y, settle=2.0, what="End session exact retry")

    # 3) Locked/limit: today's free mock is used, so another full mock
    # shows the limit and opens the paywall.
    tap_xy(*TAB["Exam"], settle=1.7, what="Exam tab")
    hold(2.6)
    els = describe()
    print("STEP exam labels:",
          [label_of(e)[:50] for e in els if label_of(e)][:20], flush=True)
    if not tap_from(els, "Full mock exam", settle=2.8):
        tap_xy(220, 340, settle=2.8, what="Full mock exam fallback")
    els = checkpoint("free mock exam", timeout=20)
    if not els:
        els = checkpoint("Unlock everything", timeout=12)
    if not els:
        print("FATAL paywall did not open", flush=True)
        stop_recording()
        return 1

    # 4) Paywall plans, then the welcome offer on close.
    hold(3.8)
    log_plans(els, "main")
    swipe(430, 0.9)
    hold(3.0)
    swipe(520, 0.95, up=False)
    hold(2.4)
    els = describe()
    log_plans(els, "main-top")
    if find(els, "Monthly"):
        tap_from(els, "Monthly", settle=1.9)
        els = describe()
    if not tap_from(els, "Close", settle=2.4):
        tap_xy(36, 108, settle=2.4, what="close paywall fallback")
    els = checkpoint("One-time welcome offer", timeout=14)
    if els:
        hold(3.6)
        log_plans(els, "welcome")
        swipe(390, 0.9)
        hold(2.7)
        swipe(460, 0.9, up=False)
        hold(1.9)
        els = describe()
        if not tap_from(els, "Close", settle=2.2):
            tap_xy(36, 108, settle=2.2, what="close welcome fallback")
    hold(1.5)

    # 5) Settings and the language picker (English -> Arabic -> English).
    tap_xy(*TAB["Settings"], settle=1.9, what="Settings tab")
    els = checkpoint("Language", timeout=20)
    hold(3.4)
    if els and tap_from(els, "English", settle=2.2):
        hold(1.5)
        els = describe()
        if find(els, "العربية"):
            tap_from(els, "العربية", settle=2.6)
            hold(3.0)
            els = describe()
            if tap_from(els, "العربية", settle=2.2):
                hold(1.2)
                els = describe()
                tap_from(els, "English", settle=2.6)
    hold(2.0)
    swipe(430, 0.9)
    hold(3.0)
    print(f"END_EPOCH={time.time():.2f}", flush=True)
    print("STEP walk complete", flush=True)
    hold(2.4)
    stop_recording()
    return 0


if __name__ == "__main__":
    sys.exit(main())
