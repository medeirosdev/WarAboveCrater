@echo off
cd /d "%~dp0"
if "%GODOT%"=="" set GODOT=godot
if not exist ".godot\global_script_class_cache.cfg" (
	echo Importando recursos ^(so na primeira vez^)...
	"%GODOT%" --headless --path . --import
)
"%GODOT%" --path . %*
