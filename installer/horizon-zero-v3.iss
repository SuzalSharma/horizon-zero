; HORIZON // ZERO v3 — Production Inno Setup 6 Installer Script
; Build ARM64: ISCC.exe /DArch=arm64 /DExePath=..\bin\horizon-zero-v3.exe installer\horizon-zero-v3.iss
; Build x64:   ISCC.exe /DArch=x64   /DExePath=..\dist\horizon-zero-v3-x64.exe installer\horizon-zero-v3.iss

#ifndef Arch
  #define Arch "arm64"
#endif
#ifndef AppVersion
  #define AppVersion "3.0.1"
#endif
#ifndef ExePath
  #define ExePath "..\bin\horizon-zero-v3.exe"
#endif
#ifndef OutputDirPath
  #define OutputDirPath "..\dist"
#endif

#define AppName "HORIZON // ZERO v3"
#define AppPublisher "SuzalSharma"
#define AppURL "https://github.com/SuzalSharma/horizon-zero"
#define AppExeName "horizon-zero-v3.exe"
#define AppId "{{D4B9E2A1-7F3C-4E8B-9C12-5A6B7C8D9E30}"

[Setup]
AppId={#AppId}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} ({#Arch})
AppPublisher={#AppPublisher}
AppPublisherURL={#AppURL}
AppSupportURL={#AppURL}/issues
AppUpdatesURL={#AppURL}/releases
DefaultDirName={autopf}\HORIZON ZERO
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir={#OutputDirPath}
OutputBaseFilename=HORIZON-ZERO-v{#AppVersion}-windows-{#Arch}-setup
SetupIconFile=..\assets\icon\horizon-zero.ico
UninstallDisplayIcon={app}\{#AppExeName}
UninstallDisplayName={#AppName}
WizardStyle=modern
WizardImageFile=..\assets\icon\wizard_large.bmp
WizardSmallImageFile=..\assets\icon\wizard_small.bmp
Compression=lzma2/max
SolidCompression=yes
CloseApplications=yes
VersionInfoVersion={#AppVersion}.0
VersionInfoProductName={#AppName}
VersionInfoProductVersion={#AppVersion}
VersionInfoCompany={#AppPublisher}
VersionInfoDescription={#AppName} Windows Installer ({#Arch})
#if Arch == "arm64"
ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64
#else
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#endif

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[InstallDelete]
Type: files; Name: "{app}\horizon-zero-v2.exe"

[Files]
Source: "{#ExePath}"; DestDir: "{app}"; DestName: "{#AppExeName}"; Flags: ignoreversion
Source: "..\bin\assets\*.hzmesh"; DestDir: "{app}\assets"; Flags: ignoreversion
Source: "..\bin\assets\textures\*"; DestDir: "{app}\assets\textures"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\.licenses\*"; DestDir: "{app}\.licenses"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExeName}"; IconFilename: "{app}\{#AppExeName}"; WorkingDir: "{app}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; IconFilename: "{app}\{#AppExeName}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExeName}"; Description: "Launch {#AppName}"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent
