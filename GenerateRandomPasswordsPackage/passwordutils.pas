unit PasswordUtils;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

{ Remove duplicate chars and white spaces. }
function CleanSpecialChars(const AArrayOfChars: Array of Char): TCharArray;
{
Convert the given string into a Byte (0..255).
!!! Raise an exception if the string is not valid.
}
function ConvertStrToByte(const AStringToConvert: String): Byte;
function TryConvertStrToByte(const AStringToConvert: String; out ADestByte: Byte; ADefaultValue: Byte): Boolean;
{
Convert the given string into a UInt16 (0..65535).
!!! Raise an exception if the string is not valid.
}
function ConvertStrToUInt16(const AStringToConvert: String): UInt16;
function TryConvertStrToUInt16(const AStringToConvert: String; out ADestNumber: UInt16; ADefaultValue: UInt16): Boolean;

//.. TODO: continue to have fun with that.
//{$DEFINE GENERIC_CONVERTOR}
{$IFDEF GENERIC_CONVERTOR}
generic function ConvertStrTo<T>(const AStringToConvert: String): T;
{$ENDIF}

implementation

{ Remove duplicate chars and white spaces. }
function CleanSpecialChars(const AArrayOfChars: Array of Char): TCharArray;
var
  CleanArrayOfChars: Array of Char = nil;
  CharIsDuplicated: Boolean;
  C: Char;
  I, J, K, ArraySize, LowIndex, HighIndex: Int64;
begin
  ArraySize := Length(AArrayOfChars);
  SetLength(CleanArrayOfChars, ArraySize);

  if ArraySize = 0 then
    Exit(CleanArrayOfChars);

  //.. The lowest index is always 0, even if the given array was initialized for example like this:
  //.. A: Array[1..2] of Char; (meaning that the array is not 0-based but 1-based)
  //.. So the call of the "Low" function is useless... but I keep it anyway.
  LowIndex := Low(AArrayOfChars);
  HighIndex := High(AArrayOfChars);

  CharIsDuplicated := False;
  J := 0;
  for I := LowIndex to HighIndex do
  begin
    C := AArrayOfChars[I];
    if (C <> #0) and (C <> ' ') then
    begin
      //.. Check duplicates. Apparently there is no native function for this.
      for K := 0 to J do
      begin
        if CleanArrayOfChars[K] = C then
        begin
          CharIsDuplicated := True;
          Break;
        end;
      end;

      if CharIsDuplicated = False then
      begin
        CleanArrayOfChars[J] := C;
        J += 1;
      end
      else
        CharIsDuplicated := False;
    end;
  end;

  if J <> ArraySize then
    SetLength(CleanArrayOfChars, J);

  Result := CleanArrayOfChars;
end;

{ Val the given string and check if the converted numerical value is between de given bounds. }
function ValAndCheckBounds(const AStringToConvert: String; AMinValue, AMaxValue: Int64): Int64;
var
  Number: Int64;
  Code: UInt16;
begin
  if AStringToConvert = '' then
    raise Exception.Create('The text to convert is empty.');
  Val(AStringToConvert, Number, Code);
  if Code <> 0 then
    raise Exception.CreateFmt('The text "%s" is not an integer', [AStringToConvert]);
  if (Number < AMinValue) or (Number > AMaxValue) then
    raise Exception.CreateFmt('The number %d should be between %d and %d', [Number, AMinValue, AMaxValue]);
  Result := Number;
end;

function ConvertStrToByte(const AStringToConvert: String): Byte;
begin
  //.. The function Val would convert any string into byte.
  //.. For example, if the string is '500', the byte will be 244
  //.. because 256 becomes 0, then 257 becomes 1 etc etc.
  //.. But a true byte is between 0 and 255.
  try
    Result := ValAndCheckBounds(AStringToConvert, Byte.MinValue, Byte.MaxValue);
  except
    on Ex: Exception do
      raise;
  end;
end;

function TryConvertStrToByte(const AStringToConvert: String; out ADestByte: Byte; ADefaultValue: Byte): Boolean;
begin
  try
    ADestByte := ConvertStrToByte(AStringToConvert);
    Result := True;
  except
    on Ex: Exception do
    begin
      ADestByte := ADefaultValue;
      Result := False;
    end;
  end;
end;

function ConvertStrToUInt16(const AStringToConvert: String): UInt16;
begin
  try
    Result := ValAndCheckBounds(AStringToConvert, UInt16.MinValue, UInt16.MaxValue);
  except
    on Ex: Exception do
      raise;
  end;
end;

function TryConvertStrToUInt16(const AStringToConvert: String; out ADestNumber: UInt16; ADefaultValue: UInt16): Boolean;
begin
  try
    ADestNumber := ConvertStrToUInt16(AStringToConvert);
    Result := True;
  except
    on Ex: Exception do
    begin
      ADestNumber := ADefaultValue;
      Result := False;
    end;
  end;
end;

{$IFDEF GENERIC_CONVERTOR}
generic function ConvertStrTo<T>(const AStringToConvert: String): T;
var
  Number: T;
  Code: UInt16;
  NumberToString, CleanStringToConvert: String;
  MinBound, MaxBound: Int64;
  Sign: Char = #0;
begin
  if AStringToConvert = '' then
    raise Exception.Create('The text to convert is empty.');

  Val(AStringToConvert, Number, Code);
  if Code <> 0 then
    raise Exception.Create('The text is not an integer.');

  MinBound := T.MinValue;
  MaxBound := T.MaxValue;
  if (Number < MinBound) or (Number > MaxBound) then
    raise Exception.Create('The number ' + AStringToConvert + ' should be between ' + IntToStr(MinBound) + ' and ' + IntToStr(MaxBound) + '.');

  //.. Maybe the given string begins with a sign and/or some '0'.
  if (AStringToConvert[1] = '-') or (AStringToConvert[1] = '+') then
  begin
    Sign := AStringToConvert[1];
    CleanStringToConvert := AStringToConvert.SubString(2).TrimLeft('0');
  end
  else
    CleanStringToConvert := AStringToConvert.TrimLeft('0');
  if CleanStringToConvert = '' then
    CleanStringToConvert := '0';
  if (Sign = '-') and (CleanStringToConvert <> '0') then
    //.. If the given string was '-0', the converted numeric value is just 0.
    CleanStringToConvert := Sign + CleanStringToConvert;

  NumberToString := IntToStr(Number);
  if NumberToString <> CleanStringToConvert then
    //.. If T is unsigned, and the value is too big,
    //.. Number will be truncated and between MinBound and MaxValue.
    raise Exception.Create('The number ' + AStringToConvert + ' doesn''t match the type');

  Result := Number;
end;
{$ENDIF}

end.

