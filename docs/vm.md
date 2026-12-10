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

## Знімок і відкат (завдання з зірочкою)

Перевірила, що знімок повертає VM у попередній стан:

1. На ноутбуці: `multipass stop devops`, `multipass snapshot devops --name clean` → `Snapshot taken: devops.clean`.
2. `multipass start devops`, у VM: `ls -la ~/.bashrc` — файл є (3771 байт); `rm ~/.bashrc` — тепер `No such file or directory`.
3. На ноутбуці: `multipass stop devops`, `multipass restore devops.clean` (знімок поточного зламаного стану не робила — відповіла `no`), `multipass start devops`.
4. У VM: `ls -la ~/.bashrc` — файл знову на місці, 3771 байт; коміт `5bdef8f` у гілці hw-03 теж на місці.

Відкат повертає весь диск VM, а не окремі файли: після restore зник навіть запис про мій вхід по SSH, зроблений після знімка (`Last login` показав час до знімка). Знімок робиться лише на зупиненій VM. Перед ризикованими кроками ДЗ 4 зроблю знімок так само.

## Друга VM на запасному гіпервізорі (завдання з зірочкою б)

Створила другу VM `devops-kvm` з того самого `~/devops-cloud-init.yaml`, але через libvirt (virt-manager / virt-install):

1. Завантажила cloud image Ubuntu 26.04 у `/var/lib/libvirt/images/` і збільшила його до 20 ГБ: `qemu-img resize … 20G`.
2. Створила VM: `virt-install --name devops-kvm --vcpus 2 --memory 2048 --disk path=…img,format=qcow2,bus=virtio --import --network network=default,model=virtio --cloud-init user-data=/home/fleya/devops-cloud-init.yaml --graphics none --noautoconsole`.
3. Адреса: `virsh domifaddr devops-kvm` → 192.168.122.17; вхід `ssh ubuntu@192.168.122.17` тим самим ключем, `cloud-init status` → done.

| | devops (Multipass 1.17.2) | devops-kvm (libvirt / virt-install 4.0) |
|---|---|---|
| `systemd-detect-virt` | kvm | kvm |
| Ядро, архітектура | 7.0.0-48-generic, x86_64 | 7.0.0-48-generic, x86_64 |
| hostname | devops (з `--name`) | ubuntu, змінила вручну на devops-kvm |
| Диск | `sda`, Virtio SCSI | `vda`, Virtio block device |
| Мережа | `eth0`, 10.97.0.83 (мережа Multipass) | `ens2`, 192.168.122.17 (мережа libvirt `default`) |
| Інші virtio | — | Virtio memory balloon |
| CD з cloud-init | `sr0` 54K лишається | після першого вимкнення virt-install його вийняв |

Висновки:

- Під обома — той самий KVM + QEMU, тому `systemd-detect-virt` однаковий: Multipass і virt-manager — різні інструменти керування одним гіпервізором.
- Той самий cloud-init дав той самий результат (ключ, часовий пояс, пакети), а відрізняються лише рішення інструмента: як підключати диск (virtio-scsi чи virtio-blk), яку назву дасть Linux мережевій карті, чи передавати ім'я VM як hostname.
- Multipass робить усе однією командою; з libvirt ті самі кроки довелося робити вручну (завантажити образ, задати розмір диска, створити VM, знайти адресу). Перше «перезавантаження» VM з `virt-install --noautoconsole` вимикає її — потрібен `virsh start`.
