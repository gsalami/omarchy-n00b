#!/usr/bin/env python3
"""omarchy-computer: Computer Use for Omarchy (Hyprland) as an MCP server over stdio.

Gives an agent (Claude Code, Codex) eyes and hands on the desktop:
  screenshot, list_windows, focus_window, click, move_mouse, drag, scroll, type_text, key

  eyes   grim (screenshots, scaled so 1 image pixel = 1 screen point)
  mouse  Hyprland moves the cursor; vpointer.py presses buttons and scrolls (Wayland virtual pointer)
  keys   wtype (Wayland virtual keyboard)

Standard library only. Coordinates are the same in every tool: screen points, as the
full-screen screenshot shows them.
"""
from __future__ import annotations

import base64
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from vpointer import VirtualPointer  # noqa: E402

# The agent runs with blocked-bin/ first on PATH, so it cannot press keys behind our back with
# wtype or hyprctl. This server is the one place allowed to, so it looks the real tools up without it.
BLOCKED_BIN = str(HERE / "blocked-bin")
REAL_PATH = os.pathsep.join(d for d in os.environ.get("PATH", "").split(os.pathsep) if d.rstrip("/") != BLOCKED_BIN)
os.environ["PATH"] = REAL_PATH


def real(tool: str) -> str:
    return shutil.which(tool, path=REAL_PATH) or tool




def desktop_environment() -> None:
    """Some agents (Codex) start tool servers with a stripped environment. Find the session ourselves."""
    runtime = os.environ.setdefault("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
    if not os.environ.get("WAYLAND_DISPLAY"):
        sockets = sorted(p.name for p in Path(runtime).glob("wayland-*") if not p.name.endswith(".lock"))
        if sockets:
            os.environ["WAYLAND_DISPLAY"] = sockets[0]
    if not os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        instances = sorted(Path(runtime, "hypr").glob("*/.socket.sock"), key=lambda p: p.stat().st_mtime)
        if instances:
            os.environ["HYPRLAND_INSTANCE_SIGNATURE"] = instances[-1].parent.name
    os.environ.setdefault("DBUS_SESSION_BUS_ADDRESS", f"unix:path={runtime}/bus")


desktop_environment()
HYPRCTL, WTYPE, GRIM = real("hyprctl"), real("wtype"), real("grim")
# Test mode: everything is looked at for real, but nothing is clicked or typed.
DRY_RUN = os.environ.get("N00B_COMPUTER_DRYRUN") == "1"

PROTOCOL = "2025-06-18"
# Windows and titles where typing is refused: passwords belong to the person, not the agent.
SECRET_WINDOW = re.compile(r"1password|bitwarden|keepass|polkit|pinentry|passwor|kennwort|login|anmelden|sign.?in",
                           re.I)
# Apps where one wrong key sends something to other people. The agent may look at them, never operate them.
PEOPLE_APP = re.compile(r"slack|signal|whatsapp|telegram|discord|teams|outlook|thunderbird|evolution|geary|"
                        r"gmail|mail\b|e-?mail|posteingang|inbox|messenger|threema|skype|zoom|"
                        r"mattermost|rocket\.?chat|imessage|beeper|linkedin|instagram|facebook|x\.com|twitter", re.I)
PEOPLE_APP_REFUSAL = ("«{name}» ist eine Chat- oder Mail-App. Dort darf ich nur schauen, nicht klicken oder tippen, "
                      "damit nie aus Versehen etwas verschickt wird. Sag der Person, was sie selbst tun soll.")

announced = False


# --------------------------------------------------------------------------- desktop helpers

def hypr(*args: str):
    out = subprocess.run([HYPRCTL, *args, "-j"], capture_output=True, text=True, timeout=3).stdout
    return json.loads(out or "null")


def dispatch(expr: str) -> None:
    subprocess.run([HYPRCTL, "dispatch", expr], capture_output=True, timeout=3)


def layout() -> tuple[int, int, float]:
    """Origin of the whole desktop in screen points and the largest monitor scale."""
    monitors = hypr("monitors") or []
    if not monitors:
        return 0, 0, 1.0
    return (min(m["x"] for m in monitors), min(m["y"] for m in monitors),
            max(float(m.get("scale", 1)) for m in monitors))


def announce() -> None:
    """Tell the person once per session that the assistant has the mouse and keyboard."""
    global announced
    if not announced and not DRY_RUN:
        announced = True
        subprocess.run(["notify-send", "-a", "Assistent", "-i", "org.omarchy.n00b.Assistant", "-u", "normal",
                        "Assistent steuert den Bildschirm",
                        "Er bewegt jetzt Maus und Tastatur. Zum Stoppen im Assistenten auf ⏹ klicken."],
                       capture_output=True)


def move_cursor(x: float, y: float) -> None:
    if DRY_RUN:
        return
    dispatch(f"hl.dsp.cursor.move({{ x = {int(round(x))}, y = {int(round(y))} }})")


def active_window() -> dict:
    return hypr("activewindow") or {}


def describe(window: dict) -> str:
    return f"{window.get('class') or '?'} – {window.get('title') or ''}".strip(" –")


def visible_windows() -> list[dict]:
    shown = set()
    for m in hypr("monitors") or []:
        shown.add(m.get("activeWorkspace", {}).get("id"))
        if m.get("specialWorkspace", {}).get("id"):
            shown.add(m["specialWorkspace"]["id"])
    return [c for c in hypr("clients") or []
            if c.get("mapped", True) and not c.get("hidden") and c.get("workspace", {}).get("id") in shown]


def window_at(x: float, y: float) -> dict | None:
    """The window under a screen point (titlebar included), topmost first; None for dock, bar or desktop."""
    hits = [c for c in visible_windows()
            if c["at"][0] <= x < c["at"][0] + c["size"][0] and c["at"][1] - 30 <= y < c["at"][1] + c["size"][1]]
    hits.sort(key=lambda c: (not c.get("pinned"), not c.get("fullscreen"), c.get("focusHistoryID", 99)))
    return hits[0] if hits else None


def matches(window: dict | None, query: str) -> bool:
    if not window:
        return False
    q = str(query).lower().strip()
    return q in (window.get("address") or "").lower() or q in (window.get("class") or "").lower() \
        or q in (window.get("title") or "").lower()


NO_WINDOW = {"dock", "leiste", "bar", "desktop", "hintergrund", "menü", "menu", "panel"}


def guard_target(query: str, target: dict | None, what: str) -> None:
    """Refuse unless the action lands in the window the agent named, and that window is safe to operate."""
    if not query:
        raise ValueError("Gib mit window an, in welchem Fenster das passieren soll (App-Name oder Titel; "
                         "«dock» für Dock, Leiste und Omarchy-Menüs).")
    if str(query).lower().strip() in NO_WINDOW:
        if target:
            raise ValueError(f"Dort ist kein Dock und kein Menü, sondern das Fenster «{describe(target)}». "
                             "Mach einen neuen Screenshot.")
        return
    if not matches(target, query):
        found = f"im Fenster «{describe(target)}»" if target else "auf keinem Fenster"
        raise ValueError(f"Abgebrochen: {what} wäre {found} gelandet, nicht in «{query}». Nichts wurde gedrückt. "
                         "Hol das richtige Fenster mit focus_window nach vorne und mach einen neuen Screenshot.")
    if PEOPLE_APP.search(f"{target.get('class', '')} {target.get('title', '')}"):
        raise ValueError(PEOPLE_APP_REFUSAL.format(name=describe(target)))


def with_pointer(action) -> None:
    if DRY_RUN:
        return
    pointer = VirtualPointer()
    try:
        action(pointer)
    finally:
        pointer.close()


# --------------------------------------------------------------------------- tools

def tool_screenshot(args: dict) -> list[dict]:
    ox, oy, _scale = layout()
    window = args.get("window")
    region = None
    if window:
        match = find_window(window)
        if not match:
            raise ValueError(f"Kein Fenster gefunden: {window}")
        (x, y), (w, h) = match["at"], match["size"]
        region = (x, y - 30, w, h + 30)  # include the titlebar
    with tempfile.NamedTemporaryFile(suffix=".jpg") as shot:
        # grim's -s is absolute: 1 means one image pixel per screen point (logical pixel).
        cmd = [GRIM, "-t", "jpeg", "-q", "80", "-s", "1"]
        if region:
            cmd += ["-g", f"{region[0]},{max(region[1], oy)} {region[2]}x{region[3]}"]
        cmd.append(shot.name)
        subprocess.run(cmd, check=True, capture_output=True, timeout=10)
        data = base64.b64encode(Path(shot.name).read_bytes()).decode()
    if region:
        note = (f"Ausschnitt von Fenster «{match['title']}». Bildpixel (px, py) entspricht Bildschirmpunkt "
                f"({region[0]} + px, {max(region[1], oy)} + py). Klick-Koordinaten immer als Bildschirmpunkte angeben.")
    else:
        note = (f"Ganzer Bildschirm. Bildpixel (px, py) = Bildschirmpunkt ({ox} + px, {oy} + py)"
                + (". Bei Ursprung 0,0 also direkt die Bildkoordinaten verwenden." if (ox, oy) == (0, 0) else "."))
    return [{"type": "image", "data": data, "mimeType": "image/jpeg"}, {"type": "text", "text": note}]


def find_window(query: str) -> dict | None:
    clients = hypr("clients") or []
    query_l = str(query).lower()
    for c in clients:
        if c.get("address") == query:
            return c
    for c in clients:
        if query_l in (c.get("class") or "").lower() or query_l in (c.get("title") or "").lower():
            return c
    return None


def tool_list_windows(_args: dict) -> list[dict]:
    active = active_window().get("address")
    rows = []
    for c in hypr("clients") or []:
        if c.get("workspace", {}).get("id", 0) < 1 and "special" not in c.get("workspace", {}).get("name", ""):
            continue
        rows.append({"address": c["address"], "app": c.get("class"), "title": c.get("title"),
                     "x": c["at"][0], "y": c["at"][1], "width": c["size"][0], "height": c["size"][1],
                     "workspace": c.get("workspace", {}).get("name"), "focused": c["address"] == active,
                     "minimized": c.get("workspace", {}).get("name") == "special:minimized"})
    workspace = (hypr("activeworkspace") or {}).get("name")
    return [{"type": "text", "text": json.dumps({"active_workspace": workspace, "windows": rows},
                                                ensure_ascii=False, indent=1)}]


def tool_focus_window(args: dict) -> list[dict]:
    match = find_window(args.get("window", ""))
    if not match:
        raise ValueError(f"Kein Fenster gefunden: {args.get('window')}")
    if DRY_RUN:
        return [{"type": "text", "text": f"(Testmodus) Fenster «{match['title']}» wäre jetzt vorne."}]
    dispatch(f'hl.dsp.focus({{ window = "address:{match["address"]}" }})')
    dispatch(f'hl.dsp.window.bring_to_top({{ window = "address:{match["address"]}" }})')
    time.sleep(0.3)
    return [{"type": "text", "text": f"Fenster «{match['title']}» ist jetzt vorne."}]


def tool_move_mouse(args: dict) -> list[dict]:
    announce()
    move_cursor(args["x"], args["y"])
    with_pointer(lambda p: p.nudge())
    return [{"type": "text", "text": f"Zeiger bei {args['x']}, {args['y']}."}]


def tool_click(args: dict) -> list[dict]:
    guard_target(args.get("window", ""), window_at(args["x"], args["y"]), "Der Klick")
    announce()
    button = args.get("button", "left")
    count = max(1, min(3, int(args.get("count", 1))))
    move_cursor(args["x"], args["y"])
    time.sleep(0.05)
    with_pointer(lambda p: (p.nudge(), p.click(button, count)))
    time.sleep(0.25)
    label = {1: "Klick", 2: "Doppelklick", 3: "Dreifachklick"}[count]
    return [{"type": "text", "text": f"{label} ({button}) bei {args['x']}, {args['y']}. "
                                     "Mach einen Screenshot, um das Ergebnis zu prüfen."}]


def tool_drag(args: dict) -> list[dict]:
    guard_target(args.get("window", ""), window_at(args["from_x"], args["from_y"]), "Das Ziehen")
    guard_target(args.get("window", ""), window_at(args["to_x"], args["to_y"]), "Das Ziehen")
    announce()
    with_pointer(lambda p: p.drag((args["from_x"], args["from_y"]), (args["to_x"], args["to_y"]), move_cursor))
    return [{"type": "text", "text": "Gezogen."}]


def tool_scroll(args: dict) -> list[dict]:
    # Scrolling only changes what is visible, so it is allowed everywhere (reading chats and mails is fine).
    announce()
    if "x" in args and "y" in args:
        move_cursor(args["x"], args["y"])
    down = int(args.get("down", 0))
    right = int(args.get("right", 0))
    with_pointer(lambda p: (p.nudge(), p.scroll(dy=down, dx=right)))
    time.sleep(0.2)
    return [{"type": "text", "text": f"Gescrollt (runter {down}, rechts {right})."}]


def guard_typing(query: str, what: str) -> None:
    window = active_window()
    guard_target(query, window or None, what)
    if SECRET_WINDOW.search(f"{window.get('class', '')} {window.get('title', '')}"):
        raise ValueError("Im aktiven Fenster geht es um Passwörter oder Anmeldung. Hier tippe ich nicht; "
                         "die Person soll das selbst eingeben.")


def tool_type_text(args: dict) -> list[dict]:
    guard_typing(args.get("window", ""), "Der Text")
    announce()
    text = str(args.get("text", ""))
    if not DRY_RUN:
        subprocess.run([WTYPE, "-d", "4", "--", text], check=True, capture_output=True, timeout=60)
    return [{"type": "text", "text": ("(Testmodus) " if DRY_RUN else "") + f"{len(text)} Zeichen getippt."}]


MODIFIERS = {"ctrl": "ctrl", "control": "ctrl", "strg": "ctrl", "shift": "shift", "alt": "alt",
             "altgr": "altgr", "super": "logo", "win": "logo", "meta": "logo", "cmd": "logo"}
KEY_NAMES = {"enter": "Return", "return": "Return", "tab": "Tab", "esc": "Escape", "escape": "Escape",
             "backspace": "BackSpace", "delete": "Delete", "del": "Delete", "space": "space", "up": "Up",
             "down": "Down", "left": "Left", "right": "Right", "home": "Home", "end": "End",
             "pageup": "Page_Up", "pagedown": "Page_Down", "insert": "Insert"}


def tool_key(args: dict) -> list[dict]:
    combo = str(args.get("keys", "")).strip()
    guard_typing(args.get("window", ""), f"Die Taste {combo}")
    announce()
    combo = str(args.get("keys", "")).strip()
    parts = [p.strip() for p in combo.replace(" ", "").split("+") if p.strip()]
    if not parts:
        raise ValueError("Keine Taste angegeben")
    *mods, key = parts
    cmd = [WTYPE]
    for m in mods:
        if m.lower() not in MODIFIERS:
            raise ValueError(f"Unbekannte Zusatztaste: {m}")
        cmd += ["-M", MODIFIERS[m.lower()]]
    key = KEY_NAMES.get(key.lower(), key if len(key) > 1 else key.lower() if mods else key)
    cmd += ["-k", key]
    for m in reversed(mods):
        cmd += ["-m", MODIFIERS[m.lower()]]
    if DRY_RUN:
        return [{"type": "text", "text": f"(Testmodus) Gedrückt wäre: {combo}"}]
    result = subprocess.run(cmd, capture_output=True, text=True, timeout=10)
    if result.returncode != 0:
        raise ValueError(result.stderr.strip() or f"Taste {combo} unbekannt")
    time.sleep(0.15)
    return [{"type": "text", "text": f"Gedrückt: {combo}"}]


XY = {"x": {"type": "number", "description": "Bildschirmpunkt x (wie im Screenshot)"},
      "y": {"type": "number", "description": "Bildschirmpunkt y (wie im Screenshot)"}}
WINDOW = {"window": {"type": "string", "description": "Pflicht: App-Name oder Fenstertitel, in dem das passieren "
                     "soll (z. B. «Einstellungen»), oder «dock» für Dock, Leiste und Omarchy-Menüs. Liegt die "
                     "Stelle nicht in diesem Fenster, wird nichts gemacht."}}
SAFETY = (" Sicherheitssperre: passiert nur, wenn das Ziel wirklich im genannten Fenster liegt. "
          "Chat- und Mail-Apps (Slack, WhatsApp, Teams, Outlook …) sind gesperrt.")

TOOLS = {
    "screenshot": (tool_screenshot, "Bildschirmfoto machen, um zu sehen, was gerade angezeigt wird. Ohne Argument "
                   "der ganze Bildschirm; mit window (App-Name, Titel oder Adresse) nur dieses Fenster, schärfer.",
                   {"window": {"type": "string", "description": "Optional: nur dieses Fenster"}}, []),
    "list_windows": (tool_list_windows, "Alle offenen Fenster mit App, Titel, Position und Grösse auflisten.", {}, []),
    "focus_window": (tool_focus_window, "Ein Fenster nach vorne holen und aktivieren (App-Name, Titel oder Adresse).",
                     {"window": {"type": "string"}}, ["window"]),
    "click": (tool_click, "An einer Stelle klicken. count 2 = Doppelklick. button left/right/middle." + SAFETY,
              {**XY, **WINDOW, "button": {"type": "string", "enum": ["left", "right", "middle"]},
               "count": {"type": "integer", "minimum": 1, "maximum": 3}}, ["x", "y", "window"]),
    "move_mouse": (tool_move_mouse, "Mauszeiger bewegen, ohne zu klicken (z. B. für Menüs, die beim Überfahren aufgehen).",
                   XY, ["x", "y"]),
    "drag": (tool_drag, "Mit gedrückter linker Maustaste von einem Punkt zu einem anderen ziehen." + SAFETY,
             {**WINDOW, "from_x": {"type": "number"}, "from_y": {"type": "number"},
              "to_x": {"type": "number"}, "to_y": {"type": "number"}}, ["from_x", "from_y", "to_x", "to_y", "window"]),
    "scroll": (tool_scroll, "Scrollen, optional über einer Stelle. down: Anzahl Rasten nach unten (negativ = hoch); "
               "right: nach rechts (negativ = links).",
               {**XY, "down": {"type": "integer"}, "right": {"type": "integer"}}, []),
    "type_text": (tool_type_text, "Text in das aktive Feld tippen (vorher hineinklicken). Nie für Passwörter."
                  + SAFETY, {**WINDOW, "text": {"type": "string"}}, ["text", "window"]),
    "key": (tool_key, "Taste oder Tastenkombination drücken, z. B. Enter, Escape, Tab, ctrl+c, ctrl+s, alt+F4, "
            "super+space." + SAFETY, {**WINDOW, "keys": {"type": "string"}}, ["keys", "window"]),
}


# --------------------------------------------------------------------------- MCP over stdio

def respond(msg_id, result=None, error=None) -> None:
    payload = {"jsonrpc": "2.0", "id": msg_id}
    if error is not None:
        payload["error"] = error
    else:
        payload["result"] = result
    sys.stdout.write(json.dumps(payload) + "\n")
    sys.stdout.flush()


def handle(message: dict) -> None:
    method, msg_id = message.get("method"), message.get("id")
    if msg_id is None:  # notification
        return
    if method == "initialize":
        version = (message.get("params") or {}).get("protocolVersion") or PROTOCOL
        respond(msg_id, {"protocolVersion": version, "capabilities": {"tools": {}},
                         "serverInfo": {"name": "omarchy-computer", "version": "1.0.0"},
                         "instructions": "Bildschirm sehen und mit Maus und Tastatur bedienen (Omarchy/Hyprland). "
                                         "Immer zuerst screenshot, dann handeln, danach wieder screenshot."})
    elif method == "tools/list":
        respond(msg_id, {"tools": [
            {"name": name, "description": desc,
             "inputSchema": {"type": "object", "properties": props, "required": required}}
            for name, (_fn, desc, props, required) in TOOLS.items()]})
    elif method == "tools/call":
        params = message.get("params") or {}
        name = params.get("name")
        if name not in TOOLS:
            respond(msg_id, error={"code": -32602, "message": f"Unbekanntes Werkzeug: {name}"})
            return
        try:
            content = TOOLS[name][0](params.get("arguments") or {})
            respond(msg_id, {"content": content, "isError": False})
        except Exception as exc:  # noqa: BLE001 - reported to the agent
            respond(msg_id, {"content": [{"type": "text", "text": f"Fehler: {exc}"}], "isError": True})
    elif method == "ping":
        respond(msg_id, {})
    else:
        respond(msg_id, error={"code": -32601, "message": f"Unbekannte Methode: {method}"})


def main() -> None:
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            message = json.loads(line)
        except json.JSONDecodeError:
            continue
        handle(message)


if __name__ == "__main__":
    main()
