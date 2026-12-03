@rem ServerManagerCmd(-query | -install name [-allSubFeatures] [-restart] [-whatIf] | -remove name [-restart] [-whatIf]): N in env:ERRORLEVEL
@rem   manageFeaturesLikeServer2008ServerManagerCmd(action, name)
:ServerManagerCmd
@set ".argp.win=1"&@set ".argp.prog=ServerManagerCmd"&@set ".argp.code=1"
@for %%V in (act name all restart whatif) do @set ".sm.%%V="
@goto .argp.parse

@rem arg: -help -?
:arg.help
:arg[/help]
@echo(Usage: ServerManagerCmd.exe
@echo(       -query [^<query.xml^>]
@echo(       -install ^<name^> [-allSubFeatures] [-restart] [-whatIf]
@echo(       -remove ^<name^> [-restart] [-whatIf]
@echo(       -help ^| -?
@echo(       -version
@echo(
@echo(Switch Parameters:
@echo(-query [^<query.xml^>]       Display a list of all roles, role services, and
@echo(                            features installed and available for installation
@echo(                            on the server.
@echo(-install ^<name^>             Install the role, role service, or feature.
@echo(-allSubFeatures             Install all subordinate role services and features.
@echo(-remove ^<name^>              Remove the role, role service, or feature.
@echo(-restart                    Restart the computer automatically, if restarting
@echo(                            is necessary to complete the operation.
@echo(-whatIf                     Display the operations to be performed.
@echo(
@echo(Names are DISM optional feature names (see -query).
@call :sm.clean&@goto .argp.stop
:arg[/version]
@echo(ServerManagerCmd 6.0 (banix, DISM based)
@call :sm.clean&@goto .argp.stop

@rem arg: actions and switches
:arg[/query][/q]
@set ".sm.act=query"&@goto .argp.next
:arg[/install][/i]
@set ".sm.act=install"&@goto sm.name
:arg[/remove][/r]
@set ".sm.act=remove"&@goto sm.name
  :sm.name
@set ".argp.ret=sm.name.got"&@goto .argp.take
  :sm.name.got
  @if defined .argp.end (@goto .argp.need)
@set ".sm.name=%.argp.w%"
@goto .argp.next
:arg[/allsubfeatures][/a]
@set ".sm.all=/All"&@goto .argp.next
:arg[/restart]
@set ".sm.restart=1"&@goto .argp.next
:arg[/whatif][/w]
@set ".sm.whatif=1"&@goto .argp.next
:arg[/resultpath][/logpath][/inputpath][/p][/l]
@set ".argp.ret=sm.skip"&@goto .argp.take
  :sm.skip
@goto .argp.next

@rem main(): N in env:ERRORLEVEL
@rem   runRequestedAction()
:main
@set ".sm.rc=1"
  @if NOT defined .sm.act (@echo(Error: no action specified. Type "ServerManagerCmd -help" for usage.>&2&@goto main.end)
@call "%~dp0..\..\.balib\acct\acct.cmd" :.acct.root
  @if NOT defined .acct.r (@echo(Error: The requested operation requires elevation.>&2&@set ".sm.rc=740"&@goto main.end)
  @if "%.sm.act%" == "query" (@goto main.query)
  @if defined .sm.whatif (@echo(Start %.sm.act% ^(whatIf^): %.sm.name%&@echo(Success: %.sm.act% of [%.sm.name%] would be performed.&@set ".sm.rc=0"&@goto main.end)
@echo(Start %.sm.act%...
  @if "%.sm.act%" == "install" (@call "%~dp0..\..\.balib\acct\feat.cmd" :.feat.set "%.sm.name%" enable "%.sm.all%") else (@call "%~dp0..\..\.balib\acct\feat.cmd" :.feat.set "%.sm.name%" disable)
@set ".sm.rc=%.feat.rc%"
  @if "%.sm.rc%" == "0" (@echo(Success: %.sm.act% succeeded: [%.sm.name%].&@goto main.end)
  @if "%.sm.rc%" == "3010" (@echo(Success: %.sm.act% succeeded: [%.sm.name%]. A restart is required.)
  @if "%.sm.rc%" == "3010" (@if defined .sm.restart (@call :sm.reboot))
  @if "%.sm.rc%" == "3010" (@goto main.end)
@echo(Error: %.sm.act% failed for [%.sm.name%] ^(DISM %.sm.rc%^).>&2
@goto main.end
  :main.query
@call "%~dp0..\..\.balib\acct\feat.cmd" :.feat.list
  @if NOT "%.feat.rc%" == "0" (@echo(Error: DISM could not list the features.>&2&@goto main.end)
@echo(----- Features -----
@for /l %%I in (1,1,%.feat.n%) do @call :sm.row %%I
@set ".sm.rc=0"
  :main.end
@call :sm.clean&@set "ERRORLEVEL=%.sm.rc%"&@set ".sm.rc="&@goto .std.err.out

@rem sm.row(index): void
@rem   printOneFeatureLine(index)
:sm.row
@call set ".sm.x=%%.feat.name[%~1]%%"
@call set ".sm.o=%%.feat.on[%~1]%%"
  @if defined .sm.o (@echo([X] %.sm.x%  [%.sm.x%]) else (@echo([ ] %.sm.x%  [%.sm.x%])
@goto :eof

@rem sm.reboot(): void
@rem   restartComputerNow()
:sm.reboot
  @if defined BANIX_DRYRUN (@echo(+ shutdown /r /t 0&@goto :eof)
@call "%WinDir%\System32\shutdown.exe" /r /t 0
@goto :eof

@rem sm.clean(): void
@rem   removeVariables()
:sm.clean
@for %%P in (argv[ argk[ .sm. .feat. .acct.) do @for /f "delims==" %%V in ('@set %%P 2^>NUL') do @set "%%V="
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
