setlocal
rem Set your z88dk root path here
set z88root=C:\Misc\z88dk\

set path=%PATH%;%z88root%bin\
set zcccfg=%z88root%lib\config\
set z80_ozfiles=%z88root%lib\

REM Create .vz quickload file
zcc +vz -create-app -pragma-redirect=fputc_cons=putc4x6 -D__FOUR_BY_SIX_CHARACTERS__ -pragma-define:CRT_ENABLE_STDIO=0 -o Deepspace_VZ200.vz deepspace.c

REM Create .wav tape file
REM we compile it under the name "deepspace" (without system suffix) so that the program file inside the cassette file gets this name

del deepspace.cas
del deepspace.wav
del deepspace
del Deepspace_VZ200.cas
del Deepspace_VZ200.wav
del Deepspace_VZ200

REM  -Cz--fast
zcc +vz -create-app -pragma-redirect=fputc_cons=putc4x6 -D__FOUR_BY_SIX_CHARACTERS__ -Cz--audio -pragma-define:CRT_ENABLE_STDIO=0 -o deepspace deepspace.c

ren deepspace.cas Deepspace_VZ200.cas
ren deepspace.wav Deepspace_VZ200.wav
ren deepspace Deepspace_VZ200

endlocal

rem pause
