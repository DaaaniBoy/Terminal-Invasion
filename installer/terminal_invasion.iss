; Instalador do Terminal Invasion (Inno Setup 6)
; Compile com: tools\build_installer.ps1  (exporta o jogo antes, se preciso)
#define AppName "Terminal Invasion"
#define AppVersion "0.3.0"
#define AppExe "Terminal Invasion.exe"
#ifndef GameExe
  #define GameExe AddBackslash(GetEnv("USERPROFILE")) + "Desktop\Terminal Invasion\Terminal Invasion.exe"
#endif
#ifndef OutDir
  #define OutDir AddBackslash(GetEnv("USERPROFILE")) + "Desktop"
#endif

[Setup]
AppId={{6E3B9A52-1C4D-4F7A-9B21-7D5E0C8A3F14}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppName}
VersionInfoVersion={#AppVersion}.0
VersionInfoDescription=Instalador do {#AppName}
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
; Instala só para o usuário (sem pedir administrador), com opção de instalar para todos
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutDir}
OutputBaseFilename=Instalar Terminal Invasion {#AppVersion}
SetupIconFile=..\icon.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
WizardStyle=modern dark
WizardImageFile=wizard_1x.bmp,wizard_2x.bmp
WizardSmallImageFile=wizard_small_1x.bmp,wizard_small_2x.bmp
Compression=lzma2/ultra64
SolidCompression=yes
CloseApplications=yes

[Languages]
Name: "ptbr"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#GameExe}"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
