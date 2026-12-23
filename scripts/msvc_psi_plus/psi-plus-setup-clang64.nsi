Unicode true
SetCompressor /SOLID lzma

!include MUI2.nsh
!include LogicLib.nsh
!include x64.nsh
!include nsDialogs.nsh
!include psi-plus-l10n.nsh

!ifndef WORK_DIR
  !define WORK_DIR "C:\build\Installer"
!endif
!ifndef RES_DIR
  !define RES_DIR "C:\build\github\psi\resources"
!endif
!ifndef PSI_SRC_DIR
  !define PSI_SRC_DIR "C:\build\github\psi\psi"
!endif
!ifndef COMMON_DIR
  !define COMMON_DIR "${WORK_DIR}\common"
!endif
!ifndef PLUGINS_DIR
  !define PLUGINS_DIR "${WORK_DIR}\plugins"
!endif

!define APP_ID "{751DD547-F64F-44D8-8304-5643E71D409B}"
!define VC_URL "https://aka.ms/vs/17/release/vc_redist.x64.exe"
!define STATE_FILE "$APPDATA\Psi+\installer-state.ini"
!define STATE_SECTION "PreviousInstallation"
!define UNINSTALL_REGKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APP_ID}_is1"

!define MULTIUSER_EXECUTIONLEVEL Highest
!define MULTIUSER_MUI
!define MULTIUSER_INSTALLMODE_DEFAULT_CURRENTUSER
!define MULTIUSER_INSTALLMODE_COMMANDLINE
!define MULTIUSER_INSTALLMODE_INSTDIR "Psi-plus"
!define MULTIUSER_USE_PROGRAMFILES64
!define MULTIUSER_INSTALLMODE_INSTDIR_REGISTRY_KEY "${UNINSTALL_REGKEY}"
!define MULTIUSER_INSTALLMODE_INSTDIR_REGISTRY_VALUENAME "InstallLocation"
!include MultiUser.nsh

!getdllversion "${WORK_DIR}\psi-plus.exe" APP_VERSION_
!define APP_VERSION "${APP_VERSION_1}.${APP_VERSION_2}.${APP_VERSION_3}.${APP_VERSION_4}"

!define VER_HEADER "${__FILEDIR__}\version.nsh"
!system 'powershell -NoProfile -Command "$v = (Get-Item \"${WORK_DIR}\psi-plus.exe\").VersionInfo.ProductVersion; Set-Content -Path \"${VER_HEADER}\" -Value \"!define PRODUCT_VERSION_STR `\"$v`\"\" -Encoding UTF8"' = 0

!include "${VER_HEADER}"

Name "Psi+"
Caption "Psi+ x64 Setup"
OutFile "${WORK_DIR}\out\psi-plus-${PRODUCT_VERSION_STR}-x64-setup.exe"
InstallDir "$LOCALAPPDATA\Programs\Psi-plus"
BrandingText "Psi+ Project"
ShowInstDetails show
ShowUninstDetails hide

VIProductVersion "${APP_VERSION}"
VIAddVersionKey /LANG=1033 "ProductVersion" "${APP_VERSION}"
VIAddVersionKey /LANG=1033 "FileVersion" "${APP_VERSION}"
VIAddVersionKey /LANG=1033 "ProductName" "Psi+"
VIAddVersionKey /LANG=1033 "CompanyName" "Psi+ Project"
VIAddVersionKey /LANG=1033 "FileDescription" "Psi+ x64 installer"
VIAddVersionKey /LANG=1033 "LegalCopyright" "© 2008-2026 Psi+ Project"

!define MUI_COMPONENTSPAGE_SMALLDESC

!define MUI_ICON "${PSI_SRC_DIR}\win32\app-plus.ico"
!define MUI_UNICON "${PSI_SRC_DIR}\win32\app-plus.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_TEXT "$(STR_START_PSI_PLUS)"
!define MUI_FINISHPAGE_RUN_FUNCTION LaunchPsi

!insertmacro MUI_PAGE_WELCOME
!insertmacro MULTIUSER_PAGE_INSTALLMODE
!insertmacro MUI_PAGE_LICENSE "${PSI_SRC_DIR}\COPYING"

Var StartMenuFolder

!define INSTALL_REGKEY "Software\Psi+\Installer"

!define MUI_STARTMENUPAGE_DEFAULTFOLDER "Psi+"
!define MUI_STARTMENUPAGE_REGISTRY_ROOT SHCTX
!define MUI_STARTMENUPAGE_REGISTRY_KEY "${INSTALL_REGKEY}"
!define MUI_STARTMENUPAGE_REGISTRY_VALUENAME "Start Menu Folder"

!ifndef PSIMEDIA_DIR
  !define PSIMEDIA_DIR "${WORK_DIR}\psimedia"
!endif

!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY

!insertmacro MUI_PAGE_STARTMENU Application $StartMenuFolder

; Page custom VCRedistPageCreate VCRedistPageLeave

!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE English
!insertmacro MUI_LANGUAGE Russian
!insertmacro MUI_LANGUAGE French
!insertmacro MUI_LANGUAGE Ukrainian
!insertmacro MUI_LANGUAGE German

Var PreviousUninstaller
Var PreviousVersion
Var PreviousInstallDir
Var PreviousHive
Var PreviousMode
;Var NeedVCRedist
Var SelectedExecutable
;Var hVCRedistLabel

; Save the selected state for each installer section so it can be restored later.
!macro SAVE_COMPONENT key section
  SectionGetFlags ${section} $0
  IntOp $0 $0 & ${SF_SELECTED}
  ${If} $0 != 0
    WriteINIStr "${STATE_FILE}" "${STATE_SECTION}" "Component.${key}" "1"
  ${Else}
    WriteINIStr "${STATE_FILE}" "${STATE_SECTION}" "Component.${key}" "0"
  ${EndIf}
!macroend

; Restore a section state from the saved installer-state file.
!macro RESTORE_COMPONENT key section
  ReadINIStr $0 "${STATE_FILE}" "${STATE_SECTION}" "Component.${key}"
  ${If} $0 == "1"
    SectionSetFlags ${section} ${SF_SELECTED}
  ${ElseIf} $0 == "0"
    SectionSetFlags ${section} 0
  ${EndIf}
!macroend

; Check whether a process is running using the Windows tasklist command.
!macro CHECK_PROCESS_RUNNING image
  nsExec::ExecToStack '"$SYSDIR\tasklist.exe" /FI "IMAGENAME eq ${image}" /NH /FO CSV'
  Pop $R1
  Pop $R2
  StrCpy $R3 $R2 1
  ${If} $R3 == '"'
    StrCpy $0 1
  ${EndIf}
!macroend

Section /o "Psi+" SEC_BIN64
  SectionIn 1 2 3
  SetOutPath "$INSTDIR"
  File "${WORK_DIR}\psi-plus.exe"
SectionEnd

Section "$(STR_COMPONENTS_TITLE)" SEC_COMMON
  SectionIn 1 2 3 RO
  SetOutPath "$INSTDIR\certs"
  File /nonfatal /r /x ".*" "${PSI_SRC_DIR}\certs\*.*"
  SetOutPath "$INSTDIR\iconsets\roster"
  File /nonfatal /x ".*" "${WORK_DIR}\iconsets\roster\*.jisp"
  SetOutPath "$INSTDIR\sound"
  File /nonfatal /r /x ".*" "${WORK_DIR}\sound\*.*"
  SetOutPath "$INSTDIR"
  File /nonfatal /r /x iconsets /x sound /x "skins\mac" /x ".*" "${RES_DIR}\*.*"
  File /nonfatal "${WORK_DIR}\client_icons.txt"
  File /nonfatal /oname=CHANGELOG.TXT "${PSI_SRC_DIR}\CHANGELOG"
  SetOutPath "$INSTDIR\translations"
  File /nonfatal /r /x ".*" "${WORK_DIR}\translations\*.*"
  SetOutPath "$INSTDIR"
  File /nonfatal /r /x ".*" "${WORK_DIR}\lib64\*.*"
  File /nonfatal "${PSI_SRC_DIR}\COPYING"
  File /nonfatal "${COMMON_DIR}\README.txt"
SectionEnd

;Section "-Visual C++ Redistributable" SEC_VC
;  ${If} $NeedVCRedist == 1
;    Call DownloadAndInstallVCRedist
;  ${EndIf}
;SectionEnd

!macro PLUGIN_SECTION name text
Section /o "${text}" SEC_PLUGIN_${name}
  SetOutPath "$INSTDIR\plugins"
  File /nonfatal "${PLUGINS_DIR}\lib${name}.dll"
  !if "${name}" == "mediaplugin"
    ; Структура подпапок psimedia сохраняется
    SetOutPath "$INSTDIR"
    File /r /x ".*" "${PSIMEDIA_DIR}\*.*"
  !endif
SectionEnd

!macroend

SectionGroup /e "$(STR_PLUGINS_TITLE)" SEC_PLUGINS
!insertmacro PLUGIN_SECTION attentionplugin "Attention plugin"
!insertmacro PLUGIN_SECTION autoreplyplugin "Auto Reply plugin"
!insertmacro PLUGIN_SECTION battleshipgameplugin "Battleship Game plugin"
!insertmacro PLUGIN_SECTION birthdayreminderplugin "Birthday Reminder plugin"
!insertmacro PLUGIN_SECTION chessplugin "Chess plugin"
!insertmacro PLUGIN_SECTION cleanerplugin "Cleaner plugin"
!insertmacro PLUGIN_SECTION clientcapabilitiesplugin "Client Capabilities plugin"
!insertmacro PLUGIN_SECTION clientswitcherplugin "Client Switcher plugin"
!insertmacro PLUGIN_SECTION conferenceloggerplugin "Conference Logger plugin"
!insertmacro PLUGIN_SECTION contentdownloaderplugin "Content Downloader plugin"
!insertmacro PLUGIN_SECTION enummessagesplugin "Enum Messages plugin"
!insertmacro PLUGIN_SECTION extendedmenuplugin "Extended Menu plugin"
!insertmacro PLUGIN_SECTION extendedoptionsplugin "Extended Options plugin"
!insertmacro PLUGIN_SECTION gomokugameplugin "Gomoku Game plugin"
!insertmacro PLUGIN_SECTION historykeeperplugin "History Keeper plugin"
!insertmacro PLUGIN_SECTION imageplugin "Image plugin"
!insertmacro PLUGIN_SECTION imagepreviewplugin "Image Preview plugin"
!insertmacro PLUGIN_SECTION jabberdiskplugin "Jabber Disk plugin"
!insertmacro PLUGIN_SECTION mediaplugin "PsiMedia plugin"
!insertmacro PLUGIN_SECTION messagefilterplugin "Message Filter plugin"
!insertmacro PLUGIN_SECTION noughtsandcrossesplugin "Noughts And Crosses plugin"
!insertmacro PLUGIN_SECTION openpgpplugin "OpenPGP plugin"
!insertmacro PLUGIN_SECTION otrplugin "OTR plugin"
!insertmacro PLUGIN_SECTION pepchangenotifyplugin "PEP Change Notify plugin"
!insertmacro PLUGIN_SECTION qipxstatusesplugin "Qip X-Statuses plugin"
!insertmacro PLUGIN_SECTION redirectorplugin "Redirector plugin"
!insertmacro PLUGIN_SECTION seasonalsnowplugin "Seasonal Snow"
!insertmacro PLUGIN_SECTION skinsplugin "Skins plugin"
!insertmacro PLUGIN_SECTION stopspamplugin "Stop Spam plugin"
!insertmacro PLUGIN_SECTION storagenotesplugin "Storage Notes plugin"
!insertmacro PLUGIN_SECTION translateplugin "Translate plugin"
!insertmacro PLUGIN_SECTION videostatusplugin "Video Status Changer plugin"
!insertmacro PLUGIN_SECTION watcherplugin "Watcher plugin"
SectionGroupEnd

!macro DICT_SECTION name text
Section /o "${text}" SEC_DICT_${name}
  SetOutPath "$INSTDIR\myspell\dicts"
  File /nonfatal "${COMMON_DIR}\myspell\dicts\${name}.*"
SectionEnd
!macroend

SectionGroup /e "$(STR_DICTS_TITLE)" SEC_DICTS
!insertmacro DICT_SECTION af_ZA "Afrikaans"
!insertmacro DICT_SECTION an_ES "Aragonese"
!insertmacro DICT_SECTION ar "Arabic"
!insertmacro DICT_SECTION be_BY "Belarusian"
!insertmacro DICT_SECTION bg_BG "Bulgarian"
!insertmacro DICT_SECTION bn_BD "Bengali"
!insertmacro DICT_SECTION br_FR "Breton"
!insertmacro DICT_SECTION bs_BA "Bosnian"
!insertmacro DICT_SECTION cs_CZ "Czech"
!insertmacro DICT_SECTION da_DK "Danish"
!insertmacro DICT_SECTION de_AT_frami "German (Austria)"
!insertmacro DICT_SECTION de_CH_frami "German (Switzerland)"
!insertmacro DICT_SECTION de_DE_frami "German (Germany)"
!insertmacro DICT_SECTION el_GR "Greek"
!insertmacro DICT_SECTION en_AU "English (Australia)"
!insertmacro DICT_SECTION en_CA "English (Canada)"
!insertmacro DICT_SECTION en_GB "English (United Kingdom)"
!insertmacro DICT_SECTION en_US "English (United States)"
!insertmacro DICT_SECTION en_ZA "English (South Africa)"
!insertmacro DICT_SECTION es_ANY "Spanish"
!insertmacro DICT_SECTION et_EE "Estonian"
!insertmacro DICT_SECTION fr "French"
!insertmacro DICT_SECTION gl_ES "Galician"
!insertmacro DICT_SECTION gu_IN "Gujarati"
!insertmacro DICT_SECTION he_IL "Hebrew"
!insertmacro DICT_SECTION hi_IN "Hindi"
!insertmacro DICT_SECTION hr_HR "Croatian"
!insertmacro DICT_SECTION hu_HU "Hungarian"
Section /o "Icelandic" SEC_DICT_is_dic
  SetOutPath "$INSTDIR\myspell\dicts"
  File /nonfatal /oname=is.aff "${COMMON_DIR}\myspell\dicts\is.aff"
  File /nonfatal /oname=is.dic "${COMMON_DIR}\myspell\dicts\is.dic"
SectionEnd
!insertmacro DICT_SECTION it_IT "Italian"
!insertmacro DICT_SECTION kmr_Latn "Kurdish (Latin)"
!insertmacro DICT_SECTION lo_LA "Lao"
!insertmacro DICT_SECTION lt "Lithuanian"
!insertmacro DICT_SECTION lv_LV "Latvian"
!insertmacro DICT_SECTION nb_NO "Norwegian (Bokmål)"
!insertmacro DICT_SECTION ne_NP "Nepali"
!insertmacro DICT_SECTION nl_NL "Dutch"
!insertmacro DICT_SECTION nn_NO "Norwegian (Nynorsk)"
!insertmacro DICT_SECTION oc_FR "Occitan"
!insertmacro DICT_SECTION pl_PL "Polish"
!insertmacro DICT_SECTION pt_BR "Portuguese (Brazil)"
!insertmacro DICT_SECTION pt_PT "Portuguese (Portugal)"
!insertmacro DICT_SECTION ro_RO "Romanian"
!insertmacro DICT_SECTION ru_RU "Russian"
!insertmacro DICT_SECTION si_LK "Sinhala"
!insertmacro DICT_SECTION sk_SK "Slovak"
!insertmacro DICT_SECTION sl_SI "Slovenian"
Section /o "Serbian (Latin)" SEC_DICT_sr_Latn
  SetOutPath "$INSTDIR\myspell\dicts"
  File /nonfatal "${COMMON_DIR}\myspell\dicts\sr-Latn.*"
SectionEnd
!insertmacro DICT_SECTION sr "Serbian"
!insertmacro DICT_SECTION sv_FI "Swedish (Finland)"
!insertmacro DICT_SECTION sv_SE "Swedish (Sweden)"
!insertmacro DICT_SECTION sw_TZ "Swahili (Tanzania)"
!insertmacro DICT_SECTION te_IN "Telugu"
!insertmacro DICT_SECTION th_TH "Thai"
!insertmacro DICT_SECTION uk_UA "Ukrainian"
!insertmacro DICT_SECTION vi_VN "Vietnamese"
SectionGroupEnd

Section /o "$(STR_CREATE_DESKTOP_SHORTCUT_TITLE)" SEC_DESKTOP
  SectionIn 1 2 3
  ${If} ${SectionIsSelected} ${SEC_BIN64}
    CreateShortCut "$DESKTOP\Psi+.lnk" "$INSTDIR\psi-plus.exe" "" "$INSTDIR\psi-plus.exe"
  ${EndIf}
SectionEnd

Section /o "$(STR_CREATE_SMENU_SHORTCUT_TITLE)" SEC_STARTMENU
  SectionIn 1 2 3
  !insertmacro MUI_STARTMENU_WRITE_BEGIN Application
    CreateDirectory "$SMPROGRAMS\$StartMenuFolder"
    ${If} ${SectionIsSelected} ${SEC_BIN64}
      CreateShortCut \
        "$SMPROGRAMS\$StartMenuFolder\Psi+.lnk" \
        "$INSTDIR\psi-plus.exe" \
        "" \
        "$INSTDIR\psi-plus.exe"
    ${EndIf}
  !insertmacro MUI_STARTMENU_WRITE_END
SectionEnd

Section /o "$(STR_CREATE_SMENU_UNINSTALL_SHORTCUT_TITLE)" SEC_UNINSTALL_ICON
  SectionIn 1 2 3
  !insertmacro MUI_STARTMENU_WRITE_BEGIN Application
    CreateDirectory "$SMPROGRAMS\$StartMenuFolder"
    CreateShortCut \
      "$SMPROGRAMS\$StartMenuFolder\Uninstall Psi+.lnk" \
      "$INSTDIR\uninstall.exe"
  !insertmacro MUI_STARTMENU_WRITE_END
SectionEnd

Section "$(STR_CREATE_XMPP_REGISTRY_ENTRY_TITLE)" SEC_XMPP
  ${If} ${SectionIsSelected} ${SEC_BIN64}
    WriteRegStr HKCR "xmpp" "" "URL:XMPP Protocol"
    WriteRegStr HKCR "xmpp" "URL Protocol" ""
    WriteRegStr HKCR "xmpp\DefaultIcon" "" "$INSTDIR\psi-plus.exe"
    WriteRegStr HKCR "xmpp\shell\open\command" "" '"$INSTDIR\psi-plus.exe" "--uri=%1"'
  ${EndIf}
SectionEnd

Section "-Installer metadata"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  WriteRegStr SHCTX "${UNINSTALL_REGKEY}" "DisplayName" "Psi+ ${APP_VERSION}"
  WriteRegStr SHCTX "${UNINSTALL_REGKEY}" "DisplayVersion" "${APP_VERSION}"
  WriteRegStr SHCTX "${UNINSTALL_REGKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr SHCTX "${UNINSTALL_REGKEY}" "UninstallString" '"$INSTDIR\uninstall.exe" /$MultiUser.InstallMode'
  WriteRegStr SHCTX "${UNINSTALL_REGKEY}" "DisplayIcon" "$INSTDIR\psi-plus.exe"
  WriteRegStr SHCTX "${UNINSTALL_REGKEY}" "Publisher" "Psi+ Project"
  WriteRegDWORD SHCTX "${UNINSTALL_REGKEY}" "NoModify" 1
  WriteRegDWORD SHCTX "${UNINSTALL_REGKEY}" "NoRepair" 1
  Call SaveInstallerState
SectionEnd

; Select the standard Psi+ binary, desktop shortcut, and plugins by default.
Function SetDefaultBinaryComponent
  SectionSetFlags ${SEC_BIN64} ${SF_SELECTED}
  SectionSetFlags ${SEC_DESKTOP} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_attentionplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_autoreplyplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_battleshipgameplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_birthdayreminderplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_chessplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_cleanerplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_clientcapabilitiesplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_clientswitcherplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_conferenceloggerplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_contentdownloaderplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_enummessagesplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_extendedmenuplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_extendedoptionsplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_gomokugameplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_historykeeperplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_imageplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_imagepreviewplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_jabberdiskplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_mediaplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_messagefilterplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_noughtsandcrossesplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_openpgpplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_otrplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_pepchangenotifyplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_qipxstatusesplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_redirectorplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_seasonalsnowplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_skinsplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_stopspamplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_storagenotesplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_translateplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_videostatusplugin} ${SF_SELECTED}
  SectionSetFlags ${SEC_PLUGIN_watcherplugin} ${SF_SELECTED}
  StrCpy $SelectedExecutable "psi-plus.exe"
FunctionEnd

; Initialize the installer, validate the runtime, and handle an existing installation.
Function .onInit
  !insertmacro MULTIUSER_INIT
  StrCpy $SelectedExecutable "psi-plus.exe"
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "$(STR_NON_64BIT_SYSTEM)"
    Abort
  ${EndIf}
  Call SetDefaultBinaryComponent
  Call FindPreviousInstallation
  ${If} $PreviousUninstaller != ""
    Call HandlePreviousInstallation
  ${EndIf}
FunctionEnd

; Locate a previous installation in both HKCU and HKLM.
Function FindPreviousInstallation
  StrCpy $PreviousUninstaller ""
  StrCpy $PreviousHive ""
  StrCpy $PreviousMode ""
  SetRegView 64

  ReadRegStr $PreviousUninstaller HKCU "${UNINSTALL_REGKEY}" "UninstallString"
  ${If} $PreviousUninstaller != ""
    StrCpy $PreviousHive "HKCU"
    StrCpy $PreviousMode "CurrentUser"
    ReadRegStr $PreviousVersion HKCU "${UNINSTALL_REGKEY}" "DisplayVersion"
    ReadRegStr $PreviousInstallDir HKCU "${UNINSTALL_REGKEY}" "InstallLocation"
  ${Else}
    ReadRegStr $PreviousUninstaller HKLM "${UNINSTALL_REGKEY}" "UninstallString"
    ${If} $PreviousUninstaller != ""
      StrCpy $PreviousHive "HKLM"
      StrCpy $PreviousMode "AllUsers"
      ReadRegStr $PreviousVersion HKLM "${UNINSTALL_REGKEY}" "DisplayVersion"
      ReadRegStr $PreviousInstallDir HKLM "${UNINSTALL_REGKEY}" "InstallLocation"
    ${EndIf}
  ${EndIf}

  SetRegView 64
FunctionEnd

; Ask the user to confirm an upgrade, close running Psi+ processes,
; uninstall the old version quietly, and restore the previous selections.
Function HandlePreviousInstallation
  MessageBox MB_ICONINFORMATION|MB_OKCANCEL \
    "$(STR_PREVIOUS_VERSION_FOUND)" \
    IDOK ContinueUpgrade IDCANCEL AbortUpgrade
AbortUpgrade:
  Abort
ContinueUpgrade:
  Call CheckRunningPsi
  ExecWait '$PreviousUninstaller /S /NORESTART /SUPPRESSMSGBOXES /NOCANCEL /$PreviousMode' $0
  ${If} $0 != 0
    MessageBox MB_ICONSTOP "$(STR_PREVIOUS_REMOVE_FAILED)"
    Abort
  ${EndIf}
  Call RestorePreviousState
FunctionEnd

; Check whether Psi+ is currently active in the system.
Function IsPsiRunning
  StrCpy $0 0
  !insertmacro CHECK_PROCESS_RUNNING "psi-plus.exe"
FunctionEnd

; Prompt the user to exit Psi+ before an upgrade or uninstall can continue.
Function CheckRunningPsi
  Call IsPsiRunning
  ${If} $0 == 0
    Return
  ${EndIf}
  MessageBox MB_ICONQUESTION|MB_YESNO \
    "$(STR_PSI_RUNNING)" \
    IDYES ClosePsi IDNO AbortClosePsi
AbortClosePsi:
  Abort
ClosePsi:
  DetailPrint "Closing Psi+ processes..."
  ExecWait '"$SYSDIR\taskkill.exe" /F /T /IM psi-plus.exe' $1
  Sleep 1000
  Call IsPsiRunning
  ${If} $0 != 0
    MessageBox MB_ICONSTOP "$(STR_PSI_STILL_RUNNING)"
    Abort
  ${EndIf}
FunctionEnd

; Restore the previous install directory and selected executable if a prior state exists.
Function RestorePreviousState
  ReadINIStr $0 "${STATE_FILE}" "${STATE_SECTION}" "InstallDir"
  ${If} $0 != ""
    StrCpy $INSTDIR $0
  ${EndIf}
  ReadINIStr $SelectedExecutable "${STATE_FILE}" "${STATE_SECTION}" "Executable"
  ${If} $SelectedExecutable == ""
    StrCpy $SelectedExecutable "psi-plus.exe"
  ${EndIf}
  !insertmacro MUI_STARTMENU_GETFOLDER Application $StartMenuFolder
  Call RestoreComponentState
FunctionEnd

!include "restore-components.nsh"

; Restore the saved component flags and ensure exactly one executable is selected.
Function RestoreComponentState
  !insertmacro RESTORE_COMPONENT "bin64" ${SEC_BIN64}
  !insertmacro RESTORE_COMPONENT "desktop" ${SEC_DESKTOP}
  !insertmacro RESTORE_COMPONENT "startmenu" ${SEC_STARTMENU}
  !insertmacro RESTORE_COMPONENT "uninstall-icon" ${SEC_UNINSTALL_ICON}
  !insertmacro RESTORE_COMPONENT "xmpp" ${SEC_XMPP}
  !insertmacro RESTORE_ALL_PLUGIN_COMPONENTS
  !insertmacro RESTORE_ALL_DICTIONARY_COMPONENTS
  SectionSetFlags ${SEC_BIN64} ${SF_SELECTED}
  StrCpy $SelectedExecutable "psi-plus.exe"
FunctionEnd

; Display the Visual C++ Redistributable status page before installation continues.
;Function VCRedistPageCreate
;  nsDialogs::Create 1018
;  Pop $0
;  ${If} $0 == error
;    Abort
;  ${EndIf}
;  ${NSD_CreateLabel} 0 0 100% 100u "$(STR_VC_CHECKING)"
;  Pop $hVCRedistLabel
;  Call CheckVCRedist
;  ${If} $NeedVCRedist == 1
;    ${NSD_SetText} $hVCRedistLabel "$(STR_VC_MISSING)"
;  ${Else}
;    ${NSD_SetText} $hVCRedistLabel "$(STR_VC_PRESENT)"
;  ${EndIf}
;  nsDialogs::Show
;FunctionEnd

; Placeholder for page cleanup after leaving the VC++ page.
;Function VCRedistPageLeave
;FunctionEnd

; Check whether the required x64 Visual C++ Redistributable is installed.
;Function CheckVCRedist
;  StrCpy $NeedVCRedist 1
;  SetRegView 64
;  ClearErrors
;  ReadRegDWORD $0 HKLM "SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64" "Installed"
;  ${IfNot} ${Errors}
;    ${If} $0 == 1
;      ReadRegDWORD $1 HKLM "SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64" "Major"
;      ReadRegDWORD $2 HKLM "SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64" "Minor"
;      ReadRegDWORD $3 HKLM "SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64" "Bld"
;      ${If} $1 > 14
;        StrCpy $NeedVCRedist 0
;      ${ElseIf} $1 == 14
;        ${If} $2 > 40
;          StrCpy $NeedVCRedist 0
;        ${ElseIf} $2 == 40
;          StrCpy $NeedVCRedist 0
;        ${EndIf}
;      ${EndIf}
;    ${EndIf}
;  ${EndIf}
;  SetRegView 64
;FunctionEnd

; Download and install the required Microsoft VC++ runtime package.
;Function DownloadAndInstallVCRedist
;  DetailPrint "Downloading Microsoft Visual C++ Redistributable..."
;  inetc::get /caption "Downloading Microsoft Visual C++ Redistributable" /canceltext "Cancel" "${VC_URL}" "$PLUGINSDIR\vc_redist.x64.exe"
;  Pop $0
;  ${If} $0 != "OK"
;    MessageBox MB_ICONSTOP "$(STR_VC_DOWNLOAD_FAILED)"
;    Abort
;  ${EndIf}
;  ExecWait '"$PLUGINSDIR\vc_redist.x64.exe" /install /quiet /norestart' $0
;  ${If} $0 != 0
;    MessageBox MB_ICONSTOP "$(STR_VC_INSTALL_FAILED)"
;    Abort
;  ${EndIf}
;FunctionEnd

; Save the installer directory, selected executable, and all section states.
Function SaveInstallerState
  CreateDirectory "$APPDATA\Psi+"
  WriteINIStr "${STATE_FILE}" "${STATE_SECTION}" "InstallDir" "$INSTDIR"
  WriteINIStr "${STATE_FILE}" "${STATE_SECTION}" "Executable" "$SelectedExecutable"
  !insertmacro SAVE_COMPONENT "bin64" ${SEC_BIN64}
  !insertmacro SAVE_COMPONENT "desktop" ${SEC_DESKTOP}
  !insertmacro SAVE_COMPONENT "startmenu" ${SEC_STARTMENU}
  !insertmacro SAVE_COMPONENT "uninstall-icon" ${SEC_UNINSTALL_ICON}
  !insertmacro SAVE_COMPONENT "xmpp" ${SEC_XMPP}
  !insertmacro SAVE_ALL_PLUGIN_COMPONENTS
  !insertmacro SAVE_ALL_DICTIONARY_COMPONENTS
FunctionEnd

; Keep the standard executable section selected.
Function .onSelChange
  SectionSetFlags ${SEC_BIN64} ${SF_SELECTED}
  StrCpy $SelectedExecutable "psi-plus.exe"
FunctionEnd

; Installer success callback reserved for post-install tasks.
Function .onInstSuccess
FunctionEnd

; Installer failure callback reserved for post-failure tasks.
Function .onInstFailed
FunctionEnd

; Launch Psi+ after installation completes.
Function LaunchPsi
  SetOutPath "$INSTDIR"
  ShellExecAsUser::ShellExecAsUser "" "$INSTDIR\psi-plus.exe" "" ""
FunctionEnd

; Check whether Psi+ is currently running in the uninstall context.
Function un.IsPsiRunning
  StrCpy $0 0
  !insertmacro CHECK_PROCESS_RUNNING "psi-plus.exe"
FunctionEnd

; Ask the user to close Psi+ before uninstalling it.
Function un.CheckRunningPsi
  Call un.IsPsiRunning
  ${If} $0 == 0
    Return
  ${EndIf}
  MessageBox MB_ICONQUESTION|MB_YESNO \
    "$(STR_PSI_RUNNING)" \
    IDYES ClosePsi IDNO AbortClosePsi
AbortClosePsi:
  Abort
ClosePsi:
  DetailPrint "Closing Psi+ processes..."
  ExecWait '"$SYSDIR\taskkill.exe" /F /T /IM psi-plus.exe' $1
  Sleep 1000
  Call un.IsPsiRunning
  ${If} $0 != 0
    MessageBox MB_ICONSTOP "$(STR_PSI_STILL_RUNNING)"
    Abort
  ${EndIf}
FunctionEnd

; Initialize the uninstaller and stop running Psi+ processes before removing it.
Function un.onInit
  !insertmacro MULTIUSER_UNINIT
  Call un.CheckRunningPsi
  !insertmacro MUI_STARTMENU_GETFOLDER Application $StartMenuFolder
FunctionEnd

Section "Uninstall"
  Delete "$DESKTOP\Psi+.lnk"
  ${If} $StartMenuFolder != ""
  ${AndIf} ${FileExists} "$SMPROGRAMS\$StartMenuFolder\Psi+.lnk"
    Delete "$SMPROGRAMS\$StartMenuFolder\Psi+.lnk"
    RMDir "$SMPROGRAMS\$StartMenuFolder"
  ${EndIf}
  Delete "$SMPROGRAMS\Psi+ (x64)\Uninstall Psi+.lnk"
  RMDir "$SMPROGRAMS\Psi+"
  DeleteRegKey HKCR "xmpp"
  DeleteRegKey SHCTX "${UNINSTALL_REGKEY}"
  DeleteRegKey SHCTX "${INSTALL_REGKEY}"
  RMDir /r "$INSTDIR"
SectionEnd
