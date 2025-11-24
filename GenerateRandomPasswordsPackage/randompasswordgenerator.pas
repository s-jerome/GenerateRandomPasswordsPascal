unit RandomPasswordGenerator;

{$mode objfpc}{$H+}

interface

uses
  PasswordConfiguration;

const
  { The list of the letters not used to avoid any confusion. }
  CONFUSING_LETTERS_EXPLANATION = 'Here are the letters not used to avoid any confusion:' + LineEnding +
    '- No B (b uppercase) because it looks like the 8 digit' + LineEnding +
    '- No G (g uppercase) because it looks a bit like the 6 digit' + LineEnding +
    '- No I (i uppercase) and l (L lowercase) because they look like the same' + LineEnding +
    '- No O (o uppercase) because it looks like the 0 digit' + LineEnding +
    '- No S (s uppercase) because it looks like the 5 digit';

{ Generate a password composed by the given numbers of Letters/Digits/SpecialChars. }
function GeneratePassword(ANumberOfLetters, ANumberOfDigits, ANumberOfSpecialChars: Byte;
  ASpecialChars: Array of Char; AAvoidConfusingLetters, AStartByALetter: Boolean): String;
{ Generate a password with a random number of Letters/Digits/SpecialChars. }
function GeneratePassword(APasswordLength: UInt16;
  ASpecialChars: Array of Char; AAvoidConfusingLetters, AStartByALetter: Boolean): String;
{
Generate a password depending on the given configuration
(with a random or the given numbers of Letters/Digits/SpecialChars).
}
function GeneratePassword(APasswordConfig: TPasswordConfiguration): String;

implementation

uses
  SysUtils,
  PasswordUtils, RandomBytes;

const
  { All the letters of the alphabet, in lower case and upper case. }
  ALL_LETTERS: Array[0..51] of Char = ('a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm', 'n', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z',
                                       'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z');
  {
  The letters of the alphabet, in lower case and upper case, without some to avoid any confusion.
  See "CONFUSING_LETTERS_EXPLANATION" for more details.
  }
  LETTERS_WITHOUT_CONFUSION: Array[0..44] of Char = ('a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'j', 'k', 'm', 'n', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z',
                                                     'A', 'C', 'D', 'E', 'F', 'H', 'J', 'K', 'L', 'M', 'N', 'P', 'Q', 'R', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z');

  DIGITS: Array[0..9] of Char = ('0', '1', '2', '3', '4', '5', '6', '7', '8', '9');

{ Make sure all the given chars have the same probability of being randomly chosen to fill the given ADest string. }
procedure FillWithUniformChars(var APool: TRandomBytesPool; AChars: Array of Char;
  var ADest: String; AIndex: UInt16; ACount: UInt16);
var
  RandomByte: Byte;
  I, Index, Limit, NumberChars: UInt16;
begin
  NumberChars := Length(AChars);
  //.. Prevent the division by 0 !
  if NumberChars = 0 then
    Exit;

  //.. Calcul the max byte value, so that all the chars have the same probability of being chosen.
  //.. Example if there are 30 chars in the array :
  //.. 256/30=8.53 -- but the keyword 'div' returns the floor value, which is 8 -- then 8*30=240
  //.. So all the random bytes in the pool above 240 are skipped,
  //.. therefore, each char has 1 chance over 8 of being chosen.
  Limit := (256 div NumberChars) * NumberChars;
  for I := 0 to ACount - 1 do
  begin
    repeat
      RandomByte := APool.GetNextByte();
    until RandomByte < Limit;

    Index := RandomByte mod NumberChars;
    ADest[AIndex + I] := AChars[Index];
  end;
end;

function MakeSurePasswordStartsByALetter(var APassword: String; ALetters: Array of Char): Boolean;
  function IsCharALetter(AChar: Char): Boolean;
  var
    I: UInt16;
  begin
    for I := 0 to Length(ALetters) do
      if ALetters[I] = AChar then
        Exit(True);
    Exit(False);
  end;

var
  CharIsALetter: Boolean;
  C: Char;
  I: UInt16;
begin
  for I := 1 to Length(APassword) do
  begin
    C := APassword[I];
    CharIsALetter := IsCharALetter(C);
    if CharIsALetter = False then
      Continue;
    if I = 1 then //.. It's the first char and it's already a letter.
      Exit(True);
    APassword[I] := APassword[1];
    APassword[1] := C;
    Exit(True);
  end;
  Exit(False);
end;

function GetLettersToUse(AAvoidConfusingLetters: Boolean): TCharArray;
begin
  if AAvoidConfusingLetters then
    Exit(LETTERS_WITHOUT_CONFUSION)
  else
    Exit(ALL_LETTERS);
end;

{ Generate a password composed by the given numbers of Letters/Digits/SpecialChars. }
function GeneratePassword(ANumberOfLetters, ANumberOfDigits, ANumberOfSpecialChars: Byte;
  ASpecialChars: Array of Char; AAvoidConfusingLetters, AStartByALetter: Boolean): String;
var
  UseLetters: Boolean;
  RandomByte: Byte;
  Temp: Char;
  NumberSpecialChars: Int64;
  GeneratedPassword: String = '';
  LettersToUse: TCharArray;
  BytesPool: TRandomBytesPool;
  I, Index, Limit, PasswordLength: UInt16;
begin
  if ANumberOfSpecialChars > 0 then
  begin
    NumberSpecialChars := Length(ASpecialChars);
    if NumberSpecialChars = 0 then
      raise Exception.CreateFmt('No special char given although the password is supposed to contain %d', [ANumberOfSpecialChars]);
  end;

  PasswordLength := ANumberOfLetters + ANumberOfDigits + ANumberOfSpecialChars;
  if PasswordLength = 0 then
    Exit('');
  BytesPool.Init(PasswordLength * 2);
  SetLength(GeneratedPassword, PasswordLength);
  Index := 1;

  UseLetters := ANumberOfLetters > 0;
  if UseLetters then
  begin
    LettersToUse := GetLettersToUse(AAvoidConfusingLetters);
    FillWithUniformChars(BytesPool, LettersToUse, GeneratedPassword, Index, ANumberOfLetters);
    Index += ANumberOfLetters;
  end
  else
    //.. The password can't start by a letter if it contains 0 letter.
    AStartByALetter := False;

  if ANumberOfDigits > 0 then
  begin
    FillWithUniformChars(BytesPool, DIGITS, GeneratedPassword, Index, ANumberOfDigits);
    Index += ANumberOfDigits;
  end;

  if ANumberOfSpecialChars > 0 then
    FillWithUniformChars(BytesPool, ASpecialChars, GeneratedPassword, Index, ANumberOfSpecialChars);

  //.. Shuffle the chars so that the password doesn't respect the structure: $(Letters)$(Digits)$(SpecialChars).
  for I := PasswordLength downto 2 do
  begin
    Limit := (256 div I) * I;
    repeat
        RandomByte := BytesPool.GetNextByte();
    until RandomByte < Limit;
    Index := (RandomByte mod I) + 1;
    Temp := GeneratedPassword[I];
    GeneratedPassword[I] := GeneratedPassword[Index];
    GeneratedPassword[Index] := Temp;
  end;

  if AStartByALetter then
    MakeSurePasswordStartsByALetter(GeneratedPassword, LettersToUse);

  Result := GeneratedPassword;
end;

{ Generate a password with a random number of Letters/Digits/SpecialChars. }
function GeneratePassword(APasswordLength: UInt16;
  ASpecialChars: Array of Char; AAvoidConfusingLetters, AStartByALetter: Boolean): String;
var
  AllChars: Array of Char = nil;
  NumberSpecialChars: Int64;
  NumberLetters, NumberDigits: Byte;
  GeneratedPassword: String = '';
  LettersToUse: TCharArray;
  BytesPool: TRandomBytesPool;
  Index, NumberAllChars: UInt16;
begin
  if APasswordLength = 0 then
    Exit('');
  BytesPool.Init(APasswordLength * 2);
  SetLength(GeneratedPassword, APasswordLength);

  LettersToUse := GetLettersToUse(AAvoidConfusingLetters);

  NumberLetters := Length(LettersToUse);
  NumberDigits := Length(DIGITS);
  NumberSpecialChars := Length(ASpecialChars);

  NumberAllChars := NumberLetters + NumberDigits + NumberSpecialChars;
  SetLength(AllChars, NumberAllChars);
  Move(LettersToUse[0], AllChars[0], NumberLetters);
  Index := NumberLetters;
  Move(DIGITS[0], AllChars[Index], NumberDigits);
  Index += NumberDigits;
  Move(ASpecialChars[0], AllChars[Index], NumberSpecialChars);

  //.. Make sure the first char is a letter.
  if AStartByALetter then
  begin
    FillWithUniformChars(BytesPool, LettersToUse, GeneratedPassword, 1, 1);
    Index := 2;
  end
  else
    Index := 1;

  FillWithUniformChars(BytesPool, AllChars, GeneratedPassword, Index, (APasswordLength - Index + 1));

  BytesPool.Done();

  Result := GeneratedPassword;
end;

{
Generate a password depending on the given configuration
(with a random or the given numbers of Letters/Digits/SpecialChars).
}
function GeneratePassword(APasswordConfig: TPasswordConfiguration): String;
begin
  if APasswordConfig.UseCustomLength then
    Result := GeneratePassword(APasswordConfig.NumberOfLetters, APasswordConfig.NumberOfDigits, APasswordConfig.NumberOfSpecialChars,
      APasswordConfig.SpecialChars, APasswordConfig.AvoidConfusingLetters, APasswordConfig.StartByALetter)
  else
    Result := GeneratePassword(APasswordConfig.PasswordLength, APasswordConfig.SpecialChars, APasswordConfig.AvoidConfusingLetters, APasswordConfig.StartByALetter);
end;

begin
end.

