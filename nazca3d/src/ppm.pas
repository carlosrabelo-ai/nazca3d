unit ppm;

{$MODE OBJFPC}{$H+}

interface

uses
  framebuffer;

function PpmWriteFile(const Fb: TFramebuffer; const Path: String; out ErrMsg: String): Boolean;

implementation

uses
  Classes,
  SysUtils;

function PpmWriteFile(const Fb: TFramebuffer; const Path: String; out ErrMsg: String): Boolean;
var
  Stream: TFileStream;
  Header: RawByteString;
  RowBuf: array of Byte;
  X, Y, RowOffset, BufIdx: Integer;
  C: TColor32;
begin
  Result := False;
  ErrMsg := 'Error: failed to write PPM file: ' + Path;

  if (Path = '') or (Fb.Width <= 0) or (Fb.Height <= 0) or
    (Length(Fb.Pixels) < Fb.Width * Fb.Height) then
    Exit;

  Stream := nil;
  RowBuf := nil;
  try
    try
      Stream := TFileStream.Create(Path, fmCreate);
      Header := 'P6'#10 + IntToStr(Fb.Width) + ' ' +
        IntToStr(Fb.Height) + #10'255'#10;
      Stream.WriteBuffer(Header[1], Length(Header));

      SetLength(RowBuf, Fb.Width * 3);
      for Y := 0 to Fb.Height - 1 do
      begin
        RowOffset := Y * Fb.Width;
        BufIdx := 0;
        for X := 0 to Fb.Width - 1 do
        begin
          C := Fb.Pixels[RowOffset + X];
          RowBuf[BufIdx] := ColorR(C);
          RowBuf[BufIdx + 1] := ColorG(C);
          RowBuf[BufIdx + 2] := ColorB(C);
          Inc(BufIdx, 3);
        end;
        Stream.WriteBuffer(RowBuf[0], Length(RowBuf));
      end;

      ErrMsg := '';
      Result := True;
    except
      ErrMsg := 'Error: failed to write PPM file: ' + Path;
      Result := False;
    end;
  finally
    Stream.Free;
    RowBuf := nil;
  end;
end;

end.
