
Unit raster_fixed;

{$MODE OBJFPC}{$H+}

Interface

Uses 
fixed16,
framebuffer,
texture;

Type 
  TZBufferFix = Record
    Width: Integer;
    Height: Integer;
    InvZ: array Of TFixed16;
  End;

  TScreenVertexFix = Record
    X, Y: Integer;
    InvZ: TFixed16;
    U, V: TFixed16;
  End;

Procedure ZbFixInit(out Zb: TZBufferFix; Width, Height: Integer);
Procedure ZbFixFree(Var Zb: TZBufferFix);
Procedure ZbFixClear(Var Zb: TZBufferFix);
Function ZbFixTestAndSet(
                         Var Zb: TZBufferFix;
                         X, Y: Integer;
                         InvZVal: TFixed16
): Boolean;
inline;

Procedure FillTriangleFlatFixZ(
                               Var Fb: TFramebuffer;
                               Var Zb: TZBufferFix;
                               Const V0, V1, V2: TScreenVertexFix;
                               Color: TColor32
);

Procedure FillTriangleTexAffineFixZ(
                                    Var Fb: TFramebuffer;
                                    Var Zb: TZBufferFix;
                                    Const V0, V1, V2: TScreenVertexFix;
                                    Const Tex: TTexture
);

Procedure FillTriangleTexPerspFixZ(
                                   Var Fb: TFramebuffer;
                                   Var Zb: TZBufferFix;
                                   Const V0, V1, V2: TScreenVertexFix;
                                   Const Tex: TTexture
);

Implementation

Procedure ZbFixInit(out Zb: TZBufferFix; Width, Height: Integer);
Begin
  Zb.InvZ := Nil;
  Zb.Width := 0;
  Zb.Height := 0;
  If (Width > 0) And (Height > 0) Then
    Begin
      Zb.Width := Width;
      Zb.Height := Height;
      SetLength(Zb.InvZ, Width * Height);
      ZbFixClear(Zb);
    End;
End;

Procedure ZbFixFree(Var Zb: TZBufferFix);
Begin
  Zb.Width := 0;
  Zb.Height := 0;
  Zb.InvZ := Nil;
End;

Procedure ZbFixClear(Var Zb: TZBufferFix);

Var 
  I: Integer;
Begin
  If Length(Zb.InvZ) = 0 Then
    Exit;
  For I := 0 To High(Zb.InvZ) Do
    Zb.InvZ[I] := 0;
End;

Function ZbFixTestAndSet(
                         Var Zb: TZBufferFix;
                         X, Y: Integer;
                         InvZVal: TFixed16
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

Procedure SwapSVF(Var A, B: TScreenVertexFix);

Var 
  Tmp: TScreenVertexFix;
Begin
  Tmp := A;
  A := B;
  B := Tmp;
End;

Procedure SortVerticesY(Var A, B, C: TScreenVertexFix);
Begin
  If (A.Y > B.Y) Or ((A.Y = B.Y) And (A.X > B.X)) Then
    SwapSVF(A, B);
  If (B.Y > C.Y) Or ((B.Y = C.Y) And (B.X > C.X)) Then
    SwapSVF(B, C);
  If (A.Y > B.Y) Or ((A.Y = B.Y) And (A.X > B.X)) Then
    SwapSVF(A, B);
End;

Function StepPerRow(P0, P1: TFixed16; DY: Integer): TFixed16;
inline;
Begin
  If DY = 0 Then
    Exit(0);
  Result := TFixed16(Int64(P1 - P0) Div DY);
End;

Function EdgeX(
               Const P0, P1: TScreenVertexFix;
               Y: Integer
): TFixed16;
inline;

Var 
  DY: Integer;
Begin
  DY := P1.Y - P0.Y;
  If DY = 0 Then
    Exit(IntToFix(P0.X));
  Result := IntToFix(P0.X) +
            TFixed16((Int64(P1.X - P0.X) * (Y - P0.Y) shl FIXED_SHIFT) Div DY);
End;

Function EdgeAttr(
                  A, B: TFixed16;
                  Y0, Y1, Y: Integer
): TFixed16;
inline;

Var 
  DY: Integer;
Begin
  DY := Y1 - Y0;
  If DY = 0 Then
    Exit(A);
  Result := A + TFixed16((Int64(B - A) * (Y - Y0)) Div DY);
End;

Function WrapTexIdx(ValFix: TFixed16; Size: Integer): Integer;
inline;

Var 
  Idx: Integer;
Begin
  Idx := Integer(SarInt64(Int64(ValFix) * Int64(Size), FIXED_SHIFT));
  Idx := Idx Mod Size;
  If Idx < 0 Then
    Inc(Idx, Size);
  Result := Idx;
End;

Procedure FillTriangleFlatFixZ(
                               Var Fb: TFramebuffer;
                               Var Zb: TZBufferFix;
                               Const V0, V1, V2: TScreenVertexFix;
                               Color: TColor32
);

Var 
  A, B, C: TScreenVertexFix;
  W, H, YStart, YEnd, Y, XStart, XEnd, X, RowOffset, DX: Integer;
  XL, XR, IZL, IZR, TmpF, DIZ, CurIZ: TFixed16;
Begin
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Or
     (Zb.Width <= 0) Or (Zb.Height <= 0) Then
    Exit;

  A := V0;
  B := V1;
  C := V2;
  SortVerticesY(A, B, C);
  If C.Y = A.Y Then
    Exit;

  W := Fb.Width;
  If Zb.Width < W Then
    W := Zb.Width;
  H := Fb.Height;
  If Zb.Height < H Then
    H := Zb.Height;

  YStart := A.Y;
  If YStart < 0 Then
    YStart := 0;
  YEnd := C.Y - 1;
  If YEnd >= H Then
    YEnd := H - 1;

  For Y := YStart To YEnd Do
    Begin
      XL := EdgeX(A, C, Y);
      IZL := EdgeAttr(A.InvZ, C.InvZ, A.Y, C.Y, Y);
      If Y < B.Y Then
        Begin
          XR := EdgeX(A, B, Y);
          IZR := EdgeAttr(A.InvZ, B.InvZ, A.Y, B.Y, Y);
        End
      Else
        Begin
          XR := EdgeX(B, C, Y);
          IZR := EdgeAttr(B.InvZ, C.InvZ, B.Y, C.Y, Y);
        End;

      If XL > XR Then
        Begin
          TmpF := XL;
          XL := XR;
          XR := TmpF;
          TmpF := IZL;
          IZL := IZR;
          IZR := TmpF;
        End;

      XStart := FixToInt(XL);
      XEnd := FixToInt(XR) - 1;
      If XStart < 0 Then
        XStart := 0;
      If XEnd >= W Then
        XEnd := W - 1;
      If XStart > XEnd Then
        Continue;

      DX := FixToInt(XR) - FixToInt(XL);
      If DX > 0 Then
        DIZ := StepPerRow(IZL, IZR, DX)
      Else
        DIZ := 0;

      CurIZ := IZL + TFixed16(Int64(DIZ) * (XStart - FixToInt(XL)));
      RowOffset := Y * Fb.Width;
      For X := XStart To XEnd Do
        Begin
          If ZbFixTestAndSet(Zb, X, Y, CurIZ) Then
            Fb.Pixels[RowOffset + X] := Color;
          CurIZ := CurIZ + DIZ;
        End;
    End;
End;

Procedure FillTriangleTexAffineFixZ(
                                    Var Fb: TFramebuffer;
                                    Var Zb: TZBufferFix;
                                    Const V0, V1, V2: TScreenVertexFix;
                                    Const Tex: TTexture
);

Var 
  A, B, C: TScreenVertexFix;
  W, H, YStart, YEnd, Y, XStart, XEnd, X, RowOffset, DX: Integer;
  XL, XR, IZL, IZR, UL, UR, VL, VR, TmpF: TFixed16;
  DIZ, DU, DV, CurIZ, CurU, CurV: TFixed16;
  TX, TY: Integer;
Begin
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Or
     (Zb.Width <= 0) Or (Zb.Height <= 0) Or
     (Tex.Width <= 0) Or (Tex.Height <= 0) Then
    Exit;

  A := V0;
  B := V1;
  C := V2;
  SortVerticesY(A, B, C);
  If C.Y = A.Y Then
    Exit;

  W := Fb.Width;
  If Zb.Width < W Then
    W := Zb.Width;
  H := Fb.Height;
  If Zb.Height < H Then
    H := Zb.Height;

  YStart := A.Y;
  If YStart < 0 Then
    YStart := 0;
  YEnd := C.Y - 1;
  If YEnd >= H Then
    YEnd := H - 1;

  For Y := YStart To YEnd Do
    Begin
      XL := EdgeX(A, C, Y);
      IZL := EdgeAttr(A.InvZ, C.InvZ, A.Y, C.Y, Y);
      UL := EdgeAttr(A.U, C.U, A.Y, C.Y, Y);
      VL := EdgeAttr(A.V, C.V, A.Y, C.Y, Y);
      If Y < B.Y Then
        Begin
          XR := EdgeX(A, B, Y);
          IZR := EdgeAttr(A.InvZ, B.InvZ, A.Y, B.Y, Y);
          UR := EdgeAttr(A.U, B.U, A.Y, B.Y, Y);
          VR := EdgeAttr(A.V, B.V, A.Y, B.Y, Y);
        End
      Else
        Begin
          XR := EdgeX(B, C, Y);
          IZR := EdgeAttr(B.InvZ, C.InvZ, B.Y, C.Y, Y);
          UR := EdgeAttr(B.U, C.U, B.Y, C.Y, Y);
          VR := EdgeAttr(B.V, C.V, B.Y, C.Y, Y);
        End;

      If XL > XR Then
        Begin
          TmpF := XL;
          XL := XR;
          XR := TmpF;
          TmpF := IZL;
          IZL := IZR;
          IZR := TmpF;
          TmpF := UL;
          UL := UR;
          UR := TmpF;
          TmpF := VL;
          VL := VR;
          VR := TmpF;
        End;

      XStart := FixToInt(XL);
      XEnd := FixToInt(XR) - 1;
      If XStart < 0 Then
        XStart := 0;
      If XEnd >= W Then
        XEnd := W - 1;
      If XStart > XEnd Then
        Continue;

      DX := FixToInt(XR) - FixToInt(XL);
      If DX > 0 Then
        Begin
          DIZ := StepPerRow(IZL, IZR, DX);
          DU := StepPerRow(UL, UR, DX);
          DV := StepPerRow(VL, VR, DX);
        End
      Else
        Begin
          DIZ := 0;
          DU := 0;
          DV := 0;
        End;

      CurIZ := IZL + TFixed16(Int64(DIZ) * (XStart - FixToInt(XL)));
      CurU := UL + TFixed16(Int64(DU) * (XStart - FixToInt(XL)));
      CurV := VL + TFixed16(Int64(DV) * (XStart - FixToInt(XL)));
      RowOffset := Y * Fb.Width;
      For X := XStart To XEnd Do
        Begin
          If ZbFixTestAndSet(Zb, X, Y, CurIZ) Then
            Begin
              TX := WrapTexIdx(CurU, Tex.Width);
              TY := WrapTexIdx(CurV, Tex.Height);
              Fb.Pixels[RowOffset + X] := Tex.Pixels[TY * Tex.Width + TX];
            End;
          CurIZ := CurIZ + DIZ;
          CurU := CurU + DU;
          CurV := CurV + DV;
        End;
    End;
End;

Procedure FillTriangleTexPerspFixZ(
                                   Var Fb: TFramebuffer;
                                   Var Zb: TZBufferFix;
                                   Const V0, V1, V2: TScreenVertexFix;
                                   Const Tex: TTexture
);

Var 
  A, B, C: TScreenVertexFix;
  W, H, YStart, YEnd, Y, XStart, XEnd, X, RowOffset: Integer;
  UZA, VZA, UZB, VZB, UZC, VZC: TFixed16;
  XL, XR, IZL, IZR, UZL, UZR, VZL, VZR, TmpF, SpanFix, PreX: TFixed16;
  DIZ24, DUZ24, DVZ24, CurIZ24, CurUZ24, CurVZ24: Int64;
  CurIZ, CurUZ, CurVZ, U, V: TFixed16;
  TX, TY: Integer;
Begin
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Or
     (Zb.Width <= 0) Or (Zb.Height <= 0) Or
     (Tex.Width <= 0) Or (Tex.Height <= 0) Then
    Exit;

  A := V0;
  B := V1;
  C := V2;
  SortVerticesY(A, B, C);
  If C.Y = A.Y Then
    Exit;

  UZA := FixMul(A.U, A.InvZ);
  VZA := FixMul(A.V, A.InvZ);
  UZB := FixMul(B.U, B.InvZ);
  VZB := FixMul(B.V, B.InvZ);
  UZC := FixMul(C.U, C.InvZ);
  VZC := FixMul(C.V, C.InvZ);

  W := Fb.Width;
  If Zb.Width < W Then
    W := Zb.Width;
  H := Fb.Height;
  If Zb.Height < H Then
    H := Zb.Height;

  YStart := A.Y;
  If YStart < 0 Then
    YStart := 0;
  YEnd := C.Y - 1;
  If YEnd >= H Then
    YEnd := H - 1;

  For Y := YStart To YEnd Do
    Begin
      XL := EdgeX(A, C, Y);
      IZL := EdgeAttr(A.InvZ, C.InvZ, A.Y, C.Y, Y);
      UZL := EdgeAttr(UZA, UZC, A.Y, C.Y, Y);
      VZL := EdgeAttr(VZA, VZC, A.Y, C.Y, Y);
      If Y < B.Y Then
        Begin
          XR := EdgeX(A, B, Y);
          IZR := EdgeAttr(A.InvZ, B.InvZ, A.Y, B.Y, Y);
          UZR := EdgeAttr(UZA, UZB, A.Y, B.Y, Y);
          VZR := EdgeAttr(VZA, VZB, A.Y, B.Y, Y);
        End
      Else
        Begin
          XR := EdgeX(B, C, Y);
          IZR := EdgeAttr(B.InvZ, C.InvZ, B.Y, C.Y, Y);
          UZR := EdgeAttr(UZB, UZC, B.Y, C.Y, Y);
          VZR := EdgeAttr(VZB, VZC, B.Y, C.Y, Y);
        End;

      If XL > XR Then
        Begin
          TmpF := XL;
          XL := XR;
          XR := TmpF;
          TmpF := IZL;
          IZL := IZR;
          IZR := TmpF;
          TmpF := UZL;
          UZL := UZR;
          UZR := TmpF;
          TmpF := VZL;
          VZL := VZR;
          VZR := TmpF;
        End;

      XStart := FixToInt(XL);
      XEnd := FixToInt(XR) - 1;
      If XStart < 0 Then
        XStart := 0;
      If XEnd >= W Then
        XEnd := W - 1;
      If XStart > XEnd Then
        Continue;

      SpanFix := XR - XL;
      If SpanFix > 0 Then
        Begin
          DIZ24 := (Int64(IZR - IZL) shl 24) Div SpanFix;
          DUZ24 := (Int64(UZR - UZL) shl 24) Div SpanFix;
          DVZ24 := (Int64(VZR - VZL) shl 24) Div SpanFix;
        End
      Else
        Begin
          DIZ24 := 0;
          DUZ24 := 0;
          DVZ24 := 0;
        End;

      PreX := IntToFix(XStart) - XL;
      CurIZ24 := (Int64(IZL) shl 8) +
                 SarInt64(DIZ24 * Int64(PreX), FIXED_SHIFT);
      CurUZ24 := (Int64(UZL) shl 8) +
                 SarInt64(DUZ24 * Int64(PreX), FIXED_SHIFT);
      CurVZ24 := (Int64(VZL) shl 8) +
                 SarInt64(DVZ24 * Int64(PreX), FIXED_SHIFT);

      RowOffset := Y * Fb.Width;
      For X := XStart To XEnd Do
        Begin
          CurIZ := TFixed16(SarInt64(CurIZ24, 8));
          If (CurIZ > 0) And ZbFixTestAndSet(Zb, X, Y, CurIZ) Then
            Begin
              CurUZ := TFixed16(SarInt64(CurUZ24, 8));
              CurVZ := TFixed16(SarInt64(CurVZ24, 8));
              U := FixDiv(CurUZ, CurIZ);
              V := FixDiv(CurVZ, CurIZ);
              TX := WrapTexIdx(U, Tex.Width);
              TY := WrapTexIdx(V, Tex.Height);
              Fb.Pixels[RowOffset + X] := Tex.Pixels[TY * Tex.Width + TX];
            End;
          CurIZ24 := CurIZ24 + DIZ24;
          CurUZ24 := CurUZ24 + DUZ24;
          CurVZ24 := CurVZ24 + DVZ24;
        End;
    End;
End;

End.
