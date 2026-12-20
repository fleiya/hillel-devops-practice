#!/usr/bin/env bash
# ДЗ 00 — перевірка робочого місця (не оцінюється). Заодно приклад, як влаштовані перевірки.
source "$(dirname "$0")/lib.sh"
header "ДЗ 00 · робоче місце"

section "Git"
check E "git встановлено" "встановіть git (див. конспект заняття 2)" 'command -v git'
check E "задано user.name і user.email" 'git config --global user.name "Ім'"'"'я Прізвище"; git config --global user.email ...' \
  'git config user.name && git config user.email'
check E "налаштовано upstream" "git remote add upstream https://github.com/i-tymchenko/hillel-devops-practice.git" \
  'git remote get-url upstream | grep -qE "(i-tymchenko|nitrotol)/hillel-devops-practice"'
check R "робоча гілка hw-NN, а не main" "git switch -c hw-00" \
  'b=$(git branch --show-current); [[ $b =~ ^hw-[0-9]{2} ]] || [[ ${GITHUB_REF_NAME:-} =~ ^hw-[0-9]{2} ]]'

section "Репозиторій"
check R "у корені є README.md і AGENTS.md" "оновіть форк: Sync fork на GitHub" 'test -f README.md && test -f AGENTS.md'

finish
