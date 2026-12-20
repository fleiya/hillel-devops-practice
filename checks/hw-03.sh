#!/usr/bin/env bash
# ДЗ 03 — своя Linux-VM (середовище для всіх Linux-ДЗ).
# R — файли в репозиторії (docs/vm.md, AGENTS.md); E — стан VM. Запускати всередині VM: make check HW=03
source "$(dirname "$0")/lib.sh"
header "ДЗ 03 · своя Linux-VM"

# Значення для підписів (якщо команди немає — прочерк; самі перевірки нижче це врахують).
VIRT=$(systemd-detect-virt --vm 2>/dev/null || true); VIRT=${VIRT:-none}
ARCH=$(uname -m)

section "Репозиторій"
check R "робоча гілка hw-03" "git switch main && git pull && git switch -c hw-03 && git merge --no-edit lessons/03-start" \
  'b=$(git branch --show-current); [[ $b == hw-03* ]] || [[ ${GITHUB_REF_NAME:-} == hw-03* ]]'
check R "є docs/vm.md" "cp lessons/03-virtualization/vm-template.md docs/vm.md і заповніть" 'test -f docs/vm.md'
check R "docs/vm.md заповнено (немає TODO)" "замініть усі TODO у docs/vm.md реальними значеннями" \
  'test -f docs/vm.md && ! grep -n "TODO" docs/vm.md'
check R "у docs/vm.md названо гіпервізор" "впишіть гіпервізор: Multipass, UTM, VirtualBox, VMware, virt-manager/KVM або Hyper-V" \
  'grep -qiE "multipass|utm|virtualbox|vmware|virt-manager|libvirt|kvm|hyper-v" docs/vm.md'
check R "в AGENTS.md є розділ «Середовище» з VM" "додайте в AGENTS.md розділ «## Середовище» (див. конспект, AI у цій темі)" \
  'grep -q "^## Середовище" AGENTS.md && grep -qi "devops" AGENTS.md && grep -q "26.04" AGENTS.md'

section "Віртуальна машина"
check E "це VM, а не контейнер чи WSL" "запускайте make check усередині VM devops, а не в контейнері чи WSL" \
  '[[ $(systemd-detect-virt --container 2>/dev/null) == none ]]'
check E "запущено у VM, а не на «залізі» (виявлено: $VIRT)" "make check HW=03 треба запускати всередині VM (ssh у VM, потім cd у репозиторій)" \
  'systemd-detect-virt --vm --quiet'
check E "PID 1 — systemd" "VM має завантажувати звичайний Ubuntu Server, а не мінімальний образ без systemd" \
  '[[ $(ps -o comm= -p 1) == systemd ]]'
check E "Ubuntu 26.04 LTS" "потрібна Ubuntu Server 26.04 LTS: multipass launch 26.04 … (або ISO 26.04)" \
  '. /etc/os-release && [[ $ID == ubuntu && $VERSION_ID == 26.04 ]]'
check E "ім'я хоста — devops" "multipass launch … --name devops; або sudo hostnamectl set-hostname devops" \
  '[[ $(hostname) == devops ]]'
check E "щонайменше 2 vCPU" "дайте VM 2 vCPU: multipass stop devops && multipass set local.devops.cpus=2" \
  '(( $(nproc) >= 2 ))'
check E "щонайменше ~2 ГБ RAM" "дайте VM 2–4 ГБ: multipass stop devops && multipass set local.devops.memory=4G" \
  '(( $(awk "/MemTotal/ {print \$2}" /proc/meminfo) >= 1800000 ))'
check E "диск / щонайменше 15 ГБ" "дайте VM 20 ГБ: multipass stop devops && multipass set local.devops.disk=20G" \
  '(( $(df -BG --output=size / | tail -1 | tr -dc 0-9) >= 15 ))'

section "Налаштування"
check E "часовий пояс Europe/Kyiv" "sudo timedatectl set-timezone Europe/Kyiv" \
  '[[ $(timedatectl show -p Timezone --value) == Europe/Kyiv ]]'
check E "час синхронізовано (NTP)" "timedatectl; на 26.04 синхронізацією займається chrony: systemctl status chrony" \
  '[[ $(timedatectl show -p NTPSynchronized --value) == yes ]]'
check E "apt update запускався за останні 7 днів" "sudo apt update && sudo apt full-upgrade" \
  'f=/var/lib/apt/periodic/update-success-stamp; test -f $f && (( $(date +%s) - $(stat -c %Y $f) < 7*86400 ))'
check E "встановлено git, make, curl" "sudo apt install -y git make curl" \
  'command -v git && command -v make && command -v curl'

section "Доступ"
check E "SSH-сервер слухає (ssh.socket або ssh.service)" "sudo apt install -y openssh-server; systemctl status ssh.socket" \
  'systemctl is-active --quiet ssh.socket || systemctl is-active --quiet ssh.service'
check E "у ~/.ssh/authorized_keys є ваш ключ ed25519" "додайте вміст ~/.ssh/id_ed25519.pub з ноутбука в ~/.ssh/authorized_keys у VM (конспект, крок 5)" \
  'grep -E "^ssh-ed25519 AAAA" ~/.ssh/authorized_keys | grep -qv "ЗАМІНІТЬ"'
check E "був вхід по SSH за ключем" "зайдіть з ноутбука: ssh ubuntu@<адреса VM>; журнал читається, якщо ви в групі adm" \
  'journalctl -q --no-pager -u ssh.service 2>/dev/null | grep -q "Accepted publickey" ||
   journalctl -q --no-pager --since -30d 2>/dev/null | grep -q "Accepted publickey"'
check E "репозиторій склоновано у VM, upstream налаштовано" "git remote add upstream https://github.com/i-tymchenko/hillel-devops-practice.git" \
  'git remote get-url upstream | grep -qE "(i-tymchenko|nitrotol)/hillel-devops-practice"'
check E "архітектура у docs/vm.md збігається з VM ($ARCH)" "впишіть у docs/vm.md вивід uname -m з VM" \
  "grep -qw '$ARCH' docs/vm.md"

finish
