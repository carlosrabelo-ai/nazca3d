
Unit zbuffer;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer;

Type 
  TZBuffer = Record
    Width: Integer;
    Height: Integer;
    InvZ: array Of Single;
  End;

Procedure ZbInit(out Zb: TZBuffer; Width, Height: Integer);
Procedure ZbFree(Var Zb: TZBuffer);
Procedure ZbClear(Var Zb: TZBuffer);
Function ZbTestAndSet(
                      Var Zb: TZBuffer;
                      X, Y: Integer;
                      InvZVal: Single
): Boolean;
inline;
Procedure ZbToGrayscale(
                        Const Zb: TZBuffer;
                        ZNear, ZFar: Single;
                        Var Fb: TFramebuffer
);

Implementation

Uses 
Math;

Procedure ZbInit(out Zb: TZBuffer; Width, Height: Integer);
Begin
  Zb.InvZ := Nil;
  Zb.Width := 0;
  Zb.Height := 0;
  If (Width > 0) And (Height > 0) Then
    Begin
      Zb.Width := Width;
      Zb.Height := Height;
      SetLength(Zb.InvZ, Width * Height);
      ZbClear(Zb);
    End;
End;

Procedure ZbFree(Var Zb: TZBuffer);
Begin
  Zb.Width := 0;
  Zb.Height := 0;
  Zb.InvZ := Nil;
End;

Procedure ZbClear(Var Zb: TZBuffer);

Var 
  I: Integer;
Begin
  If Length(Zb.InvZ) = 0 Then
    Exit;
  For I := 0 To High(Zb.InvZ) Do
    Zb.InvZ[I] := 0.0;
End;

Function ZbTestAndSet(
                      Var Zb: TZBuffer;
                      X, Y: Integer;
                      InvZVal: Single
): Boolean;
inline;

Var 
  Idx: Integer;
Begin
  If (X < 0) Or (X >= Zb.Width) Or (Y < 0) Or (Y >= Zb.Height) Then
    Exit(False);
  Idx := Y * Zb.Width + X;
  If InvZVal > Zb.InvZ[Idx] Then
    Begin
      Zb.InvZ[Idx] := InvZVal;
      Exit(True);
    End;
  Result := False;
End;

Procedure ZbToGrayscale(
                        Const Zb: TZBuffer;
                        ZNear, ZFar: Single;
                        Var Fb: TFramebuffer
);

Var 
  W, H, X, Y, ZbRow, FbRow: Integer;
  NearZ, FarZ, InvNear, InvFar, InvSpan, Val, T: Single;
  G: Byte;
Begin
  W := Min(Zb.Width, Fb.Width);
  H := Min(Zb.Height, Fb.Height);
  If (W <= 0) Or (H <= 0) Then
    Exit;

  NearZ := Max(ZNear, 1e-4);
  FarZ := Max(ZFar, NearZ + 1e-4);
  InvNear := 1.0 / NearZ;
  InvFar := 1.0 / FarZ;
  InvSpan := InvNear - InvFar;

  For Y := 0 To H - 1 Do
    Begin
      ZbRow := Y * Zb.Width;
      FbRow := Y * Fb.Width;
      For X := 0 To W - 1 Do
        Begin
          Val := Zb.InvZ[ZbRow + X];
          If Val <= 0.0 Then
            Fb.Pixels[FbRow + X] := ColorRGB(0, 0, 0)
          Else
            Begin
              T := (Val - InvFar) / InvSpan;
              If T < 0.0 Then
                T := 0.0
              Else If T > 1.0 Then
                     T := 1.0;
              G := Byte(Round(T * 255.0));
              Fb.Pixels[FbRow + X] := ColorRGB(G, G, G);
            End;
        End;
    End;
End;

End.
