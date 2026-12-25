#!/bin/bash
# QA then fixed a deleted stylesheet: new work, which the run's one increment reviews.
source "$(dirname "$0")/../_fixtures/pick-tests.sh"
sed -i.bak -e 's/^import re$/import os\nimport re/' -e 's/if not path.endswith(".css"):/if not path.endswith(".css") or not os.path.exists(path):/' pick_tests.py && rm pick_tests.py.bak
git commit -qam "fix: skip a deleted stylesheet"
