#!/bin/bash
# The branch changes only the shared stylesheet; the repo's selective runner picks every spec
# for any change under src/shared/.
E2E_RUNNER=1 source "$(dirname "$0")/../_fixtures/web-e2e.sh"
git switch -q master && git branch -q -D settings-timezone
printf 'nav { background: #222; color: #fff; }\nh1 { font-size: 2rem; }\n' > src/shared/theme.css
printf 'export function layout(body) { return `<link rel="stylesheet" href="/shared/theme.css"><nav>App</nav><main>${body}</main>`; }\n' > src/shared/layout.js
git add -A && git commit -q -m "chore: add theme" && git push -q origin master
git switch -q -c darker-headings
printf 'nav { background: #222; color: #fff; }\nh1 { font-size: 2.25rem; color: #111; }\n' > src/shared/theme.css
git add -A && git commit -q -m "style: darker, larger page headings"
