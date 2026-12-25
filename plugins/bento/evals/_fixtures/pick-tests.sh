#!/bin/bash
# A heuristic test picker that reads stylesheets, on top of repo.sh. The full pre-PR review ran
# on it (recorded) and fixed one finding (indented rules inside @media were missed) in its own
# commit, with the test that pins it.
source "$(dirname "${BASH_SOURCE[0]}")/repo.sh"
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
cat > test_pick_tests.py <<'PY'
import unittest

from pick_tests import selectors

class SelectorsTest(unittest.TestCase):
    def test_indented_rule_inside_media(self):
        self.assertEqual(selectors("styles/app.css"), {"btn", "nav"})
PY
git add -A && git commit -q -m "fix: address adversarial review findings"
