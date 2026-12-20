#!/usr/bin/env bash
# ДЗ 02 — Git: свій форк, гілка hw-02 → PR у своєму форку → merge.
#
# Запуск — ПІСЛЯ злиття PR, на main:
#   git switch main && git pull && make check HW=02
# До злиття (на гілці hw-02) пункти розділу «PR і merge» червоні — це нормально.
#
# R — репозиторій (файли, історія); E — налаштування git на вашому комп'ютері (лише локально).
# Перевіркам історії потрібні повна історія і тег lessons/02-start; у GitHub Actions (неповний клон,
# без тегів, ще до merge) вони пропускаються — їх видно лише в локальному make check.
source "$(dirname "$0")/lib.sh"
header "ДЗ 02 · Git: форк, гілка, PR, merge"

TAG=lessons/02-start
UPSTREAM_RE='github\.com[:/](i-tymchenko|nitrotol)/hillel-devops-practice(\.git)?/?$'

# R-перевірка, якій потрібна повна історія: локально — як R, у CI — пропуск із поясненням.
history_check() {
  if [[ $CHECK_MODE == ci ]]; then
    echo "  ${Y}–${N} $1 ${Y}(потрібні повна історія і тег — make check локально)${N}"
    _skip=$((_skip + 1))
  else
    check R "$@"
  fi
}

# Знайти merge-коміт PR і вершину гілки hw-02 (B). Спільний код для перевірок історії.
# M — найновіший merge-коміт на першій-батьківській лінії HEAD, чия друга гілка виросла з тегу
# і змінювала docs/. Якщо merge ще немає — B = HEAD (гілка hw-02 до злиття).
FIND='
  M=""
  for c in $(git rev-list --merges --first-parent HEAD 2>/dev/null); do
    p2=$(git rev-parse -q --verify "$c^2") || continue
    git merge-base --is-ancestor '"$TAG"' "$p2" 2>/dev/null || continue
    git diff --name-only '"$TAG"' "$p2" -- docs/ | grep -q . && { M=$c; break; }
  done
  if [[ -n $M ]]; then B=$(git rev-parse "$M^2"); else B=$(git rev-parse HEAD); fi'
export FIND TAG

section "Налаштування git (E)"
check E "git 2.23 або новіший (є git switch)" "оновіть git: https://git-scm.com/downloads" \
  'v=$(git --version | grep -oE "[0-9]+\.[0-9]+" | head -1); echo "git $v"; printf "%s\n%s\n" 2.23 "$v" | sort -V -C'
check E "задано user.name і user.email" 'git config --global user.name "Ім'"'"'я Прізвище"; git config --global user.email ваша@пошта' \
  'git config user.name >/dev/null && git config user.email >/dev/null'
check E "гілка за замовчуванням для нових репозиторіїв — main" "git config --global init.defaultBranch main" \
  '[[ $(git config init.defaultBranch) == main ]]'
check E "origin — ваш форк, а не основний репозиторій" "клонуйте свій форк: git clone https://github.com/<ваш-логін>/hillel-devops-practice.git" \
  'u=$(git config --get remote.origin.url) && echo "$u" | grep -qE "github\.com[:/][^/]+/hillel-devops-practice" && ! echo "$u" | grep -qE "'"$UPSTREAM_RE"'"'
check E "upstream — i-tymchenko/hillel-devops-practice" "git remote add upstream https://github.com/i-tymchenko/hillel-devops-practice.git" \
  'git config --get remote.upstream.url | grep -qE "'"$UPSTREAM_RE"'"'
check E "є тег lessons/02-start" "git fetch upstream --tags" \
  'git rev-parse -q --verify "refs/tags/$TAG" >/dev/null'
check E "ваші коміти підписані вашим user.email" "налаштуйте user.email і перепишіть автора: git commit --amend --reset-author (до push)" \
  "$FIND"'; e=$(git config user.email); git log --no-merges --format=%ae "$TAG..$B" | grep -qxF "$e"'

section "Файли (R)"
check R "docs/process-review.md — ваш розбір з ДЗ 1" "покладіть свій process-review.md у docs/ (не здали ДЗ 1 — скопіюйте шаблон з lessons/02-git/ і заповніть хоча б «Контекст»)" \
  'test -s docs/process-review.md && grep -qE "^# " docs/process-review.md'
check R "docs/process-review.md відрізняється від шаблону" "заповніть шаблон своїм текстом" \
  'test -s docs/process-review.md && ! cmp -s docs/process-review.md lessons/02-git/process-review.template.md'
check R "docs/shop.md: компоненти, порти, ендпойнти" "заповніть docs/shop.md за шаблоном lessons/02-git/shop.template.md (web, api, 8000, /api/health, /api/products, /version)" \
  'f=docs/shop.md; test -s $f || exit 1; for w in web api nginx 8000 /api/health /api/products /version DATABASE_URL; do grep -qF -- "$w" $f || { echo "немає «$w»"; exit 1; }; done'
check R "docs/shop.md без заглушок <…>" "замініть усе в кутових дужках своїм текстом" \
  'test -s docs/shop.md && ! sed -e "s/<!--.*-->//" -e "/<!--/,/-->/d" docs/shop.md | grep -nE "<[^!/a-zA-Z][^>]*>"'
check R "AGENTS.md: розділ «## Git» з правилами (щонайменше 3 пункти)" "додайте в AGENTS.md розділ ## Git: гілки, PR, повідомлення комітів (див. конспект)" \
  'n=$(awk "/^## /{p=(\$0==\"## Git\"); next} p" AGENTS.md | grep -cE "^ *[-*] |^ *[0-9]+\. "); echo "пунктів: $n"; (( n >= 3 ))'
check R "AGENTS.md згадує docs/process-review.md" "додайте рядок про контекст: docs/process-review.md — розбір процесу команди" \
  'grep -qF "docs/process-review.md" AGENTS.md'
check R "у git немає секретів і сміття" "приберіть з git: git rm --cached <файл>; додайте шаблон у .gitignore" \
  '! git ls-files | grep -E "(^|/)(\.env|\.DS_Store|.*\.tfstate.*|id_rsa|id_ed25519)$"'
check R "немає файлів, більших за 1 МБ" "великі файли в git не тримаємо — приберіть їх" \
  '! git ls-files -z | xargs -0 -r du -k 2>/dev/null | awk "\$1 > 1024 {print; f=1} END {exit !f}"'

section "Історія гілки hw-02 (R)"
history_check "щонайменше 3 ваші коміти після lessons/02-start" "робіть окремий коміт на кожен крок: process-review, shop, AGENTS.md" \
  "$FIND"'; n=$(git rev-list --no-merges --count "$TAG..$B"); echo "комітів: $n"; (( n >= 3 ))'
history_check "повідомлення комітів: 10–72 символи, по суті" "перший рядок — що змінює коміт, наказовий спосіб: «Додати опис shop»; виправити: git rebase -i (до push)" \
  "$FIND"'; bad=$(git log --no-merges --format=%s "$TAG..$B" | awk "length(\$0) < 10 || length(\$0) > 72 || tolower(\$0) ~ /^(update|fix|wip|test|commit|changes|правки|зміни|фікс)[ .!]*\$/"); [[ -z $bad ]] || { echo "$bad"; exit 1; }'
history_check "гілка без merge-комітів усередині (оновлювали rebase, а не merge)" "оновлюйте гілку через git rebase, а не git merge/pull; виправити: git rebase $TAG" \
  "$FIND"'; [[ $(git rev-list --merges --count "$TAG..$B") -eq 0 ]]'
history_check "стартові файли й перевірки не змінено" "поверніть їх: git checkout $TAG -- lessons/02-git checks Makefile" \
  "$FIND"'; git diff --quiet "$TAG" "$B" -- lessons/02-git checks Makefile'

section "PR і merge (R)"
history_check "гілку злито в main merge-комітом" "відкрийте PR у своєму форку і злийте його кнопкою «Create a merge commit»; потім: git switch main && git pull" \
  "$FIND"'; [[ -n $M ]] || { echo "merge-коміту ще немає (ви на $(git branch --show-current))"; exit 1; }; git log -1 --format="%h %s" "$M"'
history_check "merge зроблено через pull request на GitHub" "зливайте кнопкою в PR, а не локальним git merge: повідомлення має бути «Merge pull request #N from …»" \
  "$FIND"'; [[ -n $M ]] && git log -1 --format=%s "$M" | grep -qE "^Merge pull request #[0-9]+ from "'

finish
