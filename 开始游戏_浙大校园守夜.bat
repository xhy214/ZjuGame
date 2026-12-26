@echo off
chcp 65001 >nul
title 浙大校园守夜
echo 正在启动《浙大校园守夜》...
start "" "%~dp0..\Godot\Godot_v4.8-stable_win64.exe" --path "%~dp0godot" --resolution 1600x900
