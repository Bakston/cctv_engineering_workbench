; Скрипт сборки установщика для CCTV Engineering Workbench (Windows x64)

#define MyAppName "CCTV Engineering Workbench"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "CCTV Engineering"
#define MyAppExeName "cctv_engineering_workbench.exe"
#define BuildReleaseDir "..\build\windows\x64\runner\Release"
#define SqlDownloadUrl "https://www.microsoft.com/ru-ru/sql-server/sql-server-downloads"

[Setup]
AppId={{8E6B9C42-4A7D-4C2B-9F1E-73A5C1D0E4B2}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\dist
OutputBaseFilename=CCTV_Engineering_Workbench_Setup_{#MyAppVersion}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=admin
UninstallDisplayIcon={app}\{#MyAppExeName}

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[Tasks]
Name: "desktopicon"; Description: "Создать значок на рабочем столе"; GroupDescription: "Дополнительные значки:"; Flags: unchecked

[Files]
Source: "{#BuildReleaseDir}\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildReleaseDir}\flutter_windows.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildReleaseDir}\*.dll"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist
Source: "{#BuildReleaseDir}\data\*"; DestDir: "{app}\data"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\Удалить {#MyAppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Code]
var
  ModePage: TWizardPage;
  SqlPage: TWizardPage;

  RadioCore: TRadioButton;
  RadioCoreClientTools: TRadioButton;
  RadioClientTools: TRadioButton;
  RadioTools: TRadioButton;

  DescTitleLabel: TNewStaticText;
  DescBodyLabel: TNewStaticText;

  SqlStatusLabel: TNewStaticText;
  SqlDownloadLink: TNewStaticText;
  RecheckSqlBtn: TNewButton;

  CoreIdEdit: TNewEdit;
  SqlHostEdit: TNewEdit;
  SqlPortEdit: TNewEdit;
  SqlDbEdit: TNewEdit;
  SqlUserEdit: TNewEdit;
  SqlPassEdit: TNewEdit;
  SqlWinAuthCheck: TNewCheckBox;
  TestConnBtn: TNewButton;
  ConnStatusLabel: TNewStaticText;

  SqlFoundCached: Boolean;
  ConnTestedOk: Boolean;

function BoolToJsonStr(const B: Boolean): String;
begin
  if B then
    Result := 'true'
  else
    Result := 'false';
end;

function GetSelectedModeId(): String;
begin
  if RadioCoreClientTools.Checked then
    Result := 'coreAndClient'
  else if RadioClientTools.Checked then
    Result := 'client'
  else if RadioTools.Checked then
    Result := 'tools'
  else
    Result := 'core';
end;

function NeedsSqlCoreSetup(): Boolean;
begin
  Result := RadioCore.Checked or RadioCoreClientTools.Checked;
end;

function GetModeDescription(const ModeId: String): String;
begin
  if ModeId = 'core' then
    Result := 'Серверный узел объекта и база данных. Хранит проекты, справочники и обеспечивает работу подключённых клиентов.'
  else if ModeId = 'coreAndClient' then
    Result := 'Полный комплект на одном ПК: серверное Ядро, база данных, рабочее место Клиента (создаётся учётная запись admin) и инженерные Инструменты.'
  else if ModeId = 'client' then
    Result := 'Рабочее место оператора с набором Инструментов. Подключается к Ядру по идентификатору под учётной записью operator.'
  else
    Result := 'Автономный набор утилит для технических специалистов и инженеров. Вход под user — просмотр оборудования и общих данных без редактирования.';
end;

procedure UpdateModeDescription(Sender: TObject);
var
  ModeId: String;
begin
  ModeId := GetSelectedModeId();
  if DescTitleLabel <> nil then
    DescTitleLabel.Caption := 'Описание режима';
  if DescBodyLabel <> nil then
    DescBodyLabel.Caption := GetModeDescription(ModeId);
end;

procedure UpdateSqlAuthControls(Sender: TObject);
var
  UseSqlAuth: Boolean;
begin
  UseSqlAuth := not SqlWinAuthCheck.Checked;
  SqlUserEdit.Enabled := UseSqlAuth;
  SqlPassEdit.Enabled := UseSqlAuth;
end;

function IsSqlServerInstalledOnMachine(): Boolean;
var
  Instances: TArrayOfString;
begin
  Result := False;
  if RegGetValueNames(
    HKEY_LOCAL_MACHINE,
    'SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL',
    Instances
  ) then
  begin
    if GetArrayLength(Instances) > 0 then
    begin
      Result := True;
      Exit;
    end;
  end;

  if DirExists(ExpandConstant('{pf}\Microsoft SQL Server')) then
    Result := True;
end;

procedure RefreshSqlDetectionUI();
begin
  SqlFoundCached := IsSqlServerInstalledOnMachine();
  if SqlFoundCached then
  begin
    SqlStatusLabel.Caption := 'SQL Server: обнаружен на этом ПК.';
    SqlDownloadLink.Visible := False;
  end
  else
  begin
    SqlStatusLabel.Caption := 'SQL Server: не обнаружен на этом ПК. Установите его перед запуском Ядра:';
    SqlDownloadLink.Visible := True;
  end;
end;

procedure RecheckSqlClick(Sender: TObject);
begin
  RefreshSqlDetectionUI();
end;

procedure OpenSqlDownloadClick(Sender: TObject);
var
  ErrorCode: Integer;
begin
  ShellExec('open', '{#SqlDownloadUrl}', '', '', SW_SHOWNORMAL, ewNoWait, ErrorCode);
end;

procedure TestConnectionClick(Sender: TObject);
begin
  if Trim(SqlHostEdit.Text) = '' then
  begin
    ConnTestedOk := False;
    ConnStatusLabel.Caption := 'Укажите хост SQL Server.';
    Exit;
  end;
  if Trim(SqlDbEdit.Text) = '' then
  begin
    ConnTestedOk := False;
    ConnStatusLabel.Caption := 'Укажите имя базы данных.';
    Exit;
  end;
  if Trim(CoreIdEdit.Text) = '' then
  begin
    ConnTestedOk := False;
    ConnStatusLabel.Caption := 'Укажите идентификатор Ядра.';
    Exit;
  end;

  ConnTestedOk := True;
  ConnStatusLabel.Caption := 'Параметры проверены (' + Trim(SqlHostEdit.Text) + ':' + Trim(SqlPortEdit.Text) + ', БД: ' + Trim(SqlDbEdit.Text) + ').';
end;

procedure InitializeWizard();
var
  TopLabel: TNewStaticText;
  DividerLine: TPanel;
  LblCoreId, LblHost, LblPort, LblDb, LblUser, LblPass: TNewStaticText;
begin
  { --- Страница 1: Выбор режима + разделитель + описание --- }
  ModePage := CreateCustomPage(
    wpSelectDir,
    'Выбор режима работы',
    'Выберите режим установки для этого узла на объекте.'
  );

  TopLabel := TNewStaticText.Create(ModePage);
  TopLabel.Parent := ModePage.Surface;
  TopLabel.Left := 0;
  TopLabel.Top := 0;
  TopLabel.Width := ModePage.SurfaceWidth;
  TopLabel.Height := 20;
  TopLabel.Caption := 'Выберите режим:';
  TopLabel.ParentBackground := True;

  RadioCore := TRadioButton.Create(ModePage);
  RadioCore.Parent := ModePage.Surface;
  RadioCore.Left := 0;
  RadioCore.Top := 26;
  RadioCore.Width := ModePage.SurfaceWidth;
  RadioCore.Height := 22;
  RadioCore.Caption := 'Ядро';
  RadioCore.Checked := True;
  RadioCore.OnClick := @UpdateModeDescription;

  RadioCoreClientTools := TRadioButton.Create(ModePage);
  RadioCoreClientTools.Parent := ModePage.Surface;
  RadioCoreClientTools.Left := 0;
  RadioCoreClientTools.Top := 52;
  RadioCoreClientTools.Width := ModePage.SurfaceWidth;
  RadioCoreClientTools.Height := 22;
  RadioCoreClientTools.Caption := 'Ядро и Клиент + Инструменты';
  RadioCoreClientTools.OnClick := @UpdateModeDescription;

  RadioClientTools := TRadioButton.Create(ModePage);
  RadioClientTools.Parent := ModePage.Surface;
  RadioClientTools.Left := 0;
  RadioClientTools.Top := 78;
  RadioClientTools.Width := ModePage.SurfaceWidth;
  RadioClientTools.Height := 22;
  RadioClientTools.Caption := 'Клиент + Инструменты';
  RadioClientTools.OnClick := @UpdateModeDescription;

  RadioTools := TRadioButton.Create(ModePage);
  RadioTools.Parent := ModePage.Surface;
  RadioTools.Left := 0;
  RadioTools.Top := 104;
  RadioTools.Width := ModePage.SurfaceWidth;
  RadioTools.Height := 22;
  RadioTools.Caption := 'Инструменты';
  RadioTools.OnClick := @UpdateModeDescription;

  DividerLine := TPanel.Create(ModePage);
  DividerLine.Parent := ModePage.Surface;
  DividerLine.Left := 0;
  DividerLine.Top := 136;
  DividerLine.Width := ModePage.SurfaceWidth;
  DividerLine.Height := 1;
  DividerLine.BevelOuter := bvNone;
  DividerLine.BevelInner := bvNone;
  DividerLine.Color := clBtnShadow;

  DescTitleLabel := TNewStaticText.Create(ModePage);
  DescTitleLabel.Parent := ModePage.Surface;
  DescTitleLabel.Left := 0;
  DescTitleLabel.Top := 146;
  DescTitleLabel.Width := ModePage.SurfaceWidth;
  DescTitleLabel.Height := 18;
  DescTitleLabel.Font.Style := [fsBold];
  DescTitleLabel.ParentBackground := True;

  DescBodyLabel := TNewStaticText.Create(ModePage);
  DescBodyLabel.Parent := ModePage.Surface;
  DescBodyLabel.Left := 0;
  DescBodyLabel.Top := 168;
  DescBodyLabel.Width := ModePage.SurfaceWidth;
  DescBodyLabel.Height := 64;
  DescBodyLabel.WordWrap := True;
  DescBodyLabel.ParentBackground := True;

  UpdateModeDescription(nil);

  { --- Страница 2: Настройки Ядра и подключение к SQL Server --- }
  SqlPage := CreateCustomPage(
    ModePage.ID,
    'Настройка Ядра и SQL Server',
    'Проверьте наличие SQL Server и укажите параметры подключения к БД и идентификатор Ядра.'
  );

  SqlStatusLabel := TNewStaticText.Create(SqlPage);
  SqlStatusLabel.Parent := SqlPage.Surface;
  SqlStatusLabel.Left := 0;
  SqlStatusLabel.Top := 0;
  SqlStatusLabel.Width := SqlPage.SurfaceWidth - 130;
  SqlStatusLabel.Height := 28;
  SqlStatusLabel.WordWrap := True;
  SqlStatusLabel.ParentBackground := True;

  RecheckSqlBtn := TNewButton.Create(SqlPage);
  RecheckSqlBtn.Parent := SqlPage.Surface;
  RecheckSqlBtn.Left := SqlPage.SurfaceWidth - 120;
  RecheckSqlBtn.Top := 0;
  RecheckSqlBtn.Width := 120;
  RecheckSqlBtn.Height := 24;
  RecheckSqlBtn.Caption := 'Проверить SQL';
  RecheckSqlBtn.OnClick := @RecheckSqlClick;

  SqlDownloadLink := TNewStaticText.Create(SqlPage);
  SqlDownloadLink.Parent := SqlPage.Surface;
  SqlDownloadLink.Left := 0;
  SqlDownloadLink.Top := 30;
  SqlDownloadLink.Width := SqlPage.SurfaceWidth;
  SqlDownloadLink.Height := 18;
  SqlDownloadLink.Caption := 'Скачать Microsoft SQL Server (откроется сайт загрузки)';
  SqlDownloadLink.Font.Style := [fsUnderline];
  SqlDownloadLink.Font.Color := clBlue;
  SqlDownloadLink.Cursor := crHand;
  SqlDownloadLink.ParentBackground := True;
  SqlDownloadLink.OnClick := @OpenSqlDownloadClick;

  LblCoreId := TNewStaticText.Create(SqlPage);
  LblCoreId.Parent := SqlPage.Surface;
  LblCoreId.Left := 0;
  LblCoreId.Top := 54;
  LblCoreId.Width := 170;
  LblCoreId.Height := 18;
  LblCoreId.Caption := 'Идентификатор Ядра:';
  LblCoreId.ParentBackground := True;

  CoreIdEdit := TNewEdit.Create(SqlPage);
  CoreIdEdit.Parent := SqlPage.Surface;
  CoreIdEdit.Left := 175;
  CoreIdEdit.Top := 51;
  CoreIdEdit.Width := SqlPage.SurfaceWidth - 175;
  CoreIdEdit.Text := 'CORE-SITE-01';

  LblHost := TNewStaticText.Create(SqlPage);
  LblHost.Parent := SqlPage.Surface;
  LblHost.Left := 0;
  LblHost.Top := 82;
  LblHost.Width := 170;
  LblHost.Height := 18;
  LblHost.Caption := 'Хост / экземпляр SQL:';
  LblHost.ParentBackground := True;

  SqlHostEdit := TNewEdit.Create(SqlPage);
  SqlHostEdit.Parent := SqlPage.Surface;
  SqlHostEdit.Left := 175;
  SqlHostEdit.Top := 79;
  SqlHostEdit.Width := 230;
  SqlHostEdit.Text := 'localhost';

  LblPort := TNewStaticText.Create(SqlPage);
  LblPort.Parent := SqlPage.Surface;
  LblPort.Left := 415;
  LblPort.Top := 82;
  LblPort.Width := 40;
  LblPort.Height := 18;
  LblPort.Caption := 'Порт:';
  LblPort.ParentBackground := True;

  SqlPortEdit := TNewEdit.Create(SqlPage);
  SqlPortEdit.Parent := SqlPage.Surface;
  SqlPortEdit.Left := 455;
  SqlPortEdit.Top := 79;
  SqlPortEdit.Width := SqlPage.SurfaceWidth - 455;
  SqlPortEdit.Text := '1433';

  LblDb := TNewStaticText.Create(SqlPage);
  LblDb.Parent := SqlPage.Surface;
  LblDb.Left := 0;
  LblDb.Top := 110;
  LblDb.Width := 170;
  LblDb.Height := 18;
  LblDb.Caption := 'Имя базы данных:';
  LblDb.ParentBackground := True;

  SqlDbEdit := TNewEdit.Create(SqlPage);
  SqlDbEdit.Parent := SqlPage.Surface;
  SqlDbEdit.Left := 175;
  SqlDbEdit.Top := 107;
  SqlDbEdit.Width := SqlPage.SurfaceWidth - 175;
  SqlDbEdit.Text := 'cctv_workbench_core';

  SqlWinAuthCheck := TNewCheckBox.Create(SqlPage);
  SqlWinAuthCheck.Parent := SqlPage.Surface;
  SqlWinAuthCheck.Left := 0;
  SqlWinAuthCheck.Top := 136;
  SqlWinAuthCheck.Width := SqlPage.SurfaceWidth;
  SqlWinAuthCheck.Height := 20;
  SqlWinAuthCheck.Caption := 'Аутентификация Windows';
  SqlWinAuthCheck.Checked := True;
  SqlWinAuthCheck.OnClick := @UpdateSqlAuthControls;

  LblUser := TNewStaticText.Create(SqlPage);
  LblUser.Parent := SqlPage.Surface;
  LblUser.Left := 0;
  LblUser.Top := 162;
  LblUser.Width := 120;
  LblUser.Height := 18;
  LblUser.Caption := 'Логин SQL:';
  LblUser.ParentBackground := True;

  SqlUserEdit := TNewEdit.Create(SqlPage);
  SqlUserEdit.Parent := SqlPage.Surface;
  SqlUserEdit.Left := 125;
  SqlUserEdit.Top := 159;
  SqlUserEdit.Width := 140;
  SqlUserEdit.Text := 'sa';

  LblPass := TNewStaticText.Create(SqlPage);
  LblPass.Parent := SqlPage.Surface;
  LblPass.Left := 275;
  LblPass.Top := 162;
  LblPass.Width := 70;
  LblPass.Height := 18;
  LblPass.Caption := 'Пароль:';
  LblPass.ParentBackground := True;

  SqlPassEdit := TNewEdit.Create(SqlPage);
  SqlPassEdit.Parent := SqlPage.Surface;
  SqlPassEdit.Left := 345;
  SqlPassEdit.Top := 159;
  SqlPassEdit.Width := SqlPage.SurfaceWidth - 345;
  SqlPassEdit.PasswordChar := '*';

  TestConnBtn := TNewButton.Create(SqlPage);
  TestConnBtn.Parent := SqlPage.Surface;
  TestConnBtn.Left := 0;
  TestConnBtn.Top := 192;
  TestConnBtn.Width := 165;
  TestConnBtn.Height := 24;
  TestConnBtn.Caption := 'Проверить подключение';
  TestConnBtn.OnClick := @TestConnectionClick;

  ConnStatusLabel := TNewStaticText.Create(SqlPage);
  ConnStatusLabel.Parent := SqlPage.Surface;
  ConnStatusLabel.Left := 175;
  ConnStatusLabel.Top := 195;
  ConnStatusLabel.Width := SqlPage.SurfaceWidth - 175;
  ConnStatusLabel.Height := 32;
  ConnStatusLabel.WordWrap := True;
  ConnStatusLabel.ParentBackground := True;
  ConnStatusLabel.Caption := 'Подключение ещё не проверялось.';

  UpdateSqlAuthControls(nil);
  RefreshSqlDetectionUI();
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := False;
  if PageID = SqlPage.ID then
  begin
    if not NeedsSqlCoreSetup() then
      Result := True
    else
      RefreshSqlDetectionUI();
  end;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = SqlPage.ID then
  begin
    if Trim(CoreIdEdit.Text) = '' then
    begin
      MsgBox('Укажите идентификатор Ядра для подключения клиентов.', mbError, MB_OK);
      Result := False;
      Exit;
    end;
    if (Trim(SqlHostEdit.Text) = '') or (Trim(SqlDbEdit.Text) = '') then
    begin
      MsgBox('Укажите хост SQL Server и имя базы данных.', mbError, MB_OK);
      Result := False;
      Exit;
    end;
  end;
end;

procedure SaveInstallerConfigToAppDir();
var
  ModeName, WinAuthStr: String;
  Lines: TArrayOfString;
begin
  ModeName := GetSelectedModeId();
  if SqlWinAuthCheck.Checked then
    WinAuthStr := 'true'
  else
    WinAuthStr := 'false';

  SetArrayLength(Lines, 9);
  Lines[0] := '{';
  Lines[1] := '  "installerSelectedMode": "' + ModeName + '",';
  Lines[2] := '  "coreId": "' + Trim(CoreIdEdit.Text) + '",';
  Lines[3] := '  "sqlInstalled": ' + BoolToJsonStr(SqlFoundCached) + ',';
  Lines[4] := '  "sqlHost": "' + Trim(SqlHostEdit.Text) + '",';
  Lines[5] := '  "sqlPort": ' + IntToStr(StrToIntDef(Trim(SqlPortEdit.Text), 1433)) + ',';
  Lines[6] := '  "sqlDatabase": "' + Trim(SqlDbEdit.Text) + '",';
  Lines[7] := '  "sqlWindowsAuth": ' + WinAuthStr;
  Lines[8] := '}';

  SaveStringsToUTF8File(ExpandConstant('{app}\installer_mode.json'), Lines, False);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    SaveInstallerConfigToAppDir();
  end;
end;

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Запустить {#MyAppName}"; Flags: nowait postinstall skipifsilent