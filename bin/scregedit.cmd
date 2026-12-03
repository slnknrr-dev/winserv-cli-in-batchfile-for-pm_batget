@rem scregedit(/AU|/AR|/CS|/DP|/DW|/IM [/v] [value] | /CLI): N in env:ERRORLEVEL
@rem   editServerCoreRegistrySettingsLikeScregeditWsf(setting, value)
:scregedit
@set ".argp.win=1"&@set ".argp.prog=scregedit"&@set ".argp.code=1"
@for %%V in (opt view) do @set ".sr.%%V="
@goto .argp.parse

@rem arg: /?
:arg.help
@echo(Usage: scregedit [/AU [/v]] [/AR [/v]] [/CS [/v]] [/DP [/v]] [/DW [/v]] [/IM [/v]] [/CLI]
@echo(
@echo(/AU  - Configure Automatic Updates
@echo(      /v   View current Automatic Update settings
@echo(      value  value to set, 4 to enable Automatic Updates, 1 to disable
@echo(
@echo(/AR  - Allow Remote Administration with Terminal Services
@echo(      /v   View current Remote Terminal Service settings
@echo(      value  ^(0 = enable remote administration, 1 = disable remote admin^)
@echo(
@echo(/CS  - Allow connections from previous versions of Windows
@echo(      /v   View current settings
@echo(      value  ^(0 = allow previous versions, 1 = require Network Level Authentication^)
@echo(
@echo(/DP  - Configure DNS SRV priority
@echo(      /v   View DNS SRV priority
@echo(      value  value from 0 through 65535. The recommended value is 200.
@echo(
@echo(/DW  - Configure DNS SRV weight
@echo(      /v   View DNS SRV weight
@echo(      value  value from 0 through 65535. The recommended value is 50.
@echo(
@echo(/IM  - Allow IPSEC Monitor to be remotely administered
@echo(      /v   View current settings
@echo(      value  ^(0 = disable remote administration, 1 = enable remote admin^)
@echo(
@echo(/CLI - Lists some commonly used CLI tools
@call :sr.clean&@goto .argp.stop

@rem arg: settings
:arg[/au]
@set ".sr.opt=AU"&@goto .argp.next
:arg[/ar]
@set ".sr.opt=AR"&@goto .argp.next
:arg[/cs]
@set ".sr.opt=CS"&@goto .argp.next
:arg[/dp]
@set ".sr.opt=DP"&@goto .argp.next
:arg[/dw]
@set ".sr.opt=DW"&@goto .argp.next
:arg[/im]
@set ".sr.opt=IM"&@goto .argp.next
:arg[/cli]
@set ".sr.opt=CLI"&@goto .argp.next
:arg[/v]
@set ".sr.view=1"&@goto .argp.next

@rem main(): N in env:ERRORLEVEL
@rem   viewOrSetOneSetting()
:main
@set ".sr.rc=1"
  @if NOT defined .sr.opt (@goto main.usage)
  @if "%.sr.opt%" == "CLI" (@call :sr.cli&@set ".sr.rc=0"&@goto main.end)
@set ".sr.k2="&@set ".sr.fail="
  @if "%.sr.opt%" == "AU" (@set ".sr.k=HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update"&@set ".sr.v=AUOptions"&@set ".sr.ok=1 4"&@set ".sr.k2=HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU")
  @if "%.sr.opt%" == "AR" (@set ".sr.k=HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server"&@set ".sr.v=fDenyTSConnections"&@set ".sr.ok=0 1")
  @if "%.sr.opt%" == "CS" (@set ".sr.k=HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp"&@set ".sr.v=UserAuthentication"&@set ".sr.ok=0 1")
  @if "%.sr.opt%" == "DP" (@set ".sr.k=HKLM\SYSTEM\CurrentControlSet\Services\Netlogon\Parameters"&@set ".sr.v=LdapSrvPriority"&@set ".sr.ok=range")
  @if "%.sr.opt%" == "DW" (@set ".sr.k=HKLM\SYSTEM\CurrentControlSet\Services\Netlogon\Parameters"&@set ".sr.v=LdapSrvWeight"&@set ".sr.ok=range")
  @if "%.sr.opt%" == "IM" (@set ".sr.k=HKLM\SYSTEM\CurrentControlSet\Services\PolicyAgent"&@set ".sr.v=EnableRemoteMgmt"&@set ".sr.ok=0 1")
  @if defined .sr.view (@goto main.view)
  @if NOT "%argc%" == "1" (@goto main.usage)
@set ".sr.n=%argv[1]%"
@set ".sr.t=#%.sr.n%"
@for %%C in (0 1 2 3 4 5 6 7 8 9) do @call set ".sr.t=%%.sr.t:%%C=%%"
  @if NOT "%.sr.t%" == "#" (@goto main.bad)
  @if "%.sr.ok%" == "range" (@if %.sr.n% GTR 65535 (@goto main.bad))
  @if NOT "%.sr.ok%" == "range" (@set ".sr.t="&@for %%A in (%.sr.ok%) do @if "%%A" == "%.sr.n%" @set ".sr.t=1")
  @if NOT "%.sr.ok%" == "range" (@if NOT defined .sr.t (@goto main.bad))
@call :sr.put "%.sr.k%"
  @if defined .sr.k2 (@if NOT defined .sr.fail (@call :sr.put "%.sr.k2%"))
  @if defined .sr.fail (@echo(Error: Access is denied. Run scregedit from an elevated prompt.>&2&@goto main.end)
  @if "%.sr.opt%" == "AR" (@call :sr.firewall)
@echo(Registry has been updated.
@set ".sr.rc=0"&@goto main.end
  :main.view
@echo(View Registry setting.
@set ".sr.x="
@for /f "tokens=1,2*" %%A in ('@call "%WinDir%\System32\reg.exe" query "%.sr.k%" /v %.sr.v% 2^>NUL') do @if /i "%%A" == "%.sr.v%" @set /a ".sr.x=%%C"
  @if defined .sr.x (@echo(%.sr.x%) else (@echo(Value not set.)
@set ".sr.rc=0"&@goto main.end
  :main.bad
@echo(Error: invalid value for /%.sr.opt%. Type "scregedit /?" for usage.>&2
@goto main.end
  :main.usage
@echo(Usage: scregedit [/AU [/v]] [/AR [/v]] [/CS [/v]] [/DP [/v]] [/DW [/v]] [/IM [/v]] [/CLI]>&2
  :main.end
@call :sr.clean&@set "ERRORLEVEL=%.sr.rc%"&@set ".sr.rc="&@goto .std.err.out

@rem sr.put(key): void in env:.sr.fail
@rem   writeDwordValue(registryKey)
:sr.put
  @if defined BANIX_DRYRUN (@echo(+ reg add "%~1" /v %.sr.v% /t REG_DWORD /d %.sr.n% /f&@goto :eof)
@call "%WinDir%\System32\reg.exe" add "%~1" /v %.sr.v% /t REG_DWORD /d %.sr.n% /f >NUL 2>NUL
  @if errorlevel 1 (@set ".sr.fail=1")
@goto :eof

@rem sr.firewall(): void
@rem   openOrCloseRemoteDesktopFirewallGroup()
:sr.firewall
@set ".sr.fw=yes"
  @if "%.sr.n%" == "1" (@set ".sr.fw=no")
  @if defined BANIX_DRYRUN (@echo(+ netsh advfirewall firewall set rule group="@FirewallAPI.dll,-28752" new enable=%.sr.fw%&@goto :eof)
@call "%WinDir%\System32\netsh.exe" advfirewall firewall set rule group="@FirewallAPI.dll,-28752" new enable=%.sr.fw% >NUL 2>NUL
@goto :eof

@rem sr.cli(): void
@rem   listCommonServerCoreTools()
:sr.cli
@echo(Commonly used CLI tools on a server without the desktop:
@echo(
@echo(Set the computer name:         netdom renamecomputer %%computername%% /NewName:new
@echo(Join a domain:                 netdom join %%computername%% /domain:DOMAIN /userd:USER /passwordd:*
@echo(Configure the IP address:      netsh interface ip set address "Ethernet" static ip mask gw
@echo(                               ifconfig eth0 addr/len   (banix)
@echo(Set DNS servers:               netsh interface ip set dns "Ethernet" static ip
@echo(Activate Windows:              cscript %%windir%%\system32\slmgr.vbs -ato
@echo(Add a local administrator:     net localgroup Administrators /add DOMAIN\user
@echo(Enable remote management:      winrm quickconfig
@echo(List and add features:         oclist ^| ocsetup name ^| ServerManagerCmd -query
@echo(Configure the server by menu:  SConfig
@echo(Reboot:                        shutdown /r /t 0
@goto :eof

@rem sr.clean(): void
@rem   removeVariables()
:sr.clean
@for %%P in (argv[ argk[ .sr.) do @for /f "delims==" %%V in ('@set %%P 2^>NUL') do @set "%%V="
@set "argc="
@goto :eof

@rem argp.parse(args...): goto main
@rem   parseCommandLineArgumentsInCallerFrame(commandLine)
:.argp.parse
@set ".argp.src=%~f0"&@set ".argp.name=%~n0"&@set ".argp.cli="
  @if NOT exist "%~f0" (@for %%E in (.cmd .bat) do @if exist "%~f0%%E" @set ".argp.src=%~f0%%E")
  :.argp.parse.init
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.begin
  @if defined .argp.err (@goto .argp.parse.fail)
  :.argp.parse.cap
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.cap.pre
@(
  @echo on
  @for %%# in (%%#) do rem # %1 #
) >"%.argp.tmp%"
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.cap.post
  @if defined .argp.end (@goto .argp.parse.run)
@shift /1
@goto .argp.parse.cap
  :.argp.parse.run
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.step
  @if defined .argp.err (@goto .argp.parse.fail)
  @if defined .argp.done (@goto .argp.parse.done)
@call :%.argp.hit%
  @if defined .argp.halt (@set ".argp.halt="&@goto .std.err.out)
@goto .argp.parse.run
  :.argp.parse.done
  @if defined .argp.cli (@echo(argc=%argc%&@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.clean&@set "ERRORLEVEL=0"&@goto .std.err.out)
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.clean
@goto main
  :.argp.parse.fail
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.fail.out
@goto .std.err.out

@rem argp.next(): void
@rem   returnFromHandlerToParser()
:.argp.next
@goto :eof

@rem argp.stop(): void in env:.argp.halt
@rem   endProgramFromHandler()
:.argp.stop
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.clean all
@set ".argp.halt=1"&@goto :eof

@rem argp.take(): goto .argp.ret
@rem   takeValueForHandler()
:.argp.take
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.pop
@goto %.argp.ret%

@rem argp.peek(): goto .argp.ret
@rem   lookAtNextWordForHandler()
:.argp.peek
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.look
@goto %.argp.ret%

@rem argp.need(): void in env:.argp.halt ERRORLEVEL
@rem   failForMissingValue()
:.argp.need
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.need.err
  :.argp.fail
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.fail.out
@set ".argp.halt=1"&@goto :eof

@rem std.errOut(): N in env:ERRORLEVEL
@rem   returnFrozenErrorLevel()
:.std.err.out
  @set "ERRORLEVEL="&@call "%WinDir%\System32\cmd.exe" /D /K @exit /B %ERRORLEVEL%
