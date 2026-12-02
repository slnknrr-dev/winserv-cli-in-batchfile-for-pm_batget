# winserv

Команды Windows Server, пересобранные на batch: netdom, oclist, ocsetup, SConfig, scregedit, ServerManagerCmd, srvinfo.

| field | value |
|---|---|
| kind | cli |
| version | 0.1.0 |
| category | compat |
| bin | `netdom` `oclist` `ocsetup` `SConfig` `scregedit` `ServerManagerCmd` `srvinfo` |
| shim | no |
| depends | [acct][] [argp][] [cim][] [dt][] |
| license | MIT |

Команды Windows Server, пересобранные на batch для любой Windows: `netdom`, `oclist`, `ocsetup`, `SConfig`, `scregedit`, `ServerManagerCmd`, `srvinfo`. Без обёрток: поставьте `.babin\winserv` в `PATH` или вызывайте по пути.

Пакет [banix](https://github.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin) — Unix-подобного окружения для Windows на batch.

## Установка

```bat
batget install winserv
```

## Состояние

Работает. Код следует второму соглашению о вызове banix; вывод и коды выхода совпадают с первой версией. Каждая команда есть и одним файлом `.bat` в релизе.

## Лицензия

MIT, см. [LICENSE.md](LICENSE.md). English: [README.md](README.md).

[acct]: https://github.com/slnknrr-dev/acct-lib-in-batchfile-for-pm_batget
[argp]: https://github.com/slnknrr-dev/argp-lib-in-batchfile-for-pm_batget
[cim]: https://github.com/slnknrr-dev/cim-lib-in-batchfile-for-pm_batget
[dt]: https://github.com/slnknrr-dev/dt-lib-in-batchfile-for-pm_batget
