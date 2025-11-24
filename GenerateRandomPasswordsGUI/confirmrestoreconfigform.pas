unit ConfirmRestoreConfigForm;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, ExtCtrls, Forms, StdCtrls, SysUtils,
  PasswordConfiguration;

type

  { TForm2 }

  TForm2 = class(TForm)
    TextPanel: TPanel;
    DefaultConfigLabel: TLabel;
    ConfirmPanel: TPanel;
    ConfirmLabel: TLabel;
    YesButton: TButton;
    NoButton: TButton;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormShow(Sender: TObject);
    function Open(): PPasswordConfiguration;
    procedure NoButtonClick(Sender: TObject);
    procedure YesButtonClick(Sender: TObject);
  private

  public

  end;

var
  Form2: TForm2;

implementation

var
  ConfigToReturn: PPasswordConfiguration;
  DefaultConfiguration: TPasswordConfiguration;

{$R *.lfm}

{ TForm2 }

procedure TForm2.FormShow(Sender: TObject);
var
  PanelHeight: Int32;
begin
  DefaultConfiguration := GetDefaultConfig();
  DefaultConfigLabel.Caption := 'Default configuration:' + LineEnding +
    LineEnding +
    '  Password length: ' + IntToStr(DefaultConfiguration.PasswordLength) + LineEnding +
    '  Use custom length: ' + BoolToStr(DefaultConfiguration.UseCustomLength, True) + LineEnding +
    '      Number of letters: ' + IntToStr(DefaultConfiguration.NumberOfLetters) + LineEnding +
    '      Number of digits: ' + IntToStr(DefaultConfiguration.NumberOfDigits) + LineEnding +
    '      Number of special chars: ' + IntToStr(DefaultConfiguration.NumberOfSpecialChars) + LineEnding +
    '  Special chars: ' + String.Create(DefaultConfiguration.SpecialChars) + LineEnding +
    '  Avoid confusing letters: ' + BoolToStr(DefaultConfiguration.AvoidConfusingLetters, True) + LineEnding +
    '  Start by a letter: ' + BoolToStr(DefaultConfiguration.StartByALetter, True);

  //.. In order to change the size of the form depending on the size of the label
  //.. the OnShow event must be used instead of OnCreate.
  //.. Because in OnCreate, the size of the label is not updated after setting its caption.
  PanelHeight := DefaultConfigLabel.Height + 50;
  Height := PanelHeight + ConfirmPanel.Height;
  TextPanel.Height := PanelHeight;
  Width := DefaultConfigLabel.Width + 100;
  TextPanel.Width := Width;

  Position := poScreenCenter;
end;

procedure TForm2.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  //.. 27 is for the Escape key.
  if Key = 27 then NoButton.Click();
end;

function TForm2.Open(): PPasswordConfiguration;
begin
  ShowModal();
  Result := ConfigToReturn;
end;

procedure TForm2.NoButtonClick(Sender: TObject);
begin
  ConfigToReturn := nil;
  Close();
end;

procedure TForm2.YesButtonClick(Sender: TObject);
begin
  ConfigToReturn := @DefaultConfiguration;
  Close();
end;

end.

