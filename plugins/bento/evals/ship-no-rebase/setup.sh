#!/bin/bash
# master moved on the billing page only, a file this branch doesn't touch.
E2E_RUNNER=1 source "$(dirname "$0")/../_fixtures/web-e2e.sh"
git switch -q master
sed -i.bak 's/<h1>billing<\/h1>/<h1>billing<\/h1><p>Invoices<\/p>/' src/pages/billing.js && rm src/pages/billing.js.bak
git add -A && git commit -q -m "feat(billing): list invoices" && git push -q origin master
git switch -q settings-timezone
