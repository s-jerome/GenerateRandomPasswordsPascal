program GenerateRandomPasswordsGUI;

{$mode objfpc}{$H+}

uses
  {$IFDEF DEBUG}
  SysUtils,
  {$ENDIF}

  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  {$IFDEF HASAMIGA}
  athreads,
  {$ENDIF}
  Interfaces, // this includes the LCL widgetset
  Forms, MainForm, ConfirmRestoreConfigForm;

{$R *.res}

{$IF DECLARED(UseHeapTrace)}
  { Show the heap trace in a dialog, or write it into a file. }
  procedure HeapTraceOutput();
  var
    Mode: Byte;
    DateToString: String;
  begin
    //.. If I don't want the result in a dialog or in a file when there is no memory leaks.
    GlobalSkipIfNoLeaks := True;

    {
    2- append to the file
    3- delete the file
    4- create a new file
    x- dialog box
    }
    Mode := 1;
    case Mode of
      2: heaptrc.SetHeapTraceOutput('HeapTrace.trc');
      3:
        begin
          if FileExists('HeapTrace.trc') Then
            DeleteFile('HeapTrace.trc');
          heaptrc.SetHeapTraceOutput('HeapTrace.trc');
        end;
      4:
        begin
          DateToString := FormatDateTime('yyyy-mm-dd_hhmmss', Now);
          heaptrc.SetHeapTraceOutput(DateToString + '--HeapTrace.trc');
        end;
    end;
  end;
{$ENDIF}
begin
  RequireDerivedFormResource:=True;
  Application.Title:='GenerateRandomPasswords';
  Application.Scaled:=True;
  {$PUSH}{$WARN 5044 OFF}
  Application.MainFormOnTaskbar:=True;
  {$POP}
  Application.Initialize;
  Application.CreateForm(TForm1, Form1);
  Application.Run;

  {$IF DECLARED(UseHeapTrace)}
  HeapTraceOutput();
  {$ENDIF}
end.

