
Unit fixed16;

{$MODE OBJFPC}{$H+}

Interface

Const 
  FIXED_SHIFT = 16;
  FIXED_ONE = 1 shl FIXED_SHIFT;
  FIXED_HALF = 1 shl (FIXED_SHIFT - 1);
  TRIG_TABLE_SIZE = 1024;

Type 
  TFixed16 = LongInt;

Function IntToFix(V: LongInt): TFixed16;
inline;
Function FixToInt(V: TFixed16): LongInt;
inline;
Function FloatToFix(V: Double): TFixed16;
inline;
Function FixToFloat(V: TFixed16): Double;
inline;
Function FixAdd(A, B: TFixed16): TFixed16;
inline;
Function FixSub(A, B: TFixed16): TFixed16;
inline;
Function FixMul(A, B: TFixed16): TFixed16;
inline;
Function FixDiv(A, B: TFixed16): TFixed16;
inline;
Function FixSqrt(V: TFixed16): TFixed16;

Function FixSin(AngleIdx: Integer): TFixed16;
inline;
Function FixCos(AngleIdx: Integer): TFixed16;
inline;

Implementation

Var 
  TrigSinLUT: array[0..TRIG_TABLE_SIZE - 1] Of TFixed16;

Function IntToFix(V: LongInt): TFixed16;
inline;
Begin
  Result := TFixed16(V shl FIXED_SHIFT);
End;

Function FixToInt(V: TFixed16): LongInt;
inline;
Begin
  Result := SarLongint(V, FIXED_SHIFT);
End;

Function FloatToFix(V: Double): TFixed16;
inline;
Begin
  Result := TFixed16(Round(V * FIXED_ONE));
End;

Function FixToFloat(V: TFixed16): Double;
inline;
Begin
  Result := V / Double(FIXED_ONE);
End;

Function FixAdd(A, B: TFixed16): TFixed16;
inline;
Begin
  Result := A + B;
End;

Function FixSub(A, B: TFixed16): TFixed16;
inline;
Begin
  Result := A - B;
End;

Function FixMul(A, B: TFixed16): TFixed16;
inline;
Begin
  Result := TFixed16(SarInt64(Int64(A) * Int64(B), FIXED_SHIFT));
End;

Function FixDiv(A, B: TFixed16): TFixed16;
inline;
Begin
  If B = 0 Then
    Begin
      If A >= 0 Then
        Exit(High(LongInt))
      Else
        Exit(Low(LongInt));
    End;
  Result := TFixed16((Int64(A) shl FIXED_SHIFT) Div Int64(B));
End;

Function FixSqrt(V: TFixed16): TFixed16;

Var 
  N, Res, Bit: QWord;
Begin
  If V <= 0 Then
    Exit(0);
  N := QWord(LongWord(V)) shl FIXED_SHIFT;
  Res := 0;
  Bit := QWord(1) shl 46;
  While Bit > N Do
    Bit := Bit shr 2;
  While Bit <> 0 Do
    Begin
      If N >= Res + Bit Then
        Begin
          N := N - (Res + Bit);
          Res := (Res shr 1) + Bit;
        End
      Else
        Res := Res shr 1;
      Bit := Bit shr 2;
    End;
  Result := TFixed16(Res);
End;

Function FixSin(AngleIdx: Integer): TFixed16;
inline;
Begin
  Result := TrigSinLUT[AngleIdx And (TRIG_TABLE_SIZE - 1)];
End;

Function FixCos(AngleIdx: Integer): TFixed16;
inline;
Begin
  Result := TrigSinLUT[
            (AngleIdx + (TRIG_TABLE_SIZE Div 4)) And (TRIG_TABLE_SIZE - 1)
            ];
End;

Procedure InitTrigLUT;

Var 
  I: Integer;
Begin
  For I := 0 To TRIG_TABLE_SIZE - 1 Do
    TrigSinLUT[I] := TFixed16(
                     Round(Sin(I * 2.0 * Pi / TRIG_TABLE_SIZE) * FIXED_ONE)
                     );
End;

initialization
InitTrigLUT;

End.
