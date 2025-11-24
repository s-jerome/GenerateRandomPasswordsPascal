program GenerateRandomPasswordsCLI;

uses
  Classes, Crt,
  {$IFDEF MSWINDOWS}
  //.. If an error occurred during the copy of the password in the clipboard,
  //.. it's encoded in CP850 and must be converted to UTF8.
  LConvEncoding,
  {$ENDIF}
  Pipes, Process, RegExpr, SysUtils,
  RandomPasswordGenerator, PasswordConfiguration, PasswordUtils;

const
  { The default text color in the console/cmd. }
  DEFAULT_TEXT_COLOR = $07;
  { The text color used to display the commands. }
  COMMAND_TEXT_COLOR = Crt.Cyan;
  CONFIG_FILE_NAME = 'config.txt';

var
  GeneratedPassword: String;
  UserInput: String;
  PasswordConfig: TPasswordConfiguration;
  { A RegExp used for the Number of Letters/Digits/SpecialChars }
  Reg: TRegExpr;
  PasswordLength: UInt16;

procedure WriteError(AError: String; ATextColor: Byte = Crt.Red);
begin
  TextColor(ATextColor);
  WriteLn(AError);
  TextColor(DEFAULT_TEXT_COLOR);
end;

{ Display a message when the Number of Letters/Digits/SpecialChars is changed. }
procedure DisplayCustomNumberMessage(ANumber: Byte; AConfigNameSingular, AConfigNamePlural: String);
begin
  if ANumber = 0 then
    WriteLn('The password will contain no ' + AConfigNameSingular)
  else if ANumber = 1 then
    WriteLn('The password will contain ', ANumber, ' ' + AConfigNameSingular)
  else
    WriteLn('The password will contain ', ANumber, ' ' + AConfigNamePlural);

  if PasswordConfig.UseCustomLength = False then
    WriteError('Warning: the Use of the Custom Length (ucl) is disabled.', Crt.Yellow);
end;

procedure SetSpecialChars(ASpecialChars: String);
var
  LengthSpecialChars: Int64;
begin
  PasswordConfig.SpecialChars := CleanSpecialChars(ASpecialChars.ToCharArray());
  LengthSpecialChars := Length(PasswordConfig.SpecialChars);
  if LengthSpecialChars = 0 then
  begin
    if PasswordConfig.NumberOfSpecialChars = 0 then
      WriteLn('The password will contain no special char.')
    else
      WriteError(String.Format('Warning: no special char defined although the password is supposed to contain %d', [PasswordConfig.NumberOfSpecialChars]), Crt.Yellow);
  end
  else
  begin
    if PasswordConfig.NumberOfSpecialChars = 0 then
      WriteLn('The password will contain no special char.')
    else
      WriteLn(String.Format('%d special chars will be used among these %d chars: %s', [PasswordConfig.NumberOfSpecialChars, LengthSpecialChars, String.Create(PasswordConfig.SpecialChars)]));
  end;
end;

procedure SetAvoidConfusingLetters(AValue: String);
begin
  AValue := LowerCase(AValue);
  if (AValue = 'n') or (AValue = 'f') then
  begin
    PasswordConfig.AvoidConfusingLetters := False;
    WriteLn('All the letters will be used.');
  end
  else if (AValue = 'y') or (AValue = 't') then
  begin
    PasswordConfig.AvoidConfusingLetters := True;
    WriteLn('The confusing letters will be avoided.');
  end
  else WriteError('Wrong value. "y" or "t" to avoid the confusing letters / "n" or "f" to use all letters.');
end;

procedure SetStartByALetter(AValue: String);
begin
  AValue := LowerCase(AValue);
  if (AValue = 'n') or (AValue = 'f') then
  begin
    PasswordConfig.StartByALetter := False;
    WriteLn('The password will not necessarily start by a letter.');
  end
  else if (AValue = 'y') or (AValue = 't') then
  begin
    PasswordConfig.StartByALetter := True;
    WriteLn('The password will start by a letter (if the password is supposed to contain at least 1 letter).');
  end
  else WriteError('Wrong value. "y" or "t" so that the password starts by a letter / "n" or "f" otherwise.');
end;

procedure SetUseCustomLength(AValue: String);
begin
  AValue := LowerCase(AValue);
  if (AValue = 'n') or (AValue = 'f') then
  begin
    PasswordConfig.UseCustomLength := False;
    WriteLn('The password will be composed by a random number of Letters/Digits/SpecialChars.');
  end
  else if (AValue = 'y') or (AValue = 't') then
  begin
    PasswordConfig.UseCustomLength := True;
    WriteLn('The password will be composed by the specified numbers of Letters/Digits/SpecialChars.');
  end
  else WriteError('Wrong value.' + LineEnding +
    '"y" or "t" for the password to be composed by the specified numbers of Letters/Digits/SpecialChars' + LineEnding +
    '"n" or "f" for the password to be composed by a random number of Letters/Digits/SpecialChars.');
end;

procedure DisplayConfig(AConfig: TPasswordConfiguration; ACurrentTextColor: Byte);
begin
  if AConfig.UseCustomLength then
    TextColor(Crt.DarkGray);
  WriteLn('  Password length: ' + IntToStr(AConfig.PasswordLength));
  if AConfig.UseCustomLength then
    TextColor(ACurrentTextColor);
  if AConfig.UseCustomLength = False then
    TextColor(Crt.DarkGray);
  WriteLn('  Use custom length: ' + BoolToStr(AConfig.UseCustomLength, True));
  WriteLn('    Number of letters: ' + IntToStr(AConfig.NumberOfLetters));
  WriteLn('    Number of digits: ' + IntToStr(AConfig.NumberOfDigits));
  WriteLn('    Number of special chars: ' + IntToStr(AConfig.NumberOfSpecialChars));
  if AConfig.UseCustomLength = False then
    TextColor(ACurrentTextColor);
  WriteLn('  Special chars: ' + String.Create(AConfig.SpecialChars));
  WriteLn('  Avoid confusing letters: ' + BoolToStr(AConfig.AvoidConfusingLetters, True));
  WriteLn('  Start by a letter: ' + BoolToStr(AConfig.StartByALetter, True));
end;

procedure DisplayConfig();
begin
  TextColor(Crt.LightBlue);
  WriteLn('Password configuration:');
  DisplayConfig(PasswordConfig, Crt.LightBlue);
  TextColor(DEFAULT_TEXT_COLOR);
end;

procedure RestoreDefaultConfig();
var
  DefaultConfig: TPasswordConfiguration;
  Answer: String;
begin
  DefaultConfig := GetDefaultConfig();
  TextColor(Crt.LightBlue);
  WriteLn('Default configuration:');
  DisplayConfig(DefaultConfig, Crt.LightBlue);
  TextColor(DEFAULT_TEXT_COLOR);
  while True do
  begin
    Write('Are you sure you want to restore the default config ? (y/n) ');
    ReadLn(Answer);
    Answer := LowerCase(Answer);
    if Answer = 'y' then
    begin
      PasswordConfig := DefaultConfig;
      WriteLn('The default configuration IS restored.');
      Break;
    end
    else if Answer = 'n' then
    begin
      WriteLn('The default configuration is NOT restored.');
      Break;
    end;
  end;
end;

function GetConsoleTextEncoding_(): String;
var
  ConsoleTextEncoding: String;
begin
  ConsoleTextEncoding := GetConsoleTextEncoding(); //.. cp850
  Result := ConsoleTextEncoding;

  //.. Note:
  //.. - the function GetDefaultTextEncoding() should return 'cp1252'
  //.. - this function should return 850 :
  //.. function GetConsoleCP: Cardinal; external 'kernel32' name 'GetConsoleOutputCP';
end;

procedure CopyPasswordToClipboard();
const
  BUF_SIZE = 2048;
var
  Buffer: Array[1..BUF_SIZE] of Byte;
  BytesRead, ExitStatus: LongInt;
  ConsoleTextEncoding, StderrContent: String;
  StderrStream : TMemoryStream;
  ProcessForClipboard: TProcess;

  //.. Based on the procedure ReadInputStream of a TProcess.
  //.. But I use a TMemoryStream instead of writing directly in a String.
  procedure ReadStream(const AStreamToRead: TInputPipeStream; const AMemoryStream: TMemoryStream);
  begin
    while AStreamToRead.NumBytesAvailable > 0 do
      begin
        BytesRead := AStreamToRead.Read(Buffer, BUF_SIZE);
        if BytesRead > 0 then
          AMemoryStream.Write(Buffer, BytesRead)
      end;
  end;
begin
  if GeneratedPassword = '' then
  begin
    WriteError('No password has been generated.');
    Exit;
  end;

  ProcessForClipboard := TProcess.Create(nil);
  ProcessForClipboard.Options := [poUsePipes];
  //.. Note: to get the TargetOS, store this in a variable : {$I %FPCTargetOS%}
  {$IFDEF MSWINDOWS}
  ProcessForClipboard.Executable := 'cmd.exe';
  ProcessForClipboard.Parameters.Add('/C');
  ProcessForClipboard.Parameters.Add('echo|set /p="' + GeneratedPassword + '"|clip');
  {$ELSE}
  {$IFDEF DARWIN}
  ProcessForClipboard.Executable := '/bin/bash';
  ProcessForClipboard.Parameters.Add('-c');
  ProcessForClipboard.Parameters.Add('printf "%s" "' + GeneratedPassword + '" | pbcopy');
  {$ELSE}
  {$IFDEF UNIX}
  //.. xclip is designed to run on any system with an X11 implementation.
  ProcessForClipboard.Executable := '/bin/bash';
  ProcessForClipboard.Parameters.Add('-c');
  ProcessForClipboard.Parameters.Add('print "%s" "' + GeneratedPassword + '" | xclip -selection clipboard');
  {$ELSE}
  {$FATAL Only Windows, MacOS and OS based on UNIX are supported.}
  {$ENDIF}
  {$ENDIF}
  {$ENDIF}

  StderrStream := TMemoryStream.Create();
  StderrContent := '';
  BytesRead := 0;
  try
    //.. I don't use the function RunCommandLoop because if an exception occurs, it is not thrown,
    //.. it is sent in OnRunCommandEvent, and I don't want to handle the process this way.
    ProcessForClipboard.Execute();

    //.. I read the Stderr the way the function RunCommandLoop does.
    while ProcessForClipboard.Running do
    begin
      if Assigned(ProcessForClipboard.Stderr) then
        ReadStream(ProcessForClipboard.Stderr, StderrStream);
    end;
    if Assigned(ProcessForClipboard.Stderr) then
      ReadStream(ProcessForClipboard.Stderr, StderrStream);

    if StderrStream.Size > 0 then
    begin
      StderrStream.Seek(0, soBeginning);
      SetLength(StderrContent, StderrStream.Size);
      StderrStream.ReadBuffer(Pointer(StderrContent)^, StderrStream.Size);
      {$IFDEF MSWINDOWS}
      ConsoleTextEncoding := GetConsoleTextEncoding_(); //.. cp850
      StderrContent := ConvertEncoding(StderrContent, ConsoleTextEncoding, EncodingUTF8).Trim();
      {$ELSE}
      //.. The default text encoding should be UTF8, so this line may not be necessary.
      StderrContent := ConvertEncoding(StderrContent, GetDefaultTextEncoding(), EncodingUTF8).Trim();
      if StderrContent.Contains('xclip: command not found') then
        StderrContent := 'You need to install xclip';
      {$ENDIF}
      raise Exception.Create(StderrContent);
    end;

    ExitStatus := ProcessForClipboard.ExitStatus;
    if ExitStatus <> 0 then
      raise Exception.Create('ExitStatus: ' + IntToStr(ExitStatus));

    WriteLn('The password is copied.');
  except
    on Ex: Exception do
      WriteError(Ex.Message);
  end;

  FreeAndNil(ProcessForClipboard);
  FreeAndNil(StderrStream);
end;

begin
  //.. By default, the value should be 30,
  //.. meaning that we can't see and scroll up above more than 30 lines in the console.
  Crt.WindMaxY := LongWord.MaxValue;

  Reg := TRegExpr.Create('(pl|nl|nd|nsc)=(\d+)');
  PasswordConfig := ReadConfig(CONFIG_FILE_NAME);

  WriteLn('####################################################################################################');
  WriteLn('###############################      Random Passwords Generator      ###############################');
  WriteLn('####################################################################################################');
  WriteLn('');
  DisplayConfig();
  WriteLn('');
  WriteLn('Commands:');
  TextColor(COMMAND_TEXT_COLOR);
  WriteLn('  g           Generate a random password.');
  WriteLn('  c           Copy the generated password to clipboard' + LineEnding);
  WriteLn('  pl          specify the Password Length' + LineEnding);
  WriteLn('  ucl=y/n     Use Custom Length.');
  WriteLn('              Determine if the password will be composed by the specified');
  WriteLn('              numbers of Letters/Digits/SpecialChars.');
  WriteLn('  nl=x        specify a Number of Letters.');
  WriteLn('  nd=x        specify a Number of Digits.');
  WriteLn('  nsc=x       specify a Number of Special Chars.');
  WriteLn('  sc=xyz      specify the Special Chars to use.');
  WriteLn('              Write the chars without separator.');
  WriteLn('              Duplicate chars and white spaces will be ignored.');
  WriteLn('              Example: sc=$-_' + LineEnding);
  WriteLn('  acl=y/n     Avoid Confusing Letters.');
  WriteLn('              These are the letters that might be confused with digits or other letters.');
  WriteLn('              "y" or "t" to avoid them / "n" or "f" to use all letters.' + LineEnding);
  WriteLn('  sbal=y/n    Start By A Letter.');
  WriteLn('              "y" or "t" for the password to start by a letter (if it supposed to contain at least 1 letter)');
  WriteLn('              "n" or "f" otherwise.');
  WriteLn('  dcl         Display the Confusing Letters.' + LineEnding);
  WriteLn('  dc          Display the Configuration.' + LineEnding);
  WriteLn('  rdc         Restore the Default Configuration.' + LineEnding);
  WriteLn('  q           Quit.');
  TextColor(DEFAULT_TEXT_COLOR);
  WriteLn('');
  while True do
  begin
    Write('Command: ');
    TextColor(COMMAND_TEXT_COLOR);
    //.. TODO: handle up/down arrows (maybe by using functions like ReadConsoleInputA() ?)
    ReadLn(UserInput);
    TextColor(DEFAULT_TEXT_COLOR);
    if UserInput = 'g' then //.. Generate
    begin
      try
        GeneratedPassword := GeneratePassword(PasswordConfig);
        TextColor(Crt.Green);
        WriteLn(GeneratedPassword);
        TextColor(DEFAULT_TEXT_COLOR);
      except
        on Ex: Exception do
          WriteError(Ex.Message);
      end;
    end
    else if UserInput = 'c' then //.. Copy to clipboard
      CopyPasswordToClipboard()
    else if UserInput = 'dcl' then //.. Display the Confusing Letters
      WriteLn(CONFUSING_LETTERS_EXPLANATION)
    else if UserInput.StartsWith('sc=') then //.. Special Chars
      SetSpecialChars(UserInput.Substring(3))
    else if UserInput.StartsWith('acl=') then //.. Avoid Confusing Letters
      SetAvoidConfusingLetters(UserInput.Substring(4))
    else if UserInput.StartsWith('sbal=') then //.. Start By A Letter
      SetStartByALetter(UserInput.Substring(5))
    else if UserInput = 'dc' then //.. Display the Config
      DisplayConfig()
    else if UserInput = 'rdc' then //.. Restore the Default Configuration
      RestoreDefaultConfig()
    else if UserInput = 'q' then //.. Quit.
      Break
    else if UserInput.StartsWith('ucl=') then //.. Use Custom Length
      SetUseCustomLength(UserInput.Substring(4))
    else if Reg.Exec(UserInput) then
    begin
      case Reg.Match[1] of
        'pl': //.. Password Length
          begin
            try
              PasswordLength := ConvertStrToUInt16(Reg.Match[2]);
              if PasswordLength > 0 then
              begin
                PasswordConfig.PasswordLength := PasswordLength;
                if PasswordLength > 1 then
                  WriteLn(String.Format('The password will be %d characters long.', [PasswordLength]))
                else
                  WriteLn('The password will be 1 character long.');
              end
              else
                WriteError('The password can''t be 0 character long !');
            except
              on Ex: Exception do
                WriteError(Ex.Message);
            end;
          end;
        'nl': //.. Number of Letters
          begin
            try
              PasswordConfig.NumberOfLetters := ConvertStrToByte(Reg.Match[2]);
              DisplayCustomNumberMessage(PasswordConfig.NumberOfLetters, 'letter', 'letters');
            except
              on Ex: Exception do
                WriteError(Ex.Message);
            end;
          end;
        'nd': //.. Number of Digits
          begin
            try
              PasswordConfig.NumberOfDigits := ConvertStrToByte(Reg.Match[2]);
              DisplayCustomNumberMessage(PasswordConfig.NumberOfDigits, 'digit', 'digits');
            except
              on Ex: Exception do
                WriteError(Ex.Message);
            end;
          end;
        'nsc': //.. Number of SpecialChars
          begin
            try
              PasswordConfig.NumberOfSpecialChars := ConvertStrToByte(Reg.Match[2]);
              DisplayCustomNumberMessage(PasswordConfig.NumberOfSpecialChars, 'special char', 'special chars');
            except
              on Ex: Exception do
                WriteError(Ex.Message);
            end;
        end;
      end;
    end
    else if (GeneratedPassword <> '') and (UserInput = GeneratedPassword) then
    begin
      WriteLn('Yes, this is the generated password');
    end
    else
    begin
      WriteError('Unknown command');
    end
  end;

  SaveConfig(CONFIG_FILE_NAME,
    PasswordConfig.PasswordLength, PasswordConfig.UseCustomLength,
    PasswordConfig.NumberOfLetters, PasswordConfig.NumberOfDigits,
    PasswordConfig.NumberOfSpecialChars, PasswordConfig.SpecialChars,
    PasswordConfig.AvoidConfusingLetters, PasswordConfig.StartByALetter);

  //.. To free the heap.
  FreeAndNil(Reg);

  {$IFDEF DEBUG}
  WriteLn('Bye.');
  ReadLn();
  {$ENDIF}
end.

