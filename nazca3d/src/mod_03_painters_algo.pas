
Unit mod_03_painters_algo;

{$MODE OBJFPC}{$H+}

Interface

Uses 
clip3d,
framebuffer,
module_api;

Procedure RegisterPaintersModule;
Procedure BuildCyclicOverlapTriangles(
                                      AngleRad: Single;
                                      out Tris: Array Of TClipTri
);
Procedure RenderPainters(Var Fb: TFramebuffer; Var State: TModuleState);

Implementation

Uses 
math3d,
mesh,
raster_simple,
sort_depth;

Const 
  NEAR_CLIP_Z = 0.2;

Var 
  CubeMesh: TMesh;
  CubeReady: Boolean = False;

Procedure EnsureCube;
Begin
  If Not CubeReady Then
    Begin
      CubeMesh := MeshCreateCube;
      CubeReady := True;
    End;
End;

Function MakeVtx(Const Pos: TVec3; Col: TColor32): TClipVertex;
Begin
  Result.Pos := Pos;
  Result.WorldPos := Pos;
  Result.Normal := Vec3(0.0, 0.0, -1.0);
  Result.U := 0.0;
  Result.V := 0.0;
  Result.Color := Col;
  Result.InvZ := 0.0;
End;

Procedure BuildCyclicOverlapTriangles(
                                      AngleRad: Single;
                                      out Tris: Array Of TClipTri
);

Var 
  K: Integer;
  A, CA, SA: Single;
  R, T, P0, P1, P2: TVec3;
  Cols: array[0..2] Of TColor32;
Begin
  Cols[0] := ColorRGB(235, 80, 80);
  Cols[1] := ColorRGB(80, 225, 115);
  Cols[2] := ColorRGB(80, 145, 245);

  For K := 0 To 2 Do
    Begin
      If K > High(Tris) Then
        Break;
      A := AngleRad + K * (2.0 * Pi / 3.0);
      CA := Cos(A);
      SA := Sin(A);
      R := Vec3(CA, SA, 0.0);
      T := Vec3(-SA, CA, 0.0);

      P0 := Vec3Add(Vec3Scale(R, -0.45), Vec3Scale(T, -0.15));
      P0.Z := 3.4;
      P1 := Vec3Add(Vec3Scale(R, 0.35), Vec3Scale(T, 1.05));
      P1.Z := 4.0;
      P2 := Vec3Add(Vec3Scale(R, 1.45), Vec3Scale(T, -0.25));
      P2.Z := 4.6;

      Tris[K][0] := MakeVtx(P0, Cols[K]);
      Tris[K][1] := MakeVtx(P1, Cols[K]);
      Tris[K][2] := MakeVtx(P2, Cols[K]);
    End;
End;

Procedure PushClippedTri(
                         Var List: Array Of TSortedTri;
                         Var Count: Integer;
                         Const InTri: TClipTri;
                         Color: TColor32
);

Var 
  OutTris: array[0..1] Of TClipTri;
  OutCount, J: Integer;
Begin
  ClipTriangleNearPlane(InTri, NEAR_CLIP_Z, OutTris, OutCount);
  For J := 0 To OutCount - 1 Do
    Begin
      If Count > High(List) Then
        Break;
      List[Count].Tri := OutTris[J];
      List[Count].AvgZ := ComputeAvgZ(OutTris[J]);
      List[Count].Color := Color;
      Inc(Count);
    End;
End;

Procedure RenderPainters(Var Fb: TFramebuffer; Var State: TModuleState);

Type 
  TSortedBuf = array[0..127] Of TSortedTri;

Var 
  BgCol: TColor32;
  ProjMat, ModelMat: TMat4;
  Sorted: TSortedBuf;
  CyclicTris: array[0..2] Of TClipTri;
  Count, CIdx, I: Integer;
  CubeAngle, OrbitX, OrbitY, OrbitZ: Single;
  Tri: TTriangle;
  V0, V1, V2: TVec3;
  InTri: TClipTri;
  S0, S1, S2: TVec2;
  InvZ0, InvZ1, InvZ2: Single;
Begin
  EnsureCube;

  BgCol := ColorRGB(14, 16, 26);
  FbClear(Fb, BgCol);
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  ProjMat := Mat4Perspective(
             Pi / 3.0, Fb.Width / Fb.Height, NEAR_CLIP_Z, 100.0
             );
  Sorted := Default(TSortedBuf);
  Count := 0;

  If State.AltMode Then
    Begin
      BuildCyclicOverlapTriangles(State.TimeSec * 0.45, CyclicTris);
      For I := 0 To 2 Do
        PushClippedTri(Sorted, Count, CyclicTris[I], CyclicTris[I][0].Color);
    End
  Else
    Begin
      For CIdx := 0 To 2 Do
        Begin
          CubeAngle := State.TimeSec * 0.65 + CIdx * (2.0 * Pi / 3.0);
          OrbitX := 1.6 * Cos(CubeAngle);
          OrbitY := 0.35 * Sin(CubeAngle * 1.5);
          OrbitZ := 5.6 + 1.8 * Sin(CubeAngle);
          ModelMat := Mat4Mul(
                      Mat4Translate(OrbitX, OrbitY, OrbitZ),
                      Mat4Mul(
                      Mat4Scale(0.72, 0.72, 0.72),
                      Mat4Mul(
                      Mat4RotY(State.TimeSec * 0.9 + CIdx),
                      Mat4RotX(State.TimeSec * 0.55)
                      )
                      )
                      );

          For I := 0 To High(CubeMesh.Triangles) Do
            Begin
              Tri := CubeMesh.Triangles[I];
              V0 := Mat4MulPoint(ModelMat, CubeMesh.Vertices[Tri.I0].Pos);
              V1 := Mat4MulPoint(ModelMat, CubeMesh.Vertices[Tri.I1].Pos);
              V2 := Mat4MulPoint(ModelMat, CubeMesh.Vertices[Tri.I2].Pos);
              If IsBackface(V0, V1, V2) Then
                Continue;

              InTri[0] := MakeVtx(V0, Tri.Color);
              InTri[1] := MakeVtx(V1, Tri.Color);
              InTri[2] := MakeVtx(V2, Tri.Color);
              PushClippedTri(Sorted, Count, InTri, Tri.Color);
            End;
        End;
    End;

  SortTrianglesBackToFront(Sorted, Count);

  For I := 0 To Count - 1 Do
    Begin
      If Not ProjectToScreen(
         Sorted[I].Tri[0].Pos, ProjMat, Fb.Width, Fb.Height, S0, InvZ0
         ) Then
        Continue;
      If Not ProjectToScreen(
         Sorted[I].Tri[1].Pos, ProjMat, Fb.Width, Fb.Height, S1, InvZ1
         ) Then
        Continue;
      If Not ProjectToScreen(
         Sorted[I].Tri[2].Pos, ProjMat, Fb.Width, Fb.Height, S2, InvZ2
         ) Then
        Continue;

      FillTriangleFlatSimple(Fb, S0, S1, S2, Sorted[I].Color);
    End;
End;

Procedure RegisterPaintersModule;

Var 
  Desc: TModuleDesc;
Begin
  Desc.Id := 3;
  Desc.Name := '03_painters_algo';
  Desc.Title := 'Painter''s Algorithm (QuickSort)';
  Desc.Summary := 'Back-to-front depth sorting and cyclic-overlap limitation';
  Desc.Render := @RenderPainters;
  RegisterModule(Desc);
End;

initialization
RegisterPaintersModule;

End.
