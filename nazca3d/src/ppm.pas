
Unit ppm;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer;

Function PpmWriteFile(Const Fb: TFramebuffer; Const Path: String; out ErrMsg: String): Boolean;

Implementation

Uses 
Classes,
SysUtils;

Function PpmWriteFile(Const Fb: TFramebuffer; Const Path: String; out ErrMsg: String): Boolean;

Var 
  Stream: TFileStream;
  Header: RawByteString;
  RowBuf: array Of Byte;
  X, Y, RowOffset, BufIdx: Integer;
  C: TColor32;
Begin
  Result := False;
  ErrMsg := 'Error: failed to write PPM file: ' + Path;

  If (Path = '') Or (Fb.Width <= 0) Or (Fb.Height <= 0) Or
     (Length(Fb.Pixels) < Fb.Width * Fb.Height) Then
    Exit;

  Stream := Nil;
  RowBuf := Nil;
  Try
    Try
      Stream := TFileStream.Create(Path, fmCreate);
      Header := 'P6'#10 + IntToStr(Fb.Width) + ' ' +
                IntToStr(Fb.Height) + #10'255'#10;
      Stream.WriteBuffer(Header[1], Length(Header));

      SetLength(RowBuf, Fb.Width * 3);
      For Y := 0 To Fb.Height - 1 Do
        Begin
          RowOffset := Y * Fb.Width;
          BufIdx := 0;
          For X := 0 To Fb.Width - 1 Do
            Begin
              C := Fb.Pixels[RowOffset + X];
              RowBuf[BufIdx] := ColorR(C);
              RowBuf[BufIdx + 1] := ColorG(C);
              RowBuf[BufIdx + 2] := ColorB(C);
              Inc(BufIdx, 3);
            End;
          Stream.WriteBuffer(RowBuf[0], Length(RowBuf));
        End;

      ErrMsg := '';
      Result := True;
    Except
      ErrMsg := 'Error: failed to write PPM file: ' + Path;
      Result := False;
End;
Finally
  Stream.Free;
  RowBuf := Nil;
End;
End;

End.
