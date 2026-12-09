#!/usr/bin/env bash
# Run in an Ubuntu desktop terminal. The file-lock sequence is a visual simulation.
bash <<'UBUNTU_DEMO'
set -euo pipefail

desktop_dir="$HOME/Desktop"
mkdir -p "$desktop_dir"
demo_dir="$(mktemp -d "$desktop_dir/SESSION DEMO.XXXXXX")"
simulation="$demo_dir/Start simulation.py"

printf 'Created inside this Ubuntu session at %s.\n' "$(date '+%Y-%m-%d %H:%M:%S')" \
  > "$demo_dir/Session proof.txt"

cat > "$demo_dir/wallpaper.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="1600" height="900" viewBox="0 0 1600 900">
  <rect width="1600" height="900" fill="#8b142c"/>
  <g fill="#fff4f5" font-family="sans-serif" text-anchor="middle">
    <text x="800" y="413" font-weight="bold" font-size="86">RANSOMWARE SIMULATION</text>
    <text x="800" y="507" font-size="42">Ubuntu demo session</text>
  </g>
</svg>
SVG

cat > "$simulation" <<'PY'
"""Display the simulated file-lock sequence in a native GTK 3 window."""
import ctypes as C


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
    ("gtk_style_context_remove_class", None, Pointer, String),
    ("gtk_css_provider_new", Pointer),
    ("gtk_css_provider_load_from_data", Integer, Pointer, String, C.c_ssize_t, Pointer),
    ("gtk_style_context_add_provider_for_screen", None, Pointer, Pointer, Unsigned),
    ("gtk_progress_bar_new", Pointer),
    ("gtk_progress_bar_set_fraction", None, Pointer, C.c_double),
])
bind(gdk, [("gdk_screen_get_default", Pointer)])
bind(glib, [
    ("g_timeout_add", Unsigned, Unsigned, Timer, Pointer),
    ("g_source_remove", Integer, Unsigned),
])
bind(gobject, [
    ("g_signal_connect_data", C.c_ulong, Pointer, String, Pointer, Pointer, Pointer, Integer),
])

CSS = b"""
#simulation { background-color: #160b11; color: #fff1f2; }
#simulation.finished { background-color: #31101d; }
#simulation label { color: #fff1f2; }
#simulation .badge {
  color: #fff1f2; background-color: #642236; border: 1px solid #b85a6f;
  border-radius: 5px; padding: 6px 10px; font-weight: bold;
}
#simulation .muted { color: #dbc0c6; }
#simulation .panel { background-color: #21131c; border: 1px solid #58313d; border-radius: 10px; }
#simulation.finished .warning { background-color: #380e1c; border-color: #df405d; }
#simulation .status, #simulation .clock, #simulation .locked { color: #ff7189; }
#simulation .status, #simulation .count, #simulation .file { font-family: monospace; }
#simulation .headline { font-size: 45px; font-weight: bold; }
#simulation .clock { font-family: monospace; font-size: 59px; font-weight: bold; }
#simulation .file { font-size: 16px; }
#simulation .count { font-size: 15px; font-weight: bold; }
#simulation button {
  background-image: none; background-color: #ff647e; border-color: #ff647e;
  padding: 7px 14px; box-shadow: none; text-shadow: none; font-weight: bold;
}
#simulation button label { color: #210c14; }
#simulation progressbar trough { min-height: 8px; background-color: #412733; }
#simulation progressbar progress { min-height: 8px; background-color: #ff647e; }
"""

SAMPLE_FILES = (
    "project-notes.txt", "shot-list.txt", "voiceover.txt",
    "budget.csv", "asset-list.txt", "edit-notes.txt",
)
HORIZONTAL, VERTICAL = 0, 1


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


class Simulation:
    def __init__(self):
        self.locked = 0
        self.seconds = 30
        self.clock_source = 0
        self.file_rows = []

        self.window = gtk.gtk_window_new(0)
        gtk.gtk_widget_set_name(self.window, b"simulation")
        gtk.gtk_window_set_title(self.window, b"Ransomware simulation")
        gtk.gtk_window_set_default_size(self.window, 1050, 570)
        gtk.gtk_window_set_position(self.window, 1)
        self.window_style = gtk.gtk_widget_get_style_context(self.window)

        root = gtk.gtk_box_new(VERTICAL, 16)
        gtk.gtk_container_set_border_width(root, 23)
        gtk.gtk_container_add(self.window, root)
        header = gtk.gtk_box_new(HORIZONTAL, 15)
        pack(header, label("RANSOMWARE SIMULATION", b"badge"))
        pack(header, label("Ubuntu desktop", b"muted"))
        pack(root, header)

        panels = gtk.gtk_box_new(HORIZONTAL, 16)
        gtk.gtk_box_set_homogeneous(panels, True)
        pack(root, panels, True)

        warning = gtk.gtk_box_new(VERTICAL, 14)
        gtk.gtk_container_set_border_width(warning, 23)
        style(warning, b"panel")
        style(warning, b"warning")
        pack(panels, warning, True)
        self.status = label("READY", b"status")
        self.heading = label("File lock\nsimulation", b"headline")
        self.description = label("A visual simulation using made-up filenames.", b"muted")
        gtk.gtk_label_set_line_wrap(self.description, True)
        self.clock = label("00:30", b"clock")
        self.button = gtk.gtk_button_new_with_label(b"Start simulation")
        for widget in (self.status, self.heading, self.description,
                       label("DEMO COUNTDOWN", b"muted"), self.clock, self.button):
            pack(warning, widget)

        files = gtk.gtk_box_new(VERTICAL, 15)
        gtk.gtk_container_set_border_width(files, 23)
        style(files, b"panel")
        pack(panels, files, True)
        file_header = gtk.gtk_box_new(HORIZONTAL, 8)
        pack(file_header, label("SAMPLE FILES", b"count"), True)
        self.count = label("0 / 6 locked", b"count")
        pack(file_header, self.count)
        pack(files, file_header)
        self.progress = gtk.gtk_progress_bar_new()
        pack(files, self.progress)
        for name in SAMPLE_FILES:
            row = gtk.gtk_box_new(HORIZONTAL, 8)
            filename = label(name, b"file")
            state = label("READY", b"muted")
            pack(row, filename, True)
            pack(row, state)
            pack(files, row)
            self.file_rows.append((filename, state))

        self.start_callback = Signal(self.start)
        self.close_callback = Signal(self.close)
        self.file_callback = Timer(self.show_next_file)
        self.clock_callback = Timer(self.tick_clock)
        gobject.g_signal_connect_data(self.button, b"clicked", self.start_callback, None, None, 0)
        gobject.g_signal_connect_data(self.window, b"destroy", self.close_callback, None, None, 0)

    def start(self, _widget, _data):
        if self.clock_source:
            glib.g_source_remove(self.clock_source)
            self.clock_source = 0
        self.locked = 0
        self.seconds = 30
        gtk.gtk_style_context_remove_class(self.window_style, b"finished")
        gtk.gtk_widget_set_sensitive(self.button, False)
        gtk.gtk_button_set_label(self.button, b"Simulation running")
        set_text(self.status, "SIMULATED LOCK IN PROGRESS")
        set_text(self.heading, "Locking\nsample files")
        set_text(self.description, "The file list shows the simulated lock sequence.")
        set_text(self.clock, "00:30")
        set_text(self.count, "0 / 6 locked")
        gtk.gtk_progress_bar_set_fraction(self.progress, 0)
        for name, (filename, state) in zip(SAMPLE_FILES, self.file_rows):
            gtk.gtk_style_context_remove_class(gtk.gtk_widget_get_style_context(state), b"locked")
            set_text(filename, name)
            set_text(state, "READY")
        glib.g_timeout_add(520, self.file_callback, None)

    def show_next_file(self, _data):
        filename, state = self.file_rows[self.locked]
        set_text(filename, SAMPLE_FILES[self.locked] + ".locked")
        set_text(state, "LOCKED")
        style(state, b"locked")
        self.locked += 1
        set_text(self.count, f"{self.locked} / {len(SAMPLE_FILES)} locked")
        gtk.gtk_progress_bar_set_fraction(self.progress, self.locked / len(SAMPLE_FILES))
        if self.locked < len(SAMPLE_FILES):
            return True
        gtk.gtk_style_context_add_class(self.window_style, b"finished")
        set_text(self.status, "SIMULATED RANSOMWARE WARNING")
        set_text(self.heading, "YOUR FILES\nARE LOCKED")
        set_text(self.description, "The sample files are marked locked. You can now delete this Ubuntu session.")
        gtk.gtk_button_set_label(self.button, b"Replay simulation")
        gtk.gtk_widget_set_sensitive(self.button, True)
        self.clock_source = glib.g_timeout_add(1000, self.clock_callback, None)
        return False

    def tick_clock(self, _data):
        self.seconds -= 1
        set_text(self.clock, f"00:{self.seconds:02d}")
        if self.seconds:
            return True
        self.clock_source = 0
        return False

    def close(self, _window, _data):
        gtk.gtk_main_quit()


def main():
    if not gtk.gtk_init_check(None, None):
        raise SystemExit("Open Terminal from inside the Ubuntu desktop and run the launcher there.")
    provider = gtk.gtk_css_provider_new()
    gtk.gtk_css_provider_load_from_data(provider, CSS, -1, None)
    gtk.gtk_style_context_add_provider_for_screen(gdk.gdk_screen_get_default(), provider, 600)
    simulation = Simulation()
    gtk.gtk_widget_show_all(simulation.window)
    gtk.gtk_main()


if __name__ == "__main__":
    main()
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

printf 'Demo folder on Desktop: %s\n' "$(basename "$demo_dir")"
exec python3 "$simulation"
UBUNTU_DEMO
