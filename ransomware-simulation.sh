#!/usr/bin/env bash
# Run in an Ubuntu desktop terminal. The file-lock sequence is a visual simulation.
(
set -euo pipefail

desktop_dir="$HOME/Desktop"
cache_dir="$HOME/.cache"
mkdir -p "$desktop_dir" "$cache_dir"
demo_dir="$(mktemp -d "$cache_dir/desktop-scene.XXXXXX")"
simulation="$demo_dir/File activity.py"

cat > "$demo_dir/wallpaper.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="1600" height="900" viewBox="0 0 1600 900">
  <rect width="1600" height="900" fill="#8b142c"/>
  <text x="800" y="465" fill="#fff4f5" font-family="sans-serif" text-anchor="middle"
        font-weight="bold" font-size="78">ACCESS RESTRICTED</text>
</svg>
SVG

cat > "$simulation" <<'PY'
"""Display the simulated file-lock sequence in a native GTK 3 window."""
import ctypes as C
from pathlib import Path
from random import randrange
from sys import argv, stdout
from time import strftime


def bind(library, definitions):
    """Declare the signatures of the native functions used by the demo."""
    for name, result, *parameters in definitions:
        function = getattr(library, name)
        function.restype = result
        function.argtypes = parameters


Pointer = C.c_void_p
Integer = C.c_int
Unsigned = C.c_uint
String = C.c_char_p
Signal = C.CFUNCTYPE(None, Pointer, Pointer)
Timer = C.CFUNCTYPE(Integer, Pointer)

try:
    gtk = C.CDLL("libgtk-3.so.0")
    gdk = C.CDLL("libgdk-3.so.0")
    glib = C.CDLL("libglib-2.0.so.0")
    gobject = C.CDLL("libgobject-2.0.so.0")
except OSError as error:
    raise SystemExit(f"The Ubuntu desktop's GTK 3 libraries could not be loaded: {error}")

bind(gtk, [
    ("gtk_init_check", Integer, Pointer, Pointer),
    ("gtk_main", None),
    ("gtk_main_quit", None),
    ("gtk_window_new", Pointer, Integer),
    ("gtk_window_set_title", None, Pointer, String),
    ("gtk_window_set_default_size", None, Pointer, Integer, Integer),
    ("gtk_window_set_position", None, Pointer, Integer),
    ("gtk_container_add", None, Pointer, Pointer),
    ("gtk_container_set_border_width", None, Pointer, Unsigned),
    ("gtk_box_new", Pointer, Integer, Integer),
    ("gtk_box_set_homogeneous", None, Pointer, Integer),
    ("gtk_box_pack_start", None, Pointer, Pointer, Integer, Integer, Unsigned),
    ("gtk_label_new", Pointer, String),
    ("gtk_label_set_xalign", None, Pointer, C.c_float),
    ("gtk_label_set_line_wrap", None, Pointer, Integer),
    ("gtk_label_set_text", None, Pointer, String),
    ("gtk_button_new_with_label", Pointer, String),
    ("gtk_button_set_label", None, Pointer, String),
    ("gtk_widget_set_sensitive", None, Pointer, Integer),
    ("gtk_widget_set_name", None, Pointer, String),
    ("gtk_widget_show_all", None, Pointer),
    ("gtk_widget_get_style_context", Pointer, Pointer),
    ("gtk_style_context_add_class", None, Pointer, String),
    ("gtk_css_provider_new", Pointer),
    ("gtk_css_provider_load_from_data", Integer, Pointer, String, C.c_ssize_t, Pointer),
    ("gtk_style_context_add_provider_for_screen", None, Pointer, Pointer, Unsigned),
    ("gtk_progress_bar_new", Pointer),
    ("gtk_progress_bar_set_fraction", None, Pointer, C.c_double),
])
bind(gdk, [("gdk_screen_get_default", Pointer)])
bind(glib, [("g_timeout_add", Unsigned, Unsigned, Timer, Pointer)])
bind(gobject, [
    ("g_signal_connect_data", C.c_ulong, Pointer, String, Pointer, Pointer, Pointer, Integer),
])

CSS = b"""
#simulation { background-color: #08110e; color: #edf7ed; }
#simulation label { color: #edf7ed; }
#simulation .badge {
  color: #ffd9d5; background-color: #37151a; border: 1px solid #af4347;
  border-radius: 5px; padding: 8px 13px;
  font-family: monospace; font-size: 21px; font-weight: bold;
}
#simulation .muted { color: #a7c5b1; font-size: 19px; }
#simulation .panel { background-color: #0d1914; border: 1px solid #3c624f; border-radius: 7px; }
#simulation .warning { background-color: #1a1416; border-color: #6d373d; }
#simulation.finished .warning { background-color: #2c1116; border-color: #de555e; }
#simulation .status, #simulation .count, #simulation .file,
#simulation .file-state, #simulation .headline, #simulation .clock { font-family: monospace; }
#simulation .status { color: #ff827a; font-size: 19px; font-weight: bold; }
#simulation .headline { color: #fff0ed; font-size: 67px; font-weight: bold; }
#simulation .clock { color: #ff686e; font-size: 88px; font-weight: bold; }
#simulation .file { color: #a5f7bb; font-size: 22px; }
#simulation .file-state { color: #a7c5b1; font-size: 17px; }
#simulation .locked { color: #ff827a; font-weight: bold; }
#simulation .count { color: #c8f5d7; font-size: 19px; font-weight: bold; }
#simulation .payment {
  background-image: none; background-color: #952d39; border-color: #da565e;
  padding: 8px 14px; box-shadow: none; text-shadow: none; font-weight: bold;
  font-family: monospace; font-size: 20px;
}
#simulation .payment:disabled { background-color: #3c2026; border-color: #69414a; }
#simulation .payment label { color: #fff0ed; }
#simulation progressbar trough {
  min-height: 8px; background-image: none; background-color: #20372b;
  border-color: #20372b; box-shadow: none;
}
#simulation progressbar progress {
  min-height: 8px; background-image: none; background-color: #70ed9d;
  border-color: #70ed9d; box-shadow: none;
}
"""

SAMPLE_FILES = (
    "Docs/notes.txt", "Docs/budget.csv", "Docs/brief.txt",
    "Docs/plan.txt", "Docs/tax-2025.pdf", "Docs/schedule.ics",
    "Work/draft.docx", "Work/orders.csv", "Work/report.pdf",
    "Work/hours.xlsx", "Work/invoice.pdf", "Work/contacts.csv",
    "Media/intro.wav", "Media/edit.mp4", "Media/shot-list.txt",
    "Media/voice.wav", "Media/cover.png", "Media/captions.srt",
    "Photos/pic-001.jpg", "Photos/pic-002.jpg", "Photos/cover.jpg",
    "Photos/album.zip", "Photos/family.png", "Photos/trip.jpg",
    "Projects/ideas.md", "Projects/tasks.txt", "Projects/outline.md",
    "Projects/plan.csv", "Projects/notes.txt", "Projects/log.txt",
    "Archive/jan.zip", "Archive/feb.zip", "Archive/mar.zip",
    "Archive/apr.zip", "Archive/backup.zip", "Archive/index.txt",
)
VISIBLE_FILE_ROWS = 8
FILE_INTERVAL_MS = 150
HORIZONTAL, VERTICAL = 0, 1
COUNTDOWN_SECONDS = 10 * 60
DESKTOP_PROPS = ("notes.txt.locked", "budget.csv.locked", "draft.docx.locked")
TERMINAL_LOCKED = "\033[91mLOCKED\033[0m" if stdout.isatty() else "LOCKED"


def set_text(widget, text):
    gtk.gtk_label_set_text(widget, text.encode())


def style(widget, name):
    gtk.gtk_style_context_add_class(gtk.gtk_widget_get_style_context(widget), name)


def label(text, css_class=None):
    widget = gtk.gtk_label_new(text.encode())
    gtk.gtk_label_set_xalign(widget, 0)
    if css_class:
        style(widget, css_class)
    return widget


def pack(box, widget, expand=False):
    gtk.gtk_box_pack_start(box, widget, expand, True, 0)


def panel(parent, spacing, css_class=None):
    frame = gtk.gtk_box_new(VERTICAL, 0)
    style(frame, b"panel")
    if css_class:
        style(frame, css_class)
    content = gtk.gtk_box_new(VERTICAL, spacing)
    gtk.gtk_container_set_border_width(content, 26)
    pack(frame, content, True)
    pack(parent, frame, True)
    return content


def countdown_text(seconds):
    minutes, seconds = divmod(seconds, 60)
    return f"{minutes:02d}:{seconds:02d}"


def create_desktop_props(desktop):
    for name in DESKTOP_PROPS:
        try:
            with (desktop / name).open("x", encoding="utf-8") as prop:
                prop.write("Placeholder created for a staged desktop demo.\n")
        except FileExistsError:
            continue


class Simulation:
    def __init__(self):
        self.locked = 0
        self.seconds = COUNTDOWN_SECONDS
        self.file_rows = []

        self.window = gtk.gtk_window_new(0)
        gtk.gtk_widget_set_name(self.window, b"simulation")
        gtk.gtk_window_set_title(self.window, b"System alert")
        gtk.gtk_window_set_default_size(self.window, 1120, 620)
        gtk.gtk_window_set_position(self.window, 1)
        self.window_style = gtk.gtk_widget_get_style_context(self.window)

        root = gtk.gtk_box_new(VERTICAL, 16)
        gtk.gtk_container_set_border_width(root, 23)
        gtk.gtk_container_add(self.window, root)
        header = gtk.gtk_box_new(HORIZONTAL, 15)
        pack(header, label("MALWARE INFECTION DETECTED", b"badge"))
        pack(root, header)

        panels = gtk.gtk_box_new(HORIZONTAL, 16)
        gtk.gtk_box_set_homogeneous(panels, True)
        pack(root, panels, True)

        warning = panel(panels, 18, b"warning")
        self.status = label("FILE LOCKING IN PROGRESS", b"status")
        self.heading = label("SYSTEM\nINFECTED", b"headline")
        self.description = label("File access is being restricted.", b"muted")
        gtk.gtk_label_set_line_wrap(self.description, True)
        self.clock = label(countdown_text(self.seconds), b"clock")
        amount = randrange(2500, 5001, 250)
        self.payment = gtk.gtk_button_new_with_label(("PAY $" + f"{amount:,}").encode())
        gtk.gtk_widget_set_sensitive(self.payment, False)
        style(self.payment, b"payment")
        for widget in (self.status, self.heading, self.description,
                       label("TIME REMAINING", b"muted"), self.clock, self.payment):
            pack(warning, widget)

        files = panel(panels, 17)
        file_header = gtk.gtk_box_new(HORIZONTAL, 8)
        pack(file_header, label("FILE ACTIVITY", b"count"), True)
        self.count = label(f"0 / {len(SAMPLE_FILES)} locked", b"count")
        pack(file_header, self.count)
        pack(files, file_header)
        self.progress = gtk.gtk_progress_bar_new()
        pack(files, self.progress)
        for _ in range(VISIBLE_FILE_ROWS):
            row = gtk.gtk_box_new(HORIZONTAL, 8)
            filename = label(" ", b"file")
            state = label(" ", b"file-state")
            style(state, b"locked")
            pack(row, filename, True)
            pack(row, state)
            pack(files, row)
            self.file_rows.append((filename, state))

        self.close_callback = Signal(self.close)
        self.payment_callback = Signal(self.show_payment_preview)
        self.file_callback = Timer(self.show_next_file)
        self.clock_callback = Timer(self.tick_clock)
        gobject.g_signal_connect_data(self.payment, b"clicked", self.payment_callback, None, None, 0)
        gobject.g_signal_connect_data(self.window, b"destroy", self.close_callback, None, None, 0)

    def start(self):
        glib.g_timeout_add(FILE_INTERVAL_MS, self.file_callback, None)

    def show_next_file(self, _data):
        current = SAMPLE_FILES[self.locked]
        self.locked += 1
        first_visible = max(0, self.locked - len(self.file_rows))
        for name, (filename, state) in zip(SAMPLE_FILES[first_visible:self.locked], self.file_rows):
            set_text(filename, "> " + name + ".locked")
            set_text(state, "LOCKED")
        set_text(self.count, f"{self.locked} / {len(SAMPLE_FILES)} locked")
        gtk.gtk_progress_bar_set_fraction(self.progress, self.locked / len(SAMPLE_FILES))
        try:
            print(f"[{strftime('%H:%M:%S')}] {TERMINAL_LOCKED}  {current}.locked", flush=True)
        except OSError:
            pass
        if self.locked < len(SAMPLE_FILES):
            return True
        gtk.gtk_style_context_add_class(self.window_style, b"finished")
        set_text(self.status, "ACCESS RESTRICTED")
        set_text(self.heading, "YOUR FILES\nARE LOCKED")
        set_text(self.description, "The files listed on this screen are unavailable.")
        gtk.gtk_widget_set_sensitive(self.payment, True)
        glib.g_timeout_add(1000, self.clock_callback, None)
        return False

    def show_payment_preview(self, _widget, _data):
        # Film prop. This handler only changes local text.
        set_text(self.description, "Staged payment preview. No funds were sent.")
        gtk.gtk_button_set_label(self.payment, b"PAYMENT PREVIEW")
        gtk.gtk_widget_set_sensitive(self.payment, False)

    def tick_clock(self, _data):
        self.seconds -= 1
        set_text(self.clock, countdown_text(self.seconds))
        return self.seconds > 0

    def close(self, _window, _data):
        gtk.gtk_main_quit()


def main(desktop):
    if not gtk.gtk_init_check(None, None):
        raise SystemExit("Open Terminal from inside the Ubuntu desktop and run the launcher there.")
    create_desktop_props(desktop)
    provider = gtk.gtk_css_provider_new()
    gtk.gtk_css_provider_load_from_data(provider, CSS, -1, None)
    gtk.gtk_style_context_add_provider_for_screen(gdk.gdk_screen_get_default(), provider, 600)
    simulation = Simulation()
    gtk.gtk_widget_show_all(simulation.window)
    simulation.start()
    gtk.gtk_main()


if __name__ == "__main__":
    main(Path(argv[1]))
PY

# Set the demo wallpaper in the current desktop session.
if command -v xfconf-query >/dev/null 2>&1 &&
   backdrop_properties="$(xfconf-query -c xfce4-desktop -l 2>/dev/null)"; then
  while IFS= read -r property; do
    case "$property" in
      /backdrop/*/last-image)
        xfconf-query -c xfce4-desktop -p "$property" -s "$demo_dir/wallpaper.svg" ||
          printf 'Could not set this wallpaper property: %s\n' "$property" >&2
        ;;
    esac
  done <<< "$backdrop_properties"
fi

exec python3 "$simulation" "$desktop_dir"
)
