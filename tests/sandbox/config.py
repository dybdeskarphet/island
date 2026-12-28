# The example config with everything that could touch the real machine replaced, plus changes
# given as JSON. Usage: config.py ROOT WORK [JSON]
import json
import sys

root, work = sys.argv[1:3]
config = json.load(open(root + "/examples/config.json"))
niri_mode = config["modules"]["niri-mode"]
niri_mode["exec"] = "echo normal"
for state in niri_mode["states"].values():
    state["on-click"] = "true"
config["backlight"] = work + "/backlight"
config["modules"]["temperature"] = {"sensor": work + "/temperature"}
for extra in sys.argv[3:]:
    for key, value in json.loads(extra).items():
        if key == "modules":
            config["modules"].update(value)
        else:
            config[key] = value
json.dump(config, open(work + "/config/config.json", "w"), ensure_ascii=False, indent=2)
