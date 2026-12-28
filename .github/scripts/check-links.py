"""Fails on a link in the README or the docs that leads nowhere inside this repository."""
import glob
import os
import re
import sys

REPOSITORY = r"https://github\.com/dybdeskarphet/island/(?:raw|blob|tree)/main/"
pages = {os.path.basename(path)[:-3]: path for path in glob.glob("docs/*.md")}


def anchors(path):
    with open(path, encoding="utf-8") as file:
        headings = re.findall(r"^#+ (.+)$", file.read(), re.M)
    return {re.sub(r"[^a-z0-9 _-]", "", h.lower()).replace(" ", "-") for h in headings}


def problem(source, target):
    """What is wrong with a link, or None. Links to other sites are not followed."""
    own = re.match(REPOSITORY + "(.*)", target)
    if own:
        path = own[1].split("#")[0]
        return None if os.path.exists(path) else "no such file"
    if re.match(r"[a-z]+:", target):
        return None
    name, _, anchor = target.partition("#")
    if not name:
        path = source
    elif source.startswith("docs/"):
        # The wiki links its pages by name.
        path = pages.get(name)
    else:
        path = os.path.join(os.path.dirname(source), name)
    if path is None or not os.path.exists(path):
        return "no such page or file"
    if anchor and anchor not in anchors(path):
        return "no such heading"
    return None


broken = 0
for source in ["README.md", *sorted(pages.values())]:
    with open(source, encoding="utf-8") as file:
        text = file.read()
    for target in re.findall(r'\]\(([^)\s]+)\)|(?:src|href)="([^"]+)"', text):
        link = target[0] or target[1]
        reason = problem(source, link)
        if reason:
            print(f"{source}: {link}: {reason}")
            broken += 1
sys.exit(1 if broken else 0)
