# Runbook: сервіси shop на VM devops

<!-- Скопіюйте цей файл у docs/runbook.md і заповніть усі розділи реальними даними з вашої VM. -->

## Сервіси

| Сервіс | Юніт | Користувач / група | Де логи | Примітки |
|---|---|---|---|---|
| `nginx` | `/usr/lib/systemd/system/nginx.service` (пакет `nginx-common`) | master — `root`, worker — `www-data` | `/var/log/nginx/access.log`, `/var/log/nginx/error.log` + `journalctl -u nginx` | конфіг сайту: `/etc/nginx/sites-available/shop` |
| `shop-status` | `/etc/systemd/system/shop-status.service` (копія з `lessons/04-linux-systemd/`) | `shop` / `shopdev` | `journalctl -u shop-status` (окремих файлів логів немає) | скрипт `/usr/local/bin/shop-status` (оновлюємо вручну з репозиторію) |

## Алгоритм діагностики, коли сервіс не працює

TODO: запишіть своїми словами 6 кроків діагностики сервісу systemd (з розділу 4 конспекту).

## Інциденти

### Інцидент 1: процес убито (SIGKILL)

- **Симптом:** TODO
- **Діагностика (реальний вивід `systemctl status` / `journalctl`):**
  ```text
  TODO
  ```
- **Причина (хто підняв сервіс і чому):** TODO
- **Виправлення:** TODO

### Інцидент 2: опечатка в ExecStart (203/EXEC)

- **Симптом:** TODO
- **Діагностика (реальний вивід `systemctl status` / `journalctl` з `203/EXEC`):**
  ```text
  TODO
  ```
- **Причина:** TODO
- **Виправлення:** TODO

### Інцидент 3: втрата права запису в /srv/shop/www

- **Симптом (що бачить користувач сайту і `systemctl status`):** TODO
- **Діагностика (реальний вивід `journalctl`, `namei -l`, `sudo -u shop test -w`):**
  ```text
  TODO
  ```
- **Причина:** TODO
- **Виправлення та як не допустити знову:** TODO

<!-- Завдання з зірочкою (опційно): додайте нижче розділ ## Hardening shop-status
     із порівнянням systemd-analyze security shop-status до і після додаткових обмежень. -->
