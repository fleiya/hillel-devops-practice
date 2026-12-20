# Моя VM для Linux-ДЗ

<!-- Скопіюйте цей файл у docs/vm.md і замініть усі TODO. Автоперевірка ДЗ 3 шукає TODO. -->

| Що | Значення |
|---|---|
| Ім'я VM (hostname) | devops |
| Мій комп'ютер (ОС і процесор) | TODO: напр. Windows 11 Home, Intel Core i5 / macOS 15, Apple M2 |
| Гіпервізор і версія | TODO: напр. Multipass 1.17.2 |
| Драйвер / бекенд гіпервізора | TODO: вивід `multipass get local.driver` або «Apple Virtualization» у UTM |
| Гостьова ОС | TODO: вивід `lsb_release -ds` у VM |
| Ядро (`uname -r`) | TODO |
| Архітектура (`uname -m`) | TODO: x86_64 або aarch64 |
| `systemd-detect-virt` | TODO |
| vCPU / RAM / диск | TODO: напр. 2 / 4 ГБ / 20 ГБ |
| Адреса VM | TODO: IPv4 з `multipass list` або `ip -4 addr` |

## Як підключитися

```bash
ssh ubuntu@TODO-адреса-VM
```

## Чому цей гіпервізор

TODO: одне-два речення — чому обрали основний чи запасний варіант.

## Що побачив зсередини VM

TODO: які диски показує `lsblk -d` і які virtio-пристрої — `lspci | grep -i virtio`
(на Apple Virtualization — `ls /sys/bus/virtio/devices`).
