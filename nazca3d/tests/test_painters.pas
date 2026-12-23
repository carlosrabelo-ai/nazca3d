
Unit test_painters;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestPaintersSuite;

Implementation

Uses 
clip3d,
framebuffer,
math3d,
sort_depth,
test_harness;

Function MakeItem(Z: Single; Col: TColor32): TSortedTri;
Begin
  Result := Default(TSortedTri);
  Result.Tri[0].Pos := Vec3(0.0, 0.0, Z);
  Result.Tri[1].Pos := Vec3(1.0, 0.0, Z);
  Result.Tri[2].Pos := Vec3(0.0, 1.0, Z);
  Result.AvgZ := Z;
  Result.Color := Col;
End;

Procedure CheckDescending(
                          Const Arr: Array Of TSortedTri;
                          Count: Integer;
                          Const LabelName: String
);

Var 
  I: Integer;
Begin
  For I := 0 To Count - 2 Do
    Check(Arr[I].AvgZ >= Arr[I + 1].AvgZ, LabelName + ' descending order');
End;

Procedure TestQuickSort;

Var 
  Tri: TClipTri;
  EmptyArr: array Of TSortedTri;
  SingleArr: array[0..0] Of TSortedTri;
  Arr: array[0..5] Of TSortedTri;
  I: Integer;
Begin
  Tri := Default(TClipTri);
  Tri[0].Pos := Vec3(0.0, 0.0, 2.0);
  Tri[1].Pos := Vec3(0.0, 0.0, 5.0);
  Tri[2].Pos := Vec3(0.0, 0.0, 8.0);
  CheckFloatNear(ComputeAvgZ(Tri), 5.0, 1e-5, 'ComputeAvgZ = 5.0');

  EmptyArr := Nil;
  SortTrianglesBackToFront(EmptyArr, 0);
  CheckIntEq(Length(EmptyArr), 0, 'Empty array sort safe');

  SingleArr[0] := MakeItem(3.5, ColorRGB(10, 20, 30));
  SortTrianglesBackToFront(SingleArr, 1);
  CheckFloatNear(SingleArr[0].AvgZ, 3.5, 1e-5, 'Single element sort safe');

  Arr[0] := MakeItem(2.0, ColorRGB(1, 0, 0));
  Arr[1] := MakeItem(9.0, ColorRGB(2, 0, 0));
  Arr[2] := MakeItem(4.0, ColorRGB(3, 0, 0));
  Arr[3] := MakeItem(7.0, ColorRGB(4, 0, 0));
  Arr[4] := MakeItem(1.0, ColorRGB(5, 0, 0));
  Arr[5] := MakeItem(6.0, ColorRGB(6, 0, 0));
  SortTrianglesBackToFront(Arr, 6);
  CheckDescending(Arr, 6, 'Random array');
  CheckFloatNear(Arr[0].AvgZ, 9.0, 1e-5, 'Farthest first');
  CheckFloatNear(Arr[5].AvgZ, 1.0, 1e-5, 'Nearest last');

  SortTrianglesBackToFront(Arr, 6);
  CheckDescending(Arr, 6, 'Already sorted descending');

  For I := 0 To 5 Do
    Arr[I] := MakeItem(Single(I + 1), ColorRGB(Byte(I), 0, 0));
  SortTrianglesBackToFront(Arr, 6);
  CheckDescending(Arr, 6, 'Reverse sorted ascending');
  CheckFloatNear(Arr[0].AvgZ, 6.0, 1e-5, 'Reverse sorted farthest first');

  For I := 0 To 5 Do
    Arr[I] := MakeItem(4.2, ColorRGB(Byte(I), 0, 0));
  SortTrianglesBackToFront(Arr, 6);
  CheckDescending(Arr, 6, 'All equal AvgZ');

  Arr[0] := MakeItem(1.0, ColorRGB(1, 0, 0));
  Arr[1] := MakeItem(8.0, ColorRGB(2, 0, 0));
  Arr[2] := MakeItem(3.0, ColorRGB(3, 0, 0));
  Arr[3] := MakeItem(5.0, ColorRGB(4, 0, 0));
  Arr[4] := MakeItem(99.0, ColorRGB(99, 0, 0));
  Arr[5] := MakeItem(-5.0, ColorRGB(5, 0, 0));
  SortTrianglesBackToFront(Arr, 4);
  CheckDescending(Arr, 4, 'Partial prefix sort');
  CheckFloatNear(Arr[4].AvgZ, 99.0, 1e-5, 'Partial sort leaves suffix[4]');
  CheckFloatNear(Arr[5].AvgZ, -5.0, 1e-5, 'Partial sort leaves suffix[5]');
End;

Procedure TestPaintersSuite;
Begin
  RunTestGroup('painters');
  TestQuickSort;
End;

End.
