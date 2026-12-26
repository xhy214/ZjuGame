@echo off
chcp 65001 >nul
title 本地导出《浙大校园守夜》Web 网页版
echo 正在导出《浙大校园守夜》Web 网页版到 build\web ...
if not exist "%~dp0build\web" mkdir "%~dp0build\web"
"%~dp0..\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path "%~dp0godot" --export-release "Web" "%~dp0build\web\index.html"
if errorlevel 1 (
    echo.
    echo [提示] 本地尚未安装 Godot 4.8 导出模板（Export Templates）。
    echo - 若直接推送到 GitHub 仓库，GitHub Actions 会自动在云端下载模板并构建部署 GitHub Pages，本地无需安装模板！
    echo - 若需在本地离线导出测试，可在 Godot 编辑器顶部菜单【编辑器 -^> 管理导出模板】中安装 4.8.stable 模板后再运行本脚本。
    pause
    exit /b 1
)
echo.
echo [完成] 已导出至 build\web\index.html！
echo 正在启动本地网页预览服务器 http://localhost:8060 ...
start "" "http://localhost:8060"
python -m http.server 8060 --directory "%~dp0build\web"
