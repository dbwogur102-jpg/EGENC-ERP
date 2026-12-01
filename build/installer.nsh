; cleanup of the legacy installer (1.0.0-1.0.2) entries
!macro customInstall
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\EG-ERP"
  DeleteRegKey HKCU "Software\EG ERP"
!macroend
