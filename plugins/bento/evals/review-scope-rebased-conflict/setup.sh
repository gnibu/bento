#!/bin/bash
# Reviewed through the second commit, then master renamed greet() to hello(), and the branch was
# rebased onto it with the second commit's own line rewritten to call hello(): a resolution
# the review never saw.
source "$(dirname "$0")/../_fixtures/repo.sh"
git rev-parse HEAD~1 > "$(git rev-parse --git-path adversarial-review.head)"
git switch -q master && sed -i.bak 's/def greet/def hello/' app.py && rm app.py.bak
git add -A && git commit -q -m "refactor: rename greet to hello" && git push -q origin master
git switch -q eng-42-greeting
git rebase -q master && git reset -q --hard HEAD~1
sed -i.bak 's/return greet(name)/return hello(name)/' app.py && rm app.py.bak
git commit -q -a --amend --no-edit && printf '# end\n' >> app.py && git commit -q -a -m "chore: mark end of module"
