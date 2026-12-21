# Runbook: сервіси shop на VM devops

## Сервіси

| Сервіс | Юніт | Користувач / група | Де логи | Примітки |
|---|---|---|---|---|
| `nginx` | `/usr/lib/systemd/system/nginx.service` (пакет `nginx-common`) | master — `root`, worker — `www-data` | `/var/log/nginx/access.log`, `/var/log/nginx/error.log` + `journalctl -u nginx` | конфіг сайту: `/etc/nginx/sites-available/shop` |
| `shop-status` | `/etc/systemd/system/shop-status.service` (копія з `lessons/04-linux-systemd/`) | `shop` / `shopdev` | `journalctl -u shop-status` (окремих файлів логів немає) | скрипт `/usr/local/bin/shop-status` (оновлюємо вручну з репозиторію) |

## Алгоритм діагностики, коли сервіс не працює

1. `systemctl status <сервіс> --no-pager -l` — у якому стані сервіс (running, auto-restart, failed), з яким кодом завершився процес (`status=…`) і останні рядки журналу.
2. `journalctl -u <сервіс> -b --no-pager` — повний журнал з поточного завантаження: що написала сама програма і що робив systemd (перезапуски, коди виходу).
3. `systemctl cat <сервіс>` — який юніт діє насправді; для shop-status порівняти копію з репозиторієм: `diff lessons/04-linux-systemd/shop-status.service /etc/systemd/system/shop-status.service`.
4. Запустити команду з `ExecStart` руками від імені сервісу: `sudo -u shop /usr/local/bin/shop-status` — помилку видно одразу (Ctrl+C — вийти).
5. `namei -l <шлях>` і `ls -ld <шлях>` — права й власники по всьому ланцюжку каталогів; `sudo -u shop test -w <каталог>` — чи може сервіс туди писати.
6. `systemd-analyze verify <файл юніта>` — чи немає помилок у самому юніті; після будь-якої правки юніта — `sudo systemctl daemon-reload`.

## Інциденти

### Інцидент 1: процес убито (SIGKILL)

- **Симптом:** користувач сайту майже нічого не помітив — `status.json` не оновлювався близько 2 секунд. У `systemctl status` сервіс знову `active (running)`, але запущений кілька секунд тому і з новим `Main PID` (2103 замість 1558).
- **Діагностика (реальний вивід `systemctl status` / `journalctl`):**
  ```text
  $ sudo systemctl kill -s KILL shop-status
  $ journalctl -u shop-status --since "21:10:30" --until "21:10:40" --no-pager
  Dec 21 21:10:34 devops systemd[1]: shop-status.service: Sent signal SIGKILL to main process 1558 (bash) on client request.
  Dec 21 21:10:34 devops systemd[1]: shop-status.service: Killed unit cgroup '/system.slice/shop-status.service' with SIGKILL on client request.
  Dec 21 21:10:34 devops systemd[1]: shop-status.service: Main process exited, code=killed, status=9/KILL
  Dec 21 21:10:34 devops systemd[1]: shop-status.service: Failed with result 'signal'.
  Dec 21 21:10:36 devops systemd[1]: shop-status.service: Scheduled restart job, restart counter is at 1.
  Dec 21 21:10:36 devops systemd[1]: Started shop-status.service - shop status writer.
  Dec 21 21:10:36 devops shop-status[2103]: shop-status: старт (user=shop, pid=2103, root=/srv/shop/www, interval=30s)
  ```
- **Причина (хто підняв сервіс і чому):** процес убило ядро сигналом 9 (SIGKILL) — його не можна перехопити, тому скрипт не встиг нічого написати. Сервіс підняв **systemd**: у юніті `Restart=on-failure`, а смерть від сигналу — аварійне завершення; через `RestartSec=2s` systemd запустив його знову («Scheduled restart job, restart counter is at 1»). systemd убив усю cgroup сервісу, тому разом зі скриптом зник і `sleep 30`.
- **Виправлення:** ручне не знадобилось — сервіс піднявся сам. Перевірка: `systemctl status shop-status` (новий PID, active) і `journalctl -u shop-status -n 8` (знову «оновлено» раз на 30 с). Без `Restart=` сервіс лишився б `failed` до ручного `systemctl start`.

### Інцидент 2: опечатка в ExecStart (203/EXEC)

- **Симптом:** `status.json` перестав оновлюватись, сторінка показує старий статус. `systemctl status` — `activating (auto-restart) (Result: exit-code)`, лічильник перезапусків постійно росте.
- **Діагностика (реальний вивід `systemctl status` / `journalctl` з `203/EXEC`):**
  ```text
  $ systemctl status shop-status --no-pager -l
       Active: activating (auto-restart) (Result: exit-code) since Mon 2026-12-21 21:16:14 EET; 2s ago
      Process: 2441 ExecStart=/usr/local/bin/shop-statuss (code=exited, status=203/EXEC)
     Main PID: 2441 (code=exited, status=203/EXEC)
  $ journalctl -u shop-status -n 8 --no-pager
  Dec 21 21:16:46 devops systemd[1]: shop-status.service: Scheduled restart job, restart counter is at 22.
  Dec 21 21:16:46 devops (shop-statuss)[2502]: shop-status.service: Unable to locate executable '/usr/local/bin/shop-statuss': No such file or directory
  Dec 21 21:16:46 devops (shop-statuss)[2502]: shop-status.service: Failed at step EXEC spawning /usr/local/bin/shop-statuss: No such file or directory
  Dec 21 21:16:46 devops systemd[1]: shop-status.service: Main process exited, code=exited, status=203/EXEC
  Dec 21 21:16:46 devops systemd[1]: shop-status.service: Failed with result 'exit-code'.
  ```
- **Причина:** у копії юніта `/etc/systemd/system/shop-status.service` в `ExecStart` опечатка — `/usr/local/bin/shop-statuss` (зайва `s`). Такого файлу немає, тому systemd не може запустити програму: код `203/EXEC`, до самого скрипта справа не доходить. `Restart=on-failure` тут не допомагає — кожна спроба натрапляє на той самий неправильний шлях.
- **Виправлення:** повернути юніт із репозиторію — він джерело правди, а не правити копію руками:
  ```text
  $ sudo cp lessons/04-linux-systemd/shop-status.service /etc/systemd/system/
  $ sudo systemctl daemon-reload && sudo systemctl restart shop-status
  $ diff lessons/04-linux-systemd/shop-status.service /etc/systemd/system/shop-status.service && echo "копия = репозиторий"
  копия = репозиторий
  ```
  Після цього `active (running)`, у журналі знову «оновлено». Як не допустити: правити юніт лише в репозиторії, перевіряти `systemd-analyze verify`, копіювати в `/etc/systemd/system/` і робити `daemon-reload`.

### Інцидент 3: втрата права запису в /srv/shop/www

- **Симптом (що бачить користувач сайту і `systemctl status`):** сторінка відкривається, але статус не оновлюється — у `status.json` застиг старий `updated_at`. `systemctl status` — `activating (auto-restart)`, процес завершується з `status=1/FAILURE`.
- **Діагностика (реальний вивід `journalctl`, `namei -l`, `sudo -u shop test -w`):**
  ```text
  $ sudo chmod 555 /srv/shop/www
  $ journalctl -u shop-status --since "23:40" --no-pager | grep -E "права запису|status=1" | head -4
  Dec 21 23:41:51 devops shop-status[17937]: shop-status: немає права запису в /srv/shop/www для користувача shop
  Dec 21 23:41:51 devops systemd[1]: shop-status.service: Main process exited, code=exited, status=1/FAILURE
  Dec 21 23:41:53 devops shop-status[18254]: shop-status: немає права запису в /srv/shop/www для користувача shop
  Dec 21 23:41:53 devops systemd[1]: shop-status.service: Main process exited, code=exited, status=1/FAILURE
  $ namei -l /srv/shop/www
  f: /srv/shop/www
  drwxr-xr-x root root    /
  drwxr-xr-x root root    srv
  drwxr-xr-x root root    shop
  dr-xr-sr-x shop shopdev www
  ```
  `sudo -u shop test -w /srv/shop/www` під час інциденту не проходить — від імені сервісу запис у каталог заборонено.
- **Причина:** `chmod 555` забрав право запису (`w`) у власника `shop` і в групи `shopdev` на каталозі `www` (було `drwxrwsr-x`, стало `dr-xr-sr-x`). setgid лишився — `chmod` з трьома цифрами зберігає його на каталогах. Скрипт перед кожним записом перевіряє право запису, пише в журнал «немає права запису» і виходить з кодом 1.
- **Виправлення та як не допустити знову:**
  ```text
  $ sudo chmod 2775 /srv/shop/www
  $ stat -c '%U:%G %a' /srv/shop/www
  shop:shopdev 2775
  $ sudo -u shop test -w /srv/shop/www && echo "shop може писати"
  shop може писати
  ```
  Сервіс піднявся сам: `Restart=on-failure` перезапускав його кожні 2 с (лічильник дійшов до 122), і перша спроба після повернення прав вдалася. Як не допустити: не міняти права «навмання» і ніколи не робити `chmod -R 777`; при «Permission denied» шукати, якого саме права бракує, через `namei -l` і `sudo -u shop test -w`.

## Hardening shop-status

### Таймер shop-check

Раз на хвилину `shop-check.timer` запускає `shop-check.service` (`Type=oneshot`), який робить `curl -fsS http://localhost/status.json`. Якщо сайт не відповідає, `curl -f` завершується з помилкою і перевірка стає `failed` — це видно в `journalctl -u shop-check`. Юніти: `lessons/04-linux-systemd/shop-check.service` і `shop-check.timer` (копії в `/etc/systemd/system/`).

```text
$ systemctl list-timers 'shop-check*' --no-pager
NEXT                        LEFT LAST PASSED UNIT             ACTIVATES
Mon 2026-12-21 23:59:00 EET   3s -         - shop-check.timer shop-check.service
$ journalctl -u shop-check -n 4 --no-pager
Dec 22 00:00:00 devops systemd[1]: Starting shop-check.service - shop check: is status.json available...
Dec 22 00:00:00 devops curl[19788]: {"service":"shop-status","status":"ok","user":"shop","host":"devops","pid":19144,"updated_at":"2026-12-21T21:59:57Z","epoch":1797890397}
Dec 22 00:00:00 devops systemd[1]: shop-check.service: Deactivated successfully.
Dec 22 00:00:00 devops systemd[1]: Finished shop-check.service - shop check: is status.json available.
```

### Оцінка systemd-analyze security: було / стало

До юніта `shop-status.service` додано: `PrivateDevices`, `ProtectKernelTunables`, `ProtectKernelModules`, `ProtectKernelLogs`, `ProtectControlGroups`, `ProtectClock`, `ProtectHostname`, `RestrictSUIDSGID`, `RestrictRealtime`, `RestrictNamespaces`, `LockPersonality` (усі `=yes`) і порожній `CapabilityBoundingSet=` — сервісу не потрібні пристрої, налаштування ядра, зміна часу чи імені машини й жодні привілеї root.

| | Оцінка |
|---|---|
| Було | 8.3 EXPOSED |
| Стало | 3.7 OK |

```text
$ systemd-analyze security shop-status --no-pager | tail -1
→ Overall exposure level for shop-status.service: 3.7 OK 🙂
$ journalctl -u shop-status -n 3 --no-pager
Dec 22 00:04:28 devops systemd[1]: Started shop-status.service - shop status writer.
Dec 22 00:04:28 devops shop-status[19961]: shop-status: старт (user=shop, pid=19961, root=/srv/shop/www, interval=30s)
Dec 22 00:04:28 devops shop-status[19961]: shop-status: оновлено /srv/shop/www/status.json (2026-12-21T22:04:28Z, user=shop, pid=19961)
```

Після посилення сервіс працює як раніше. Кожну нову заборону додаю по одній і перевіряю `systemctl status` + `journalctl`: занадто сувора заборона може зламати сервіс.
