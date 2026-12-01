; cleanup of the legacy installer (1.0.0-1.0.2) entries
!macro customInstall
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\EG-ERP"
  DeleteRegKey HKCU "Software\EG ERP"
!macroend

; always install for the current user only (no "all users / just me" page)
!macro customInstallMode
  StrCpy $isForceCurrentInstall "1"
!macroend
