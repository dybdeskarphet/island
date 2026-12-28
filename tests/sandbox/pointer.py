# A virtual pointer that stays connected, driven by lines on stdin: move X Y | click BUTTON
import sys, time
sys.path.insert(0, sys.argv[1])
from pywayland.client import Display
from proto.wayland import WlSeat
from proto.wlr_virtual_pointer_unstable_v1 import ZwlrVirtualPointerManagerV1

W, H = 1280, 800
display = Display(); display.connect()
globals_ = {}
registry = display.get_registry()
registry.dispatcher["global"] = lambda r, name, iface, ver: globals_.__setitem__(iface, (name, ver))
display.roundtrip()
seat = registry.bind(globals_["wl_seat"][0], WlSeat, 1)
manager = registry.bind(globals_["zwlr_virtual_pointer_manager_v1"][0], ZwlrVirtualPointerManagerV1, 1)
pointer = manager.create_virtual_pointer(seat)
display.roundtrip()
now = lambda: int(time.monotonic() * 1000) & 0xffffffff
for line in sys.stdin:
    op, *args = line.split()
    if op == "move":
        pointer.motion_absolute(now(), int(args[0]), int(args[1]), W, H); pointer.frame()
    elif op == "click":
        code = {"left": 0x110, "right": 0x111}[args[0]]
        pointer.button(now(), code, 1); pointer.frame(); display.roundtrip(); time.sleep(0.05)
        pointer.button(now(), code, 0); pointer.frame()
    elif op == "scroll":
        notches = int(args[0])
        pointer.axis_source(0)
        pointer.axis_discrete(now(), 0, notches * 15, notches); pointer.frame()
    elif op in ("down", "up"):
        pointer.button(now(), 0x110, 1 if op == "down" else 0); pointer.frame()
    display.roundtrip()
