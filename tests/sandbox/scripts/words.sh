# A config that renames words deep inside the ready-made modules, to see that each one is used.
export LC_ALL=tr_TR.UTF-8
start_island '{"expanded": ["clock", "date", "wifi", "bluetooth", "notifications"], "modules": {
  "bluetooth": {"title": "Mavi diş",
    "popup": {"words": {"event": {"disconnected": "Koptu"}}}},
  "wifi-list": {"sections": {"saved": "Ağlarım"}},
  "battery-list": {"title": "Pil",
    "row": {"kinds": {"time-short": {"title": "Kalan süre", "note": "{minutes} dakika"}}}},
  "notification-list": {"title": "Bildirimler"},
  "notification": {"open-title": "Aç"}}}'
all="150,0 720x640"
island toggle; sleep 2; shot words-grid "$all"; island toggle
dbus-send --system --print-reply --dest=org.bluez /org/bluez/hci0/dev_2 org.bluez.Device1.Disconnect
sleep 0.7; shot words-popup "150,0 720x200"
island open wifi-list; sleep 1.5; shot words-wifi "$all"; island toggle
island open battery-list; sleep 1.5; shot words-battery "$all"; island toggle
notify-send -A default=Open "Bir bildirim" "Gövde" >/dev/null 2>&1 &
sleep 1; island open notification-list; sleep 1.5; move 640 105; click; sleep 1
shot words-notification "$all"
# notify-send waits until its notification is closed.
island dismiss --all
check_log
