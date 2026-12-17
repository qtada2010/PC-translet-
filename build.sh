set -eu
python3 -c 'print("static const unsigned char payload[]={"+",".join(map(str,open("app.ps1").read().encode("utf-8-sig")))+"};")' >payload.h
zig cc -target x86_64-windows-gnu -Os -s -Wl,/subsystem:windows launcher.c -o PCTranslate-Setup.exe
rm payload.h
