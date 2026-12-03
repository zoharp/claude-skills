@echo off
:: Copies the latest skills from %USERPROFILE%\.claude\skills into this repo's skills\ folder.
:: - Every folder with a SKILL.md is mirrored (new, changed AND deleted files inside the skill).
:: - Skipped: "synced" (claude.ai account skills, not ours) and ".trash".
:: - Skills that exist only in the repo are NOT deleted - they are listed as a warning.
:: Exit code 0 = ok, 1 = a copy failed.
setlocal
cd /d "%~dp0"

set "SRC=%USERPROFILE%\.claude\skills"
set "DST=%~dp0skills"
set "FAIL="

if not exist "%SRC%" (
    echo Source folder not found: %SRC%
    exit /b 1
)
if not exist "%DST%" mkdir "%DST%"

echo === Syncing skills from %SRC% ===
for /D %%s in ("%SRC%\*") do (
    if /I not "%%~nxs"=="synced" if /I not "%%~nxs"==".trash" if exist "%%s\SKILL.md" (
        robocopy "%%s" "%DST%\%%~nxs" /MIR /R:1 /W:1 /XD __pycache__ node_modules .git /XF .env *.env /NFL /NDL /NJH /NJS /NP >nul
        if errorlevel 8 (
            echo    FAILED: %%~nxs
            set "FAIL=1"
        ) else (
            echo    synced: %%~nxs
        )
    )
)

:: Warn about skills that are in the repo but no longer installed locally
for /D %%d in ("%DST%\*") do (
    if /I not "%%~nxd"=="synced" if not exist "%SRC%\%%~nxd" (
        echo    WARNING: skills\%%~nxd is not in %SRC% - left as is. Delete it by hand if it is retired.
    )
)

if defined FAIL (
    echo === Skill sync FAILED ===
    exit /b 1
)
echo === Skill sync done ===
exit /b 0
