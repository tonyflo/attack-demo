#!/usr/bin/env bash
# Run with Bash or paste this entire file into the Ubuntu workspace terminal.
bash <<'KASM_DEMO'
set -euo pipefail

desktop_dir="$HOME/Desktop"
mkdir -p "$desktop_dir"
demo_dir="$(mktemp -d "$desktop_dir/KASM DEMO.XXXXXX")"
simulation="$demo_dir/Start simulation.html"

printf 'Created inside this Ubuntu workspace at %s.\n' "$(date '+%Y-%m-%d %H:%M:%S')" \
  > "$demo_dir/Session proof.txt"

cat > "$demo_dir/wallpaper.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="1600" height="900" viewBox="0 0 1600 900">
  <rect width="1600" height="900" fill="#8b142c"/>
  <g fill="#fff4f5" font-family="sans-serif" text-anchor="middle">
    <text x="800" y="413" font-weight="bold" font-size="86">RANSOMWARE SIMULATION</text>
    <text x="800" y="507" font-size="42">Kasm demo workspace</text>
  </g>
</svg>
SVG

cat > "$simulation" <<'HTML'
<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy"
      content="default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; form-action 'none'; base-uri 'none'">
<title>Ransomware simulation</title>
<style>
  :root {
    color-scheme: dark;
    font-family: system-ui, sans-serif;
    color: #fff1f2;
    background: #160b11;
    --muted: #dbc0c6;
    --line: #58313d;
    --red: #ff647e;
  }
  * { box-sizing: border-box; }
  body { margin: 0; min-height: 100vh; display: grid; place-items: center; }
  body.finished { background: radial-gradient(ellipse at 18% 48%, #711426, #160b11 73%); }
  main { width: min(1120px, calc(100% - 48px)); padding: 34px 0; }
  header {
    display: flex;
    gap: 12px 18px;
    flex-wrap: wrap;
    align-items: center;
    margin-bottom: 20px;
    color: var(--muted);
    font-size: 15px;
  }
  .label {
    border: 1px solid #af5465;
    background: #461927;
    color: #fff1f2;
    padding: 7px 11px;
    border-radius: 5px;
    font-weight: 750;
    letter-spacing: 0.065em;
  }
  .grid { display: grid; grid-template-columns: 1.1fr 1fr; gap: 16px; align-items: stretch; }
  .warning, .files {
    background: #21131c;
    border: 1px solid var(--line);
    border-radius: 12px;
    padding: clamp(20px, 3vw, 38px);
  }
  .warning { border-top: 3px solid var(--red); }
  .finished .warning { background: #350e1a; border-color: #dd3c59; }
  .status, .timer-label, .file-header {
    font: 700 14px ui-monospace, monospace;
    letter-spacing: 0.075em;
  }
  .status { color: var(--red); }
  h1 {
    font-size: clamp(36px, 5.1vw, 72px);
    line-height: 0.99;
    letter-spacing: -0.06em;
    margin: 19px 0 15px;
    max-width: 12ch;
  }
  p { line-height: 1.5; color: var(--muted); margin: 0; }
  .timer { margin: 26px 0; }
  .timer-label { color: var(--muted); margin-bottom: 4px; }
  .clock {
    color: var(--red);
    font: 800 clamp(42px, 5vw, 68px)/1 ui-monospace, monospace;
    letter-spacing: -0.06em;
  }
  button {
    background: #ff647e;
    color: #210c14;
    font: inherit;
    font-weight: 750;
    border: 0;
    border-radius: 6px;
    padding: 11px 17px;
    cursor: pointer;
  }
  button:disabled { opacity: 0.58; cursor: default; }
  button:focus-visible { outline: 2px solid #fff1f2; outline-offset: 4px; }
  .file-header { display: flex; gap: 8px; justify-content: space-between; color: var(--muted); }
  #file-count { color: #fff1f2; white-space: nowrap; }
  progress {
    width: 100%;
    height: 9px;
    margin: 14px 0 12px;
    border: 0;
    border-radius: 100px;
    color: var(--red);
    background: #412733;
    accent-color: var(--red);
  }
  progress::-webkit-progress-bar { background: #412733; border-radius: 100px; }
  progress::-webkit-progress-value { background: var(--red); border-radius: 100px; }
  ul { list-style: none; padding: 0; margin: 0; }
  li {
    display: grid;
    grid-template-columns: 1fr auto;
    align-items: center;
    gap: 8px;
    min-height: 47px;
    padding: 9px 0;
    border-bottom: 1px solid var(--line);
    font: 500 clamp(13px, 1.6vw, 17px) ui-monospace, monospace;
  }
  li span:first-child { overflow-wrap: anywhere; }
  li:last-child { border-bottom: 0; }
  .file-state { color: var(--muted); font-weight: 700; font-size: 12px; }
  li.locked { color: #ffb0be; }
  li.locked .file-state { color: var(--red); }
  @media (max-width: 690px) {
    main { width: calc(100% - 24px); padding: 16px 0; }
    .grid { grid-template-columns: 1fr; }
    h1 { max-width: none; }
  }
</style>
<main>
  <header><span class="label">RANSOMWARE SIMULATION</span><span>Kasm Ubuntu workspace</span></header>
  <div class="grid">
    <section class="warning" aria-labelledby="heading">
      <div id="status" class="status" aria-live="polite">READY</div>
      <h1 id="heading">File lock simulation</h1>
      <p id="description">Watch a mock file list change as the simulated attack runs.</p>
      <div class="timer">
        <div class="timer-label">DEMO COUNTDOWN</div>
        <div id="clock" class="clock">00:30</div>
      </div>
      <button type="button" id="start">Start simulation</button>
    </section>
    <section class="files" aria-label="Sample file preview">
      <div class="file-header"><span>SAMPLE FILES</span><span id="file-count">0 / 6 locked</span></div>
      <progress id="progress" max="6" value="0" aria-label="Simulated file lock progress"></progress>
      <ul id="file-list"></ul>
    </section>
  </div>
</main>
<script>
  const sampleFiles = ["project-notes.txt", "shot-list.txt", "voiceover.txt", "budget.csv", "asset-list.txt", "edit-notes.txt"];
  const button = document.getElementById("start");
  const fileList = document.getElementById("file-list");
  const fileCount = document.getElementById("file-count");
  const progress = document.getElementById("progress");
  const status = document.getElementById("status");
  const heading = document.getElementById("heading");
  const description = document.getElementById("description");
  const clock = document.getElementById("clock");
  let countdownId;

  // These rows are screen props. They never reference files on disk.
  const rows = sampleFiles.map((name) => {
    const row = document.createElement("li");
    const fileName = document.createElement("span");
    const fileState = document.createElement("span");
    fileState.className = "file-state";
    fileName.textContent = name;
    fileState.textContent = "READY";
    row.append(fileName, fileState);
    fileList.append(row);
    return { row, fileName, fileState, name };
  });

  button.addEventListener("click", () => {
    clearInterval(countdownId);
    document.body.classList.remove("finished");
    button.disabled = true;
    button.textContent = "Simulation running";
    status.textContent = "SIMULATED LOCK IN PROGRESS";
    heading.textContent = "Locking sample files";
    description.textContent = "The preview shows each file as it is marked locked.";
    progress.value = 0;
    fileCount.textContent = "0 / " + rows.length + " locked";
    clock.textContent = "00:30";
    rows.forEach(({ row, fileName, fileState, name }) => {
      row.classList.remove("locked");
      fileName.textContent = name;
      fileState.textContent = "READY";
    });

    let locked = 0;
    function showNextFile() {
      const { row, fileName, fileState, name } = rows[locked];
      row.classList.add("locked");
      fileName.textContent = name + ".locked";
      fileState.textContent = "LOCKED";
      locked += 1;
      progress.value = locked;
      fileCount.textContent = locked + " / " + rows.length + " locked";
      if (locked < rows.length) {
        setTimeout(showNextFile, 520);
        return;
      }

      document.body.classList.add("finished");
      status.textContent = "SIMULATED RANSOMWARE WARNING";
      heading.textContent = "YOUR FILES ARE LOCKED";
      description.textContent = "The sample files are marked locked. Delete the Kasm session to discard this workspace.";
      button.textContent = "Replay simulation";
      button.disabled = false;
      let seconds = 30;
      countdownId = setInterval(() => {
        seconds -= 1;
        clock.textContent = "00:" + String(seconds).padStart(2, "0");
        if (seconds === 0) clearInterval(countdownId);
      }, 1000);
    }
    setTimeout(showNextFile, 520);
  });
</script>
</html>
HTML

# Apply the visible wallpaper change when running on an Xfce desktop.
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

printf 'Demo folder: %s\n' "$demo_dir"
printf 'Simulation page: %s\n' "$simulation"
if command -v xdg-open >/dev/null 2>&1; then
  xdg-open "$simulation" ||
    printf 'Open the simulation page above in your Ubuntu browser.\n' >&2
fi
KASM_DEMO
