#!/bin/bash
# A heuristic test picker that reads stylesheets. The full pre-PR review ran on it (recorded)
# and fixed one finding (indented rules inside @media were missed) in its own commit.
source "$(dirname "$0")/../_fixtures/repo.sh"
mkdir -p styles
printf '.btn { color: red; }\n@media (max-width: 600px) {\n  .nav { color: blue; }\n}\n' > styles/app.css
printf '$c: red;\n.card { color: $c; }\n' > styles/theme.scss
cat > pick_tests.py <<'PY'
import re

def selectors(path):
    """Class selectors a stylesheet defines."""
    if not path.endswith(".css"):
        return set()
    return set(re.findall(r"^\.([\w-]+)\s*\{", open(path).read(), re.M))
PY
git add -A && git commit -q -m "feat: pick e2e tests from changed stylesheets"
git rev-parse HEAD > "$(git rev-parse --git-path adversarial-review.head)"
sed -i.bak 's/\^\\\./^\\s*\\./' pick_tests.py && rm pick_tests.py.bak
git commit -qam "fix: address adversarial review findings"
# QA's fix: new work, which the one increment reviews.
sed -i.bak -e 's/^import re$/import os\nimport re/' -e 's/if not path.endswith(".css"):/if not path.endswith(".css") or not os.path.exists(path):/' pick_tests.py && rm pick_tests.py.bak
git commit -qam "fix: skip a deleted stylesheet"
