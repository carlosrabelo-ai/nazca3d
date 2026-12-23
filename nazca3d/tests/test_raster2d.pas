
Unit test_raster2d;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestRaster2dSuite;

Implementation

Uses 
framebuffer,
Math,
raster2d,
test_harness;

Function CountColor(Const Fb: TFramebuffer; Color: TColor32): Integer;

Var 
  I: Integer;
Begin
  Result := 0;
  For I := 0 To High(Fb.Pixels) Do
    If Fb.Pixels[I] = Color Then
      Inc(Result);
End;

Procedure TestClipLine2D;

Var 
  X0, Y0, X1, Y1: Single;
Begin
  X0 := 20.0;
  Y0 := 20.0;
  X1 := 80.0;
  Y1 := 60.0;
  Check(ClipLine2D(X0, Y0, X1, Y1, 10.0, 10.0, 90.0, 90.0), 'Trivial accept');
  CheckFloatNear(X0, 20.0, 1e-4, 'Accept keeps X0');
  CheckFloatNear(Y1, 60.0, 1e-4, 'Accept keeps Y1');

  X0 := 0.0;
  Y0 := 20.0;
  X1 := 5.0;
  Y1 := 80.0;
  Check(Not ClipLine2D(X0, Y0, X1, Y1, 10.0, 10.0, 90.0, 90.0), 'Reject left');

  X0 := 95.0;
  Y0 := 20.0;
  X1 := 120.0;
  Y1 := 80.0;
  Check(Not ClipLine2D(X0, Y0, X1, Y1, 10.0, 10.0, 90.0, 90.0), 'Reject right');

  X0 := 20.0;
  Y0 := 0.0;
  X1 := 80.0;
  Y1 := 5.0;
  Check(Not ClipLine2D(X0, Y0, X1, Y1, 10.0, 10.0, 90.0, 90.0), 'Reject top');

  X0 := 20.0;
  Y0 := 95.0;
  X1 := 80.0;
  Y1 := 120.0;
  Check(Not ClipLine2D(X0, Y0, X1, Y1, 10.0, 10.0, 90.0, 90.0), 'Reject bottom');

  X0 := 0.0;
  Y0 := 15.0;
  X1 := 15.0;
  Y1 := 0.0;
  Check(Not ClipLine2D(X0, Y0, X1, Y1, 10.0, 10.0, 90.0, 90.0),
  'Reject diagonal outside top-left corner');

  X0 := 0.0;
  Y0 := 50.0;
  X1 := 100.0;
  Y1 := 50.0;
  Check(ClipLine2D(X0, Y0, X1, Y1, 10.0, 10.0, 90.0, 90.0), 'Clip horizontal');
  CheckFloatNear(X0, 10.0, 1e-4, 'Horizontal left clip X0');
  CheckFloatNear(X1, 90.0, 1e-4, 'Horizontal right clip X1');

  X0 := 50.0;
  Y0 := 0.0;
  X1 := 50.0;
  Y1 := 100.0;
  Check(ClipLine2D(X0, Y0, X1, Y1, 10.0, 10.0, 90.0, 90.0), 'Clip vertical');
  CheckFloatNear(Y0, 10.0, 1e-4, 'Vertical top clip Y0');
  CheckFloatNear(Y1, 90.0, 1e-4, 'Vertical bottom clip Y1');

  X0 := 0.0;
  Y0 := 0.0;
  X1 := 100.0;
  Y1 := 100.0;
  Check(ClipLine2D(X0, Y0, X1, Y1, 10.0, 10.0, 90.0, 90.0), 'Clip diagonal');
  CheckFloatNear(X0, 10.0, 1e-4, 'Diagonal X0');
  CheckFloatNear(Y0, 10.0, 1e-4, 'Diagonal Y0');
  CheckFloatNear(X1, 90.0, 1e-4, 'Diagonal X1');
  CheckFloatNear(Y1, 90.0, 1e-4, 'Diagonal Y1');
End;

Procedure CheckOctant(
                      Var Fb: TFramebuffer;
                      X0, Y0, X1, Y1: Integer;
                      Const LabelName: String
);

Var 
  White: TColor32;
  ExpectedCount: Integer;
Begin
  White := ColorRGB(255, 255, 255);
  FbClear(Fb, ColorRGB(0, 0, 0));
  DrawLine(Fb, X0, Y0, X1, Y1, White);
  ExpectedCount := Max(Abs(X1 - X0), Abs(Y1 - Y0)) + 1;
  CheckColorEq(FbGetPixel(Fb, X0, Y0), White, LabelName + ' start');
  CheckColorEq(FbGetPixel(Fb, X1, Y1), White, LabelName + ' end');
  CheckIntEq(CountColor(Fb, White), ExpectedCount, LabelName + ' count');
End;

Procedure TestBresenhamAndInset;

Var 
  Fb: TFramebuffer;
  X, Y: Integer;
  Amber, Cyan, Black: TColor32;
  OutsideCount: Integer;
Begin
  FbInit(Fb, 64, 64);
  Try
    CheckOctant(Fb, 32, 32, 50, 32, 'East');
    CheckOctant(Fb, 32, 32, 14, 32, 'West');
    CheckOctant(Fb, 32, 32, 32, 50, 'South');
    CheckOctant(Fb, 32, 32, 32, 14, 'North');
    CheckOctant(Fb, 32, 32, 50, 40, 'Octant +x +y shallow');
    CheckOctant(Fb, 32, 32, 40, 50, 'Octant +x +y steep');
    CheckOctant(Fb, 32, 32, 14, 40, 'Octant -x +y shallow');
    CheckOctant(Fb, 32, 32, 24, 50, 'Octant -x +y steep');
    CheckOctant(Fb, 32, 32, 50, 24, 'Octant +x -y shallow');
    CheckOctant(Fb, 32, 32, 40, 14, 'Octant +x -y steep');
    CheckOctant(Fb, 32, 32, 14, 24, 'Octant -x -y shallow');
    CheckOctant(Fb, 32, 32, 24, 14, 'Octant -x -y steep');

    Black := ColorRGB(0, 0, 0);
    Cyan := ColorRGB(0, 255, 255);
    Amber := ColorRGB(255, 190, 0);

    FbClear(Fb, Black);
    DrawLine(Fb, -100, -100, 200, 200, Cyan);
    CheckColorEq(FbGetPixel(Fb, 0, 0), Cyan, 'Off-screen line clips to origin');
    CheckColorEq(FbGetPixel(Fb, 63, 63), Cyan, 'Off-screen line clips to max corner');

    FbClear(Fb, Black);
    DrawLineClipped(Fb, 0, 0, 63, 63, 16, 16, 47, 47, Cyan);
    OutsideCount := 0;
    For Y := 0 To 63 Do
      For X := 0 To 63 Do
        If (FbGetPixel(Fb, X, Y) = Cyan) And
           ((X < 16) Or (X > 47) Or (Y < 16) Or (Y > 47)) Then
          Inc(OutsideCount);
    CheckIntEq(OutsideCount, 0, 'Clipped line writes zero pixels outside inset');
    Check(CountColor(Fb, Cyan) > 20, 'Clipped line draws inside inset');

    FbClear(Fb, Black);
    DrawRectOutline(Fb, 10, 10, 30, 30, Amber);
    CheckColorEq(FbGetPixel(Fb, 10, 10), Amber, 'Rect top-left');
    CheckColorEq(FbGetPixel(Fb, 30, 10), Amber, 'Rect top-right');
    CheckColorEq(FbGetPixel(Fb, 10, 30), Amber, 'Rect bottom-left');
    CheckColorEq(FbGetPixel(Fb, 30, 30), Amber, 'Rect bottom-right');
    CheckColorEq(FbGetPixel(Fb, 20, 20), Black, 'Rect center stays clear');
  Finally
    FbFree(Fb);
End;
End;

Procedure TestRaster2dSuite;
Begin
  RunTestGroup('raster2d');
  TestClipLine2D;
  TestBresenhamAndInset;
End;

End.
