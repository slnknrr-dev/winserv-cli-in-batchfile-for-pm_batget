@rem netdom(JOIN|REMOVE|RENAMECOMPUTER|RESETPWD|QUERY|VERIFY|HELP ...): N in env:ERRORLEVEL
@rem   manageDomainMembershipLikeNetdom(command, options)
:netdom
@set ".argp.win=1"&@set ".argp.prog=NETDOM"&@set ".argp.code=87"
@for %%V in (dom user pass ou new force reboot server) do @set ".nd.%%V="
@goto .argp.parse

@rem arg: /?
:arg.help
@call :nd.usage
@call :nd.clean&@goto .argp.stop

@rem arg: options with a value
:arg[/domain][/d]
@set ".nd.want=dom"&@goto nd.take
:arg[/userd][/ud]
@set ".nd.want=user"&@goto nd.take
:arg[/passwordd][/pd]
@set ".nd.want=pass"&@goto nd.take
:arg[/ou]
@set ".nd.want=ou"&@goto nd.take
:arg[/newname]
@set ".nd.want=new"&@goto nd.take
:arg[/server][/s]
@set ".nd.want=server"&@goto nd.take
  :nd.take
@set ".argp.ret=nd.took"&@goto .argp.take
  :nd.took
  @if defined .argp.end (@goto .argp.need)
@set ".nd.%.nd.want%="
  @if defined .argp.w (@set ".nd.t=%.argp.w:{q}=%")
  @if defined .argp.w (@call set ".nd.%.nd.want%=%%.nd.t%%")
@goto .argp.next

@rem arg: flags
:arg[/force]
@set ".nd.force=1"&@goto .argp.next
:arg[/reboot][/reb]
@set ".nd.reboot=30"
  @if defined .argp.bnd (@set ".argp.ret=nd.reb.got"&@goto .argp.take)
@goto .argp.next
  :nd.reb.got
@set ".nd.reboot=%.argp.w%"
@goto .argp.next
:arg[/usero][/uo][/passwordo][/po][/verbose]
@set ".argp.ret=nd.skip"
  @if defined .argp.bnd (@goto .argp.take)
@goto .argp.next
  :nd.skip
@goto .argp.next

@rem main(): N in env:ERRORLEVEL
@rem   dispatchCommand()
:main
@set ".nd.rc=1"&@set ".nd.cmd="&@set ".nd.obj="
  @if "%argc%" == "0" (@call :nd.usage&@set ".nd.rc=87"&@goto main.end)
@set ".nd.cmd=%argv[1]%"
  @if %argc% GTR 1 (@set ".nd.obj=%argv[2]%")
  @if /i "%.nd.cmd%" == "HELP" (@call :nd.usage&@set ".nd.rc=0"&@goto main.end)
  @if /i "%.nd.cmd%" == "QUERY" (@goto main.query)
  @if /i "%.nd.cmd%" == "VERIFY" (@goto main.verify)
  @if /i "%.nd.cmd%" == "RESETPWD" (@goto main.resetpwd)
  @if NOT defined .nd.obj (@echo(The syntax of this command is:>&2&@call :nd.usage 1>&2&@set ".nd.rc=87"&@goto main.end)
@set ".nd.t=%.nd.obj:\=%"
  @if /i NOT "%.nd.t%" == "%COMPUTERNAME%" (@echo(Only the local computer %COMPUTERNAME% is supported by this implementation.>&2&@goto main.fail)
@call "%~dp0..\..\.balib\acct\acct.cmd" :.acct.root
  @if NOT defined .acct.r (@echo(Access is denied. Run NETDOM from an elevated prompt.>&2&@goto main.fail)
  @if /i "%.nd.cmd%" == "JOIN" (@goto main.join)
  @if /i "%.nd.cmd%" == "REMOVE" (@goto main.remove)
  @if /i "%.nd.cmd%" == "RENAMECOMPUTER" (@goto main.rename)
@echo(Unknown operation: %.nd.cmd%>&2
@set ".nd.rc=87"&@goto main.end
  :main.join
  @if NOT defined .nd.dom (@echo(The /Domain parameter is required.>&2&@goto main.fail)
@set "BANIX_DOM_NAME=%.nd.dom%"&@set "BANIX_DOM_USER=%.nd.user%"&@set "BANIX_DOM_PASS=%.nd.pass%"&@set "BANIX_DOM_OU=%.nd.ou%"
@call "%~dp0..\..\.balib\acct\dom.cmd" :.dom.run join
@goto main.result
  :main.remove
@set "BANIX_DOM_USER=%.nd.user%"&@set "BANIX_DOM_PASS=%.nd.pass%"
@call "%~dp0..\..\.balib\acct\dom.cmd" :.dom.run remove
@goto main.result
  :main.rename
  @if NOT defined .nd.new (@echo(The /NewName parameter is required.>&2&@goto main.fail)
  @if defined .nd.force (@goto main.rename.go)
@echo(This operation will rename the computer %COMPUTERNAME%
@echo(to %.nd.new%.
@echo(
@echo(Certain services, such as the Certificate Authority, rely on a fixed machine
@echo(name. If any services of this type are running on %COMPUTERNAME%,
@echo(then a computer name change would have an adverse impact.
@echo(
@set ".nd.y="
@set /p ".nd.y=Do you want to proceed (Y or N)? "
  @if /i NOT "%.nd.y%" == "y" (@echo(The operation was cancelled.&@goto main.fail)
  :main.rename.go
@set "BANIX_DOM_NEW=%.nd.new%"&@set "BANIX_DOM_USER=%.nd.user%"&@set "BANIX_DOM_PASS=%.nd.pass%"
@call "%~dp0..\..\.balib\acct\dom.cmd" :.dom.run rename
  :main.result
  @if NOT "%.dom.r%" == "ok" (@for /f "tokens=1*" %%A in ("%.dom.r%") do @echo(%%B>&2)
  @if NOT "%.dom.r%" == "ok" (@goto main.fail)
@echo(The computer needs to be restarted in order to complete the operation.
  @if defined .nd.reboot (@call :nd.reboot)
@goto main.ok
  :main.resetpwd
  @if NOT defined .nd.server (@echo(The /Server parameter is required.>&2&@goto main.fail)
@set "BANIX_DOM_SERVER=%.nd.server%"&@set "BANIX_DOM_USER=%.nd.user%"&@set "BANIX_DOM_PASS=%.nd.pass%"
@call "%~dp0..\..\.balib\acct\dom.cmd" :.dom.run resetpwd
  @if NOT "%.dom.r%" == "ok" (@for /f "tokens=1*" %%A in ("%.dom.r%") do @echo(%%B>&2)
  @if NOT "%.dom.r%" == "ok" (@goto main.fail)
@echo(The machine account password for the local machine has been successfully reset.
@goto main.ok
  :main.query
  @if NOT defined .nd.dom (@set ".nd.dom=%USERDNSDOMAIN%")
  @if NOT defined .nd.dom (@set ".nd.dom=%USERDOMAIN%")
  @if NOT exist "%WinDir%\System32\nltest.exe" (@echo(nltest.exe is required for QUERY.>&2&@goto main.fail)
  @if /i "%.nd.obj%" == "DC" (@echo(List of domain controllers with accounts in the domain:&@echo(&@call "%WinDir%\System32\nltest.exe" /dclist:%.nd.dom%&@goto main.qrc)
  @if /i "%.nd.obj%" == "PDC" (@echo(Primary domain controller for the domain:&@echo(&@call "%WinDir%\System32\nltest.exe" /dcname:%.nd.dom%&@goto main.qrc)
  @if /i "%.nd.obj%" == "TRUST" (@call "%WinDir%\System32\nltest.exe" /domain_trusts&@goto main.qrc)
@echo(QUERY %.nd.obj% is not supported by this implementation ^(use DC, PDC or TRUST^).>&2
@goto main.fail
  :main.qrc
  @if errorlevel 1 (@goto main.fail)
@goto main.ok
  :main.verify
  @if NOT defined .nd.dom (@set ".nd.dom=%USERDNSDOMAIN%")
  @if NOT exist "%WinDir%\System32\nltest.exe" (@echo(nltest.exe is required for VERIFY.>&2&@goto main.fail)
@call "%WinDir%\System32\nltest.exe" /sc_verify:%.nd.dom%
  @if errorlevel 1 (@goto main.fail)
  :main.ok
@echo(The command completed successfully.
@set ".nd.rc=0"&@goto main.end
  :main.fail
@echo(The command failed to complete successfully.>&2
@set ".nd.rc=1"
  :main.end
@call :nd.clean&@set "ERRORLEVEL=%.nd.rc%"&@set ".nd.rc="&@goto .std.err.out

@rem nd.reboot(): void
@rem   restartAfterDelay()
:nd.reboot
  @if defined BANIX_DRYRUN (@echo(+ shutdown /r /t %.nd.reboot%&@goto :eof)
@call "%WinDir%\System32\shutdown.exe" /r /t %.nd.reboot% /c "NETDOM"
@goto :eof

@rem nd.usage(): void
@rem   printNetdomUsage()
:nd.usage
@echo(The syntax of this command is:
@echo(
@echo(NETDOM [ JOIN ^| REMOVE ^| RENAMECOMPUTER ^| RESETPWD ^| QUERY ^| VERIFY ^| HELP ]
@echo(
@echo(NETDOM JOIN machine /Domain:domain [/OU:ou path] [/UserD:user]
@echo(           [/PasswordD:[password ^| *]] [/REBoot[:Time in seconds]]
@echo(NETDOM REMOVE machine [/UserD:user] [/PasswordD:[password ^| *]] [/REBoot[:Time]]
@echo(NETDOM RENAMECOMPUTER machine /NewName:new-name [/UserD:user]
@echo(           [/PasswordD:[password ^| *]] [/Force] [/REBoot[:Time]]
@echo(NETDOM RESETPWD /Server:domain-controller /UserD:user /PasswordD:[password ^| *]
@echo(NETDOM QUERY [/Domain:domain] DC ^| PDC ^| TRUST
@echo(NETDOM VERIFY machine [/Domain:domain]
@echo(
@echo(machine is the local computer. Membership changes go through PowerShell
@echo((Add-Computer, Remove-Computer, Rename-Computer) or wmic on XP; QUERY and
@echo(VERIFY go through nltest.exe.
@goto :eof

@rem nd.clean(): void
@rem   removeVariables()
:nd.clean
@for %%P in (argv[ argk[ .nd. .dom. .acct.) do @for /f "delims==" %%V in ('@set %%P 2^>NUL') do @set "%%V="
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
