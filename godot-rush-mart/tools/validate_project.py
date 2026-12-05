"""Offline checks for the Godot 4 project. Run with Python 3.10 or newer."""
import ast
import io
import math
import re
import tokenize
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCENE = ROOT / "scenes/MainStore.tscn"
SCRIPTS = set(ROOT.glob("scripts/*.gd"))
ASSETS = set(ROOT.glob("assets/**/*.png"))
RES = re.compile(r'"res://([^"]+)"')


def require(condition, message):
    if not condition:
        raise ValueError(message)


def contents(path):
    return path.read_text(encoding="utf-8")


def resources(path):
    result = set()
    for name in RES.findall(contents(path)):
        target = ROOT / name
        require(target.is_file() and ROOT in target.resolve().parents, f"{path.name}: {name}")
        require(target.relative_to(ROOT).as_posix() in INVENTORY, f"Resource case mismatch: {name}")
        result.add(target)
    return result


def verify_scene():
    scene = contents(SCENE)
    declarations = re.findall(r'^\[ext_resource type="(\w+)" path="res://([^"]+)" id="([^"]+)"\]$', scene, re.M)
    ids = {uid for _, _, uid in declarations}
    require(len(ids) == len(declarations), "Duplicate scene resource ID")
    require(ids == set(re.findall(r'ExtResource\("([^"]+)"\)', scene)), "Scene resource ID mismatch")
    for kind, name, _ in declarations:
        require(Path(name).suffix == {"Script": ".gd", "Texture2D": ".png"}[kind], name)
    require(f"load_steps={len(ids) + 1} format=3" in scene, "Scene format/load_steps")
    nodes = {}
    for header, body in re.findall(r'^\[node ([^\]]+)\]\n([^\[]*)', scene, re.M):
        attrs = dict(re.findall(r'(\w+)="([^"]*)"', header))
        parent = attrs.get("parent")
        if parent is None:
            require(not nodes, "Multiple scene roots")
            key = "."
        else:
            require(parent in nodes, f"Unknown parent {parent}")
            key = attrs["name"] if parent == "." else f'{parent}/{attrs["name"]}'
        require(key not in nodes, f"Duplicate scene node {key}")
        nodes[key] = (attrs["type"], body)
    require("y_sort_enabled = true" in nodes["Diorama/ActorsAndProps"][1], "Missing depth sorting")
    require("centered = false" in nodes["Diorama/StoreShell"][1], "Shell origin")
    require(nodes["Interface"][0] == "Control", "Missing HUD")
    main = contents(ROOT / "scripts/MainStore.gd")
    for path in re.findall(r"\$([\w/]+)", main):
        require(path in nodes, f"Unknown scene node {path}")
    return len(nodes)


def verify_script(path):
    source = contents(path)
    require(re.match(r"extends \w+\n", source), f"{path}: missing base class")
    require(not re.search(r"^(?:<<<<<<<|=======|>>>>>>>| *tool$| *onready | *export\()", source, re.M), path)
    declared = re.findall(r"^(?:static )?func (\w+)\(", source, re.M)
    require(len(declared) == len(set(declared)), f"{path}: duplicate function")
    depth = []
    lines = source.splitlines()
    for i, line in enumerate(lines, 1):
        indent = re.match(r"^\s*", line).group()
        require(" " not in indent, f"{path}:{i}: inconsistent block indentation")
        if line.rstrip().endswith(":"):
            child = next((s for s in lines[i:] if s.strip() and not s.lstrip().startswith("#")), "")
            require(child.startswith(indent + "\t"), f"{path}:{i}: empty block")
    # Tokenize strings and comments before checking nested GDScript delimiters.
    # Python and GDScript share these delimiters, quoting and comment conventions.
    for token in tokenize.generate_tokens(io.StringIO(source).readline):
        if token.type == tokenize.OP:
            if token.string in ("(", "[", "{"):
                depth.append(token.string)
            elif token.string in (")", "]", "}"):
                require(depth and depth.pop() == {")": "(", "]": "[", "}": "{"}[token.string], path)
        elif token.type == tokenize.ERRORTOKEN:
            require(token.string.isspace() or token.string == "$", f"{path}:{token.start}: {token.string}")
    require(not depth, f"{path}: unterminated expression")
    return len(declared)


def verify_routes():
    # Derive physical shelf footprints from Phase 1 block coordinates and sprite anchors.
    source = contents(ROOT / "scripts/MainStore.gd")
    bounds = []
    art = contents(ROOT / "tools/generate_art.py")
    for name, function, anchor, width, depth in [
        ("drink_cooler", "cooler", (238, 380), 153, 68),
        ("snack_shelf", "shelf", (228, 385), 154, 77),
        ("hot_food_bar", "hot_bar", (272, 346), 220, 78),
        ("slurpee_machine", "slurpee", (199, 398), 105, 56),
        ("checkout_counter", "checkout", (233, 396), 186, 94),
    ]:
        match = re.search(rf'{name}\.png"\), Vector2\(([\d.]+), ([\d.]+)\), Vector2\((\d+), (\d+)\)', source)
        u, v, ax, ay = map(float, match.groups())
        require((ax, ay) == anchor, name + " anchor")
        origin = re.search(rf"def {function}\(\):\n.*?a\.origin=\((\d+),(\d+)\)", art)
        dx, dy = int(origin[1]) - ax * .625, int(origin[2]) - ay * .625
        u += (dy + dx / 2) / 48
        v += (dy - dx / 2) / 48
        bounds.append((name, u, v, u + width / 48, v + depth / 48))

    def point(name):
        m = re.search(rf"const {name} := Vector2\(([\d.]+), ([\d.]+)\)", source)
        return tuple(map(float, m.groups()))

    entry, cross = point("ENTRY"), point("CROSS")
    raw = source.split("const BROWSE := [")[1].split("]")[0]
    browse = [tuple(map(float, p)) for p in re.findall(r"Vector2\(([\d.]+), ([\d.]+)\)", raw)]
    routes = []
    for spot in browse:
        turn = (cross[0], spot[1])
        routes.append([entry, (1.55, 9), (1.55, cross[1]), cross, turn, spot])
        for index in range(3):
            x = 5.95 - index * 1.48
            routes.append([spot, turn, cross, (x, cross[1]), (x, 8.55), (5.95, 8.55)])
    routes.append([(5.95, 8.55), (5.95, 9.75), (3.5, 9.75), entry])
    for route in routes:
        for a, b in zip(route, route[1:]):
            steps = max(1, math.ceil(math.dist(a, b) * 16))
            for i in range(steps + 1):
                x, y = (a[j] + (b[j] - a[j]) * i / steps for j in range(2))
                require(0 <= x <= 10 and 0 <= y <= 10, f"Left floor at {x}, {y}")
                for name, left, top, right, bottom in bounds:
                    require(not (left <= x <= right and top <= y <= bottom), f"Route intersects {name}")
    return len(routes)


def main():
    config = ROOT / "project.godot"
    expected = ['config/features=PackedStringArray("4.3", "GL Compatibility")',
                'run/main_scene="res://scenes/MainStore.tscn"', 'window/stretch/mode="canvas_items"',
                'window/stretch/aspect="expand"', 'viewport_width=1080', 'viewport_height=1920',
                'window_width_override=450', 'window_height_override=800', 'window/handheld/orientation=1']
    require(all(value in contents(config) for value in expected), "Invalid mobile project settings")
    seen, pending = set(), [config]
    while pending:
        path = pending.pop()
        if path in seen:
            continue
        seen.add(path)
        if path.suffix != ".png":
            pending.extend(resources(path))
    require(len(ASSETS) == 19 and ASSETS | SCRIPTS | {SCENE} <= seen, "Unreachable resource")
    nodes = verify_scene()
    methods = sum(verify_script(path) for path in SCRIPTS)
    save = contents(ROOT / "scripts/SaveManager.gd")
    tabs = ast.literal_eval(save.split("const TABS := ")[1].split("\nvar ")[0])
    require(len(tabs) == 9 and sum(t[1] for t in tabs) == 22299 and
            [t[1] for t in tabs if t[2] == 23] == [100, 40], "Default tab ledger")
    routes = verify_routes()
    print(f"PASS: {len(seen)} reachable files, {nodes} scene nodes, {len(ASSETS)} PNGs, "
          f"{len(SCRIPTS)} scripts / {methods} functions, {len(tabs)} tabs and {routes} route cases.")


if __name__ == "__main__":
    INVENTORY = {p.relative_to(ROOT).as_posix() for p in ROOT.rglob("*") if p.is_file()}
    main()
