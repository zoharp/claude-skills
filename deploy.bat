@echo off
cd /d "%~dp0"

:: Pull the latest skills from %USERPROFILE%\.claude\skills into skills\ first
call "%~dp0sync_skills.bat"
if errorlevel 1 goto :fail
echo.

:: Optional commit message as first argument; otherwise one is generated after staging
set "MSG=%~1"

echo.
echo === Staging changes ===
git add -A
if errorlevel 1 (
    echo git add failed - is this folder a git repository?
    goto :fail
)
git status --short

:: git commit exits 1 when nothing is staged - catch that with a clear message
git diff --cached --quiet
if not errorlevel 1 (
    echo Nothing to commit - working tree is already clean.
    goto :fail
)

echo.
echo === Committing ===
if defined MSG (
    git commit -m "%MSG%"
) else (
    rem Auto message: "Sync skills YYYY-MM-DD: <changed skill folders>"
    powershell -NoProfile -Command "$d = Get-Date -Format yyyy-MM-dd; $s = (git diff --cached --name-only -- skills | ForEach-Object { $_.Split('/')[1] } | Where-Object { $_ -and $_ -ne 'synced' } | Sort-Object -Unique) -join ', '; if ($s) { 'Sync skills ' + $d + ': ' + $s } else { 'Update ' + $d }" > "%TEMP%\skills_commit_msg.txt"
    type "%TEMP%\skills_commit_msg.txt"
    git commit -F "%TEMP%\skills_commit_msg.txt"
)
if errorlevel 1 (
    echo Commit failed - see the git error above.
    goto :fail
)

echo.
echo === Pushing to GitHub ===
git push
if errorlevel 1 (
    echo Plain push failed, retrying with upstream set...
    git push -u origin HEAD
    if errorlevel 1 (
        echo Push failed - see the git error above.
        goto :fail
    )
)

echo.
echo === Done! Deployed successfully. ===
pause
exit /b 0

:fail
echo.
echo === DEPLOY FAILED ===
pause
exit /b 1
