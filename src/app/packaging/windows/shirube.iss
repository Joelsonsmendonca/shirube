; Inno Setup script for native Windows x64 installer (per-user, no admin UAC required).
#ifndef MyAppVersion
  #define MyAppVersion "0.3.7"
#endif

[Setup]
AppId={{8F3D9B41-6C77-4E93-B94D-6A7A12E9C042}
AppName=Shirube
AppVersion={#MyAppVersion}
AppPublisher=Shirube Contributors
AppPublisherURL=https://joelsonsmendonca.github.io/shirube/
AppSupportURL=https://github.com/Joelsonsmendonca/shirube/issues
AppUpdatesURL=https://github.com/Joelsonsmendonca/shirube/releases
VersionInfoCompany=Shirube Contributors
VersionInfoDescription=Shirube Offline Japanese Learning Companion Installer
VersionInfoProductName=Shirube
VersionInfoProductVersion={#MyAppVersion}.0
DefaultDirName={autopf}\Shirube
DefaultGroupName=Shirube
PrivilegesRequired=lowest
OutputDir=..\..\dist\windows
OutputBaseFilename=Shirube-Setup-{#MyAppVersion}-x64
Compression=lzma2/max
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Shirube"; Filename: "{app}\shirube_app.exe"
Name: "{autodesktop}\Shirube"; Filename: "{app}\shirube_app.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\shirube_app.exe"; Description: "{cm:LaunchProgram,Shirube}"; Flags: nowait postinstall skipifsilent
