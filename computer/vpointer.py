"""Minimal Wayland virtual pointer (zwlr_virtual_pointer_v1), standard library only.

Hyprland can move the cursor itself (hl.dsp.cursor.move) but has no dispatcher for
clicks or scrolling. This speaks just enough of the Wayland wire protocol to press
buttons and scroll at the current cursor position, the way `wtype` does for keys.
No root, no uinput, no extra packages.
"""
from __future__ import annotations

import os
import socket
import struct
import time

BUTTONS = {"left": 0x110, "right": 0x111, "middle": 0x112}
AXIS_VERTICAL, AXIS_HORIZONTAL = 0, 1


def _fixed(value: float) -> int:
    return int(round(value * 256)) & 0xFFFFFFFF


def _string(text: str) -> bytes:
    data = text.encode() + b"\0"
    data += b"\0" * (-len(data) % 4)
    return struct.pack("<I", len(text) + 1) + data


class VirtualPointer:
    def __init__(self) -> None:
        runtime = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
        display = os.environ.get("WAYLAND_DISPLAY", "wayland-0")
        path = display if display.startswith("/") else os.path.join(runtime, display)
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.connect(path)
        self.next_id = 2
        self.buffer = b""

        registry = self._new_id()
        self._send(1, 1, struct.pack("<I", registry))          # wl_display.get_registry
        callback = self._new_id()
        self._send(1, 0, struct.pack("<I", callback))          # wl_display.sync

        manager_name = manager_version = None
        while True:
            obj, opcode, body = self._read_event()
            if obj == registry and opcode == 0:                 # wl_registry.global
                name, = struct.unpack_from("<I", body, 0)
                length, = struct.unpack_from("<I", body, 4)
                interface = body[8:8 + length - 1].decode()
                version, = struct.unpack_from("<I", body, 8 + length + (-length % 4))
                if interface == "zwlr_virtual_pointer_manager_v1":
                    manager_name, manager_version = name, version
            elif obj == callback:                               # wl_callback.done
                break
            elif obj == 1 and opcode == 0:                      # wl_display.error
                raise RuntimeError("Wayland-Fehler beim Verbinden")
        if manager_name is None:
            raise RuntimeError("Der Compositor bietet keinen virtuellen Zeiger an")

        self.manager = self._new_id()
        self._send(registry, 0, struct.pack("<I", manager_name) + _string("zwlr_virtual_pointer_manager_v1")
                   + struct.pack("<II", min(manager_version, 2), self.manager))
        self.pointer = self._new_id()
        self._send(self.manager, 0, struct.pack("<II", 0, self.pointer))  # create_virtual_pointer(seat=null)
        self._roundtrip()

    # wire ---------------------------------------------------------------
    def _new_id(self) -> int:
        self.next_id += 1
        return self.next_id - 1

    def _send(self, obj: int, opcode: int, body: bytes = b"") -> None:
        self.sock.sendall(struct.pack("<II", obj, ((8 + len(body)) << 16) | opcode) + body)

    def _read_event(self) -> tuple[int, int, bytes]:
        while len(self.buffer) < 8:
            self._recv()
        obj, word = struct.unpack_from("<II", self.buffer, 0)
        size, opcode = word >> 16, word & 0xFFFF
        while len(self.buffer) < size:
            self._recv()
        body, self.buffer = self.buffer[8:size], self.buffer[size:]
        return obj, opcode, body

    def _recv(self) -> None:
        chunk = self.sock.recv(4096)
        if not chunk:
            raise RuntimeError("Wayland-Verbindung geschlossen")
        self.buffer += chunk

    def _roundtrip(self) -> None:
        callback = self._new_id()
        self._send(1, 0, struct.pack("<I", callback))
        while True:
            obj, opcode, _body = self._read_event()
            if obj == callback:
                return
            if obj == 1 and opcode == 0:
                raise RuntimeError("Wayland-Fehler")

    @staticmethod
    def _now() -> int:
        return int(time.monotonic() * 1000) & 0xFFFFFFFF

    # pointer ------------------------------------------------------------
    def button(self, name: str = "left", pressed: bool = True) -> None:
        self._send(self.pointer, 2, struct.pack("<III", self._now(), BUTTONS[name], 1 if pressed else 0))
        self._send(self.pointer, 4)                              # frame

    def click(self, name: str = "left", count: int = 1) -> None:
        for i in range(count):
            self.button(name, True)
            time.sleep(0.03)
            self.button(name, False)
            if i + 1 < count:
                time.sleep(0.08)
        self._roundtrip()

    def nudge(self) -> None:
        """A tiny relative move there and back, so the app sees the pointer at its new place."""
        for dx in (1, -1):
            self._send(self.pointer, 0, struct.pack("<III", self._now(), _fixed(dx), _fixed(0)))
            self._send(self.pointer, 4)
        self._roundtrip()

    def scroll(self, dy: float = 0, dx: float = 0) -> None:
        """Scroll in notches; positive dy scrolls down."""
        for axis, value in ((AXIS_VERTICAL, dy), (AXIS_HORIZONTAL, dx)):
            if value:
                self._send(self.pointer, 5, struct.pack("<I", 0))  # axis_source(wheel)
                self._send(self.pointer, 7, struct.pack("<IIIi", self._now(), axis, _fixed(15 * value), int(value)))
        self._send(self.pointer, 4)
        self._roundtrip()

    def drag(self, start, end, move) -> None:
        """Press at start, move (via the given callback) to end, release."""
        move(*start)
        self.nudge()
        self.button("left", True)
        time.sleep(0.08)
        steps = 12
        for i in range(1, steps + 1):
            move(start[0] + (end[0] - start[0]) * i / steps, start[1] + (end[1] - start[1]) * i / steps)
            self.nudge()
            time.sleep(0.02)
        self.button("left", False)
        self._roundtrip()

    def close(self) -> None:
        try:
            self._send(self.pointer, 8)
            self._send(self.manager, 1)                          # manager.destroy
            self._roundtrip()
        finally:
            self.sock.close()
