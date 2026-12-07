@echo off
REM Windows version of setup-class.sh.
REM   scripts\setup-class.bat               class app only (students then do Lab 1)
REM   scripts\setup-class.bat --with-data   also do everything Lab 1 does
setlocal
if "%CONTAINER%"=="" set CONTAINER=splunk
set "ROOT=%~dp0.."

docker inspect %CONTAINER% >nul 2>&1
if errorlevel 1 (
    echo No container named %CONTAINER%. Run scripts\start-splunk.bat first.
    exit /b 1
)

docker exec -u root %CONTAINER% rm -rf /tmp/course || exit /b 1
docker exec -u root %CONTAINER% mkdir -p /tmp/course || exit /b 1
docker cp "%ROOT%\conf" %CONTAINER%:/tmp/course/conf || exit /b 1
docker cp "%ROOT%\data" %CONTAINER%:/tmp/course/data || exit /b 1
docker cp "%ROOT%\tools\load_in_container.sh" %CONTAINER%:/tmp/course/load.sh || exit /b 1
docker exec -u root %CONTAINER% sed -i "s/\r$//" /tmp/course/load.sh || exit /b 1
docker exec -u root %CONTAINER% chown -R splunk:splunk /tmp/course || exit /b 1
docker exec -u splunk %CONTAINER% bash /tmp/course/load.sh %*
exit /b %errorlevel%
