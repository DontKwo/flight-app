Unicode true
Name "Flight App"
OutFile "${OUTPUT_EXE}"
InstallDir "$LOCALAPPDATA\Programs\Flight App"
RequestExecutionLevel user
SetCompressor /SOLID lzma

!include "LogicLib.nsh"
!include "x64.nsh"
!include "nsDialogs.nsh"
!include "FileFunc.nsh"

Var IsUpdateOnly
Var ExistingFoundPath
Var SearchDialog
Var PathInput
Var BrowseFileBtn
Var BrowseDirBtn
Var StatusLabel
Var SearchInputValue

Page custom ExistingInstallPageCreate ExistingInstallPageLeave
Page directory DirectoryPagePre
Page instfiles
UninstPage uninstConfirm
UninstPage instfiles

Function CheckCandidateDir
  Pop $0
  ${If} $0 != ""
    ${If} ${FileExists} "$0\flight_app.exe"
      StrCpy $ExistingFoundPath "$0"
    ${EndIf}
  ${EndIf}
FunctionEnd

Function LocateCallback
  StrCpy $ExistingFoundPath "$R8"
  StrCpy $0 "StopLocate"
  Push $0
FunctionEnd

Function SearchFolderForExe
  Pop $1
  StrCpy $ExistingFoundPath ""
  ${If} ${FileExists} "$1\flight_app.exe"
    StrCpy $ExistingFoundPath "$1"
    Return
  ${EndIf}
  ${If} ${FileExists} "$1\*.*"
    ${Locate} "$1" "/L=F /M=flight_app.exe /G=1" "LocateCallback"
  ${EndIf}
FunctionEnd

Function DetectExistingInstall
  StrCpy $ExistingFoundPath ""
  ReadRegStr $0 HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\DontKwoFlightApp" "InstallLocation"
  Push $0
  Call CheckCandidateDir
  ${If} $ExistingFoundPath != ""
    Return
  ${EndIf}

  ReadRegStr $0 HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\DontKwoFlightApp" "InstallLocation"
  Push $0
  Call CheckCandidateDir
  ${If} $ExistingFoundPath != ""
    Return
  ${EndIf}

  Push "$LOCALAPPDATA\Programs\Flight App"
  Call CheckCandidateDir
  ${If} $ExistingFoundPath != ""
    Return
  ${EndIf}

  Push "$PROGRAMFILES64\Flight App"
  Call CheckCandidateDir
  ${If} $ExistingFoundPath != ""
    Return
  ${EndIf}

  Push "$LOCALAPPDATA\Flight App"
  Call CheckCandidateDir
FunctionEnd

Function .onInit
  StrCpy $INSTDIR "$LOCALAPPDATA\Programs\Flight App"
  StrCpy $IsUpdateOnly "0"
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "This installer requires 64-bit Windows."
    Abort
  ${EndIf}
  ${GetParameters} $R0
  ${GetOptions} $R0 "/EXISTING=" $0
  ${IfNot} ${Errors}
  ${AndIf} $0 != ""
    ${GetParent} $0 $1
    ${If} ${FileExists} "$0"
    ${AndIf} ${FileExists} "$1\flight_app.exe"
      StrCpy $INSTDIR "$1"
      StrCpy $IsUpdateOnly "1"
      Return
    ${ElseIf} ${FileExists} "$0\flight_app.exe"
      StrCpy $INSTDIR "$0"
      StrCpy $IsUpdateOnly "1"
      Return
    ${EndIf}
  ${EndIf}
  ${GetOptions} $R0 "/SEARCH=" $0
  ${IfNot} ${Errors}
  ${AndIf} $0 != ""
    Push "$0"
    Call SearchFolderForExe
    ${If} $ExistingFoundPath != ""
      StrCpy $INSTDIR "$ExistingFoundPath"
      StrCpy $IsUpdateOnly "1"
      Return
    ${EndIf}
  ${EndIf}
  Call DetectExistingInstall
  ${If} $ExistingFoundPath != ""
    StrCpy $INSTDIR "$ExistingFoundPath"
    StrCpy $IsUpdateOnly "1"
    ${IfNot} ${Silent}
      MessageBox MB_YESNO|MB_ICONINFORMATION "Existing Flight App installation detected at:$\r$\n$INSTDIR$\r$\n$\r$\nClick Yes to update it in place (without cloning or deleting your data)." IDYES +2
      Abort
    ${EndIf}
  ${EndIf}
FunctionEnd

Function OnBrowseFile
  nsDialogs::SelectFileDialog open "" "Flight App Executable (flight_app.exe)|flight_app.exe|All Executables (*.exe)|*.exe"
  Pop $0
  ${If} $0 != ""
    ${NSD_SetText} $PathInput "$0"
  ${EndIf}
FunctionEnd

Function OnBrowseFolder
  nsDialogs::SelectFolderDialog "Select folder to search for existing Flight App" "$LOCALAPPDATA"
  Pop $0
  ${If} $0 != ""
    ${NSD_SetText} $PathInput "$0"
  ${EndIf}
FunctionEnd

Function ExistingInstallPageCreate
  ${If} $IsUpdateOnly == "1"
    Abort
  ${EndIf}
  nsDialogs::Create 1018
  Pop $SearchDialog
  ${If} $SearchDialog == error
    Abort
  ${EndIf}

  ${NSD_CreateLabel} 0 0 100% 28u "No existing Flight App installation was detected automatically.$\r$\nIf it is already installed elsewhere, select flight_app.exe or a folder to search (leave blank for a fresh install):"
  Pop $0

  ${NSD_CreateText} 0 34u 100% 14u "$SearchInputValue"
  Pop $PathInput

  ${NSD_CreateButton} 0 54u 95u 16u "Select Executable..."
  Pop $BrowseFileBtn
  ${NSD_OnClick} $BrowseFileBtn OnBrowseFile

  ${NSD_CreateButton} 102u 54u 95u 16u "Select Folder..."
  Pop $BrowseDirBtn
  ${NSD_OnClick} $BrowseDirBtn OnBrowseFolder

  ${NSD_CreateLabel} 0 78u 100% 28u ""
  Pop $StatusLabel

  nsDialogs::Show
FunctionEnd

Function ExistingInstallPageLeave
  ${NSD_GetText} $PathInput $SearchInputValue
  ${If} $SearchInputValue == ""
    Return
  ${EndIf}
  ${GetFileName} $SearchInputValue $0
  ${If} ${FileExists} "$SearchInputValue"
  ${AndIf} $0 == "flight_app.exe"
    ${GetParent} $SearchInputValue $1
    StrCpy $INSTDIR "$1"
    StrCpy $IsUpdateOnly "1"
    Return
  ${EndIf}
  Push "$SearchInputValue"
  Call SearchFolderForExe
  ${If} $ExistingFoundPath != ""
    StrCpy $INSTDIR "$ExistingFoundPath"
    StrCpy $IsUpdateOnly "1"
    MessageBox MB_OK|MB_ICONINFORMATION "Found existing Flight App at:$\r$\n$INSTDIR$\r$\n$\r$\nSetup will update this installation in place."
    Return
  ${EndIf}
  MessageBox MB_ICONEXCLAMATION|MB_OK "Could not find flight_app.exe at or inside:$\r$\n$SearchInputValue$\r$\n$\r$\nSelect a valid path or clear the box for a fresh install."
  Abort
FunctionEnd

Function DirectoryPagePre
  ${If} $IsUpdateOnly == "1"
    Abort
  ${EndIf}
FunctionEnd

Section "Flight App"
  ${If} $IsUpdateOnly == "1"
    DetailPrint "Updating existing Flight App in place at $INSTDIR..."
    nsExec::ExecToLog '"$SYSDIR\taskkill.exe" /IM flight_app.exe /F'
    Sleep 250
  ${EndIf}
  SetOverwrite on
  SetOutPath "$INSTDIR"
  File /r "${BUNDLE_DIR}\*"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  CreateShortcut "$SMPROGRAMS\Flight App.lnk" "$INSTDIR\flight_app.exe"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\DontKwoFlightApp" "DisplayName" "Flight App"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\DontKwoFlightApp" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\DontKwoFlightApp" "UninstallString" '$"$INSTDIR\uninstall.exe$"'
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\DontKwoFlightApp" "DisplayVersion" "${BUILD_VERSION}"
SectionEnd

Section "Uninstall"
  Delete "$SMPROGRAMS\Flight App.lnk"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\DontKwoFlightApp"
  !include "${UNINSTALL_FILES}"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"
SectionEnd
