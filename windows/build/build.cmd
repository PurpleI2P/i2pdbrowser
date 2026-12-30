@echo off

REM Copyright (c) 2013-2026, The PurpleI2P Project
REM This file is part of Purple i2pd project and licensed under BSD3
REM See full license text in LICENSE file at top of project tree

setlocal enableextensions

REM Messages in this file are in CP866, previous code page is restored on exit
set "oldcp="
for /f "tokens=2 delims=:." %%a in ('chcp') do set "oldcp=%%a"
if defined oldcp set "oldcp=%oldcp: =%"
chcp 866 >nul

set CURL=%~dp0curl.exe
set FFversion=153.9.0esr
set I2Pdversion=3.0.0
set AMO=https://addons.mozilla.org/firefox/downloads/file

REM Firefox 115 ESR is the last branch working on Windows 7, 8 and 8.1 (NT 6.x)
set legacy=
ver | findstr /r /c:" 6\.[0-9]" >nul && set legacy=yes
if defined legacy set FFversion=115.47.0esr
set FFmirror=https://ftp.mozilla.org/pub/firefox/releases/%FFversion%

if not defined $pause set $pause=timeout.exe /t

call :GET_ARGS %*
call :GET_LOCALE
call :GET_PROXY
call :GET_ARCH

if "%locale%"=="ru" (
	echo Сборка I2Pd Browser Portable
	echo Язык браузера: %locale%, архитектура: %xOS%, Firefox %FFversion%
) else (
	echo Building I2Pd Browser Portable
	echo Browser locale: %locale%, architecture: %xOS%, Firefox %FFversion%
)
echo.

REM Configuration shared by all systems: next to "build" in release archives,
REM in the top directory of the repository otherwise
set common=..\common
if not exist %common%\ set common=..\..\common
if not exist %common%\preferences\i2pdbrowser.cfg (
	if "%locale%"=="ru" (
		echo Не найдена папка common с файлами настроек. Скачайте репозиторий целиком или архив выпуска.
	) else (
		echo Can't find folder common with configuration files. Download the whole repository or a release archive.
	)
	goto FAILED
)

if exist ..\Firefox (
	if "%locale%"=="ru" (
		echo Firefox уже скачан. Пропускаю.
	) else (
		echo Firefox already downloaded. Skip.
	)
	goto GET_I2PD
)

if "%locale%"=="ru" (
	echo Загрузка установщика Firefox ESR
) else (
	echo Downloading Firefox ESR installer
)
call :DOWNLOAD SHA512SUMS "%FFmirror%/SHA512SUMS"
call :DOWNLOAD firefox.exe "%FFmirror%/%xOS%/%locale%/Firefox%%%%20Setup%%%%20%FFversion%.exe"
call :VERIFY_MOZILLA firefox.exe "%xOS%/%locale%/Firefox Setup %FFversion%.exe" || goto FAILED

echo.
if "%locale%"=="ru" (
	echo Распаковка установщика и удаление не нужных файлов
) else (
	echo Unpacking the installer and deleting unnecessary files
)

7z x -y -o..\Firefox\App firefox.exe > nul
del /Q firefox.exe
ren ..\Firefox\App\core Firefox
del /Q ..\Firefox\App\setup.exe
for %%d in (browser\features gmp-clearkey uninstall) do (
	if exist "..\Firefox\App\Firefox\%%d" rmdir /S /Q "..\Firefox\App\Firefox\%%d"
)
for %%f in (browser\crashreporter-override.ini application.ini crashhelper.exe crashreporter.exe crashreporter.ini default-browser-agent.exe maintenanceservice.exe maintenanceservice_installer.exe minidump-analyzer.exe pingsender.exe precomplete removed-files) do (
	if exist "..\Firefox\App\Firefox\%%f" del /Q "..\Firefox\App\Firefox\%%f"
)
del /Q ..\Firefox\App\Firefox\Accessible*.* 2>nul
del /Q ..\Firefox\App\Firefox\*.sig 2>nul
del /Q ..\Firefox\App\Firefox\update*.* 2>nul

mkdir ..\Firefox\App\Firefox\browser\extensions > nul
echo OK!

REM Firefox 153 disables remote settings with a policy, patching is needed only for 115
if not defined legacy goto GET_LANGPACKS

echo.
if "%locale%"=="ru" (
	echo Патчим внутренние файлы браузера для отключения навязчивых запросов
) else (
	echo Patching browser internal files to disable annoying external requests
)

7z -bso0 -y x ..\Firefox\App\Firefox\omni.ja -o..\Firefox\App\tmp > nul 2>&1

REM Patching them
sed -i "s/https\:\/\/firefox\.settings\.services\.mozilla\.com\/v1/http\:\/\/127\.0\.0\.1/" ..\Firefox\App\tmp\modules\SearchUtils.sys.mjs
if errorlevel 1 goto FAILED
sed -i "s/\"https\:\/\/firefox\.settings\.services\.mozilla\.com\/v1\",$/\"\",/" ..\Firefox\App\tmp\modules\AppConstants.sys.mjs
if errorlevel 1 goto FAILED
REM sed reports success even when nothing was replaced
for %%f in (SearchUtils AppConstants) do (
	if not exist ..\Firefox\App\tmp\modules\%%f.sys.mjs goto FAILED
	find "firefox.settings.services.mozilla.com" ..\Firefox\App\tmp\modules\%%f.sys.mjs >nul && goto FAILED
	echo Patched %%f
)

REM Backing up old omni.ja
ren ..\Firefox\App\Firefox\omni.ja omni.ja.bak

REM Repacking patched files
7z a -mx0 -tzip ..\Firefox\App\Firefox\omni.ja -r ..\Firefox\App\tmp\* > nul

REM Removing temporary files
rmdir /S /Q ..\Firefox\App\tmp
del ..\Firefox\App\Firefox\omni.ja.bak
echo OK!

:GET_LANGPACKS
echo.
if "%locale%"=="ru" (
	echo Загрузка языковых пакетов
) else (
	echo Downloading language packs
)
for %%l in (ru en-US) do (
	call :DOWNLOAD "..\Firefox\App\Firefox\browser\extensions\langpack-%%l@firefox.mozilla.org.xpi" "%FFmirror%/%xOS%/xpi/%%l.xpi"
	call :VERIFY_MOZILLA "..\Firefox\App\Firefox\browser\extensions\langpack-%%l@firefox.mozilla.org.xpi" "%xOS%/xpi/%%l.xpi" || goto FAILED
)
del /Q SHA512SUMS
call :DOWNLOAD "..\Firefox\App\Firefox\browser\extensions\ruspell-wiktionary@addons.mozilla.org.xpi" "%AMO%/5470545/2696307-1.130.xpi"
call :VERIFY "..\Firefox\App\Firefox\browser\extensions\ruspell-wiktionary@addons.mozilla.org.xpi" SHA256 15b0f67f327f652e0d45c497e061a8861b5b25b42e54e3b966d9fe56306c314f || goto FAILED
call :DOWNLOAD "..\Firefox\App\Firefox\browser\extensions\en-US@dictionaries.addons.mozilla.org.xpi" "%AMO%/4270216/united_states_english_spellche-8.1.2resigned1.xpi"
call :VERIFY "..\Firefox\App\Firefox\browser\extensions\en-US@dictionaries.addons.mozilla.org.xpi" SHA256 d701992d222a96ae30cac0d6ed43a2fa471ca1d33e661b6d27955ac0243053f7 || goto FAILED

echo.
if "%locale%"=="ru" (
	echo Загрузка дополнения NoScript
) else (
	echo Downloading NoScript extension
)
call :DOWNLOAD "..\Firefox\App\Firefox\browser\extensions\{73a6fe31-595d-460b-a920-fcc0f8843232}.xpi" "%AMO%/5367052/noscript-13.6.40.xpi"
call :VERIFY "..\Firefox\App\Firefox\browser\extensions\{73a6fe31-595d-460b-a920-fcc0f8843232}.xpi" SHA256 3ec7ccb031f06dff971b34814dfe3a658faecc0ad3a8964cdb6dd10195f65b35 || goto FAILED

echo.
if "%locale%"=="ru" (
	echo Копирование файлов настроек в папку Firefox
) else (
	echo Copying Firefox launcher and settings
)
mkdir ..\Firefox\App\DefaultData\profile\ > nul
xcopy /E /Y %common%\profile\* ..\Firefox\App\DefaultData\profile\ > nul || goto FAILED
copy /Y firefox-portable\* ..\Firefox\ > nul
xcopy /E /Y %common%\preferences\* ..\Firefox\App\Firefox\ > nul || goto FAILED
echo OK!

:GET_I2PD
echo.
mkdir "..\i2pd" 2>nul
for %%i in ("%cd%\..\i2pd") do set i2pd_path=%%~fi\i2pd.exe

if "%locale%"=="ru" (
	echo Загрузка I2Pd
) else (
	echo Downloading I2Pd
)
set I2Pdhash=318008107a9aa71d71264ad5e94a705b4324e6e32ec5bc5d2baacdd26ab38a6bc9a161f4a9c9207f509d5ca627fcbfa98cf0c004354cb8b85ee20232631313c4
if "%xOS%"=="win64" set I2Pdhash=433ad508e85c7d8babee4fed81f2a55fc31f47ad261089d0a796ba5fed8f5bc5f78ff945ec7d5ada4a9d1d584d28181fe958b172fe64cc5100886d536794ed11
call :DOWNLOAD i2pd_%I2Pdversion%_%xOS%_mingw.zip "https://github.com/PurpleI2P/i2pd/releases/download/%I2Pdversion%/i2pd_%I2Pdversion%_%xOS%_mingw.zip"
if exist i2pd_%I2Pdversion%_%xOS%_mingw.zip (
	call :VERIFY i2pd_%I2Pdversion%_%xOS%_mingw.zip SHA512 %I2Pdhash% || goto FAILED
)
7z x -y -o..\i2pd i2pd_%I2Pdversion%_%xOS%_mingw.zip i2pd.exe > nul || (
	echo ERROR:%ErrorLevel%
	if "%locale%"=="ru" (
		echo Пожалуйста, нажмите ДА в окнах UAC чтобы добавить i2pd в иключения Защитника Windows
	) else (
		echo Please, press YES in UAC windows to add i2pd in Windows Defender exclusion
	)
	call :ADD_DEFENDER_EXCLUSION "%cd%\i2pd_%I2Pdversion%_%xOS%_mingw.zip"
	call :ADD_DEFENDER_EXCLUSION "%i2pd_path%"
	call :WARN_ANTIVIRUS
	%$pause% 5
	goto GET_I2PD
)
del /Q i2pd_%I2Pdversion%_%xOS%_mingw.zip

xcopy /E /I /Y %common%\i2pd ..\i2pd > nul || goto FAILED

echo.
if "%locale%"=="ru" (
	echo I2Pd Browser Portable готов к запуску!
) else (
	echo I2Pd Browser Portable is ready to start!
)
if not defined arg_skipwait pause
if defined oldcp chcp %oldcp% >nul
exit /b 0

:FAILED
echo.
if "%locale%"=="ru" (
	echo ОШИБКА: сборка прервана. Удалите папку Firefox, если она появилась, и запустите сборку снова.
) else (
	echo ERROR: build aborted. Remove the Firefox folder if it was created and start the build again.
)
pause
if defined oldcp chcp %oldcp% >nul
exit 1

REM Language is taken from the regional format of the current user
:GET_LOCALE
set "locale=en-US"
set "sysloc="
for /f "tokens=3" %%a in ('reg query "HKCU\Control Panel\International" /v LocaleName 2^>nul ^| find "REG_SZ"') do set "sysloc=%%a"
if /i "%sysloc:~0,2%"=="ru" set "locale=ru"
goto :eof

:GET_PROXY
set $X=&set $R=HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Internet Settings
for /F "Tokens=1,3" %%i in ('reg query "%$R%"^|find "Proxy"') do set %%i=%%j
if %ProxyEnable%==0x1 set $X=-x %ProxyServer%
goto :eof

:GET_ARCH
set xOS=win32
if defined PROCESSOR_ARCHITEW6432 (set xOS=win64) else if "%PROCESSOR_ARCHITECTURE%" neq "x86" (set xOS=win64)
goto :eof

:GET_ARGS
set arg_skipwait=
for %%a in (%*) do (
	if "%%a"=="--skipwait" set arg_skipwait=yes
)
goto :eof

rem Процедура скачивания файла с бесконечным повтором в случае неудачи
rem %1 : путь к файлу для сохранения
rem %2 : URL адрес 
:DOWNLOAD
if "%locale%"=="ru" (
	echo Загружаю URL: %~2
) else (
	echo Downloading URL: %~2
)
"%CURL%" --cacert "%~dp0ca-bundle.crt" -L -f -# -o "%~1" "%~2" %$X% || (
	echo ERROR:%ErrorLevel%
	if "%locale%"=="ru" (
		echo Попытка повторного скачивания
	) else (
		echo Attempt downloading again
	)
	%$pause% 5
	goto DOWNLOAD
)
echo OK!
goto :eof

rem Сверяет файл с SHA512SUMS выпуска Firefox
rem %1 : путь к файлу
rem %2 : путь файла в каталоге выпуска
:VERIFY_MOZILLA
set "expected="
for /f "tokens=1" %%h in ('findstr /c:"  %~2" SHA512SUMS') do if not defined expected set "expected=%%h"
call :VERIFY "%~1" SHA512 "%expected%"
exit /b %ErrorLevel%

rem Проверяет контрольную сумму, при несовпадении удаляет файл
rem %1 : путь к файлу
rem %2 : алгоритм (SHA256 или SHA512)
rem %3 : ожидаемая сумма
:VERIFY
set "actual="
for /f "skip=1 delims=" %%h in ('certutil -hashfile "%~1" %~2') do if not defined actual set "actual=%%h"
rem Windows 7 разделяет байты пробелами
if defined actual set "actual=%actual: =%"
if not "%~3"=="" if /i "%actual%"=="%~3" (
	echo Checksum correct.
	exit /b 0
)
echo ERROR: checksum verification of "%~1" failed!
del /Q "%~1"
exit /b 1

rem Предупреждает о возможном вмешательстве антивируса
rem Предлагает его отключить, открыв окно настроек Windows Defender
:WARN_ANTIVIRUS
if "%locale%"=="ru" (
	echo Ошибка распаковки i2pd. Убедитесь, что Windows Defender отключен.
) else (
	echo Error unpacking i2pd. Make sure Windows Defender is disabled.
)
explorer.exe "WindowsDefender://ThreatSettings"
goto :eof

rem Добавляет в исключения WD переданный аргументом объект (вызывает окно UAC)
rem %1 : файл для добавления в исключения Защитника Windows
:ADD_DEFENDER_EXCLUSION
powershell start -verb runas powershell -ArgumentList 'Add-MpPreference -Force -ExclusionPath "%~1"'
goto :eof

:eof
