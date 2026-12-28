# An island too tall for the screen, which must scroll, and long button names on a narrow grid.
rows(){ for i in $(seq 12); do printf '"row%s": {"icon": "audio-speakers-symbolic", "title": "Row %s", "size": [4, 1]},' "$i" "$i"; done; }
names(){ for i in $(seq 12); do printf '"row%s",' "$i"; done; }
start_island "{\"expanded\": [$(names) \"end\"], \"modules\": {$(rows) \"end\": {\"size\": [2, 1], \
\"buttons\": [{\"title\": \"A very long button name\"}, {\"title\": \"Another long one\"}]}}}"
all="0,0 1024x640"
island toggle; sleep 2; shot top "$all"
move 640 400; for i in $(seq 8); do scroll 5; done; sleep 1; shot bottom "$all"
island toggle; sleep 1; island toggle; sleep 2; shot again "$all"
check_log
