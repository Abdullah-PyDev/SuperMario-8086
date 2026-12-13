@echo off
rem Assemble the Super Mario Engine into MARIO.COM (NASM must be on PATH)
nasm -f bin -I src/ src/mario.asm -o MARIO.COM -w+all
if errorlevel 1 goto fail
echo Built MARIO.COM - run it from DOSBox.
goto end
:fail
echo BUILD FAILED
:end
