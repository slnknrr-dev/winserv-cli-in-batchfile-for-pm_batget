@rem ocsetup(component [/uninstall] [/passive] [/quiet] [/norestart]): N in env:ERRORLEVEL
@rem   installOptionalComponentLikeServerCoreOcsetup(component, uninstall)
:ocsetup
@set ".argp.win=1"&@set ".argp.prog=OCSETUP"&@set ".argp.code=1"
@set ".os.un="
@goto .argp.parse

@rem arg: /?
:arg.help
@echo(Usage: ocsetup.exe component [/uninstall] [/passive] [/unattendfile:file]
@echo(                  [/quiet] [/log:file] [/norestart] [/x:parameters]
@echo(
@echo(  component       Name of the component to install or uninstall, as
@echo(                  listed by OCLIST. Names are case-sensitive.
@echo(  /uninstall      Uninstalls the component.
@echo(  /passive, /quiet, /norestart are accepted; the change never restarts
@echo(  the computer by itself. The work is done by DISM.
@set "argc="&@set ".os.un="&@goto .argp.stop

@rem arg: switches
:arg[/uninstall]
@set ".os.un=1"&@goto .argp.next
:arg[/passive][/quiet][/norestart]
@goto .argp.next
:arg[/unattendfile][/log][/x]
@set ".argp.err=Option '%.argp.o%' is not supported by this implementation."&@set ".os.un="&@goto .argp.fail

@rem main(): N in env:ERRORLEVEL
@rem   enableOrDisableOneComponent()
:main
@set ".os.rc=1"
  @if NOT "%argc%" == "1" (@echo(Error: exactly one component name is required. Type "OCSETUP /?" for usage.>&2&@goto main.end)
@call "%~dp0..\..\.balib\acct\acct.cmd" :.acct.root
  @if NOT defined .acct.r (@echo(Error: 740 Elevated permissions are required to run OCSetup.>&2&@set ".os.rc=740"&@goto main.end)
  @if defined .os.un (@call "%~dp0..\..\.balib\acct\feat.cmd" :.feat.set "%argv[1]%" disable) else (@call "%~dp0..\..\.balib\acct\feat.cmd" :.feat.set "%argv[1]%" enable /All)
@set ".os.rc=%.feat.rc%"
  @if "%.os.rc%" == "3010" (@echo(The operation completed successfully. A restart is required.)
  @if NOT "%.os.rc%" == "0" (@if NOT "%.os.rc%" == "3010" (@echo(Error: %.os.rc% DISM could not change the component.>&2))
  :main.end
@set "ERRORLEVEL=%.os.rc%"
@for %%P in (argv[ argk[ .os. .feat. .acct.) do @for /f "delims==" %%V in ('@set %%P 2^>NUL') do @set "%%V="
@set "argc="&@goto .std.err.out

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
