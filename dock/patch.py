#!/usr/bin/env python3
"""Teach a copy of Omarchy's dock two things for the n00b mode:

  * hovering an icon for a moment shows its name and a short description
  * right-clicking an app lists its desktop-file actions (e.g. «Aktuelles Fenster ablegen»)

Usage: patch.py <folder of the cloned dock>

Every change is anchored on text from the original DockWindow.qml. If Omarchy rewrites
the dock and an anchor is gone, nothing is written and the exit code is 1, so the caller
falls back to the unchanged built-in dock instead of a broken one.
"""
import sys
from pathlib import Path

MARK = "// n00b: "

EDITS = [
    # 1. state for the hover tip
    ("  property var dock: null\n", """  property var dock: null

  // n00b: the slot under the pointer, and whether its tip is showing yet.
  property Item tipSlot: null
  property bool tipShown: false
  function tipHover(slot, on) {
    if (on) {
      window.tipSlot = slot
      window.tipShown = false
      tipTimer.restart()
    } else if (window.tipSlot === slot) {
      tipTimer.stop()
      window.tipSlot = null
      window.tipShown = false
    }
  }
  Timer { id: tipTimer; interval: 350; onTriggered: window.tipShown = !!window.tipSlot }
"""),
    # 2. every slot reports hovering and can carry a tip
    ("    property alias mouse: mouse\n", """    property alias mouse: mouse
    // n00b: name and description shown on hover
    property string tip: ""
    property string tipDetail: ""
    onHoveredChanged: window.tipHover(slot, hovered)
"""),
    # 3. app icons take the tip from their desktop entry, windows without one from their title
    ("    property real pulse: 1\n", """    property real pulse: 1
    // n00b: tip from the desktop entry
    readonly property var tipEntry: window.dock && modelData ? window.dock.entryFor(modelData) : null
    tip: tipEntry && tipEntry.name ? tipEntry.name
      : modelData && modelData.windows && modelData.windows.length ? String(modelData.windows[0].title || key) : key
    tipDetail: tipEntry && tipEntry.comment ? tipEntry.comment : ""
"""),
    # 4. the grid button
    ("    id: appsSlot\n", """    id: appsSlot
    // n00b: tip for the grid button
    tip: "Alle Apps"
    tipDetail: "Jedes installierte Programm"
"""),
    # 5. the tip itself, drawn like the dock's menus, above (or beside) the hovered icon
    ("  BorderSurface {\n    id: menu\n", """  // n00b: hover tip
  BorderSurface {
    id: tipBox

    visible: window.contentShown && window.tipShown && !!window.tipSlot && window.tipSlot.tip !== ""
      && !window.menuOpen && !window.dragging
    width: Math.min(Style.space(320), tipColumn.implicitWidth) + padding * 2
    height: tipColumn.implicitHeight + padding * 2
    x: window.popupX(window.tipSlot, tipBox)
    y: window.popupY(window.tipSlot, tipBox)
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Style.normalBorderWidth)
    padding: Style.spacing.sm

    Column {
      id: tipColumn
      x: tipBox.contentLeftInset
      y: tipBox.contentTopInset
      spacing: 2

      Text {
        textFormat: Text.PlainText
        text: window.tipSlot ? window.tipSlot.tip : ""
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
      }

      Text {
        visible: text !== ""
        width: Math.min(implicitWidth, Style.space(320))
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: window.tipSlot ? window.tipSlot.tipDetail : ""
        color: Commons.Color.popups.text
        opacity: 0.75
        font.family: Style.font.family
        font.pixelSize: Math.round(Style.font.body * 0.9)
      }
    }
  }

  BorderSurface {
    id: menu
"""),
    # 6. desktop-file actions in the right-click menu, before «Quit»
    ("      MenuRow {\n        visible: menu.running\n", """      // n00b: the app's own shortcuts from its desktop file
      Repeater {
        model: menu.hasEntry && window.dock.entryFor(menu.item).actions ? window.dock.entryFor(menu.item).actions : []

        delegate: MenuRow {
          required property var modelData

          text: modelData.name
          onTriggered: modelData.execute()
        }
      }

      MenuRow {
        visible: menu.running
"""),
]


# A copied plugin counts as third-party and is not handed the shell's config, so without
# this it would forget the pinned apps and the position. It reads shell.json itself instead.
DOCK_EDITS = [
    ("  readonly property var dockConfig: shell && shell.shellConfig && shell.shellConfig.dock ? shell.shellConfig.dock : ({})\n",
     """  readonly property var dockConfig: shell && shell.shellConfig && shell.shellConfig.dock ? shell.shellConfig.dock : n00bUserDock
  // n00b: settings read straight from shell.json, since a copied plugin is not given them
  property var n00bUserDock: ({})
  property var n00bDefaultDock: ({})
  function n00bParse(text) {
    try { var data = JSON.parse(text); return data && data.dock ? data.dock : ({}) } catch (e) { return ({}) }
  }
  FileView {
    path: Quickshell.env("HOME") + "/.config/omarchy/shell.json"
    watchChanges: true
    printErrors: false
    onLoaded: root.n00bUserDock = root.n00bParse(text())
    onFileChanged: reload()
  }
  FileView {
    path: "/usr/share/omarchy/config/omarchy/shell.json"
    watchChanges: true
    printErrors: false
    onLoaded: root.n00bDefaultDock = root.n00bParse(text())
    onFileChanged: reload()
  }
"""),
    ("  readonly property var defaultDockConfig: shell && shell.defaultsConfig && shell.defaultsConfig.dock ? shell.defaultsConfig.dock : ({})\n",
     "  readonly property var defaultDockConfig: shell && shell.defaultsConfig && shell.defaultsConfig.dock ? shell.defaultsConfig.dock : n00bDefaultDock\n"),
    # A copied plugin is not handed the shell's app library either (only menu plugins get
    # it): clicks on apps did nothing and «Alle Apps» stayed empty. Bring a small one along.
    ("  readonly property var appLibrary: shell ? shell.appLibrary : null\n",
     """  readonly property var appLibrary: shell && shell.appLibrary ? shell.appLibrary : n00bLibrary
  // n00b: own app list, since a copied dock is not given the shell's
  QtObject {
    id: n00bLibrary
    signal appsChanged()
    function entryName(entry) { return String((entry && entry.name) || (entry && entry.id) || "") }
    function entrySubtext(entry) { return String((entry && entry.genericName) || "") }
    function sortedEntries(query) {
      var q = String(query || "").toLowerCase().trim()
      var values = DesktopEntries.applications.values || []
      var rows = []
      for (var i = 0; i < values.length; i++) {
        var e = values[i]
        if (!e || e.noDisplay) continue
        var hay = [e.name, e.genericName, e.comment, e.id].join(" ").toLowerCase()
        if (q && q.split(/\\s+/).some(function(t) { return hay.indexOf(t) < 0 })) continue
        rows.push({ entry: e, key: entryName(e).toLowerCase() })
      }
      rows.sort(function(a, b) { return a.key < b.key ? -1 : a.key > b.key ? 1 : 0 })
      return rows
    }
    function iconSource(icon) {
      var value = String(icon || "")
      if (value.charAt(0) === "/") return "file://" + value
      return Quickshell.iconPath(value || "application-x-executable", "application-x-executable")
    }
    function refreshIcons() {}
    function remove(desktopId, name) {}
    function launch(desktopId, name) {
      var id = String(desktopId || "")
      if (!id) return
      var entry = DesktopEntries.byId(id)
      if (entry && entry.runInTerminal) {
        var words = (entry.command || []).filter(function(word) { return !/^%[a-zA-Z]$/.test(String(word)) })
        if (words.length > 0)
          Util.execDetached("omarchy-launch-tui " + words.map(function(word) { return Util.shellQuote(word) }).join(" "))
        return
      }
      Util.execDetached("uwsm-app -- gtk-launch " + Util.shellQuote(id + ".desktop"))
    }
  }
  Connections {
    target: DesktopEntries.applications
    function onValuesChanged() { n00bLibrary.appsChanged() }
  }
"""),
]


def apply(target: Path, edits) -> bool:
    text = target.read_text()
    if MARK in text:
        return True
    for anchor, replacement in edits:
        if text.count(anchor) != 1:
            print(f"{target.name}: Ankerstelle nicht eindeutig gefunden: {anchor.strip()[:60]!r}", file=sys.stderr)
            return False
        text = text.replace(anchor, replacement)
    target.write_text(text)
    return True


def main() -> int:
    folder = Path(sys.argv[1])
    # Check every anchor before writing anything.
    for name, edits in (("DockWindow.qml", EDITS), ("Dock.qml", DOCK_EDITS)):
        text = (folder / name).read_text()
        if MARK not in text and any(text.count(anchor) != 1 for anchor, _ in edits):
            print(f"{name}: passt nicht zu dieser Omarchy-Version", file=sys.stderr)
            return 1
    ok = apply(folder / "DockWindow.qml", EDITS) and apply(folder / "Dock.qml", DOCK_EDITS)
    print("angepasst" if ok else "fehlgeschlagen")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
