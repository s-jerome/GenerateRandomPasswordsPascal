unit MainForm;

{$mode objfpc}{$H+}

{ Generate an error during compilation if, for example,
I want to access the 4th index of an array of size 2,
or if I set a value of 300 to a byte. }
{$R+}

interface

uses
  Classes, Clipbrd, Controls, Dialogs, Forms, StdCtrls, ExtCtrls,
  Buttons, SysUtils, ConfirmRestoreConfigForm, RandomPasswordGenerator,
  PasswordConfiguration, PasswordUtils;

type

  { TForm1 }

  TForm1 = class(TForm)
    RestoreConfigPanel: TPanel;
    RestoreConfigButton: TButton;
    PasswordLengthPanel: TPanel;
    UseFixedLengthRadioButton: TRadioButton;
    PasswordLengthEdit: TEdit;
    UseCustomLengthRadioButton: TRadioButton;
    NumberOfLettersLabel: TLabel;
    NumberOfLettersEdit: TEdit;
    NumberOfDigitsLabel: TLabel;
    NumberOfDigitsEdit: TEdit;
    NumberOfSpecialCharsLabel: TLabel;
    NumberOfSpecialCharsEdit: TEdit;
    Panel1: TPanel;
    SpecialCharsLabel: TLabel;
    SpecialCharsEdit: TEdit;
    AvoidConfusingLettersCheckBox: TCheckBox;
    StartByALetterCheckBox: TCheckBox;
    GenerateAndCopyPanel: TPanel;
    GeneratePasswordButton: TButton;
    GeneratedPasswordEdit: TEdit;
    CopyToClipboardButton: TButton;
    procedure CopyToClipboardButtonClick(Sender: TObject);
    procedure DisplayConfig(AConfig: TPasswordConfiguration);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure GeneratedPasswordEditChange(Sender: TObject);
    procedure GeneratePasswordButtonClick(Sender: TObject);
    procedure ResetCopyButtonText();
    procedure RestoreConfigButtonClick(Sender: TObject);
    procedure UseFixedLengthRadioButtonChange(Sender: TObject);
  private

  public

  end;

var
  Form1: TForm1;
  Clipboard: TClipboard;
  CopyButtonText: String;

implementation

{$R *.lfm}

{ TForm1 }

procedure TForm1.FormCreate(Sender: TObject);
var
  PasswordConfig: TPasswordConfiguration;
begin
  CopyButtonText := CopyToClipboardButton.Caption;

  //.. Read the saved config.
  PasswordConfig := ReadConfig('config.txt');
  DisplayConfig(PasswordConfig);

  //.. Need to set the same font for the hints, otherwise the text is too small.
  Screen.HintFont := Font;
  AvoidConfusingLettersCheckBox.Hint := CONFUSING_LETTERS_EXPLANATION;
  AvoidConfusingLettersCheckBox.ShowHint := True;
  SpecialCharsLabel.Hint := 'Write the chars without separator.' + LineEnding +
    'Duplicate chars and white spaces will be ignored.';
  SpecialCharsLabel.ShowHint := True;

  Clipboard := TClipboard.Create();
end;

procedure TForm1.DisplayConfig(AConfig: TPasswordConfiguration);
begin
  UseFixedLengthRadioButton.OnChange := nil;
  if AConfig.UseCustomLength then
     UseCustomLengthRadioButton.Checked := True
  else
    UseFixedLengthRadioButton.Checked := True;
  UseFixedLengthRadioButton.OnChange := @UseFixedLengthRadioButtonChange;
  UseFixedLengthRadioButtonChange(nil);

  PasswordLengthEdit.Text := IntToStr(AConfig.PasswordLength);
  NumberOfLettersEdit.Text := IntToStr(AConfig.NumberOfLetters);
  NumberOfDigitsEdit.Text := IntToStr(AConfig.NumberOfDigits);
  NumberOfSpecialCharsEdit.Text := IntToStr(AConfig.NumberOfSpecialChars);
  SpecialCharsEdit.Text := String.Create(AConfig.SpecialChars);
  AvoidConfusingLettersCheckBox.Checked := AConfig.AvoidConfusingLetters;
  StartByALetterCheckBox.Checked := AConfig.StartByALetter;
end;

procedure TForm1.RestoreConfigButtonClick(Sender: TObject);
var
  DefaultConfig: PPasswordConfiguration;
begin
  Form2 := TForm2.Create(nil);
  DefaultConfig := Form2.Open();
  if DefaultConfig <> nil then
    DisplayConfig(DefaultConfig^);

  //.. Free the heap.
  FreeAndNil(Form2);
end;

procedure TForm1.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = 27 then
    Close();
end;

procedure TForm1.UseFixedLengthRadioButtonChange(Sender: TObject);
var
  I: Byte;
  Child: TControl;
begin
  //.. Enable or disable controls whether which RadioButton is checked.
  for I := 0 to PasswordLengthPanel.ControlCount - 1 do
  begin
    Child := PasswordLengthPanel.Controls[I];
    if Child.ClassType() = TRadioButton then
       Continue;
    if Child = PasswordLengthEdit then
       Child.Enabled := UseFixedLengthRadioButton.Checked
    else
      Child.Enabled := UseFixedLengthRadioButton.Checked = False;
  end;
end;

procedure TForm1.GeneratePasswordButtonClick(Sender: TObject);
var
  SpecialChars: Array of Char;
  NumberOfLetters, NumberOfDigits, NumberOfSpecialChars: Byte;
  GeneratedPassword: String;
  PasswordLength: UInt16;
begin
  SpecialChars := String(SpecialCharsEdit.Text).ToCharArray();

  if UseFixedLengthRadioButton.Checked then
  begin
    try
      PasswordLength := ConvertStrToUInt16(PasswordLengthEdit.Text);
    except
      on Ex: Exception do
      begin
        ShowMessage('The password length is invalid:' + LineEnding + Ex.Message);
        Exit;
      end;
    end;

    try
      GeneratedPassword := GeneratePassword(PasswordLength,
        SpecialChars, AvoidConfusingLettersCheckBox.Checked, StartByALetterCheckBox.Checked);
    except
      on Ex: Exception do
      begin
        ShowMessage('Error to generate a password:' + LineEnding + Ex.Message);
        Exit;
      end;
    end;
  end
  else
  begin
    try
      NumberOfLetters := ConvertStrToByte(NumberOfLettersEdit.Text);
    except
      on Ex: Exception do
      begin
        ShowMessage('The number of letters is invalid:' + LineEnding + Ex.Message);
        Exit;
      end;
    end;
    try
      NumberOfDigits := ConvertStrToByte(NumberOfDigitsEdit.Text);
    except
      on Ex: Exception do
      begin
        ShowMessage('The number of digits is invalid:' + LineEnding + Ex.Message);
        Exit;
      end;
    end;
    try
      NumberOfSpecialChars := ConvertStrToByte(NumberOfSpecialCharsEdit.Text);
    except
      on Ex: Exception do
      begin
        ShowMessage('The number of special characters is invalid:' + LineEnding + Ex.Message);
        Exit;
      end;
    end;

    try
      GeneratedPassword := GeneratePassword(NumberOfLetters, NumberOfDigits, NumberOfSpecialChars,
        SpecialChars, AvoidConfusingLettersCheckBox.Checked, StartByALetterCheckBox.Checked);
    except
      on Ex: Exception do
      begin
        ShowMessage('Error to generate a password:' + LineEnding + Ex.Message);
        Exit;
      end;
    end;
  end;
  GeneratedPasswordEdit.Text := GeneratedPassword;
end;

procedure TForm1.ResetCopyButtonText();
begin
  if CopyToClipboardButton.Caption <> CopyButtonText then
    CopyToClipboardButton.Caption := CopyButtonText;
end;

procedure TForm1.GeneratedPasswordEditChange(Sender: TObject);
begin
  ResetCopyButtonText();
end;

procedure TForm1.CopyToClipboardButtonClick(Sender: TObject);
begin
  ResetCopyButtonText();
  if GeneratedPasswordEdit.Text = '' then
     Exit;
  Clipboard.AsText := GeneratedPasswordEdit.Text;
  //.. Unfortunately, it's not possible to change the color of a TButton on Windows.
  //.. Another control, like a TSpeedButton, or a custom made control, has to be used instead.
  CopyToClipboardButton.Caption := 'Copied!';
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  //.. Close the Clipboard to free the heap.
  FreeAndNil(Clipboard);

  SaveConfig('config.txt', PasswordLengthEdit.Text, UseCustomLengthRadioButton.Checked,
    NumberOfLettersEdit.Text, NumberOfDigitsEdit.Text, NumberOfSpecialCharsEdit.Text,
    SpecialCharsEdit.Text, AvoidConfusingLettersCheckBox.Checked, StartByALetterCheckBox.Checked);
end;

end.

