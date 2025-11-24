unit PasswordConfiguration;

{$mode objfpc}{$H+}

interface

uses
  SysUtils,
  PasswordUtils;

type
  TPasswordConfiguration = record
    PasswordLength: UInt16;
    { Determine if the password is composed by the specified numbers of Letters/Digits/SpecialChars. }
    UseCustomLength: Boolean;
    NumberOfLetters: Byte;
    NumberOfDigits: Byte;
    NumberOfSpecialChars: Byte;
    SpecialChars: Array of Char;
    { Determine if the letters that might be confused with digits or other letters are avoided. }
    AvoidConfusingLetters: Boolean;
    { Determine if the password must start by a letter. }
    StartByALetter: Boolean;
  end;
  PPasswordConfiguration = ^TPasswordConfiguration;

{ !!! An exception is raised if a value is invalid. }
function CreatePasswordConfiguration(APasswordLength: String; AUseCustomLength: Boolean;
  ANumberOfLetters, ANumberOfDigits, ANumberOfSpecialChars, ASpecialChars: String;
  AAvoidConfusingLetters, AStartByALetter: Boolean): TPasswordConfiguration;
function GetDefaultConfig(): TPasswordConfiguration;
function ReadConfig(const AFilePath: String): TPasswordConfiguration;
procedure SaveConfig(const AFilePath: String;
  APasswordLength: UInt16; AUserCustomLength: Boolean;
  ANumberOfLetters, ANumberOfDigits, ANumberOfSpecialChars: Byte;
  ASpecialChars: Array of Char; AAvoidConfusingLetters, AStartByALetter: Boolean);
{ Save the given config. If a value is invalid, the corresponding default value is saved instead. }
procedure SaveConfig(const AFilePath: String;
  APasswordLength: String; AUseCustomLength: Boolean;
  ANumberOfLetters, ANumberOfDigits, ANumberOfSpecialChars, ASpecialChars: String;
  AAvoidConfusingLetters, AStartByALetter: Boolean);

implementation

const
  DEFAULT_PASSWORD_LENGTH = 14;
  DEFAULT_USE_CUSTOM_LENGTH = True;
  DEFAULT_NUMBER_OF_LETTERS = 8;
  DEFAULT_NUMBER_OF_DIGITS = 4;
  DEFAULT_NUMBER_OF_SPECIAL_CHARS = 2;
  DEFAULT_SPECIAL_CHARS: Array[0..9] of Char = ('$', '-', '_', '/', '<', '>', '!', '?', '#', '^');
  DEFAULT_AVOID_CONFUSING_LETTERS = True;
  DEFAULT_START_BY_A_LETTER = True;

{ !!! Raise an exception if a value is invalid. }
function CreatePasswordConfiguration(APasswordLength: String; AUseCustomLength: Boolean;
  ANumberOfLetters, ANumberOfDigits, ANumberOfSpecialChars,
  ASpecialChars: String; AAvoidConfusingLetters, AStartByALetter: Boolean): TPasswordConfiguration;
begin
  try
    Result.PasswordLength := ConvertStrToUInt16(APasswordLength);
  except
    on Ex: Exception do
      raise Exception.Create('The password length is invalid.' + LineEnding + Ex.Message);
  end;
  try
    Result.NumberOfLetters := ConvertStrToByte(ANumberOfLetters);
  except
    on Ex: Exception do
      raise Exception.Create('The number of letters is invalid.' + LineEnding + Ex.Message);
  end;
  try
    Result.NumberOfDigits := ConvertStrToByte(ANumberOfDigits);
  except
    on Ex: Exception do
      raise Exception.Create('The number of digits is invalid.' + LineEnding + Ex.Message);
  end;
  try
    Result.NumberOfSpecialChars := ConvertStrToByte(ANumberOfSpecialChars);
  except
    on Ex: Exception do
      raise Exception.Create('The number of special characters is invalid.' + LineEnding + Ex.Message);
  end;

  Result.UseCustomLength := AUseCustomLength;
  Result.SpecialChars := CleanSpecialChars(ASpecialChars.ToCharArray());
  Result.AvoidConfusingLetters := AAvoidConfusingLetters;
  Result.StartByALetter := AStartByALetter;
end;

function GetDefaultConfig(): TPasswordConfiguration;
begin
  Result.PasswordLength := DEFAULT_PASSWORD_LENGTH;
  Result.UseCustomLength := DEFAULT_USE_CUSTOM_LENGTH;
  Result.NumberOfLetters := DEFAULT_NUMBER_OF_LETTERS;
  Result.NumberOfDigits := DEFAULT_NUMBER_OF_DIGITS;
  Result.NumberOfSpecialChars := DEFAULT_NUMBER_OF_SPECIAL_CHARS;
  Result.SpecialChars := DEFAULT_SPECIAL_CHARS;
  Result.AvoidConfusingLetters := DEFAULT_AVOID_CONFUSING_LETTERS;
  Result.StartByALetter := DEFAULT_START_BY_A_LETTER;
end;

function ReadConfig(const AFilePath: String): TPasswordConfiguration;
var
  SpecialChars: Array of Char;
  Line: String;
  FileHandle: TextFile;
begin
  if FileExists(AFilePath, True) = False then
    Exit;
  AssignFile(FileHandle, AFilePath);

  Result := GetDefaultConfig();

  try
    //.. Open file for reading.
    Reset(FileHandle);

    while not EOF(FileHandle) do
    begin
      ReadLn(FileHandle, Line);
      if Line = '' then
        Continue;

      if Line.StartsWith('PasswordLength=') then
      begin
        try
          Result.PasswordLength := ConvertStrToByte(Line.Substring(15));
        finally
        end;
      end
      else if Line.StartsWith('UseCustomLength=') then
      begin
        try
          Result.UseCustomLength := StrToBool(Line.Substring(16));
        except
        end;
      end
      else if Line.StartsWith('NumberOfLetters=') then
      begin
        try
          Result.NumberOfLetters := ConvertStrToByte(Line.Substring(16));
        finally
        end;
      end
      else if Line.StartsWith('NumberOfDigits=') then
      begin
        try
          Result.NumberOfDigits := ConvertStrToByte(Line.Substring(15));
        except
        end;
      end
      else if Line.StartsWith('NumberOfSpecialChars=') then
      begin
        try
          Result.NumberOfSpecialChars := ConvertStrToByte(Line.Substring(21));
        except
        end;
      end
      else if Line.StartsWith('SpecialChars=') then
      begin
        try
          SpecialChars := CleanSpecialChars(Line.Substring(13).ToCharArray());
          if Length(SpecialChars) > 0 then
            Result.SpecialChars := SpecialChars;
        except
        end;
      end
      else if Line.StartsWith('AvoidConfusingLetters=') then
      begin
        try
          Result.AvoidConfusingLetters := StrToBool(Line.Substring(22));
        except
        end;
      end
      else if Line.StartsWith('StartByALetter=') then
      begin
        try
          Result.StartByALetter := StrToBool(Line.Substring(15));
        except
        end;
      end;
    end;
  finally
    try
      CloseFile(FileHandle);
    finally
    end;
  end;
end;

procedure SaveConfig(const AFilePath: String;
  APasswordLength: UInt16; AUserCustomLength: Boolean;
  ANumberOfLetters, ANumberOfDigits, ANumberOfSpecialChars: Byte;
  ASpecialChars: Array of Char; AAvoidConfusingLetters, AStartByALetter: Boolean);
var
  FileHandle: TextFile;
begin
  AssignFile(FileHandle, AFilePath);

  try
    //.. Open file for writing.
    Rewrite(FileHandle);

    WriteLn(FileHandle, 'PasswordLength=' + IntToStr(APasswordLength));
    WriteLn(FileHandle, 'UseCustomLength=' + BoolToStr(AUserCustomLength, True));
    WriteLn(FileHandle, 'NumberOfLetters=' + IntToStr(ANumberOfLetters));
    WriteLn(FileHandle, 'NumberOfDigits=' + IntToStr(ANumberOfDigits));
    WriteLn(FileHandle, 'NumberOfSpecialChars=' + IntToStr(ANumberOfSpecialChars));
    WriteLn(FileHandle, 'SpecialChars=' + String.Create(ASpecialChars));
    WriteLn(FileHandle, 'AvoidConfusingLetters=' + BoolToStr(AAvoidConfusingLetters, True));
    Write(FileHandle, 'StartByALetter=' + BoolToStr(AStartByALetter, True));
  finally
    try
      CloseFile(FileHandle);
    finally
    end;
  end;
end;

{ Save the given config. If a value is invalid, the corresponding default value is saved instead. }
procedure SaveConfig(const AFilePath: String;
  APasswordLength: String; AUseCustomLength: Boolean;
  ANumberOfLetters, ANumberOfDigits, ANumberOfSpecialChars, ASpecialChars: String;
  AAvoidConfusingLetters, AStartByALetter: Boolean);
var
  SpecialChars: Array of Char;
  NumberOfLetters, NumberOfDigits, NumberOfSpecialChars: Byte;
  PasswordLength: UInt16;
begin
  //.. Check the config to save. If there are invalid values, the default ones are used.
  TryConvertStrToUInt16(APasswordLength, PasswordLength, DEFAULT_PASSWORD_LENGTH);
  TryConvertStrToByte(ANumberOfLetters, NumberOfLetters, DEFAULT_NUMBER_OF_LETTERS);
  TryConvertStrToByte(ANumberOfDigits, NumberOfDigits, DEFAULT_NUMBER_OF_DIGITS);
  TryConvertStrToByte(ANumberOfSpecialChars, NumberOfSpecialChars, DEFAULT_NUMBER_OF_SPECIAL_CHARS);
  SpecialChars := CleanSpecialChars(ASpecialChars.ToCharArray());
  if Length(SpecialChars) = 0 then
    SpecialChars := DEFAULT_SPECIAL_CHARS;

  SaveConfig(AFilePath, PasswordLength, AUseCustomLength,
    NumberOfLetters, NumberOfDigits, NumberOfSpecialChars,
    SpecialChars, AAvoidConfusingLetters, AStartByALetter);
end;

end.

