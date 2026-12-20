# Заняття 4 · Linux: адміністрування + systemd — стартові файли ДЗ 4

| Файл | Що з ним робити |
|---|---|
| `shop-status.sh` | прочитати, встановити в `/usr/local/bin/shop-status` (`install -m 755`) |
| `shop-status.service` | заповнити всі `TODO`, перевірити `systemd-analyze verify`, скопіювати в `/etc/systemd/system/` і закомітити |
| `nginx-shop.conf` | скопіювати в `/etc/nginx/sites-available/shop` і ввімкнути символічним посиланням у `sites-enabled/` |
| `www/index.html` | скопіювати в `/srv/shop/www/` без `sudo` (від вашого користувача у групі `shopdev`) |
| `runbook-template.md` | скопіювати в `docs/runbook.md`, заповнити таблицю сервісів, алгоритм і три інциденти |

Старт ДЗ (усередині VM `devops`, у клоні вашого форку):

```bash
cd ~/hillel-devops-practice
git switch main && git pull
git fetch upstream --tags
git switch -c hw-04
git merge --no-edit lessons/04-start
```

Перевірка: `make check HW=04` — **усередині VM `devops`, без `sudo`**.
Повний покроковий опис ДЗ — у конспекті заняття 4 (у LMS).
