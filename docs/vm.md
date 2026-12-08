# Моя VM для Linux-ДЗ

| Що | Значення |
|---|---|
| Ім'я VM (hostname) | devops |
| Мій комп'ютер (ОС і процесор) | Ubuntu 22.04.5 LTS, Intel Core i5-3230M (4 потоки), 11 ГБ RAM |
| Гіпервізор і версія | Multipass 1.17.2 |
| Драйвер / бекенд гіпервізора | qemu (QEMU + KVM) |
| Гостьова ОС | Ubuntu 26.04.1 LTS |
| Ядро (`uname -r`) | 7.0.0-48-generic |
| Архітектура (`uname -m`) | x86_64 |
| `systemd-detect-virt` | kvm |
| vCPU / RAM / диск | 2 / 4 ГБ / 20 ГБ |
| Адреса VM | 10.97.0.83 |

## Як підключитися

```bash
ssh ubuntu@10.97.0.83
```

Або з ноутбука: `multipass shell devops`.

## Чому цей гіпервізор

Multipass — основний варіант курсу для Linux: одна команда створює VM з cloud image і cloud-init, як в EC2, а KVM на ноутбуці вже працював. virt-manager (libvirt + KVM) теж встановлений — лишається запасним варіантом.

## Що побачила зсередини VM

- `lsblk -d`: диск `sda` 20G (підключений через контролер Virtio SCSI); `sr0` 54K — віртуальний CD, через який Multipass передав cloud-init (`seed=/dev/sr0`); `fd0` — віртуальна дискета.
- `lspci | grep -i virtio`: `Virtio network device` (мережа) і `Virtio SCSI` (диск).
- Після першого старту cloud-init встановив оновлення разом з новим ядром; після `multipass restart devops` ядро змінилося з 7.0.0-44 на 7.0.0-48.
