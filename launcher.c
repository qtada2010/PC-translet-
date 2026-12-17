#include <windows.h>
#include "payload.h"
int WINAPI WinMain(HINSTANCE a,HINSTANCE b,LPSTR args,int show){
 WCHAR exe[MAX_PATH],tmp[MAX_PATH],file[MAX_PATH+5],cmd[2048],sys[MAX_PATH];
 if(!GetModuleFileNameW(NULL,exe,MAX_PATH)||!GetTempPathW(MAX_PATH,tmp)||!GetTempFileNameW(tmp,L"pct",0,file)) goto fail;
 WCHAR path[MAX_PATH+5]; wsprintfW(path,L"%s.ps1",file); DeleteFileW(file);
 HANDLE f=CreateFileW(path,GENERIC_WRITE,0,NULL,CREATE_NEW,FILE_ATTRIBUTE_NORMAL,NULL);
 if(f==INVALID_HANDLE_VALUE)goto fail;
 DWORD n; BOOL ok=WriteFile(f,payload,sizeof(payload),&n,NULL); CloseHandle(f);
 if(!ok||n!=sizeof(payload))goto fail;
 SetEnvironmentVariableW(L"PCT_EXE",exe);
 SetEnvironmentVariableW(L"PCT_TRAY",lstrcmpiA(args,"/tray")==0?L"1":L"0");
 GetSystemDirectoryW(sys,MAX_PATH);
 wsprintfW(cmd,L"\"%s\\WindowsPowerShell\\v1.0\\powershell.exe\" -NoProfile -STA -ExecutionPolicy RemoteSigned -File \"%s\"",sys,path);
 STARTUPINFOW si={sizeof(si)}; PROCESS_INFORMATION pi={0}; DWORD code=1;
 if(CreateProcessW(NULL,cmd,NULL,NULL,FALSE,CREATE_NO_WINDOW,NULL,NULL,&si,&pi)){
 WaitForSingleObject(pi.hProcess,INFINITE); GetExitCodeProcess(pi.hProcess,&code);CloseHandle(pi.hThread);CloseHandle(pi.hProcess);}
 DeleteFileW(path); if(!code)return 0;
 fail: MessageBoxW(NULL,L"Could not run PC Translate. Check Windows PowerShell 5.1 and your security policy.",L"PC Translate",MB_ICONERROR);return 1;
}
