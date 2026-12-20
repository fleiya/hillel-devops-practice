#!/usr/bin/env bash
# ДЗ 04 — Linux: адміністрування + systemd.
# R — файли в репозиторії (shop-status.service, docs/runbook.md, AGENTS.md);
# E — стан VM devops (користувачі, права, пакети, сервіс, nginx, журнал інцидентів).
# Запуск — усередині VM devops, без sudo:
#   make check HW=04
source "$(dirname "$0")/lib.sh"
header "ДЗ 04 · Linux: адміністрування + systemd"

UNIT_REPO=lessons/04-linux-systemd/shop-status.service
UNIT_SYS=/etc/systemd/system/shop-status.service
SCRIPT_REPO=lessons/04-linux-systemd/shop-status.sh
SCRIPT_SYS=/usr/local/bin/shop-status
export UNIT_REPO UNIT_SYS SCRIPT_REPO SCRIPT_SYS CHECK_MODE

section "Репозиторій (R)"
check R "робоча гілка hw-04" "git switch main && git pull && git switch -c hw-04 && git merge --no-edit lessons/04-start" \
  'b=$(git branch --show-current); [[ $b == hw-04* ]] || [[ ${GITHUB_REF_NAME:-} == hw-04* ]]'
check R "юніт shop-status.service без TODO" "заповніть усі TODO в $UNIT_REPO" \
  'test -f "$UNIT_REPO" && ! grep -vE "^[[:space:]]*#" "$UNIT_REPO" | grep -n "TODO"'
check R "юніт: User=shop і Group=shopdev" "впишіть User=shop і Group=shopdev у $UNIT_REPO" \
  'grep -qE "^User=shop[[:space:]]*$" "$UNIT_REPO" && grep -qE "^Group=shopdev[[:space:]]*$" "$UNIT_REPO"'
check R "юніт: ExecStart=/usr/local/bin/shop-status" "впишіть ExecStart=/usr/local/bin/shop-status у $UNIT_REPO" \
  'grep -qE "^ExecStart=/usr/local/bin/shop-status[[:space:]]*$" "$UNIT_REPO"'
check R "юніт: Restart=on-failure (або always)" "впишіть Restart=on-failure у $UNIT_REPO" \
  'grep -qE "^Restart=(on-failure|always)[[:space:]]*$" "$UNIT_REPO"'
check R "юніт: MemoryMax= задано" "впишіть MemoryMax=64M у $UNIT_REPO" \
  'grep -qE "^MemoryMax=[0-9]+[KMGT]?[[:space:]]*$" "$UNIT_REPO"'
check R "юніт: ReadWritePaths=/srv/shop/www і WantedBy=multi-user.target" "перевірте ReadWritePaths=/srv/shop/www і WantedBy=multi-user.target у $UNIT_REPO" \
  'grep -qE "^ReadWritePaths=.*(/srv/shop/www)" "$UNIT_REPO" && grep -qE "^WantedBy=multi-user\.target[[:space:]]*$" "$UNIT_REPO"'
check R "systemd-analyze verify без помилок" "запустіть systemd-analyze verify $UNIT_REPO і виправте синтаксис" \
  'command -v systemd-analyze >/dev/null || { echo "немає systemd-analyze"; exit 1; }; out=$(systemd-analyze verify "$UNIT_REPO" 2>&1); rc=$?; if [[ $CHECK_MODE == ci ]]; then err=$(printf "%s\n" "$out" | grep -vE "is not executable|No such file or directory|^[[:space:]]*$" || true); [[ -z $err ]] || { echo "$err"; exit 1; }; else [[ $rc -eq 0 ]] || { echo "$out"; exit 1; }; fi'
check R "docs/runbook.md існує і без TODO" "скопіюйте lessons/04-linux-systemd/runbook-template.md у docs/runbook.md і заповніть усі TODO" \
  'test -s docs/runbook.md && ! sed -e "s/<!--.*-->//" -e "/<!--/,/-->/d" docs/runbook.md | grep -n "TODO"'
check R "docs/runbook.md: три інциденти (###), 203/EXEC і journalctl" "опишіть усі три інциденти з реальним виводом journalctl і кодом 203/EXEC у docs/runbook.md" \
  'test -s docs/runbook.md || exit 1; n=$(grep -cE "^### " docs/runbook.md); echo "розділів ###: $n"; (( n >= 3 )) && grep -qF "203/EXEC" docs/runbook.md && grep -qF "journalctl" docs/runbook.md'
check R "AGENTS.md згадує shop-status і daemon-reload" "додайте в AGENTS.md (Відомі пастки) пункти про daemon-reload і shop-status" \
  'grep -qF "shop-status" AGENTS.md && grep -qF "daemon-reload" AGENTS.md'

section "Користувачі, права і пакети (E)"
check E "запуск без sudo (не від root)" "запускайте make check HW=04 від звичайного користувача (ubuntu), без sudo" \
  '[[ $(id -u) -ne 0 ]]'
check E "група shopdev існує" "sudo groupadd shopdev" \
  'getent group shopdev >/dev/null'
check E "користувач shop системний (UID < 1000) з nologin" "sudo useradd --system --gid shopdev --home-dir /srv/shop --shell /usr/sbin/nologin shop" \
  'p=$(getent passwd shop) || exit 1; uid=$(cut -d: -f3 <<<"$p"); sh=$(cut -d: -f7 <<<"$p"); echo "uid=$uid shell=$sh"; (( uid > 0 && uid < 1000 )) && [[ $sh == *nologin ]]'
check E "ви в групі shopdev (у поточному сеансі)" "sudo usermod -aG shopdev \$USER — потім exit і зайдіть по SSH знову" \
  'id -nG | grep -qw shopdev'
check E "/srv/shop/www — shop:shopdev 2775" "sudo install -d -o shop -g shopdev -m 2775 /srv/shop/www" \
  'got=$(stat -c "%U:%G %a" /srv/shop/www 2>/dev/null); echo "$got"; [[ $got == "shop:shopdev 2775" ]]'
check E "/srv/shop/www/index.html — ваш, група shopdev, без запису для інших" "cp lessons/04-linux-systemd/www/index.html /srv/shop/www/ (без sudo, після нового SSH-сеансу)" \
  'f=/srv/shop/www/index.html; test -f "$f" || exit 1; ug=$(stat -c "%U:%G" "$f"); m=$(stat -c "%a" "$f"); echo "$ug $m"; [[ $ug == "$(id -un):shopdev" ]] && (( (8#$m & 2) == 0 ))'
check E "встановлено nginx і jq" "sudo apt update && sudo apt install -y nginx jq" \
  'command -v nginx >/dev/null && command -v jq >/dev/null'

section "Сервіс shop-status і nginx (E)"
check E "скрипт $SCRIPT_SYS виконуваний і тотожний репозиторію" "sudo install -m 755 $SCRIPT_REPO $SCRIPT_SYS" \
  'test -x "$SCRIPT_SYS" && cmp -s "$SCRIPT_REPO" "$SCRIPT_SYS"'
check E "юніт $UNIT_SYS тотожний файлу в репозиторії" "sudo cp $UNIT_REPO $UNIT_SYS && sudo systemctl daemon-reload" \
  'test -f "$UNIT_SYS" && cmp -s "$UNIT_REPO" "$UNIT_SYS"'
check E "systemd бачить актуальний юніт (зроблено daemon-reload)" "sudo systemctl daemon-reload" \
  '[[ $(systemctl show -p NeedDaemonReload --value shop-status.service) == no ]]'
check E "сервіс shop-status enabled і active" "sudo systemctl enable --now shop-status" \
  'systemctl is-enabled --quiet shop-status.service && systemctl is-active --quiet shop-status.service'
check E "процес shop-status працює від користувача shop" "перевірте User=shop у юніті, зробіть daemon-reload і restart" \
  'pid=$(systemctl show -p MainPID --value shop-status.service); (( pid > 0 )) && u=$(ps -o user= -p "$pid" | tr -d " "); echo "pid=$pid user=${u:-}"; [[ ${u:-} == shop ]]'
check E "MemoryMax задано у сервісу shop-status" "перевірте MemoryMax=64M у юніті, daemon-reload і restart" \
  'm=$(systemctl show -p MemoryMax --value shop-status.service); echo "MemoryMax=$m"; [[ $m =~ ^[0-9]+$ && $m -gt 0 ]]'
check E "у журналі shop-status є «оновлено»" "перевірте journalctl -u shop-status -n 20 (користувач має бути в групі adm)" \
  'journalctl -u shop-status.service --no-pager -q | grep -q "оновлено"'
check E "nginx працює" "sudo nginx -t && sudo systemctl enable --now nginx" \
  'systemctl is-active --quiet nginx.service'
check E "http://localhost/ віддає сторінку shop" "підключіть nginx-shop.conf у sites-enabled, приберіть default і зробіть nginx -t && systemctl reload nginx" \
  'body=$(curl -fsS http://localhost/) && grep -qi "shop" <<<"$body" && ! grep -qi "Welcome to nginx" <<<"$body"'
check E "http://localhost/status.json свіжий (< 2 хв) і записаний користувачем shop" "перевірте systemctl status shop-status і curl -s localhost/status.json | jq ." \
  'f=/srv/shop/www/status.json; test -f "$f" || exit 1; [[ $(stat -c "%U" "$f") == shop ]] || { echo "власник $(stat -c "%U" "$f") != shop"; exit 1; }; age=$(( $(date +%s) - $(stat -c "%Y" "$f") )); echo "вік: ${age}с"; (( age < 120 )) && curl -fsS http://localhost/status.json | jq -e ".user == \"shop\"" >/dev/null'

section "Три інциденти в журналі (E)"
check E "інцидент 1: у журналі є автоматичний перезапуск після SIGKILL" "виконайте крок 8.1: sudo systemctl kill -s KILL shop-status" \
  'journalctl -u shop-status.service --no-pager -q | grep -qE "Scheduled restart job|status=9/KILL"'
check E "інцидент 2: у журналі є 203/EXEC" "виконайте крок 8.2 (опечатка в ExecStart → restart → повернення юніта з репо)" \
  'journalctl -u shop-status.service --no-pager -q | grep -q "203/EXEC"'
check E "інцидент 3: у журналі є повідомлення про право запису" "виконайте крок 8.3 (chmod 555 /srv/shop/www → дочекатись помилки → chmod 2775)" \
  'journalctl -u shop-status.service --no-pager -q | grep -qiE "немає права запису|Permission denied|read-only"'

if [[ -f lessons/04-linux-systemd/shop-check.timer ]]; then
  section "Завдання з зірочкою (таймер shop-check)"
  check R "shop-check.service і shop-check.timer проходять verify" "перевірте обидва файли: systemd-analyze verify lessons/04-linux-systemd/shop-check.service lessons/04-linux-systemd/shop-check.timer" \
    'test -f lessons/04-linux-systemd/shop-check.service && out=$(systemd-analyze verify lessons/04-linux-systemd/shop-check.service lessons/04-linux-systemd/shop-check.timer 2>&1); rc=$?; if [[ $CHECK_MODE == ci ]]; then err=$(printf "%s\n" "$out" | grep -vE "is not executable|No such file or directory|^[[:space:]]*$" || true); [[ -z $err ]] || { echo "$err"; exit 1; }; else [[ $rc -eq 0 ]] || { echo "$out"; exit 1; }; fi'
  check E "таймер shop-check.timer активний і увімкнений" "скопіюйте обидва юніти в /etc/systemd/system/, зробіть daemon-reload і sudo systemctl enable --now shop-check.timer" \
    'systemctl is-enabled --quiet shop-check.timer && systemctl is-active --quiet shop-check.timer'
fi

finish
