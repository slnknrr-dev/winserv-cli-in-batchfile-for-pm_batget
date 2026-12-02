@rem oclist(): N in env:ERRORLEVEL
@rem   listOptionalComponentsLikeServerCoreOclist()
:oclist
  @if "%~1" == "/?" (@goto oclist.help)
@call "%~dp0..\..\.balib\acct\acct.cmd" :.acct.root
  @if NOT defined .acct.r (@echo(Error: 740 Elevated permissions are required to run OCList.>&2&@call "%~dp0..\..\.balib\acct\acct.cmd" :.acct.clean&@set "ERRORLEVEL=740"&@goto .std.err.out)
@call "%~dp0..\..\.balib\acct\acct.cmd" :.acct.clean
@echo(Use the listed update names with Ocsetup.exe to install/uninstall a server role or optional feature.
@echo(
@call "%~dp0..\..\.balib\acct\feat.cmd" :.feat.list
  @if NOT "%.feat.rc%" == "0" (@echo(Error: DISM could not list the features.>&2&@call "%~dp0..\..\.balib\acct\feat.cmd" :.feat.clean&@set "ERRORLEVEL=1"&@goto .std.err.out)
@for /l %%I in (1,1,%.feat.n%) do @call :oclist.row %%I
@call "%~dp0..\..\.balib\acct\feat.cmd" :.feat.clean&@set ".oc.x="&@set "ERRORLEVEL=0"&@goto .std.err.out
  :oclist.row
@call set ".oc.x=%%.feat.name[%~1]%%"
@call set ".oc.on=%%.feat.on[%~1]%%"
  @if defined .oc.on (@echo(Installed:%.oc.x%) else (@echo(Not Installed:%.oc.x%)
@set ".oc.on="
@goto :eof
  :oclist.help
@echo(OCLIST
@echo(    Lists the optional components (DISM features) and whether each one
@echo(    is installed. Names are used with OCSETUP.
@set "ERRORLEVEL=0"&@goto .std.err.out

@rem std.errOut(): N in env:ERRORLEVEL
@rem   returnFrozenErrorLevel()
:.std.err.out
  @set "ERRORLEVEL="&@call "%WinDir%\System32\cmd.exe" /D /K @exit /B %ERRORLEVEL%
