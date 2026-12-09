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

