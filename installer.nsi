Unicode true
ManifestDPIAware true
!include "MUI2.nsh"
!include "FileFunc.nsh"
!include "LogicLib.nsh"
!define APPNAME "EG ERP"
!define COMPANY "EG ENC"
!define VERSION "1.0.3"
!define EXE "EG ERP.exe"
!define UNINSTKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\EG-ERP"

Name "${APPNAME}"
OutFile "dist\EG_ERP_Setup_${VERSION}.exe"
InstallDir "$LOCALAPPDATA\Programs\EG ERP"
InstallDirRegKey HKCU "Software\EG ERP" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "EG ENC"
VIProductVersion "1.0.3.0"
VIAddVersionKey /LANG=1042 "ProductName" "EG ERP"
VIAddVersionKey /LANG=1042 "CompanyName" "EG ENC"
VIAddVersionKey /LANG=1042 "FileDescription" "EG ERP 설치"
VIAddVersionKey /LANG=1042 "FileVersion" "1.0.3"
VIAddVersionKey /LANG=1042 "LegalCopyright" "EG ENC"

!define MUI_ICON "build\icon.ico"
!define MUI_UNICON "build\icon.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\${EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "EG ERP 실행"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Korean"

Section "Install"
  nsExec::Exec 'taskkill /IM "${EXE}" /F'
  Sleep 500
  SetOutPath "$INSTDIR"
  File /r "dist\win-unpacked\*.*"
  WriteUninstaller "$INSTDIR\Uninstall EG ERP.exe"
  CreateShortCut "$DESKTOP\EG ERP.lnk" "$INSTDIR\${EXE}" "" "$INSTDIR\${EXE}" 0
  CreateDirectory "$SMPROGRAMS\EG ERP"
  CreateShortCut "$SMPROGRAMS\EG ERP\EG ERP.lnk" "$INSTDIR\${EXE}" "" "$INSTDIR\${EXE}" 0
  CreateShortCut "$SMPROGRAMS\EG ERP\EG ERP 제거.lnk" "$INSTDIR\Uninstall EG ERP.exe"
  WriteRegStr HKCU "Software\EG ERP" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${UNINSTKEY}" "DisplayName" "EG ERP"
  WriteRegStr HKCU "${UNINSTKEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNINSTKEY}" "Publisher" "${COMPANY}"
  WriteRegStr HKCU "${UNINSTKEY}" "DisplayIcon" "$INSTDIR\${EXE}"
  WriteRegStr HKCU "${UNINSTKEY}" "UninstallString" '"$INSTDIR\Uninstall EG ERP.exe"'
  WriteRegStr HKCU "${UNINSTKEY}" "InstallLocation" "$INSTDIR"
  WriteRegDWORD HKCU "${UNINSTKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINSTKEY}" "NoRepair" 1
SectionEnd

Function .onInstSuccess
  ${GetParameters} $R0
  ClearErrors
  ${GetOptions} $R0 "--force-run" $R1
  ${IfNot} ${Errors}
    Exec '"$INSTDIR\${EXE}"'
  ${EndIf}
FunctionEnd

Section "Uninstall"
  nsExec::Exec 'taskkill /IM "${EXE}" /F'
  Sleep 500
  Delete "$DESKTOP\EG ERP.lnk"
  RMDir /r "$SMPROGRAMS\EG ERP"
  RMDir /r "$INSTDIR"
  DeleteRegKey HKCU "${UNINSTKEY}"
  DeleteRegKey HKCU "Software\EG ERP"
SectionEnd
