; Inno Setup 6 installer for Parabolan Dust
; Generates a fresh per-PC install_manifest.json (unique install_id) and clears stale player DB files
; so loops, characters (NPC states), clues, tablet carvings, and tutorial start brand new on each PC.

#ifndef AppVersion
  #define AppVersion "0.1.6-demo"
#endif

#define AppName "Parabolan Dust"
#define AppPublisher "GlossaSquad"
#define AppURL "https://github.com/GlossaSquad/PARABOLANDUST"
#define AppExeName "ParabolanDust.exe"

[Setup]
AppId={{8E4C7B3F-9A2D-4C6B-A1E5-7D2F4C8B9E10}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppURL}
AppSupportURL={#AppURL}
AppUpdatesURL={#AppURL}
DefaultDirName={localappdata}\Programs\ParabolanDust
DefaultGroupName={#AppName}
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=..\builds
OutputBaseFilename=ParabolanDust-Setup
Compression=lzma2/normal
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\{#AppExeName}
DisableProgramGroupPage=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "freshdb"; Description: "Initialize fresh per-PC game database (new loops, characters, clues & tutorial)"; GroupDescription: "Database:"; Flags: checkedonce

[Files]
Source: "..\builds\{#AppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(AppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[Code]
function GenerateRandomHex(Len: Integer): String;
var
  I: Integer;
  HexChars: String;
begin
  HexChars := '0123456789abcdef';
  Result := '';
  for I := 1 to Len do
    Result := Result + HexChars[Random(16) + 1];
end;

function GenerateInstallId(): String;
begin
  Result :=
    GenerateRandomHex(8) + '-' +
    GenerateRandomHex(4) + '-4' +
    GenerateRandomHex(3) + '-a' +
    GenerateRandomHex(3) + '-' +
    GenerateRandomHex(12);
end;

procedure ClearStalePlayerDb();
var
  UserDataDir: String;
begin
  UserDataDir := ExpandConstant('{userappdata}\Godot\app_userdata\ParabolanDust');
  if DirExists(UserDataDir) then
  begin
    DeleteFile(UserDataDir + '\parabolan_player_save.json');
    DeleteFile(UserDataDir + '\parabolan_player_save.json.bak');
    DeleteFile(UserDataDir + '\parabolan_player_save.json.tmp');
    DeleteFile(UserDataDir + '\parabolan_player_tutorial.json');
    DeleteFile(UserDataDir + '\parabolan_player_tutorial.json.bak');
    DeleteFile(UserDataDir + '\parabolan_player_tutorial.json.tmp');
    DeleteFile(UserDataDir + '\save_profile.json');
    DeleteFile(UserDataDir + '\save_profile.json.bak');
    DeleteFile(UserDataDir + '\tutorial_machine.json');
    DeleteFile(UserDataDir + '\install_manifest.json');
  end;
end;

procedure WriteInstallManifest();
var
  ManifestPath, UserManifestDir, InstallId, JsonContent: String;
begin
  InstallId := GenerateInstallId();
  JsonContent :=
    '{' + #13#10 +
    '  "version": 1,' + #13#10 +
    '  "app_version": "{#AppVersion}",' + #13#10 +
    '  "install_id": "' + InstallId + '",' + #13#10 +
    '  "fresh_db": true' + #13#10 +
    '}' + #13#10;
  ManifestPath := ExpandConstant('{app}\install_manifest.json');
  SaveStringToFile(ManifestPath, JsonContent, False);

  UserManifestDir := ExpandConstant('{userappdata}\Godot\app_userdata\ParabolanDust');
  ForceDirectories(UserManifestDir);
  SaveStringToFile(UserManifestDir + '\install_manifest.json', JsonContent, False);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    if WizardIsTaskSelected('freshdb') then
      ClearStalePlayerDb();
    WriteInstallManifest();
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
  begin
    if MsgBox('Remove saved Parabolan Dust loops, characters, and settings from this PC?', mbConfirmation, MB_YESNO) = IDYES then
    begin
      ClearStalePlayerDb();
      DeleteFile(ExpandConstant('{userappdata}\Godot\app_userdata\ParabolanDust\settings.cfg'));
    end;
  end;
end;
