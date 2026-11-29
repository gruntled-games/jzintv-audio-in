@echo off
rem Chroma Organ in Line In: the light show follows whatever this PC is playing.
rem pushd (not cd) also works from a network or Parallels shared folder
pushd "%~dp0"
set MISSING=
if not exist "rom\exec.bin" if not exist "exec.bin" set MISSING=1
if not exist "rom\grom.bin" if not exist "grom.bin" set MISSING=1
if defined MISSING (
    echo.
    echo   Chroma Organ needs your own Intellivision BIOS files,
    echo   exec.bin and grom.bin. They aren't included.
    echo.
    echo   Copy them into this folder, then run this launcher again:
    echo       %CD%\rom
    echo.
    pause
    exit /b 1
)
bin\jzintv-audio-in.exe -z3 --audio-in=system "chroma_organ\@ROM@"
if errorlevel 1 pause
