; Inno Setup script for native Windows x64 installer (per-user, no admin UAC required).
#ifndef MyAppVersion
  #define MyAppVersion "0.2.0"
#endif

[Setup]
AppId={{8F3D9B41-6C77-4E93-B94D-6A7A12E9C042}
AppName=Shirube
AppVersion={#MyAppVersion}
AppPublisher=Shirube Contributors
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
