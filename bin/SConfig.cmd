@rem SConfig(): N in env:ERRORLEVEL
@rem   configureServerByMenuLikeServerCoreSConfig()
:SConfig
  @if "%~1" == "/?" (@goto sc.help)
@set ".sc.rc=0"&@set ".sc.eof=0"&@set ".sc.quit="
@call "%~dp0..\..\.balib\acct\acct.cmd" :.acct.root
  @if NOT defined .acct.r (@echo(SConfig must be run from an elevated command prompt ^(Run as administrator^).>&2&@set ".sc.rc=1"&@goto sc.end)
  :sc.menu
  @if defined .sc.quit (@goto sc.end)
@call :sc.state
  @if NOT defined BANIX_DRYRUN (@cls)
@echo(===============================================================================
@echo(                         Server Configuration
@echo(===============================================================================
@echo(
@echo(1) Domain/Workgroup:                    %.sc.dt%:  %.sc.dn%
@echo(2) Computer Name:                       %COMPUTERNAME%
@echo(3) Add Local Administrator
@echo(4) Configure Remote Management          %.sc.rm%
@echo(
@echo(5) Windows Update Settings:             %.sc.au%
@echo(6) Download and Install Updates
@echo(7) Remote Desktop:                      %.sc.rd%
@echo(
@echo(8) Network Settings
@echo(9) Date and Time
@echo(10) Telemetry settings                  %.sc.tm%
@echo(11) Windows Activation
@echo(
@echo(12) Log Off User
@echo(13) Restart Server
@echo(14) Shut Down Server
@echo(15) Exit to Command Line
@echo(
@call :sc.ask "Enter number to select an option: "
@for %%N in (1 2 3 4 5 6 7 8 9 10 11 12 13 14 15) do @if "%%N" == "%.sc.a%" @call :sc.opt%%N
@goto sc.menu
  :sc.end
@set "ERRORLEVEL=%.sc.rc%"
@for %%P in (.sc. .dom. .acct.) do @for /f "delims==" %%V in ('@set %%P 2^>NUL') do @set "%%V="
@goto .std.err.out
  :sc.help
@echo(SConfig
@echo(    Menu driven configuration of a server installation: domain or
@echo(    workgroup, computer name, local administrators, remote management,
@echo(    Windows Update, Remote Desktop, network, date and time, telemetry,
@echo(    activation, log off, restart and shut down.
@echo(    Set BANIX_DRYRUN=1 to see the commands instead of running them.
@set "ERRORLEVEL=0"&@goto .std.err.out

@rem sc.ask(prompt): S in env:.sc.a
@rem   readOneLineAndStopAfterRepeatedEndOfInput(prompt)
:sc.ask
@set ".sc.a="
@set /p ".sc.a=%~1"
  @if defined .sc.a (@set ".sc.eof=0"&@goto :eof)
@set /a ".sc.eof+=1"
  @if %.sc.eof% GTR 3 (@echo(&@set ".sc.quit=1")
@goto :eof

@rem sc.yes(prompt): B in env:.sc.y
@rem   askYesOrNo(prompt)
:sc.yes
@set ".sc.y="
@call :sc.ask "%~1"
@set ".sc.t=#%.sc.a%"
  @if /i "%.sc.t:~1,1%" == "y" (@set ".sc.y=1")
@goto :eof

@rem sc.do(): void
@rem   runOrPrintPreparedCommand(commandIn.sc.cmd)
:sc.do
  @if defined BANIX_DRYRUN (@echo(+ %.sc.cmd%&@goto :eof)
@%.sc.cmd%
@goto :eof

@rem sc.state(): S in env:.sc.dt .sc.dn .sc.rm .sc.au .sc.rd .sc.tm
@rem   readCurrentSettingsForTheMenu()
:sc.state
@set ".sc.dt=Workgroup"&@set ".sc.dn=%USERDOMAIN%"
@call "%~dp0..\..\.balib\acct\dom.cmd" :.dom.run state
@for /f "tokens=1,2 delims=|" %%A in ("%.dom.r%") do @if /i "%%A" == "domain" (@set ".sc.dt=Domain"&@set ".sc.dn=%%B") else @if /i "%%A" == "workgroup" @set ".sc.dn=%%B"
@set ".sc.rm=Disabled"
@for /f "tokens=1-3" %%A in ('@call "%WinDir%\System32\sc.exe" query WinRM 2^>NUL') do @if "%%A" == "STATE" @if "%%C" == "4" @set ".sc.rm=Enabled"
@set ".sc.au=Automatic"&@set ".sc.k=HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU"
@for /f "tokens=1-3" %%A in ('@call "%WinDir%\System32\reg.exe" query "%.sc.k%" /v AUOptions 2^>NUL') do @if /i "%%A" == "AUOptions" @if "%%C" == "0x3" @set ".sc.au=DownloadOnly"
@for /f "tokens=1-3" %%A in ('@call "%WinDir%\System32\reg.exe" query "%.sc.k%" /v NoAutoUpdate 2^>NUL') do @if /i "%%A" == "NoAutoUpdate" @if "%%C" == "0x1" @set ".sc.au=Manual"
@set ".sc.rd=Disabled"
@for /f "tokens=1-3" %%A in ('@call "%WinDir%\System32\reg.exe" query "HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server" /v fDenyTSConnections 2^>NUL') do @if /i "%%A" == "fDenyTSConnections" @if "%%C" == "0x0" @set ".sc.rd=Enabled"
@set ".sc.tm=Unknown"
@for /f "tokens=1-3" %%A in ('@call "%WinDir%\System32\reg.exe" query "HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection" /v AllowTelemetry 2^>NUL') do @if /i "%%A" == "AllowTelemetry" @call :sc.tm.name %%C
@goto :eof
  :sc.tm.name
@set /a ".sc.t=%~1"
@for %%T in (0:Security 1:Required 2:Enhanced 3:Optional) do @for /f "tokens=1,2 delims=:" %%A in ("%%T") do @if "%%A" == "%.sc.t%" @set ".sc.tm=%%B"
@goto :eof

@rem sc.restart(): void
@rem   offerRestartAfterAChange()
:sc.restart
@call :sc.yes "Restart now? (Y)es or (N)o "
  @if NOT defined .sc.y (@goto :eof)
@set .sc.cmd="%WinDir%\System32\shutdown.exe" /r /t 0
@call :sc.do
@goto :eof

@rem sc.opt1(): void
@rem   changeDomainOrWorkgroupMembership()
:sc.opt1
@echo(
@echo(Change Domain/Workgroup Membership
@call :sc.ask "Join (D)omain or (W)orkgroup? (Blank=Cancel) "
  @if /i "%.sc.a%" == "d" (@goto sc.opt1.d)
  @if /i "%.sc.a%" == "w" (@goto sc.opt1.w)
@goto :eof
  :sc.opt1.d
@call :sc.ask "Name of domain to join: "
  @if NOT defined .sc.a (@goto :eof)
@set "BANIX_DOM_NAME=%.sc.a%"
@call :sc.ask "Specify an authorized domain\user: "
@set "BANIX_DOM_USER=%.sc.a%"&@set "BANIX_DOM_PASS=*"
@echo(Joining %BANIX_DOM_NAME%...
@call "%~dp0..\..\.balib\acct\dom.cmd" :.dom.run join
@goto sc.opt1.result
  :sc.opt1.w
@call :sc.ask "Name of workgroup to join: "
  @if NOT defined .sc.a (@goto :eof)
@set "BANIX_DOM_NAME=%.sc.a%"
@echo(Joining %BANIX_DOM_NAME%...
@call "%~dp0..\..\.balib\acct\dom.cmd" :.dom.run workgroup
  :sc.opt1.result
  @if NOT "%.dom.r%" == "ok" (@for /f "tokens=1*" %%A in ("%.dom.r%") do @echo(Failed: %%B)
  @if NOT "%.dom.r%" == "ok" (@goto :eof)
@echo(Join succeeded. A restart is required to apply the change.
@call :sc.restart
@goto :eof

@rem sc.opt2(): void
@rem   renameComputer()
:sc.opt2
@echo(
@call :sc.ask "Enter new computer name (Blank=Cancel): "
  @if NOT defined .sc.a (@goto :eof)
@set "BANIX_DOM_NEW=%.sc.a%"
@call "%~dp0..\..\.balib\acct\dom.cmd" :.dom.run rename
  @if NOT "%.dom.r%" == "ok" (@for /f "tokens=1*" %%A in ("%.dom.r%") do @echo(Failed: %%B)
  @if NOT "%.dom.r%" == "ok" (@goto :eof)
@echo(The computer name will change after a restart.
@call :sc.restart
@goto :eof

@rem sc.opt3(): void
@rem   addLocalAdministrator()
:sc.opt3
@echo(
@call :sc.ask "Enter account to add (Blank=Cancel): "
  @if NOT defined .sc.a (@goto :eof)
@set ".sc.adm=Administrators"
@set ".sc.ps=%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe"
  @if exist "%.sc.ps%" (@call :sc.adm.name)
@set .sc.cmd="%WinDir%\System32\net.exe" localgroup "%.sc.adm%" "%.sc.a%" /add
@call :sc.do
@goto :eof
  :sc.adm.name
@for /f "delims=" %%G in ('""%.sc.ps%" -NoProfile -NonInteractive -EncodedCommand KABOAGUAdwAtAE8AYgBqAGUAYwB0ACAAUwBlAGMAdQByAGkAdAB5AC4AUAByAGkAbgBjAGkAcABhAGwALgBTAGUAYwB1AHIAaQB0AHkASQBkAGUAbgB0AGkAZgBpAGUAcgAoACcAUwAtADEALQA1AC0AMwAyAC0ANQA0ADQAJwApACkALgBUAHIAYQBuAHMAbABhAHQAZQAoAFsAUwBlAGMAdQByAGkAdAB5AC4AUAByAGkAbgBjAGkAcABhAGwALgBOAFQAQQBjAGMAbwB1AG4AdABdACkALgBWAGEAbAB1AGUALgBTAHAAbABpAHQAKABbAGMAaABhAHIAXQA5ADIAKQBbADEAXQA=" 2^>NUL') do @set ".sc.adm=%%G"
@goto :eof

@rem sc.opt4(): void
@rem   configureRemoteManagement()
:sc.opt4
@echo(
@echo(--------------------------------
@echo(  Configure Remote Management
@echo(--------------------------------
@echo(
@echo(1) Enable Remote Management
@echo(2) Disable Remote Management
@echo(3) Configure Server Response to Ping
@echo(4) Return to main menu
@echo(
@call :sc.ask "Enter selection: "
  @if "%.sc.a%" == "1" (@set .sc.cmd=call "%WinDir%\System32\winrm.cmd" quickconfig -quiet&@call :sc.do)
  @if "%.sc.a%" == "2" (@set .sc.cmd="%WinDir%\System32\sc.exe" config WinRM start= demand&@call :sc.do)
  @if "%.sc.a%" == "2" (@set .sc.cmd="%WinDir%\System32\net.exe" stop WinRM&@call :sc.do)
  @if "%.sc.a%" == "3" (@call :sc.ping)
@goto :eof
  :sc.ping
@call :sc.yes "Enable server response to ping? (Y)es or (N)o "
@set .sc.cmd="%WinDir%\System32\netsh.exe" advfirewall firewall delete rule name="banix ICMPv4 echo"
@call :sc.do
  @if NOT defined .sc.y (@goto :eof)
@set .sc.cmd="%WinDir%\System32\netsh.exe" advfirewall firewall add rule name="banix ICMPv4 echo" protocol=icmpv4:8,any dir=in action=allow
@call :sc.do
@goto :eof

@rem sc.opt5(): void
@rem   setWindowsUpdatePolicy()
:sc.opt5
@echo(
@call :sc.ask "Select (A)utomatic download and install, (D)ownload only or (M)anual updates: "
@set ".sc.k=HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU"
  @if /i "%.sc.a%" == "a" (@set ".sc.n=0"&@set ".sc.o=4")
  @if /i "%.sc.a%" == "d" (@set ".sc.n=0"&@set ".sc.o=3")
  @if /i "%.sc.a%" == "m" (@set ".sc.n=1"&@set ".sc.o=1")
  @if /i NOT "%.sc.a%" == "a" (@if /i NOT "%.sc.a%" == "d" (@if /i NOT "%.sc.a%" == "m" (@goto :eof)))
@set .sc.cmd="%WinDir%\System32\reg.exe" add "%.sc.k%" /v NoAutoUpdate /t REG_DWORD /d %.sc.n% /f
@call :sc.do
@set .sc.cmd="%WinDir%\System32\reg.exe" add "%.sc.k%" /v AUOptions /t REG_DWORD /d %.sc.o% /f
@call :sc.do
@echo(Windows Update settings changed.
@goto :eof

@rem sc.opt6(): void
@rem   searchDownloadAndInstallUpdates()
:sc.opt6
@echo(
@call :sc.ask "Search for for (A)ll updates or (R)ecommended updates only? (Blank=Cancel) "
  @if NOT defined .sc.a (@goto :eof)
@set "BANIX_WU_ALL="
  @if /i "%.sc.a%" == "a" (@set "BANIX_WU_ALL=1")
@set ".sc.ps=%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe"
  @if NOT exist "%.sc.ps%" (@echo(Windows Update needs PowerShell in this implementation.&@goto :eof)
@set ".sc.e=JABQAHIAbwBnAHIAZQBzAHMAUAByAGUAZgBlAHIAZQBuAGMAZQA9ACcAUwBpAGwAZQBuAHQAbAB5AEMAbwBuAHQAaQBuAHUAZQAnAAoAJABjAHIAaQB0AD0AIgBJAHMASQBuAHMAdABhAGwAbABlAGQAPQAwACAAYQBuAGQAIABUAHkAcABlAD0AJwBTAG8AZgB0AHcAYQByAGUAJwAgAGEAbgBkACAASQBzAEgAaQBkAGQAZQBuAD0AMAAiAAoAaQBmACgAJABlAG4AdgA6AEIAQQBOAEkAWABfAFcAVQBfAEEATABMACAALQBuAGUAIAAnADEAJwApAHsAJABjAHIAaQB0AD0AJABjAHIAaQB0ACsAIgAgAGEAbgBkACAAQgByAG8AdwBzAGUATwBuAGwAeQA9ADAAIgB9AAoAVwByAGkAdABlAC0ASABvAHMAdAAgACcAUwBlAGEAcgBjAGgAaQBuAGcAIABmAG8AcgAgAHUAcABkAGEAdABlAHMALgAuAC4AJwAKAHQAcgB5AHsAJABzAD0ATgBlAHcALQBPAGIAagBlAGMAdAAgAC0AQwBvAG0ATwBiAGoAZQBjAHQAIABNAGkAYwByAG8AcwBvAGYAdAAuAFUAcABkAGEAdABlAC4AUwBlAHMAcwBpAG8AbgA7ACQAcgA9ACQAcwAuAEMAcgBlAGEAdABlAFUAcABkAGEAdABlAFMAZQBhAHIAYwBoAGUAcgAoACkALgBTAGUAYQByAGMAaAAoACQAYwByAGkAdAApAH0AYwBhAHQAYwBoAHsAVwByAGkAdABlAC0ASABvAHMAdAAgACgAJwBFAHIAcgBvAHIAOgAgACcAKwAkAF8ALgBFAHgAYwBlAHAAdABpAG8AbgAuAE0AZQBzAHMAYQBnAGUAKQA7AGUAeABpAHQAIAAxAH0ACgBpAGYAKAAkAHIALgBVAHAAZABhAHQAZQBzAC4AQwBvAHUAbgB0ACAALQBlAHEAIAAwACkAewBXAHIAaQB0AGUALQBIAG8AcwB0ACAAJwBOAG8AIABhAHAAcABsAGkAYwBhAGIAbABlACAAdQBwAGQAYQB0AGUAcwAuACcAOwBlAHgAaQB0ACAAMAB9AAoAVwByAGkAdABlAC0ASABvAHMAdAAgACcATABpAHMAdAAgAG8AZgAgAGEAcABwAGwAaQBjAGEAYgBsAGUAIABpAHQAZQBtAHMAIABvAG4AIAB0AGgAZQAgAG0AYQBjAGgAaQBuAGUAOgAnAAoAZgBvAHIAKAAkAGkAPQAwADsAJABpACAALQBsAHQAIAAkAHIALgBVAHAAZABhAHQAZQBzAC4AQwBvAHUAbgB0ADsAJABpACsAKwApAHsAVwByAGkAdABlAC0ASABvAHMAdAAgACgAKAAkAGkAKwAxACkALgBUAG8AUwB0AHIAaQBuAGcAKAApACsAJwApACAAJwArACQAcgAuAFUAcABkAGEAdABlAHMALgBJAHQAZQBtACgAJABpACkALgBUAGkAdABsAGUAKQB9AAoAJABjAD0AUgBlAGEAZAAtAEgAbwBzAHQAIAAnAFMAZQBsAGUAYwB0ACAAYQBuACAAbwBwAHQAaQBvAG4AOgAgACgAQQApAGwAbAAgAHUAcABkAGEAdABlAHMALAAgACgATgApAG8AIAB1AHAAZABhAHQAZQBzACAAbwByACAAKABTACkAZQBsAGUAYwB0ACAAYQAgAHMAaQBuAGcAbABlACAAdQBwAGQAYQB0AGUAPwAnAAoAJABjAG8AbAA9AE4AZQB3AC0ATwBiAGoAZQBjAHQAIAAtAE"
@set ".sc.e=%.sc.e%MAbwBtAE8AYgBqAGUAYwB0ACAATQBpAGMAcgBvAHMAbwBmAHQALgBVAHAAZABhAHQAZQAuAFUAcABkAGEAdABlAEMAbwBsAGwACgBpAGYAKAAkAGMAIAAtAG0AYQB0AGMAaAAgACcAXgBbAEEAYQBdACcAKQB7AGYAbwByAGUAYQBjAGgAKAAkAHUAIABpAG4AIAAkAHIALgBVAHAAZABhAHQAZQBzACkAewBbAHYAbwBpAGQAXQAkAGMAbwBsAC4AQQBkAGQAKAAkAHUAKQB9AH0AZQBsAHMAZQBpAGYAKAAkAGMAIAAtAG0AYQB0AGMAaAAgACcAXgBbAFMAcwBdACcAKQB7ACQAbgA9AFsAaQBuAHQAXQAoAFIAZQBhAGQALQBIAG8AcwB0ACAAJwBTAGUAbABlAGMAdAAgAHUAcABkAGEAdABlACAAbgB1AG0AYgBlAHIAJwApADsAaQBmACgAJABuACAALQBsAHQAIAAxACAALQBvAHIAIAAkAG4AIAAtAGcAdAAgACQAcgAuAFUAcABkAGEAdABlAHMALgBDAG8AdQBuAHQAKQB7AGUAeABpAHQAIAAwAH0AOwBbAHYAbwBpAGQAXQAkAGMAbwBsAC4AQQBkAGQAKAAkAHIALgBVAHAAZABhAHQAZQBzAC4ASQB0AGUAbQAoACQAbgAtADEAKQApAH0AZQBsAHMAZQB7AGUAeABpAHQAIAAwAH0ACgBpAGYAKAAkAGUAbgB2ADoAQgBBAE4ASQBYAF8ARABSAFkAUgBVAE4AKQB7AFcAcgBpAHQAZQAtAEgAbwBzAHQAIAAoACcAKwAgAGQAbwB3AG4AbABvAGEAZAAgAGEAbgBkACAAaQBuAHMAdABhAGwAbAAgACcAKwAkAGMAbwBsAC4AQwBvAHUAbgB0ACsAJwAgAHUAcABkAGEAdABlACgAcwApACcAKQA7AGUAeABpAHQAIAAwAH0ACgBXAHIAaQB0AGUALQBIAG8AcwB0ACAAJwBEAG8AdwBuAGwAbwBhAGQAaQBuAGcAIAB1AHAAZABhAHQAZQBzAC4ALgAuACcAOwAkAGQAPQAkAHMALgBDAHIAZQBhAHQAZQBVAHAAZABhAHQAZQBEAG8AdwBuAGwAbwBhAGQAZQByACgAKQA7ACQAZAAuAFUAcABkAGEAdABlAHMAPQAkAGMAbwBsADsAWwB2AG8AaQBkAF0AJABkAC4ARABvAHcAbgBsAG8AYQBkACgAKQAKAFcAcgBpAHQAZQAtAEgAbwBzAHQAIAAnAEkAbgBzAHQAYQBsAGwAaQBuAGcAIAB1AHAAZABhAHQAZQBzAC4ALgAuACcAOwAkAGkAbgA9ACQAcwAuAEMAcgBlAGEAdABlAFUAcABkAGEAdABlAEkAbgBzAHQAYQBsAGwAZQByACgAKQA7ACQAaQBuAC4AVQBwAGQAYQB0AGUAcwA9ACQAYwBvAGwAOwAkAHIAZQBzAD0AJABpAG4ALgBJAG4AcwB0AGEAbABsACgAKQAKAFcAcgBpAHQAZQAtAEgAbwBzAHQAIAAoACcASQBuAHMAdABhAGwAbABhAHQAaQBvAG4AIABSAGUAcwB1AGwAdAA6ACAAJwArACQAcgBlAHMALgBSAGUAcwB1AGwAdABDAG8AZABlACkACgBpAGYAKAAkAHIAZQBzAC4AUgBlAGIAbwBvAHQAUgBlAHEAdQBpAHIAZQBkACkAewBXAHIAaQB0AGUALQBIAG8AcwB0ACAAJwBSAGUAYgBvAG8AdAAgAFIAZQBxAHUAaQByAGUAZAA6ACAAVAByAHUAZQAnAH0ACgA="
@"%.sc.ps%" -NoProfile -EncodedCommand %.sc.e%
@set "BANIX_WU_ALL="&@set ".sc.e="
@goto :eof

@rem sc.opt7(): void
@rem   enableOrDisableRemoteDesktop()
:sc.opt7
@echo(
@call :sc.ask "(E)nable or (D)isable Remote Desktop? (Blank=Cancel) "
@set ".sc.k=HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server"
  @if /i "%.sc.a%" == "e" (@goto sc.opt7.e)
  @if /i NOT "%.sc.a%" == "d" (@goto :eof)
@set .sc.cmd="%WinDir%\System32\reg.exe" add "%.sc.k%" /v fDenyTSConnections /t REG_DWORD /d 1 /f
@call :sc.do
@set .sc.cmd="%WinDir%\System32\netsh.exe" advfirewall firewall set rule group="@FirewallAPI.dll,-28752" new enable=no
@call :sc.do
@echo(Remote Desktop disabled.
@goto :eof
  :sc.opt7.e
@echo(
@echo(1) Allow only clients running Remote Desktop with Network Level Authentication (more secure)
@echo(2) Allow clients running any version of Remote Desktop (less secure)
@echo(
@call :sc.ask "Enter selection: "
@set ".sc.n=1"
  @if "%.sc.a%" == "2" (@set ".sc.n=0")
@set .sc.cmd="%WinDir%\System32\reg.exe" add "%.sc.k%" /v fDenyTSConnections /t REG_DWORD /d 0 /f
@call :sc.do
@set .sc.cmd="%WinDir%\System32\reg.exe" add "%.sc.k%\WinStations\RDP-Tcp" /v UserAuthentication /t REG_DWORD /d %.sc.n% /f
@call :sc.do
@set .sc.cmd="%WinDir%\System32\netsh.exe" advfirewall firewall set rule group="@FirewallAPI.dll,-28752" new enable=yes
@call :sc.do
@echo(Remote Desktop enabled.
@goto :eof

@rem sc.opt8(): void
@rem   configureOneNetworkAdapter()
:sc.opt8
@echo(
@echo(--------------------------------
@echo(       Network settings
@echo(--------------------------------
@echo(
@echo(Available Network Adapters
@echo(
@set ".sc.i=0"
@for /f "skip=3 tokens=3*" %%A in ('@call "%WinDir%\System32\netsh.exe" interface show interface 2^>NUL') do @call :sc.nic "%%B"
@echo(
@call :sc.ask "Select Network Adapter Index# (Blank=Cancel): "
  @if NOT defined .sc.a (@goto :eof)
@set ".sc.nic="
@call set ".sc.nic=%%.sc.nic[%.sc.a%]%%"
  @if NOT defined .sc.nic (@echo(Invalid selection.&@goto :eof)
@echo(
@call "%WinDir%\System32\netsh.exe" interface ip show config name="%.sc.nic%"
@echo(1) Set Network Adapter Address
@echo(2) Set DNS Servers
@echo(3) Clear DNS Server Settings
@echo(4) Return to Main Menu
@echo(
@call :sc.ask "Select option: "
  @if "%.sc.a%" == "1" (@call :sc.nic.addr)
  @if "%.sc.a%" == "2" (@call :sc.nic.dns)
  @if "%.sc.a%" == "3" (@set .sc.cmd="%WinDir%\System32\netsh.exe" interface ip set dns name="%.sc.nic%" source=dhcp&@call :sc.do)
@goto :eof
  :sc.nic
@set /a ".sc.i+=1"
@set ".sc.nic[%.sc.i%]=%~1"
@echo(%.sc.i%   %~1
@goto :eof
  :sc.nic.addr
@call :sc.ask "Select (D)HCP, (S)tatic IP (Blank=Cancel): "
  @if /i "%.sc.a%" == "d" (@set .sc.cmd="%WinDir%\System32\netsh.exe" interface ip set address name="%.sc.nic%" source=dhcp&@call :sc.do&@goto :eof)
  @if /i NOT "%.sc.a%" == "s" (@goto :eof)
@call :sc.ask "Enter static IP address: "
@set ".sc.ip=%.sc.a%"
@call :sc.ask "Enter subnet mask (Blank = Default 255.255.255.0): "
@set ".sc.mask=255.255.255.0"
  @if defined .sc.a (@set ".sc.mask=%.sc.a%")
@call :sc.ask "Enter default gateway: "
@set ".sc.gw=none"
  @if defined .sc.a (@set ".sc.gw=%.sc.a% 1")
@set .sc.cmd="%WinDir%\System32\netsh.exe" interface ip set address name="%.sc.nic%" source=static addr=%.sc.ip% mask=%.sc.mask% gateway=%.sc.gw%
@call :sc.do
@goto :eof
  :sc.nic.dns
@call :sc.ask "Enter new preferred DNS server (Blank=Cancel): "
  @if NOT defined .sc.a (@goto :eof)
@set .sc.cmd="%WinDir%\System32\netsh.exe" interface ip set dns name="%.sc.nic%" source=static addr=%.sc.a% register=primary
@call :sc.do
@call :sc.ask "Enter alternate DNS server (Blank = none): "
  @if NOT defined .sc.a (@goto :eof)
@set .sc.cmd="%WinDir%\System32\netsh.exe" interface ip add dns name="%.sc.nic%" addr=%.sc.a% index=2
@call :sc.do
@goto :eof

@rem sc.opt9(): void
@rem   openDateAndTimeApplet()
:sc.opt9
@set .sc.cmd=start "" "%WinDir%\System32\control.exe" timedate.cpl
@call :sc.do
@goto :eof

@rem sc.opt10(): void
@rem   setTelemetryLevel()
:sc.opt10
@echo(
@call :sc.ask "Enter new telemetry setting: (S)ecurity, (R)equired, (E)nhanced, (O)ptional (Blank=Cancel): "
@set ".sc.n="
@for %%T in (s:0 r:1 e:2 o:3) do @for /f "tokens=1,2 delims=:" %%A in ("%%T") do @if /i "%%A" == "%.sc.a%" @set ".sc.n=%%B"
  @if NOT defined .sc.n (@goto :eof)
@set .sc.cmd="%WinDir%\System32\reg.exe" add "HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection" /v AllowTelemetry /t REG_DWORD /d %.sc.n% /f
@call :sc.do
@goto :eof

@rem sc.opt11(): void
@rem   windowsActivationThroughSlmgr()
:sc.opt11
@echo(
@echo(1) Display license info
@echo(2) Activate Windows
@echo(3) Install product key
@echo(4) Return to main menu
@echo(
@call :sc.ask "Enter selection: "
  @if NOT exist "%WinDir%\System32\slmgr.vbs" (@if "%.sc.a%" LEQ "3" (@echo(slmgr.vbs is not available on this system.&@goto :eof))
  @if "%.sc.a%" == "1" (@set .sc.cmd="%WinDir%\System32\cscript.exe" //nologo "%WinDir%\System32\slmgr.vbs" /dli&@call :sc.do)
  @if "%.sc.a%" == "2" (@set .sc.cmd="%WinDir%\System32\cscript.exe" //nologo "%WinDir%\System32\slmgr.vbs" /ato&@call :sc.do)
  @if "%.sc.a%" == "3" (@call :sc.key)
@goto :eof
  :sc.key
@call :sc.ask "Enter product key (Blank=Cancel): "
  @if NOT defined .sc.a (@goto :eof)
@set .sc.cmd="%WinDir%\System32\cscript.exe" //nologo "%WinDir%\System32\slmgr.vbs" /ipk %.sc.a%
@call :sc.do
@goto :eof

@rem sc.opt12..15(): void
@rem   logOffRestartShutDownOrExit()
:sc.opt12
@call :sc.yes "Are you sure you want to log off? (Y)es or (N)o "
  @if defined .sc.y (@set .sc.cmd="%WinDir%\System32\shutdown.exe" /l&@call :sc.do)
@goto :eof
:sc.opt13
@call :sc.yes "Are you sure you want to restart this computer? (Y)es or (N)o "
  @if defined .sc.y (@set .sc.cmd="%WinDir%\System32\shutdown.exe" /r /t 0&@call :sc.do)
@goto :eof
:sc.opt14
@call :sc.yes "Are you sure you want to shut down this computer? (Y)es or (N)o "
  @if defined .sc.y (@set .sc.cmd="%WinDir%\System32\shutdown.exe" /s /t 0&@call :sc.do)
@goto :eof
:sc.opt15
@echo(Exiting to command line...
@set ".sc.quit=1"
@goto :eof

@rem std.errOut(): N in env:ERRORLEVEL
@rem   returnFrozenErrorLevel()
:.std.err.out
  @set "ERRORLEVEL="&@call "%WinDir%\System32\cmd.exe" /D /K @exit /B %ERRORLEVEL%
