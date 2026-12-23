
Unit test_gouraud;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestGouraudSuite;

Implementation

Uses 
framebuffer,
lighting,
math3d,
mesh,
mod_06_gouraud_shading,
module_api,
raster_gouraud,
raster_z,
test_harness,
zbuffer;

Procedure TestSphereMesh;

Var 
  M: TMesh;
  I, BadNorm, BadDot, BadUV, BadWind: Integer;
  T: TTriangle;
  P0, P1, P2, FN, AvgN: TVec3;
Begin
  M := MeshCreateSphere(12, 16);
  CheckIntEq(Length(M.Vertices), 13 * 17, 'Sphere vertex count');
  Check(Length(M.Triangles) > 100, 'Sphere has > 100 triangles');

  BadNorm := 0;
  BadDot := 0;
  BadUV := 0;
  For I := 0 To High(M.Vertices) Do
    Begin
      If Abs(Vec3Len(M.Vertices[I].Normal) - 1.0) > 1e-4 Then
        Inc(BadNorm);
      If Vec3Dot(M.Vertices[I].Normal, M.Vertices[I].Pos) <= 0.99 Then
        Inc(BadDot);
      If (M.Vertices[I].U < -1e-5) Or (M.Vertices[I].U > 1.0 + 1e-5) Or
         (M.Vertices[I].V < -1e-5) Or (M.Vertices[I].V > 1.0 + 1e-5) Then
        Inc(BadUV);
    End;
  CheckIntEq(BadNorm, 0, 'Sphere normals are unit length');
  CheckIntEq(BadDot, 0, 'Sphere normals point outward');
  CheckIntEq(BadUV, 0, 'Sphere UVs are in [0..1]');

  BadWind := 0;
  For I := 0 To High(M.Triangles) Do
    Begin
      T := M.Triangles[I];
      P0 := M.Vertices[T.I0].Pos;
      P1 := M.Vertices[T.I1].Pos;
      P2 := M.Vertices[T.I2].Pos;
      FN := Vec3Cross(Vec3Sub(P1, P0), Vec3Sub(P2, P0));
      AvgN := Vec3Add(M.Vertices[T.I0].Normal,
              Vec3Add(M.Vertices[T.I1].Normal, M.Vertices[T.I2].Normal));
      If Vec3Dot(FN, AvgN) <= 0.0 Then
        Inc(BadWind);
    End;
  CheckIntEq(BadWind, 0, 'Sphere triangles have CW outward winding');
End;

Procedure TestTorusMesh;

Var 
  M: TMesh;
  I, BadNorm, BadWind: Integer;
  T: TTriangle;
  P0, P1, P2, FN, AvgN: TVec3;
Begin
  M := MeshCreateTorus(16, 12, 1.0, 0.3);
  CheckIntEq(Length(M.Vertices), 17 * 13, 'Torus vertex count');
  CheckIntEq(Length(M.Triangles), 16 * 12 * 2, 'Torus triangle count');

  BadNorm := 0;
  For I := 0 To High(M.Vertices) Do
    If Abs(Vec3Len(M.Vertices[I].Normal) - 1.0) > 1e-4 Then
      Inc(BadNorm);
  CheckIntEq(BadNorm, 0, 'Torus normals are unit length');

  BadWind := 0;
  For I := 0 To High(M.Triangles) Do
    Begin
      T := M.Triangles[I];
      P0 := M.Vertices[T.I0].Pos;
      P1 := M.Vertices[T.I1].Pos;
      P2 := M.Vertices[T.I2].Pos;
      FN := Vec3Cross(Vec3Sub(P1, P0), Vec3Sub(P2, P0));
      AvgN := Vec3Add(M.Vertices[T.I0].Normal,
              Vec3Add(M.Vertices[T.I1].Normal, M.Vertices[T.I2].Normal));
      If Vec3Dot(FN, AvgN) <= 0.0 Then
        Inc(BadWind);
    End;
  CheckIntEq(BadWind, 0, 'Torus triangles have CW outward winding');
End;

Procedure TestComputeVertexNormals;

Var 
  M: TMesh;
  N0, N1, N2: TVec3;
Begin
  M.Vertices := Nil;
  M.Triangles := Nil;
  SetLength(M.Vertices, 4);
  M.Vertices[0].Pos := Vec3(-1.0, 0.0, 0.0);
  M.Vertices[1].Pos := Vec3(0.0, 1.0, 0.0);
  M.Vertices[2].Pos := Vec3(0.0, -1.0, 0.0);
  M.Vertices[3].Pos := Vec3(1.0, 0.0, 1.0);

  SetLength(M.Triangles, 2);
  M.Triangles[0].I0 := 0;
  M.Triangles[0].I1 := 1;
  M.Triangles[0].I2 := 2;
  M.Triangles[1].I0 := 1;
  M.Triangles[1].I1 := 3;
  M.Triangles[1].I2 := 2;

  MeshComputeVertexNormals(M);
  N0 := M.Vertices[0].Normal;
  N1 := M.Vertices[1].Normal;
  N2 := M.Vertices[2].Normal;

  CheckFloatNear(Vec3Len(N0), 1.0, 1e-4, 'Shared vertex 0 unit normal');
  CheckFloatNear(Vec3Len(N1), 1.0, 1e-4, 'Shared vertex 1 unit normal');
  CheckFloatNear(N1.X, N2.X, 1e-4, 'Shared vertices match X');
  CheckFloatNear(N1.Z, N2.Z, 1e-4, 'Shared vertices match Z');
  Check(N1.X > 0.01, 'Bent quad averages X component at shared edge');
  Check(Abs(N1.Z) > 0.1, 'Bent quad preserves Z component');
End;

Procedure TestShadeLambertRGB;

Var 
  Light, BrightLight: TDirectionalLight;
  Base: TColor32;
  R, G, B: Single;
Begin
  Light := MakeDirectionalLight(
           Vec3(0.0, 0.0, -1.0), 0.2, 0.8, ColorRGB(255, 255, 255)
           );
  Base := ColorRGB(201, 101, 51);

  ShadeLambertRGB(Vec3(0.0, 0.0, -1.0), Light, Base, R, G, B);
  CheckFloatNear(R, 201.0, 1e-4, 'dot=1 gives full float R');
  CheckFloatNear(G, 101.0, 1e-4, 'dot=1 gives full float G');
  CheckFloatNear(B, 51.0, 1e-4, 'dot=1 gives full float B');

  ShadeLambertRGB(Vec3(1.0, 0.0, 0.0), Light, Base, R, G, B);
  CheckFloatNear(R, 40.2, 1e-3, 'dot=0 preserves fractional float R');
  CheckFloatNear(G, 20.2, 1e-3, 'dot=0 preserves fractional float G');
  CheckFloatNear(B, 10.2, 1e-3, 'dot=0 preserves fractional float B');

  ShadeLambertRGB(Vec3(0.0, 0.0, 1.0), Light, Base, R, G, B);
  CheckFloatNear(R, 40.2, 1e-3, 'dot<0 gives ambient floor');

  ShadeLambertRGB(Vec3(0.0, 0.8660254, -0.5), Light, Base, R, G, B);
  CheckFloatNear(R, 120.6, 1e-2, 'dot=0.5 gives float R=120.6');

  BrightLight := MakeDirectionalLight(
                 Vec3(0.0, 0.0, -1.0), 0.5, 2.0, ColorRGB(255, 255, 255)
                 );
  ShadeLambertRGB(Vec3(0.0, 0.0, -1.0), BrightLight, Base, R, G, B);
  CheckFloatNear(R, 201.0, 1e-4, 'Overbright clamps intensity to 1.0');
End;

Procedure TestGouraudRaster;

Var 
  Fb: TFramebuffer;
  Zb: TZBuffer;
  V0, V1, V2, N0, N1, N2: TScreenVertex;
  MidPx, NearPx: TColor32;
Begin
  FbInit(Fb, 128, 128);
  ZbInit(Zb, 128, 128);
  Try
    FbClear(Fb, ColorRGB(0, 0, 0));
    V0 := Default(TScreenVertex);
    V0.X := 64.0;
    V0.Y := 10.0;
    V0.InvZ := 0.25;
    V0.R := 255.0;

    V1 := Default(TScreenVertex);
    V1.X := 114.0;
    V1.Y := 110.0;
    V1.InvZ := 0.25;
    V1.G := 255.0;

    V2 := Default(TScreenVertex);
    V2.X := 14.0;
    V2.Y := 110.0;
    V2.InvZ := 0.25;
    V2.B := 255.0;

    FillTriangleGouraudZ(Fb, Zb, V0, V1, V2);
    MidPx := FbGetPixel(Fb, 64, 70);
    Check(
          (ColorR(MidPx) > 20) And (ColorR(MidPx) < 235),
    'Gouraud midpoint R strictly intermediate'
    );
    Check(
          (ColorG(MidPx) > 20) And (ColorG(MidPx) < 235),
    'Gouraud midpoint G strictly intermediate'
    );
    Check(
          (ColorB(MidPx) > 20) And (ColorB(MidPx) < 235),
    'Gouraud midpoint B strictly intermediate'
    );

    N0 := Default(TScreenVertex);
    N0.X := 44.0;
    N0.Y := 50.0;
    N0.InvZ := 0.5;
    N0.R := 255.0;
    N0.G := 255.0;
    N0.B := 255.0;
    N1 := N0;
    N1.X := 84.0;
    N2 := N0;
    N2.X := 64.0;
    N2.Y := 90.0;

    FillTriangleGouraudZ(Fb, Zb, N0, N1, N2);
    NearPx := FbGetPixel(Fb, 64, 70);
    CheckColorEq(
                 NearPx, ColorRGB(255, 255, 255), 'Near Gouraud occludes far'
    );
  Finally
    ZbFree(Zb);
    FbFree(Fb);
End;
End;

Procedure TestGouraudModule;

Var 
  Idx, IdIdx, I, NonBg, DiffCount: Integer;
  FbSmooth, FbFlat: TFramebuffer;
  State: TModuleState;
  BgCol: TColor32;
Begin
  RegisterGouraudModule;
  Check(
        FindModuleByNameOrId('06_gouraud_shading', Idx),
  '06_gouraud_shading found by name'
  );
  Check(
        FindModuleByNameOrId('6', IdIdx),
  '06_gouraud_shading found by id'
  );
  CheckIntEq(IdIdx, Idx, 'Name and id lookup match');

  BgCol := ColorRGB(12, 16, 26);
  FbInit(FbSmooth, 320, 240);
  FbInit(FbFlat, 320, 240);
  Try
    State := Default(TModuleState);
    State.TimeSec := 0.5;
    State.AltMode := False;
    RenderGouraud(FbSmooth, State);

    State.AltMode := True;
    RenderGouraud(FbFlat, State);

    NonBg := 0;
    DiffCount := 0;
    For I := 0 To High(FbSmooth.Pixels) Do
      Begin
        If FbSmooth.Pixels[I] <> BgCol Then
          Inc(NonBg);
        If FbSmooth.Pixels[I] <> FbFlat.Pixels[I] Then
          Inc(DiffCount);
      End;

    Check(NonBg > 2000, 'Gouraud renders > 2000 pixels');
    Check(DiffCount > 500, 'Gouraud differs from Flat mode');
  Finally
    FbFree(FbFlat);
    FbFree(FbSmooth);
End;
End;

Procedure TestGouraudSuite;
Begin
  RunTestGroup('gouraud');
  TestSphereMesh;
  TestTorusMesh;
  TestComputeVertexNormals;
  TestShadeLambertRGB;
  TestGouraudRaster;
  TestGouraudModule;
End;

End.
