#!/bin/bash
sleep 2
python3 - <<'PY'
import glob, time
from evdev import UInput, ecodes as e

def numlock_is_on():
    for path in glob.glob("/sys/class/leds/*numlock*/brightness"):
        try:
            with open(path) as f:
                if f.read().strip() == "1":
                    return True
        except OSError:
            pass
    return False

def tap_numlock(ui):
    ui.write(e.EV_KEY, e.KEY_NUMLOCK, 1)
    ui.syn()
    time.sleep(0.05)
    ui.write(e.EV_KEY, e.KEY_NUMLOCK, 0)
    ui.syn()
    time.sleep(0.15)

print("Before:", numlock_is_on(), flush=True)
with UInput({e.EV_KEY: [e.KEY_NUMLOCK]}, name="resume-numlock-sync") as ui:
    time.sleep(0.35)
    presses = 2 if numlock_is_on() else 1
    print("Presses:", presses, flush=True)
    for i in range(presses):
        tap_numlock(ui)
        print(f"After press {i+1}:", numlock_is_on(), flush=True)
    if not numlock_is_on():
        tap_numlock(ui)
        print("Safety press:", numlock_is_on(), flush=True)
print("Final:", numlock_is_on(), flush=True)
PY
