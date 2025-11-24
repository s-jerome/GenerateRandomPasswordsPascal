unit RandomBytes;

{$mode objfpc}{$H+}

interface

uses
  Math, SysUtils;

type
  TRandomBytesPool = Object
  private
    Buffer: TBytes;
    Position: Int64;
    procedure FillBuffer(ACount: UInt16);
  public
    procedure Init(AInitialSize: UInt16 = 256);
    procedure Done();
    procedure FillBytes(ADest: Pointer; ACount: UInt16);
    function GetNextByte(): Byte;
  end;

implementation

{$IFDEF MSWINDOWS}
type
  BCRYPT_ALG_HANDLE = Pointer;
  PUCHAR = ^Byte;
  ULONG  = Cardinal;
  NTSTATUS = LongInt;

const
  { To use the system-preferred random number generator algorithm. }
  BCRYPT_USE_SYSTEM_PREFERRED_RNG = $00000002;
  STATUS_SUCCESS = 0;

function BCryptGenRandom(hAlgorithm: BCRYPT_ALG_HANDLE; pbBuffer: PUCHAR; cbBuffer: ULONG; dwFlags: ULONG): NTSTATUS; stdcall; external 'bcrypt.dll' name 'BCryptGenRandom';

procedure LoadRandomBytes(ABuffer: TBytes; ABufferLength: Int64);
var
  Status: NTSTATUS;
begin
  Status := BCryptGenRandom(nil, @ABuffer[0], ABufferLength, BCRYPT_USE_SYSTEM_PREFERRED_RNG);
  if Status <> STATUS_SUCCESS then
    //.. https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-erref/596a1078-e883-4972-9bbc-49e60bebca55
    //raise Exception.Create('Error BCryptGenRandom: ' + IntToStr(Status) + ' (0x' + IntToHex(LongWord(Status), 8) + ')');
    raise Exception.CreateFmt('Error BCryptGenRandom: %d (0x%.8x)', [Status, Status]);
end;
{$ELSE}
{$IFDEF DARWIN}
{$LinkFramework Security}

function SecRandomCopyBytes(rnd: Pointer; count: LongInt; bytes: Pointer): Integer; cdecl; external 'Security' name 'SecRandomCopyBytes';

function LoadRandomBytes(var ABuffer; ACount: Integer): Boolean;
begin
  Result := SecRandomCopyBytes(nil, ACount, @ABuffer) = 0;
end;
{$ELSE}
{$IFDEF UNIX}
uses
  BaseUnix;

procedure LoadRandomBytes(ABuffer: Pointer; ABufferLength: Int64);
var
  FileHandle: Int32;
  ReadSize: Int64;
begin
  FileHandle := fpOpen('/dev/urandom', O_RDONLY);
  if FileHandle = -1 then
    raise Exception.Create('Cannot open /dev/urandom');
  try
    ReadSize := fpRead(FileHandle, ABuffer^, ABufferLength);
    if ReadSize <> ABufferLength then
      raise Exception.Create('Short read from /dev/urandom');
  finally
    fpClose(FileHandle);
  end;
end;
{$ELSE}
{$FATAL Only Windows, MacOS and OS based on UNIX are supported.}
{$ENDIF}
{$ENDIF}
{$ENDIF}

{ Fill the buffer with secured random bytes from the OS. }
procedure TRandomBytesPool.FillBuffer(ACount: UInt16);
var
  MinCount: UInt16;
  NewSize: Int64;
begin
  //.. @@Question: if there are 50 remaining bytes in the buffer, and we need 110
  //.. do I refill completely the buffer, meaning that the 50 remaining bytes will be erased and never used ?
  //.. Or do I keep these 50 unused bytes and fill only with the missing 60 bytes ?
  //.. For now, I reset, more simple, especially that I don't want to read a lot of them from the OS.

  //.. I want at least 256 byte values.
  MinCount := Math.Max(ACount, 256);
  NewSize := Math.Max(MinCount, Length(Buffer) * 2);
  SetLength(Buffer, NewSize);
  LoadRandomBytes(@Buffer[0], NewSize);
  Position := 0;
end;

procedure TRandomBytesPool.Init(AInitialSize: UInt16 = 256);
begin
  SetLength(Buffer, 0);
  Position := 0;
  FillBuffer(AInitialSize);
end;

procedure TRandomBytesPool.FillBytes(ADest: Pointer; ACount: UInt16);
begin
  if ACount <= 0 then
    Exit;
  if Position + ACount > Length(Buffer) then
    FillBuffer(ACount);
  Move(Buffer[Position], ADest^, ACount);
  Position += ACount;
end;

function TRandomBytesPool.GetNextByte(): Byte;
var
  B: Byte;
begin
  FillBytes(@B, 1);
  Result := B;
end;

procedure TRandomBytesPool.Done;
begin
  Finalize(Buffer);
  Position := 0;
end;

end.

