
Unit test_zbuffer;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestZBufferSuite;

Implementation

Uses 
framebuffer,
test_harness,
zbuffer;

Procedure TestZBufferBasics;

Var 
  Zb: TZBuffer;
Begin
  ZbInit(Zb, 16, 12);
  Try
    CheckIntEq(Zb.Width, 16, 'ZbInit sets Width');
    CheckIntEq(Zb.Height, 12, 'ZbInit sets Height');
    CheckIntEq(Length(Zb.InvZ), 192, 'ZbInit allocates InvZ buffer');
    CheckFloatNear(Zb.InvZ[0], 0.0, 1e-6, 'ZbInit clears InvZ[0] to 0');

    Check(Not ZbTestAndSet(Zb, -1, 0, 1.0), 'OOB X=-1 rejected');
    Check(Not ZbTestAndSet(Zb, 16, 0, 1.0), 'OOB X=16 rejected');
    Check(Not ZbTestAndSet(Zb, 0, -1, 1.0), 'OOB Y=-1 rejected');
    Check(Not ZbTestAndSet(Zb, 0, 12, 1.0), 'OOB Y=12 rejected');

    Check(ZbTestAndSet(Zb, 4, 5, 0.25), 'First write passes depth test');
    CheckFloatNear(Zb.InvZ[5 * 16 + 4], 0.25, 1e-6, 'Stored InvZ = 0.25');

    Check(Not ZbTestAndSet(Zb, 4, 5, 0.1), 'Farther write rejected');
    Check(Not ZbTestAndSet(Zb, 4, 5, 0.25), 'Equal write rejected');
    CheckFloatNear(Zb.InvZ[5 * 16 + 4], 0.25, 1e-6, 'InvZ unchanged');

    Check(ZbTestAndSet(Zb, 4, 5, 0.5), 'Closer write accepted');
    CheckFloatNear(Zb.InvZ[5 * 16 + 4], 0.5, 1e-6, 'Stored InvZ = 0.5');

    ZbClear(Zb);
    CheckFloatNear(Zb.InvZ[5 * 16 + 4], 0.0, 1e-6, 'ZbClear resets InvZ');
    Check(ZbTestAndSet(Zb, 4, 5, 0.1), 'Write passes after ZbClear');
  Finally
    ZbFree(Zb);
End;

CheckIntEq(Zb.Width, 0, 'ZbFree resets Width');
CheckIntEq(Zb.Height, 0, 'ZbFree resets Height');
CheckIntEq(Length(Zb.InvZ), 0, 'ZbFree clears InvZ array');
End;

Procedure TestZBufferGrayscale;

Var 
  Zb: TZBuffer;
  Fb: TFramebuffer;
  EmptyPx, FarPx, MidPx, NearPx, ClampPx: TColor32;
Begin
  ZbInit(Zb, 16, 16);
  FbInit(Fb, 16, 16);
  Try
    ZbTestAndSet(Zb, 1, 1, 1.0 / 9.0);
    ZbTestAndSet(Zb, 2, 1, 1.0 / 3.0);
    ZbTestAndSet(Zb, 3, 1, 1.0);
    ZbTestAndSet(Zb, 4, 1, 2.0);

    ZbToGrayscale(Zb, 1.0, 9.0, Fb);

    EmptyPx := FbGetPixel(Fb, 0, 1);
    FarPx := FbGetPixel(Fb, 1, 1);
    MidPx := FbGetPixel(Fb, 2, 1);
    NearPx := FbGetPixel(Fb, 3, 1);
    ClampPx := FbGetPixel(Fb, 4, 1);

    CheckColorEq(EmptyPx, ColorRGB(0, 0, 0), 'Empty InvZ renders black');
    CheckColorEq(FarPx, ColorRGB(0, 0, 0), 'ZFar pixel renders black');
    CheckIntEq(ColorR(MidPx), ColorG(MidPx), 'Mid pixel R = G');
    CheckIntEq(ColorG(MidPx), ColorB(MidPx), 'Mid pixel G = B');
    Check(ColorR(MidPx) > ColorR(FarPx), 'Mid brighter than far');
    Check(ColorR(MidPx) < ColorR(NearPx), 'Mid darker than near');
    CheckColorEq(NearPx, ColorRGB(255, 255, 255), 'ZNear renders white');
    CheckColorEq(ClampPx, ColorRGB(255, 255, 255), 'InvZ > near clamps');
  Finally
    FbFree(Fb);
    ZbFree(Zb);
End;
End;

Procedure TestZBufferSuite;
Begin
  RunTestGroup('zbuffer');
  TestZBufferBasics;
  TestZBufferGrayscale;
End;

End.
