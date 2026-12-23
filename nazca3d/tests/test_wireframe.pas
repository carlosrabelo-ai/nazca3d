
Unit test_wireframe;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestWireframeSuite;

Implementation

Uses 
framebuffer,
mod_01_wireframe,
module_api,
test_harness;

Procedure TestWireframeRegistration;

Var 
  Idx, IdIdx, DefIdx: Integer;
Begin
  RegisterWireframeModule;
  Check(FindModuleByNameOrId('01_wireframe', Idx), '01_wireframe found by name');
  Check(FindModuleByNameOrId('1', IdIdx), '01_wireframe found by id 1');
  CheckIntEq(IdIdx, Idx, 'Name and id lookup resolve to same index');
  DefIdx := GetDefaultModuleIndex;
  Check(GetModuleByIndex(DefIdx).Name = '01_wireframe',
                                        'Default module selects 01_wireframe');
End;

Procedure TestWireframeRenderAndInset;

Var 
  FbFull, FbInset: TFramebuffer;
  State: TModuleState;
  BgCol, EdgeCol, BoxCol: TColor32;
  NonBgFull, NonBgInset, OutsideEdge, DiffCount: Integer;
  X, Y, MinX, MinY, MaxX, MaxY, I: Integer;
Begin
  BgCol := ColorRGB(14, 18, 28);
  EdgeCol := ColorRGB(110, 235, 255);
  BoxCol := ColorRGB(245, 185, 55);

  FbInit(FbFull, 640, 480);
  FbInit(FbInset, 640, 480);
  Try
    State := Default(TModuleState);
    State.TimeSec := 0.25;
    State.AltMode := False;
    RenderWireframe(FbFull, State);

    State.AltMode := True;
    RenderWireframe(FbInset, State);

    NonBgFull := 0;
    NonBgInset := 0;
    DiffCount := 0;
    For I := 0 To High(FbFull.Pixels) Do
      Begin
        If FbFull.Pixels[I] <> BgCol Then
          Inc(NonBgFull);
        If FbInset.Pixels[I] <> BgCol Then
          Inc(NonBgInset);
        If FbFull.Pixels[I] <> FbInset.Pixels[I] Then
          Inc(DiffCount);
      End;

    Check(NonBgFull > 500, 'Full wireframe renders > 500 non-background pixels');
    Check(NonBgInset > 500, 'Inset wireframe renders > 500 non-background pixels');
    Check(DiffCount > 0, 'Inset clip toggle changes rendered frame');

    MinX := 640 Div 4;
    MinY := 480 Div 4;
    MaxX := (3 * 640) Div 4;
    MaxY := (3 * 480) Div 4;
    CheckColorEq(FbGetPixel(FbInset, MinX, MinY), BoxCol,
    'Inset clip box draws amber corner');

    OutsideEdge := 0;
    For Y := 0 To 479 Do
      For X := 0 To 639 Do
        If (FbGetPixel(FbInset, X, Y) = EdgeCol) And
           ((X < MinX) Or (X > MaxX) Or (Y < MinY) Or (Y > MaxY)) Then
          Inc(OutsideEdge);

    CheckIntEq(OutsideEdge, 0,
               'Zero cyan wireframe pixels escape Cohen-Sutherland inset box');
  Finally
    FbFree(FbFull);
    FbFree(FbInset);
End;
End;

Procedure TestWireframeSuite;
Begin
  RunTestGroup('wireframe');
  TestWireframeRegistration;
  TestWireframeRenderAndInset;
End;

End.
