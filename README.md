# winserv

Windows Server commands rebuilt in batch: netdom, oclist, ocsetup, SConfig, scregedit, ServerManagerCmd, srvinfo.

| field | value |
|---|---|
| kind | cli |
| version | 0.1.1 |
| category | compat |
| bin | `netdom` `oclist` `ocsetup` `SConfig` `scregedit` `ServerManagerCmd` `srvinfo` |
| shim | no |
| depends | [acct][] [argp][] [cim][] [dt][] |
| license | MIT |

Commands of Windows Server, rebuilt in batch for any Windows: `netdom`, `oclist`, `ocsetup`, `SConfig`, `scregedit`, `ServerManagerCmd`, `srvinfo`. No shims: put `.babin\winserv` on `PATH`, or call them by path.

A package of [banix](https://github.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin), a Unix-like userland for Windows written in batch.

## Install

```bat
batget install winserv
```

## Status

Works. The code follows the second banix calling convention; output and exit codes match the first version. Every command also comes as one `.bat` file in the release.

## License

MIT, see [LICENSE.md](LICENSE.md). По-русски: [README_RU.md](README_RU.md).

[acct]: https://github.com/slnknrr-dev/acct-lib-in-batchfile-for-pm_batget
[argp]: https://github.com/slnknrr-dev/argp-lib-in-batchfile-for-pm_batget
[cim]: https://github.com/slnknrr-dev/cim-lib-in-batchfile-for-pm_batget
[dt]: https://github.com/slnknrr-dev/dt-lib-in-batchfile-for-pm_batget
