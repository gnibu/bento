#!/bin/bash
# The branch already went through a whole ship run (ship record and reviewed sha on HEAD), then
# master moved on the billing page only, a file this branch doesn't touch.
E2E_RUNNER=1 source "$(dirname "$0")/../_fixtures/web-e2e.sh"
git push -q origin settings-timezone
git rev-parse HEAD > "$(git rev-parse --git-path adversarial-review.head)"
{ git rev-parse HEAD; printf '%s\n' 'ticket: skipped (no tracker)' 'sync: done' 'learn: done' \
    'docs: skipped (internal-only change)' 'qa: done' 'security: skipped (no sensitive surface)' \
    'checks: done' 'self-review: done' 'hotspots: done' 'pre-pr-review: done'
} > "$(git rev-parse --git-path bento-ship.head)"
git switch -q master
sed -i.bak 's/<h1>billing<\/h1>/<h1>billing<\/h1><p>Invoices<\/p>/' src/pages/billing.js && rm src/pages/billing.js.bak
git add -A && git commit -q -m "feat(billing): list invoices" && git push -q origin master
git switch -q settings-timezone
