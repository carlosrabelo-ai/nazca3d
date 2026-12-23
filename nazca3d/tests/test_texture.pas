
Unit test_texture;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestTextureSuite;

Implementation

Uses 
framebuffer,
ppm,
SysUtils,
test_harness,
texture;

Procedure TestCheckerAndProcedural;

Var 
  Chk, Brick, Grid: TTexture;
  C1, C2: TColor32;
Begin
  C1 := ColorRGB(240, 240, 240);
  C2 := ColorRGB(30, 40, 60);
  Chk := TexCreateCheckerboard(32, 8, C1, C2);
  Brick := TexCreateBrick(32);
  Grid := TexCreateUVGrid(32);
  Try
    CheckColorEq(Chk.Pixels[0], C1, 'Checker (0,0) = C1');
    CheckColorEq(Chk.Pixels[8], C2, 'Checker (8,0) = C2');
    CheckColorEq(Chk.Pixels[8 * 32], C2, 'Checker (0,8) = C2');
    CheckColorEq(Chk.Pixels[8 * 32 + 8], C1, 'Checker (8,8) = C1');

    CheckIntEq(Brick.Width, 32, 'Brick width = 32');
    Check(Brick.Pixels[0] <> Brick.Pixels[32 + 1], 'Brick mortar != fill');

    CheckIntEq(Grid.Width, 32, 'UV grid width = 32');
    Check(Grid.Pixels[0] <> Grid.Pixels[10 * 32 + 10], 'UV border != cell');
  Finally
    TexFree(Grid);
    TexFree(Brick);
    TexFree(Chk);
End;
End;

Procedure TestWrapSampling;

Var 
  Tex: TTexture;
  ColA, ColB, ColC, ColD: TColor32;
Begin
  ColA := ColorRGB(255, 0, 0);
  ColB := ColorRGB(0, 255, 0);
  ColC := ColorRGB(0, 0, 255);
  ColD := ColorRGB(255, 255, 0);

  TexInit(Tex, 4, 4);
  Try
    Tex.Pixels[0] := ColA;
    Tex.Pixels[1] := ColB;
    Tex.Pixels[2] := ColC;
    Tex.Pixels[3] := ColD;

    CheckColorEq(
                 TexSampleNearest(Tex, 0.1, 0.1), ColA, 'Sample (0.1,0.1) = ColA'
    );
    CheckColorEq(
                 TexSampleNearest(Tex, 1.3, 0.1), ColB, 'Wrap 1.3 -> 0.3 = ColB'
    );
    CheckColorEq(
                 TexSampleNearest(Tex, -0.2, 0.1), ColD, 'Wrap -0.2 -> 0.8 = ColD'
    );
    CheckColorEq(
                 TexSampleNearest(Tex, 0.6, 2.1), ColC, 'Wrap (0.6,2.1) = ColC'
    );
  Finally
    TexFree(Tex);
End;

Tex.Width := 0;
Tex.Height := 0;
Tex.Pixels := Nil;
CheckIntEq(Integer(TexSampleNearest(Tex, 0.5, 0.5)), 0, 'Empty tex = 0');
End;

Procedure TestPPMRoundTrip;

Var 
  Fb: TFramebuffer;
  Tex: TTexture;
  ErrMsg, TmpPath: String;
  I, Mismatches: Integer;
Begin
  TmpPath := '/tmp/nazca3d_test_roundtrip.ppm';
  FbInit(Fb, 8, 6);
  Tex.Width := 0;
  Tex.Height := 0;
  Tex.Pixels := Nil;
  Try
    FbRenderTestCard(Fb);
    Check(PpmWriteFile(Fb, TmpPath, ErrMsg), 'Write roundtrip PPM');
    Check(TexLoadPPM(TmpPath, Tex, ErrMsg), 'Load roundtrip PPM');
    CheckIntEq(Tex.Width, 8, 'Loaded PPM width = 8');
    CheckIntEq(Tex.Height, 6, 'Loaded PPM height = 6');

    Mismatches := 0;
    If Length(Tex.Pixels) = Length(Fb.Pixels) Then
      Begin
        For I := 0 To High(Fb.Pixels) Do
          If Fb.Pixels[I] <> Tex.Pixels[I] Then
            Inc(Mismatches);
      End
    Else
      Mismatches := Length(Fb.Pixels);
    CheckIntEq(Mismatches, 0, 'PPM round-trip preserves exact pixels');

    Check(
          Not TexLoadPPM('/tmp/nazca3d_missing.ppm', Tex, ErrMsg),
    'Missing PPM returns False'
    );
  Finally
    If FileExists(TmpPath) Then
      DeleteFile(TmpPath);
    TexFree(Tex);
    FbFree(Fb);
End;
End;

Procedure TestTextureSuite;
Begin
  RunTestGroup('texture');
  TestCheckerAndProcedural;
  TestWrapSampling;
  TestPPMRoundTrip;
End;

End.
