@echo off
chcp 65001 >nul
title 打开 Godot 4.8 编辑器 - 浙大校园守夜
start "" "%~dp0..\Godot\Godot_v4.8-stable_win64.exe" --editor --path "%~dp0godot"
