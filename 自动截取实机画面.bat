@echo off
chcp 65001 >nul
title 自动截取 1080p 室内外实机画面
"%~dp0..\Godot\Godot_v4.8-stable_win64_console.exe" --headless --import --path "%~dp0godot"
"%~dp0..\Godot\Godot_v4.8-stable_win64_console.exe" --path "%~dp0godot" --resolution 1920x1080 -- --capture-views
echo 截图已保存至 "%~dp0screenshots"
pause
