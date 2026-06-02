param(
  [string]$AssetRoot = ".\shadow_match",
  [string]$OutFile = ".\shadow_match_review.html",
  [string]$Title = "Shadow Match Review",
  [string]$StoreKey = "shadowMatchReview.v1",
  [string]$ExpectedLabels = "ABCD",
  [string]$ExportFileName = "shadow_match_review.csv"
)

$ErrorActionPreference = "Stop"
$script:OutputRoot = Split-Path -Path ([System.IO.Path]::GetFullPath($OutFile)) -Parent

function Get-RelativeWebPath {
  param([string]$Path)
  $full = [System.IO.Path]::GetFullPath($Path)
  $base = [System.IO.Path]::GetFullPath($script:OutputRoot)
  if (-not $base.EndsWith([System.IO.Path]::DirectorySeparatorChar)) {
    $base += [System.IO.Path]::DirectorySeparatorChar
  }
  $uri = [System.Uri]::new($base)
  $rel = $uri.MakeRelativeUri([System.Uri]::new($full)).ToString()
  return [System.Uri]::UnescapeDataString($rel).Replace("\", "/")
}

$problemRoot = Join-Path $AssetRoot "problems"
$choiceRoot = Join-Path $AssetRoot "choices"

$items = Get-ChildItem -Directory $problemRoot | Sort-Object { [int]$_.Name } | ForEach-Object {
  $problemId = $_.Name
  $problemImage = Get-ChildItem -File -Recurse $_.FullName -Filter "*.png" | Select-Object -First 1
  $choicesDir = Join-Path $choiceRoot $problemId
  $choices = @()

  if (Test-Path $choicesDir) {
    $choices = Get-ChildItem -Directory $choicesDir | ForEach-Object {
      $image = Get-ChildItem -File -Recurse $_.FullName -Filter "*.png" | Select-Object -First 1
      $label = "?"
      if ($image -and $image.BaseName -match "option[_-]?([a-dA-D])") {
        $label = $matches[1].ToUpperInvariant()
      } elseif ($image -and $image.BaseName -match "_+([1-4])_*$") {
        $label = $matches[1]
      }
      [pscustomobject]@{
        label = $label
        dir = $_.Name
        path = if ($image) { Get-RelativeWebPath $image.FullName } else { $null }
        name = if ($image) { $image.Name } else { $null }
      }
    } | Sort-Object @{ Expression = {
      if ($_.label -match "^\d+$") {
        [int]$_.label
      } else {
        switch ($_.label) {
          "A" { 1 }
          "B" { 2 }
          "C" { 3 }
          "D" { 4 }
          default { 99 }
        }
      }
    }}, dir
  }

  [pscustomobject]@{
    id = $problemId
    problem = if ($problemImage) { Get-RelativeWebPath $problemImage.FullName } else { $null }
    problemName = if ($problemImage) { $problemImage.Name } else { $null }
    choices = @($choices)
  }
}

$json = $items | ConvertTo-Json -Depth 8 -Compress

$template = @'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>__TITLE__</title>
  <style>
    :root {
      color-scheme: light;
      --bg: #f6f7f9;
      --panel: #ffffff;
      --ink: #17202a;
      --muted: #677483;
      --line: #d9e0e7;
      --accent: #1565c0;
      --bad: #b42318;
      --ok: #147a3d;
      --warn-bg: #fff4e5;
      --radius: 8px;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      background: var(--bg);
      color: var(--ink);
      font-family: Arial, Helvetica, sans-serif;
      font-size: 14px;
    }
    header {
      position: sticky;
      top: 0;
      z-index: 10;
      background: rgba(255,255,255,.96);
      border-bottom: 1px solid var(--line);
      padding: 12px 18px;
      backdrop-filter: blur(8px);
    }
    .bar {
      display: grid;
      grid-template-columns: 1fr auto auto auto;
      gap: 10px;
      align-items: center;
      max-width: 1600px;
      margin: 0 auto;
    }
    h1 {
      margin: 0;
      font-size: 18px;
      line-height: 1.25;
      letter-spacing: 0;
    }
    .count {
      color: var(--muted);
      font-size: 13px;
      margin-top: 3px;
    }
    input, select, button, textarea {
      font: inherit;
      border: 1px solid var(--line);
      border-radius: 6px;
      background: #fff;
      color: var(--ink);
    }
    input, select {
      height: 36px;
      padding: 0 10px;
    }
    button {
      height: 36px;
      padding: 0 12px;
      cursor: pointer;
    }
    button:hover { border-color: #9aa9b8; }
    main {
      max-width: 1600px;
      margin: 0 auto;
      padding: 14px 18px 40px;
    }
    .problem-card {
      display: grid;
      grid-template-columns: minmax(260px, 360px) minmax(420px, 1fr) 260px;
      gap: 14px;
      align-items: start;
      padding: 14px;
      margin-bottom: 12px;
      background: var(--panel);
      border: 1px solid var(--line);
      border-radius: var(--radius);
      box-shadow: 0 1px 2px rgba(18, 31, 44, .04);
    }
    .problem-head {
      display: flex;
      justify-content: space-between;
      align-items: center;
      gap: 8px;
      margin-bottom: 10px;
    }
    .pid {
      font-weight: 700;
      font-size: 16px;
    }
    .file-name {
      color: var(--muted);
      font-size: 11px;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
      max-width: 100%;
    }
    .image-box {
      background: #fdfdfd;
      border: 1px solid var(--line);
      border-radius: 6px;
      min-height: 180px;
      display: grid;
      place-items: center;
      overflow: hidden;
    }
    .image-box.problem {
      min-height: 260px;
    }
    img {
      display: block;
      max-width: 100%;
      max-height: 360px;
      object-fit: contain;
    }
    .problem img {
      max-height: 520px;
    }
    .choices {
      display: grid;
      grid-template-columns: repeat(4, minmax(120px, 1fr));
      gap: 10px;
    }
    .choice {
      border: 1px solid var(--line);
      border-radius: 6px;
      padding: 8px;
      background: #fbfcfd;
    }
    .choice-title {
      display: flex;
      justify-content: space-between;
      align-items: center;
      gap: 8px;
      margin-bottom: 7px;
    }
    .choice-label {
      display: inline-grid;
      place-items: center;
      width: 28px;
      height: 28px;
      border-radius: 999px;
      background: #e8f1fb;
      color: var(--accent);
      font-weight: 700;
    }
    .choice .image-box {
      min-height: 170px;
    }
    .review-panel {
      display: grid;
      gap: 8px;
    }
    .status {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 8px;
    }
    .status button {
      font-weight: 700;
    }
    .status button.active.ok {
      border-color: var(--ok);
      background: #e9f8ef;
      color: var(--ok);
    }
    .status button.active.issue {
      border-color: var(--bad);
      background: #fff0ee;
      color: var(--bad);
    }
    textarea {
      width: 100%;
      min-height: 92px;
      padding: 8px 10px;
      resize: vertical;
    }
    .jump {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 8px;
    }
    .flag {
      min-height: 24px;
      color: var(--muted);
      font-size: 12px;
    }
    .flag.warn {
      color: #8a5a00;
      background: var(--warn-bg);
      border: 1px solid #ffd28a;
      border-radius: 6px;
      padding: 6px 8px;
    }
    .hidden { display: none; }
    a {
      color: inherit;
      text-decoration: none;
    }
    @media (max-width: 980px) {
      .bar {
        grid-template-columns: 1fr 1fr;
      }
      .problem-card {
        grid-template-columns: 1fr;
      }
      .choices {
        grid-template-columns: repeat(2, minmax(120px, 1fr));
      }
    }
    @media (max-width: 560px) {
      header { padding: 10px; }
      main { padding: 10px; }
      .bar {
        grid-template-columns: 1fr;
      }
      .choices {
        grid-template-columns: 1fr;
      }
    }
  </style>
</head>
<body>
  <header>
    <div class="bar">
      <div>
        <h1>__TITLE__</h1>
        <div class="count" id="count"></div>
      </div>
      <input id="search" type="search" placeholder="Problem ID" />
      <select id="filter">
        <option value="all">All</option>
        <option value="unchecked">Unchecked</option>
        <option value="ok">OK</option>
        <option value="issue">Issue</option>
      </select>
      <button id="export">Export CSV</button>
    </div>
  </header>
  <main id="list"></main>

  <script>
    const DATA = __DATA__;
    const EXPECTED_LABELS = "__EXPECTED_LABELS__";
    const storeKey = "__STORE_KEY__";
    const state = JSON.parse(localStorage.getItem(storeKey) || "{}");
    const list = document.getElementById("list");
    const search = document.getElementById("search");
    const filter = document.getElementById("filter");
    const count = document.getElementById("count");

    function save() {
      localStorage.setItem(storeKey, JSON.stringify(state));
      updateCount();
    }

    function recordFor(id) {
      if (!state[id]) state[id] = { status: "", note: "" };
      return state[id];
    }

    function escapeHtml(value) {
      return String(value ?? "").replace(/[&<>"']/g, ch => ({
        "&": "&amp;",
        "<": "&lt;",
        ">": "&gt;",
        '"': "&quot;",
        "'": "&#039;"
      }[ch]));
    }

    function visibleItems() {
      const q = search.value.trim();
      const f = filter.value;
      return DATA.filter(item => {
        const rec = recordFor(item.id);
        if (q && !item.id.includes(q)) return false;
        if (f === "unchecked" && rec.status) return false;
        if (f === "ok" && rec.status !== "ok") return false;
        if (f === "issue" && rec.status !== "issue") return false;
        return true;
      });
    }

    function updateCount() {
      const total = DATA.length;
      const ok = DATA.filter(item => recordFor(item.id).status === "ok").length;
      const issue = DATA.filter(item => recordFor(item.id).status === "issue").length;
      const unchecked = total - ok - issue;
      const visible = document.querySelectorAll(".problem-card:not(.hidden)").length || visibleItems().length;
      count.textContent = `${visible}/${total} visible, ${unchecked} unchecked, ${ok} OK, ${issue} issue`;
    }

    function warnFor(item) {
      const messages = [];
      if (!item.problem) messages.push("Missing problem image");
      if (item.choices.length !== 4) messages.push(`Choice count is ${item.choices.length}`);
      const labels = item.choices.map(choice => choice.label).join("");
      if (labels !== EXPECTED_LABELS) messages.push(`Choice labels are ${labels || "empty"}`);
      if (item.choices.some(choice => !choice.path)) messages.push("Missing choice image");
      return messages.join(", ");
    }

    function render() {
      list.innerHTML = DATA.map((item, index) => {
        const rec = recordFor(item.id);
        const warning = warnFor(item);
        const choices = item.choices.map(choice => `
          <section class="choice">
            <div class="choice-title">
              <span class="choice-label">${escapeHtml(choice.label)}</span>
              <span class="file-name" title="${escapeHtml(choice.name)}">${escapeHtml(choice.name)}</span>
            </div>
            <a class="image-box" href="${escapeHtml(choice.path)}" target="_blank">
              ${choice.path ? `<img loading="lazy" src="${escapeHtml(choice.path)}" alt="Problem ${escapeHtml(item.id)} option ${escapeHtml(choice.label)}" />` : "No image"}
            </a>
          </section>
        `).join("");

        return `
          <article class="problem-card" id="p-${escapeHtml(item.id)}" data-id="${escapeHtml(item.id)}" data-index="${index}">
            <section>
              <div class="problem-head">
                <span class="pid">#${escapeHtml(item.id)}</span>
                <span class="file-name" title="${escapeHtml(item.problemName)}">${escapeHtml(item.problemName)}</span>
              </div>
              <a class="image-box problem" href="${escapeHtml(item.problem)}" target="_blank">
                ${item.problem ? `<img loading="lazy" src="${escapeHtml(item.problem)}" alt="Problem ${escapeHtml(item.id)}" />` : "No image"}
              </a>
            </section>
            <section class="choices">${choices}</section>
            <aside class="review-panel">
              <div class="status">
                <button class="ok ${rec.status === "ok" ? "active" : ""}" data-status="ok" data-id="${escapeHtml(item.id)}">OK</button>
                <button class="issue ${rec.status === "issue" ? "active" : ""}" data-status="issue" data-id="${escapeHtml(item.id)}">Issue</button>
              </div>
              <textarea data-note="${escapeHtml(item.id)}" placeholder="Note">${escapeHtml(rec.note)}</textarea>
              <div class="jump">
                <button data-prev="${escapeHtml(item.id)}">Prev</button>
                <button data-next="${escapeHtml(item.id)}">Next</button>
              </div>
              <div class="flag ${warning ? "warn" : ""}">${escapeHtml(warning)}</div>
            </aside>
          </article>
        `;
      }).join("");
      applyFilters();
    }

    function applyFilters() {
      const ids = new Set(visibleItems().map(item => item.id));
      document.querySelectorAll(".problem-card").forEach(card => {
        card.classList.toggle("hidden", !ids.has(card.dataset.id));
      });
      updateCount();
    }

    list.addEventListener("click", event => {
      const statusButton = event.target.closest("[data-status]");
      if (statusButton) {
        const id = statusButton.dataset.id;
        const rec = recordFor(id);
        rec.status = rec.status === statusButton.dataset.status ? "" : statusButton.dataset.status;
        save();
        render();
        document.getElementById(`p-${id}`)?.scrollIntoView({ block: "center" });
        return;
      }

      const prev = event.target.closest("[data-prev]");
      const next = event.target.closest("[data-next]");
      if (prev || next) {
        const id = (prev || next).dataset.prev || (prev || next).dataset.next;
        const index = DATA.findIndex(item => item.id === id);
        const target = DATA[index + (next ? 1 : -1)];
        if (target) document.getElementById(`p-${target.id}`)?.scrollIntoView({ behavior: "smooth", block: "start" });
      }
    });

    list.addEventListener("input", event => {
      const note = event.target.closest("[data-note]");
      if (note) {
        recordFor(note.dataset.note).note = note.value;
        save();
      }
    });

    search.addEventListener("input", applyFilters);
    filter.addEventListener("change", applyFilters);

    document.getElementById("export").addEventListener("click", () => {
      const rows = [["problem_id", "status", "note"]];
      DATA.forEach(item => {
        const rec = recordFor(item.id);
        rows.push([item.id, rec.status, rec.note]);
      });
      const csv = rows.map(row => row.map(value => `"${String(value ?? "").replace(/"/g, '""')}"`).join(",")).join("\n");
      const blob = new Blob(["\uFEFF", csv], { type: "text/csv;charset=utf-8" });
      const url = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = url;
      a.download = "__EXPORT_FILE_NAME__";
      a.click();
      URL.revokeObjectURL(url);
    });

    document.addEventListener("keydown", event => {
      if (event.key !== "j" && event.key !== "k") return;
      const cards = [...document.querySelectorAll(".problem-card:not(.hidden)")];
      const current = cards.findIndex(card => card.getBoundingClientRect().top >= 0);
      const nextIndex = Math.max(0, Math.min(cards.length - 1, current + (event.key === "j" ? 1 : -1)));
      cards[nextIndex]?.scrollIntoView({ behavior: "smooth", block: "start" });
    });

    render();
  </script>
</body>
</html>
'@

$html = $template.Replace("__DATA__", $json).Replace("__TITLE__", $Title).Replace("__EXPECTED_LABELS__", $ExpectedLabels).Replace("__STORE_KEY__", $StoreKey).Replace("__EXPORT_FILE_NAME__", $ExportFileName)
Set-Content -LiteralPath $OutFile -Value $html -Encoding UTF8
Write-Host "Wrote $OutFile with $($items.Count) problems."
