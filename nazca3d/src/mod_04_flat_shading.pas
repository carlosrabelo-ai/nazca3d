
Unit mod_04_flat_shading;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
module_api;

Procedure RegisterFlatShadingModule;
Procedure RenderFlatShading(Var Fb: TFramebuffer; Var State: TModuleState);

Implementation

Uses 
clip3d,
lighting,
math3d,
mesh,
raster2d,
raster_flat,
sort_depth;

Const 
  NEAR_CLIP_Z = 0.2;

Var 
  CubeMesh: TMesh;
  PyramidMesh: TMesh;
  MeshesReady: Boolean = False;

Procedure EnsureMeshes;
Begin
  If Not MeshesReady Then
    Begin
      CubeMesh := MeshCreateCube;
      PyramidMesh := MeshCreatePyramid;
      MeshesReady := True;
    End;
End;

Function MakeVtx(Const Pos, Norm: TVec3; Col: TColor32): TClipVertex;
Begin
  Result.Pos := Pos;
  Result.WorldPos := Pos;
  Result.Normal := Norm;
  Result.U := 0.0;
  Result.V := 0.0;
  Result.Color := Col;
  Result.InvZ := 0.0;
End;

Procedure SubmitMesh(
                     Const M: TMesh;
                     Const ModelMat: TMat4;
                     Const Light: TDirectionalLight;
                     Var List: Array Of TSortedTri;
                     Var Count: Integer
);

Var 
  I, J, OutCount: Integer;
  Tri: TTriangle;
  V0, V1, V2, N: TVec3;
  Shaded: TColor32;
  InTri: TClipTri;
  OutTris: array[0..1] Of TClipTri;
Begin
  For I := 0 To High(M.Triangles) Do
    Begin
      Tri := M.Triangles[I];
      V0 := Mat4MulPoint(ModelMat, M.Vertices[Tri.I0].Pos);
      V1 := Mat4MulPoint(ModelMat, M.Vertices[Tri.I1].Pos);
      V2 := Mat4MulPoint(ModelMat, M.Vertices[Tri.I2].Pos);
      If IsBackface(V0, V1, V2) Then
        Continue;

      N := FaceNormal(V0, V1, V2);
      Shaded := ShadeLambert(N, Light, Tri.Color);
      InTri[0] := MakeVtx(V0, N, Shaded);
      InTri[1] := MakeVtx(V1, N, Shaded);
      InTri[2] := MakeVtx(V2, N, Shaded);

      ClipTriangleNearPlane(InTri, NEAR_CLIP_Z, OutTris, OutCount);
      For J := 0 To OutCount - 1 Do
        Begin
          If Count > High(List) Then
            Break;
          List[Count].Tri := OutTris[J];
          List[Count].AvgZ := ComputeAvgZ(OutTris[J]);
          List[Count].Color := Shaded;
          Inc(Count);
        End;
    End;
End;

Procedure RenderFlatShading(Var Fb: TFramebuffer; Var State: TModuleState);

Type 
  TSortedBuf = array[0..127] Of TSortedTri;

Var 
  BgCol, EdgeCol: TColor32;
  ProjMat, CubeMat, PyrMat: TMat4;
  Light: TDirectionalLight;
  Sorted: TSortedBuf;
  Count, I: Integer;
  S0, S1, S2: TVec2;
  InvZ0, InvZ1, InvZ2: Single;
Begin
  EnsureMeshes;

  BgCol := ColorRGB(14, 18, 28);
  FbClear(Fb, BgCol);
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  ProjMat := Mat4Perspective(
             Pi / 3.0, Fb.Width / Fb.Height, NEAR_CLIP_Z, 100.0
             );
  Light := MakeDirectionalLight(
           Vec3(-0.4, 0.7, -0.6), 0.18, 0.82, ColorRGB(255, 255, 255)
           );

  Sorted := Default(TSortedBuf);
  Count := 0;

  CubeMat := Mat4Mul(
             Mat4Translate(-1.45, 0.0, 5.2),
             Mat4Mul(
             Mat4Scale(0.85, 0.85, 0.85),
             Mat4Mul(
             Mat4RotY(State.TimeSec * 0.8),
             Mat4RotX(State.TimeSec * 0.5)
             )
             )
             );
  SubmitMesh(CubeMesh, CubeMat, Light, Sorted, Count);

  PyrMat := Mat4Mul(
            Mat4Translate(1.45, -0.1, 5.2),
            Mat4Mul(
            Mat4Scale(0.95, 0.95, 0.95),
            Mat4Mul(
            Mat4RotY(-State.TimeSec * 0.9 + 0.6),
            Mat4RotX(State.TimeSec * 0.35)
            )
            )
            );
  SubmitMesh(PyramidMesh, PyrMat, Light, Sorted, Count);

  SortTrianglesBackToFront(Sorted, Count);

  EdgeCol := ColorRGB(240, 244, 255);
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

      FillTriangleTopLeft(Fb, S0, S1, S2, Sorted[I].Color);
      If State.AltMode Then
        Begin
          DrawLine(Fb, Round(S0.X), Round(S0.Y), Round(S1.X), Round(S1.Y),
          EdgeCol);
          DrawLine(Fb, Round(S1.X), Round(S1.Y), Round(S2.X), Round(S2.Y),
          EdgeCol);
          DrawLine(Fb, Round(S2.X), Round(S2.Y), Round(S0.X), Round(S0.Y),
          EdgeCol);
        End;
    End;
End;

Procedure RegisterFlatShadingModule;

Var 
  Desc: TModuleDesc;
Begin
  Desc.Id := 4;
  Desc.Name := '04_flat_shading';
  Desc.Title := 'Flat Shading (Top-Left Scanline)';
  Desc.Summary := 
                  'Top-Left-rule scanline rasterization and Lambertian diffuse lighting';
  Desc.Render := @RenderFlatShading;
  RegisterModule(Desc);
End;

initialization
RegisterFlatShadingModule;

End.
