# Copies the screen again and again as it changes, as a screen recorder does. Runs until killed.
import os, sys, tempfile
sys.path.insert(0, sys.argv[1])
from pywayland.client import Display
from proto.wayland import WlOutput, WlShm
from proto.wlr_screencopy_unstable_v1 import ZwlrScreencopyManagerV1

display = Display(); display.connect()
globals_ = {}
registry = display.get_registry()
registry.dispatcher["global"] = lambda r, name, iface, ver: globals_.__setitem__(iface, name)
display.roundtrip()
shm = registry.bind(globals_["wl_shm"], WlShm, 1)
output = registry.bind(globals_["wl_output"], WlOutput, 1)
manager = registry.bind(globals_["zwlr_screencopy_manager_v1"], ZwlrScreencopyManagerV1, 2)
buffer = None

def on_buffer(frame, format_, width, height, stride):
    global buffer
    if buffer is None:
        store = tempfile.TemporaryFile()
        os.ftruncate(store.fileno(), stride * height)
        pool = shm.create_pool(store.fileno(), stride * height)
        buffer = pool.create_buffer(0, width, height, stride, format_)
    frame.copy_with_damage(buffer)

def on_ready(frame, *when):
    frame.destroy()
    next_frame()

def next_frame():
    frame = manager.capture_output(0, output)
    frame.dispatcher["buffer"] = on_buffer
    frame.dispatcher["ready"] = on_ready
    frame.dispatcher["failed"] = lambda frame: sys.exit("screen copy failed")

next_frame()
while display.dispatch(block=True) >= 0:
    pass
