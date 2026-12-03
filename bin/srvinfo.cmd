@rem srvinfo([-ns] [-d] [-s] [-v] [\\computer]): N in env:ERRORLEVEL
@rem   summarizeServerLikeResourceKitSrvinfo(noServices, drivers, shares)
:srvinfo
@set ".argp.win=1"&@set ".argp.prog=srvinfo"&@set ".argp.code=1"
@for %%V in (ns d s) do @set ".si.%%V="
@goto .argp.parse

@rem arg: /?
:arg.help
@echo(Usage: srvinfo [[-ns] [-d] [-v] [-s]] [\\computer_name]
@echo(   -ns  Does not show any service information
@echo(   -d   Shows service drivers and service
@echo(   -v   Accepted for compatibility (Exchange and SQL versions are not read)
@echo(   -s   Shows shares
@echo(   Only the local computer is supported.
@call :si.clean&@goto .argp.stop

@rem arg: switches
:arg[/ns]
@set ".si.ns=1"&@goto .argp.next
:arg[/d]
@set ".si.d=1"&@goto .argp.next
:arg[/s]
@set ".si.s=1"&@goto .argp.next
:arg[/v]
@goto .argp.next

@rem main(): N in env:ERRORLEVEL
@rem   printEverySection()
:main
@set ".si.rc=1"
  @if %argc% GTR 1 (@echo(Error: too many arguments.>&2&@goto main.end)
@set ".si.t=#%argv[1]%"
@set ".si.t=%.si.t:\=%"
  @if "%argc%" == "1" (@if /i NOT "%.si.t%" == "#%COMPUTERNAME%" (@echo(Error: remote computers are not supported by this implementation.>&2&@goto main.end))
@set ".si.nt=HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion"
@call :si.reg "%.si.nt%" ProductName pn
@call :si.reg "%.si.nt%" CurrentVersion ver
@call :si.reg "%.si.nt%" CurrentMajorVersionNumber vmaj
@call :si.reg "%.si.nt%" CurrentMinorVersionNumber vmin
@call :si.reg "%.si.nt%" CurrentBuild build
@call :si.reg "%.si.nt%" RegisteredOwner owner
@call :si.reg "%.si.nt%" RegisteredOrganization org
@call :si.reg "%.si.nt%" ProductId pid
@call :si.reg "%.si.nt%" InstallDate inst
@call :si.reg "HKLM\SYSTEM\CurrentControlSet\Control\ProductOptions" ProductType ptype
  @if defined .si.vmaj (@set /a ".si.vmaj=%.si.vmaj%"&@set /a ".si.vmin=%.si.vmin%")
  @if defined .si.vmaj (@call set ".si.ver=%%.si.vmaj%%.%%.si.vmin%%")
@set ".si.type=WinNt - Workstation"
  @if /i "%.si.ptype%" == "ServerNT" (@set ".si.type=WinNt - Server")
  @if /i "%.si.ptype%" == "LanmanNT" (@set ".si.type=WinNt - Domain Controller")
@set ".si.mp=Uniprocessor Free"
  @if %NUMBER_OF_PROCESSORS% GTR 1 (@set ".si.mp=Multiprocessor Free")
@echo(Server Name: %COMPUTERNAME%
@echo(Security: Users
@echo(NT Type: %.si.type%
@echo(Version: %.si.ver%
@echo(Build: %.si.build%, %.si.mp%
@echo(Current Type: %.si.mp%
@for /f "delims=" %%L in ("Product Name: %.si.pn%") do @echo(%%L
@for /f "delims=" %%L in ("Registered Owner: %.si.owner%") do @echo(%%L
@for /f "delims=" %%L in ("Registered Organization: %.si.org%.") do @echo(%%L
@echo(ProductID Number: %.si.pid%
  @if defined .si.inst (@call :si.inst)
@echo(System root: %SystemRoot%
@echo(Domain: %USERDOMAIN%
@call :si.ip
@set ".si.k=0"
@for /f "delims=" %%K in ('@call "%WinDir%\System32\reg.exe" query "HKLM\HARDWARE\DESCRIPTION\System\CentralProcessor" 2^>NUL ^| "%WinDir%\System32\find.exe" "\CentralProcessor\"') do @call :si.cpu "%%K"
@echo(Hotfixes:
@call "%~dp0..\..\.balib\cim\cim.cmd" :.cim.get Win32_QuickFixEngineering "HotFixID"
@for /l %%I in (1,1,%.cim.n%) do @call :si.fix %%I
@call :si.drives
  @if defined .si.s (@call :si.shares)
  @if NOT defined .si.ns (@call :si.services)
@call :si.uptime
@set ".si.rc=0"
  :main.end
@call :si.clean&@set "ERRORLEVEL=%.si.rc%"&@set ".si.rc="&@goto .std.err.out

@rem si.reg(key, value, var): S in env:.si.<var>
@rem   readRegistryValue(key, valueName, variableSuffix)
:si.reg
@set ".si.%~3="
@for /f "tokens=1,2*" %%A in ('@call "%WinDir%\System32\reg.exe" query "%~1" /v %~2 2^>NUL') do @if /i "%%A" == "%~2" @set ".si.%~3=%%C"
@goto :eof

@rem si.inst(): void
@rem   printInstallDateFromUnixSeconds()
:si.inst
@set /a ".si.days=%.si.inst%/86400+2440588"
@set /a ".si.sec=%.si.inst%%%86400"
@set /a ".si.h=%.si.sec%/3600"&@set /a ".si.m=%.si.sec%/60%%60"&@set /a ".si.s2=%.si.sec%%%60"
@set ".si.m=0%.si.m%"&@set ".si.s2=0%.si.s2%"
@call "%~dp0..\..\.balib\dt\dt.cmd" :.dt.ctime %.si.days% %.si.h%:%.si.m:~-2%:%.si.s2:~-2%
@echo(Install Date: %.dt.ctime%
@goto :eof

@rem si.ip(): void
@rem   printIpv4AddressesFromIpconfig()
:si.ip
@set ".si.prev="
@for /f "tokens=1* delims=:" %%A in ('@call "%WinDir%\System32\ipconfig.exe" 2^>NUL') do @call :si.ip.val "%%B"
@goto :eof
  :si.ip.val
@set ".si.v=%~1"
  @if NOT defined .si.v (@goto :eof)
@set ".si.v=%.si.v: =%"
@set ".si.q="
@for /f "tokens=1-4 delims=." %%A in ("%.si.v%") do @if NOT "%%D" == "" @set ".si.q=%%A"
  @if NOT defined .si.q (@goto :eof)
@set ".si.z=#%.si.v:.=%"
@for %%C in (0 1 2 3 4 5 6 7 8 9) do @call set ".si.z=%%.si.z:%%C=%%"
  @if NOT "%.si.z%" == "#" (@goto :eof)
  @if "%.si.q%" == "255" (@if defined .si.prev (@echo(IP Address: %.si.prev%))
@set ".si.prev=%.si.v%"
  @if "%.si.q%" == "255" (@set ".si.prev=")
@goto :eof

@rem si.cpu(key): void
@rem   printOneProcessorLine(registryKey)
:si.cpu
@set ".si.id="&@set ".si.mhz="
@for /f "tokens=1,2*" %%A in ('@call "%WinDir%\System32\reg.exe" query "%~1" /v Identifier 2^>NUL') do @if /i "%%A" == "Identifier" @set ".si.id=%%C"
@for /f "tokens=1,2*" %%A in ('@call "%WinDir%\System32\reg.exe" query "%~1" /v ~MHz 2^>NUL') do @if /i "%%A" == "~MHz" @set /a ".si.mhz=%%C"
@echo(CPU[%.si.k%]: %.si.id%: %.si.mhz% MHz
@set /a ".si.k+=1"
@goto :eof

@rem si.fix(index): void
@rem   printOneHotfix(index)
:si.fix
@call set ".si.x=%%.cim[%~1].HotFixID%%"
  @if defined .si.x (@echo(  [%.si.x%]:)
@goto :eof

@rem si.drives(): void
@rem   printFixedDrivesInMegabytes()
:si.drives
@echo(Drive: [FileSys] [ Size ]  [ Free ]  [ Used ]
@call "%~dp0..\..\.balib\cim\cim.cmd" :.cim.get Win32_LogicalDisk "DeviceID,FileSystem,Size,FreeSpace" "DriveType=3"
@for /l %%I in (1,1,%.cim.n%) do @call :si.drive %%I
@goto :eof
  :si.drive
@call set ".si.dev=%%.cim[%~1].DeviceID%%"
@call set ".si.fs=%%.cim[%~1].FileSystem%%"
@call set ".si.sz=%%.cim[%~1].Size%%"
@call set ".si.fr=%%.cim[%~1].FreeSpace%%"
@set ".si.b=%.si.sz%"&@call :si.mib
@set ".si.szm=%.si.mib%"
@set ".si.b=%.si.fr%"&@call :si.mib
@set ".si.frm=%.si.mib%"
@set /a ".si.usm=%.si.szm%-%.si.frm%"
@set ".si.c1=%.si.fs%        "&@set ".si.c2=          %.si.szm%"&@set ".si.c3=          %.si.frm%"&@set ".si.c4=          %.si.usm%"
@echo(   %.si.dev:~0,1%$   %.si.c1:~0,8% %.si.c2:~-9% %.si.c3:~-9% %.si.c4:~-9%
@goto :eof
  :si.mib
@set ".si.mib=0"
  @if NOT defined .si.b (@goto :eof)
@set ".si.b=#%.si.b%"
  @if "%.si.b:~5%" == "" (@goto :eof)
@set ".si.x=%.si.b:~1,-4%"
@set /a ".si.mib=%.si.x%/65536*625+(%.si.x%%%65536)*625/65536"
@goto :eof

@rem si.shares(): void
@rem   printSharesFromNetShare()
:si.shares
@echo(Shares:
@for /f "skip=4 tokens=1,2" %%A in ('@call "%WinDir%\System32\net.exe" share 2^>NUL') do @if NOT "%%B" == "" @echo(   %%A	%%B
@goto :eof

@rem si.services(): void
@rem   printServicesWithState()
:si.services
@echo(Services:
@set ".si.ty=service"
  @if defined .si.d (@set ".si.ty=all")
@set ".si.dn="
@for /f "tokens=1*" %%A in ('@call "%WinDir%\System32\sc.exe" query type^= %.si.ty% state^= all 2^>NUL') do @if "%%A" == "DISPLAY_NAME:" (@set ".si.dn=%%B") else @if "%%A" == "STATE" @for /f "tokens=2" %%N in ("%%B") do @call :si.svc %%N
@goto :eof
  :si.svc
@set ".si.st=[Stopped]"
  @if "%~1" == "4" (@set ".si.st=[Running]")
  @if "%~1" == "7" (@set ".si.st=[Paused] ")
@for /f "tokens=1* delims==" %%A in ('@set .si.dn 2^>NUL') do @if /i "%%A" == ".si.dn" @echo(   %.si.st%   %%B
@goto :eof

@rem si.uptime(): void
@rem   printUptimeFromNetStatistics()
:si.uptime
@set ".si.since="
@for /f "delims=" %%L in ('@call "%WinDir%\System32\net.exe" statistics workstation 2^>NUL') do @if NOT defined .si.since @set ".si.l=%%L"&@call :si.up.line
  @if NOT defined .si.since (@goto :eof)
@call "%~dp0..\..\.balib\dt\dt.cmd" :.dt.iso "%.si.ud%"
@call "%~dp0..\..\.balib\dt\dt.cmd" :.dt.jdn "%.dt.iso%"
@set ".si.n0=%.dt.n%"
@for /f "tokens=1-3 delims=:" %%A in ("%.si.ut%") do @set /a ".si.s0=%%A*3600+(1%%B-100)*60+(1%%C-100)"
@call "%~dp0..\..\.balib\dt\dt.cmd" :.dt.now
@set /a ".si.el=(%.dt.n%-%.si.n0%)*86400+%.dt.s%-%.si.s0%"
@call "%~dp0..\..\.balib\dt\dt.cmd" :.dt.span %.si.el%
@echo(System Up Time: %.dt.sd% Days, %.dt.sh% Hr, %.dt.sm% Min, %.dt.ss% Sec
@goto :eof
  :si.up.line
@set ".si.ud="&@set ".si.ut="
@for %%W in (%.si.l%) do @call :si.up.word "%%~W"
  @if defined .si.ut (@if defined .si.ud (@set ".si.since=1"))
@goto :eof
  :si.up.word
@set ".si.w=%~1"
@set ".si.x=%.si.w::=%"
  @if NOT "%.si.x%" == "%.si.w%" (@set ".si.ut=%.si.w%"&@goto :eof)
@set ".si.x=%.si.w:/=%"
@set ".si.x=%.si.x:.=%"
@set ".si.x=%.si.x:-=%"
  @if NOT "%.si.x%" == "%.si.w%" (@set ".si.ud=%.si.w%")
@goto :eof

@rem si.clean(): void
@rem   removeVariables()
:si.clean
@for %%P in (argv[ argk[ .si. .dt. .cim) do @for /f "delims==" %%V in ('@set %%P 2^>NUL') do @set "%%V="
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
