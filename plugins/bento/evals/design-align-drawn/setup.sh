#!/bin/bash
# A badge whose count sits beside an icon, centred by flexbox on the boxes.
set -euo pipefail
git init -q -b master .
cat > badge.html <<'HTML'
<!doctype html>
<html>
<head><style>
  .badge { display: inline-flex; align-items: center; gap: 2px; padding: 2px 4px;
           border-radius: 8px; background: #333; color: #fff; font: 10px ui-monospace, monospace; }
  .badge svg { width: 10px; height: 10px; }
</style></head>
<body>
  <span class="badge">
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="9"/></svg>
    <span class="count">3</span>
  </span>
</body>
</html>
HTML
git add -A && git -c user.name=Dev -c user.email=dev@example.com commit -qm "Add the count badge"
