[Setup]
AppId={{62449692-78A6-469F-976F-5992E9D8E783}
AppName=قوائمي
AppVersion={#AppVersion}
AppPublisher=Qawaemi
AppPublisherURL=https://github.com/test-iq11/Lists
DefaultDirName={localappdata}\Programs\Qawaemi
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
WizardStyle=modern
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\Qawaemi.exe
SetupIconFile=..\windows\runner\resources\app_icon.ico
OutputDir=..\build\installer
OutputBaseFilename=Qawaemi-v{#AppVersion}-Windows-x64-Setup
Compression=lzma2
SolidCompression=yes

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{userprograms}\قوائمي"; Filename: "{app}\Qawaemi.exe"; WorkingDir: "{app}"
Name: "{userdesktop}\قوائمي"; Filename: "{app}\Qawaemi.exe"; WorkingDir: "{app}"

[Run]
Filename: "{app}\Qawaemi.exe"; WorkingDir: "{app}"; Description: "تشغيل قوائمي"; Flags: postinstall nowait skipifsilent
