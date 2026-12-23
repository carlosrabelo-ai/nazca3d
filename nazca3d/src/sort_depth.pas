
Unit sort_depth;

{$MODE OBJFPC}{$H+}

Interface

Uses 
clip3d,
framebuffer;

Type 
  TSortedTri = Record
    Tri: TClipTri;
    AvgZ: Single;
    Color: TColor32;
  End;

Function ComputeAvgZ(Const Tri: TClipTri): Single;
inline;
Procedure QuickSortTrianglesBackToFront(
                                        Var Arr: Array Of TSortedTri;
                                        LowIdx, HighIdx: Integer
);
Procedure SortTrianglesBackToFront(
                                   Var Arr: Array Of TSortedTri;
                                   Count: Integer
);

Implementation

Function ComputeAvgZ(Const Tri: TClipTri): Single;
inline;
Begin
  Result := (Tri[0].Pos.Z + Tri[1].Pos.Z + Tri[2].Pos.Z) / 3.0;
End;

Procedure QuickSortTrianglesBackToFront(
                                        Var Arr: Array Of TSortedTri;
                                        LowIdx, HighIdx: Integer
);

Var 
  I, J: Integer;
  Pivot: Single;
  Tmp: TSortedTri;
Begin
  If (LowIdx >= HighIdx) Or (Length(Arr) = 0) Then
    Exit;
  If LowIdx < Low(Arr) Then
    LowIdx := Low(Arr);
  If HighIdx > High(Arr) Then
    HighIdx := High(Arr);
  If LowIdx >= HighIdx Then
    Exit;

  I := LowIdx;
  J := HighIdx;
  Pivot := Arr[LowIdx + ((HighIdx - LowIdx) Div 2)].AvgZ;

  Repeat
    While Arr[I].AvgZ > Pivot Do
      Inc(I);
    While Arr[J].AvgZ < Pivot Do
      Dec(J);
    If I <= J Then
      Begin
        If I < J Then
          Begin
            Tmp := Arr[I];
            Arr[I] := Arr[J];
            Arr[J] := Tmp;
          End;
        Inc(I);
        Dec(J);
      End;
  Until I > J;

  If LowIdx < J Then
    QuickSortTrianglesBackToFront(Arr, LowIdx, J);
  If I < HighIdx Then
    QuickSortTrianglesBackToFront(Arr, I, HighIdx);
End;

Procedure SortTrianglesBackToFront(
                                   Var Arr: Array Of TSortedTri;
                                   Count: Integer
);

Var 
  LastIdx: Integer;
Begin
  If (Count <= 1) Or (Length(Arr) <= 1) Then
    Exit;
  LastIdx := Count - 1;
  If LastIdx > High(Arr) Then
    LastIdx := High(Arr);
  QuickSortTrianglesBackToFront(Arr, 0, LastIdx);
End;

End.
