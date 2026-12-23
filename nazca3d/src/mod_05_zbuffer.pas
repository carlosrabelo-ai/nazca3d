
Unit mod_05_zbuffer;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
module_api;

Procedure RegisterZBufferModule;
Procedure RenderZBuffer(Var Fb: TFramebuffer; Var State: TModuleState);

Implementation

Uses 
clip3d,
lighting,
math3d,
mesh,
mod_03_painters_algo,
raster_z,
zbuffer;

Const 
  NEAR_CLIP_Z = 0.2;

Var 
  CubeMesh: TMesh;
  CubeReady: Boolean = False;
  DepthBuf: TZBuffer;
  DepthBufReady: Boolean = False;

Procedure EnsureCube;
Begin
  If Not CubeReady Then
    Begin
      CubeMesh := MeshCreateCube;
      CubeReady := True;
    End;
End;

Procedure EnsureDepthBuf(Width, Height: Integer);
Begin
  If (Not DepthBufReady) Or
     (DepthBuf.Width <> Width) Or
     (DepthBuf.Height <> Height) Then
    Begin
      If DepthBufReady Then
        ZbFree(DepthBuf);
      ZbInit(DepthBuf, Width, Height);
      DepthBufReady := True;
    End
  Else
    ZbClear(DepthBuf);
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

Function MakeScreenVtx(Const S: TVec2; InvZ: Single): TScreenVertex;
Begin
  Result := Default(TScreenVertex);
  Result.X := S.X;
  Result.Y := S.Y;
  Result.InvZ := InvZ;
End;

Procedure DrawClippedTriZ(
                          Var Fb: TFramebuffer;
                          Var Zb: TZBuffer;
                          Const ProjMat: TMat4;
                          Const InTri: TClipTri;
                          Color: TColor32
);

Var 
  OutTris: array[0..1] Of TClipTri;
  OutCount, J: Integer;
  S0, S1, S2: TVec2;
  InvZ0, InvZ1, InvZ2: Single;
  SV0, SV1, SV2: TScreenVertex;
Begin
  ClipTriangleNearPlane(InTri, NEAR_CLIP_Z, OutTris, OutCount);
  For J := 0 To OutCount - 1 Do
    Begin
      If Not ProjectToScreen(
         OutTris[J][0].Pos, ProjMat, Fb.Width, Fb.Height, S0, InvZ0
         ) Then
        Continue;
      If Not ProjectToScreen(
         OutTris[J][1].Pos, ProjMat, Fb.Width, Fb.Height, S1, InvZ1
         ) Then
        Continue;
      If Not ProjectToScreen(
         OutTris[J][2].Pos, ProjMat, Fb.Width, Fb.Height, S2, InvZ2
         ) Then
        Continue;

      SV0 := MakeScreenVtx(S0, InvZ0);
      SV1 := MakeScreenVtx(S1, InvZ1);
      SV2 := MakeScreenVtx(S2, InvZ2);
      FillTriangleFlatZ(Fb, Zb, SV0, SV1, SV2, Color);
    End;
End;

Procedure DrawMeshZ(
                    Var Fb: TFramebuffer;
                    Var Zb: TZBuffer;
                    Const ProjMat, ModelMat: TMat4;
                    Const M: TMesh;
                    Const Light: TDirectionalLight
);

Var 
  I: Integer;
  Tri: TTriangle;
  V0, V1, V2, N: TVec3;
  Shaded: TColor32;
  InTri: TClipTri;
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
      DrawClippedTriZ(Fb, Zb, ProjMat, InTri, Shaded);
    End;
End;

Procedure RenderZBuffer(Var Fb: TFramebuffer; Var State: TModuleState);

Var 
  BgCol, Shaded: TColor32;
  ProjMat, CubeMat1, CubeMat2: TMat4;
  Light: TDirectionalLight;
  CyclicTris: array[0..2] Of TClipTri;
  I, K: Integer;
  N: TVec3;
Begin
  EnsureCube;

  BgCol := ColorRGB(12, 16, 24);
  FbClear(Fb, BgCol);
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  EnsureDepthBuf(Fb.Width, Fb.Height);

  ProjMat := Mat4Perspective(
             Pi / 3.0, Fb.Width / Fb.Height, NEAR_CLIP_Z, 100.0
             );
  Light := MakeDirectionalLight(
           Vec3(-0.4, 0.7, -0.6), 0.18, 0.82, ColorRGB(255, 255, 255)
           );

  CubeMat1 := Mat4Mul(
              Mat4Translate(-1.05, 0.0, 5.0),
              Mat4Mul(
              Mat4Scale(0.85, 0.85, 0.85),
              Mat4Mul(
              Mat4RotY(State.TimeSec * 0.75),
              Mat4RotX(State.TimeSec * 0.45)
              )
              )
              );
  DrawMeshZ(Fb, DepthBuf, ProjMat, CubeMat1, CubeMesh, Light);

  CubeMat2 := Mat4Mul(
              Mat4Translate(-0.35, 0.12, 5.0),
              Mat4Mul(
              Mat4Scale(0.85, 0.85, 0.85),
              Mat4Mul(
              Mat4RotY(-State.TimeSec * 0.6 + 0.8),
              Mat4RotX(State.TimeSec * 0.55)
              )
              )
              );
  DrawMeshZ(Fb, DepthBuf, ProjMat, CubeMat2, CubeMesh, Light);

  BuildCyclicOverlapTriangles(State.TimeSec * 0.45, CyclicTris);
  For I := 0 To 2 Do
    Begin
      For K := 0 To 2 Do
        Begin
          CyclicTris[I][K].Pos.X := CyclicTris[I][K].Pos.X + 1.45;
          CyclicTris[I][K].Pos.Z := CyclicTris[I][K].Pos.Z + 0.5;
        End;
      N := FaceNormal(
           CyclicTris[I][0].Pos,
           CyclicTris[I][1].Pos,
           CyclicTris[I][2].Pos
           );
      Shaded := ShadeLambert(N, Light, CyclicTris[I][0].Color);
      DrawClippedTriZ(Fb, DepthBuf, ProjMat, CyclicTris[I], Shaded);
    End;

  If State.AltMode Then
    ZbToGrayscale(DepthBuf, 1.0, 9.0, Fb);
End;

Procedure RegisterZBufferModule;

Var 
  Desc: TModuleDesc;
Begin
  Desc.Id := 5;
  Desc.Name := '05_zbuffer';
  Desc.Title := 'Z-Buffer (1/z Depth)';
  Desc.Summary := 
                  'Per-pixel inverse-depth buffer and hyperbolic interpolation';
  Desc.Render := @RenderZBuffer;
  RegisterModule(Desc);
End;

initialization
RegisterZBufferModule;

finalization
If DepthBufReady Then
  ZbFree(DepthBuf);

End.
