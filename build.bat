@echo off
if not exist build mkdir build
nasm -f bin -i src\ src\main.asm -o build\mario.com -l build\mario.lst
if errorlevel 1 (echo BUILD FAILED) else (echo Built build\mario.com)
