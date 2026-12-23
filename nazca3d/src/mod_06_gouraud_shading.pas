
Unit mod_06_gouraud_shading;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
module_api;

Procedure RegisterGouraudModule;
Procedure RenderGouraud(Var Fb: TFramebuffer; Var State: TModuleState);

Implementation

Uses 
clip3d,
lighting,
math3d,
mesh,
raster_gouraud,
raster_z,
zbuffer;

Const 
  NEAR_CLIP_Z = 0.2;

Var 
  SphereMesh: TMesh;
  TorusMesh: TMesh;
  MeshesReady: Boolean = False;
  DepthBuf: TZBuffer;
  DepthBufReady: Boolean = False;

Procedure EnsureMeshes;
Begin
  If Not MeshesReady Then
    Begin
      SphereMesh := MeshCreateSphere(14, 20);
      TorusMesh := MeshCreateTorus(20, 12, 0.85, 0.32);
      MeshesReady := True;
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

Function MakeClipVtx(Const Pos, Norm: TVec3; Col: TColor32): TClipVertex;
Begin
  Result.Pos := Pos;
  Result.WorldPos := Pos;
  Result.Normal := Norm;
  Result.U := 0.0;
  Result.V := 0.0;
  Result.Color := Col;
  Result.InvZ := 0.0;
End;

Procedure FillScreenVtx(
                        out SV: TScreenVertex;
                        Const S: TVec2;
                        InvZ, R, G, B: Single
);
Begin
  SV := Default(TScreenVertex);
  SV.X := S.X;
  SV.Y := S.Y;
  SV.InvZ := InvZ;
  SV.R := R;
  SV.G := G;
  SV.B := B;
End;

Procedure DrawMeshGouraud(
                          Var Fb: TFramebuffer;
                          Var Zb: TZBuffer;
                          Const ProjMat, ModelMat: TMat4;
                          Const M: TMesh;
                          Const Light: TDirectionalLight;
                          FlatMode: Boolean
);

Var 
  I, J, OutCount: Integer;
  Tri: TTriangle;
  V0, V1, V2, N0, N1, N2, FN: TVec3;
  InTri: TClipTri;
  OutTris: array[0..1] Of TClipTri;
  S0, S1, S2: TVec2;
  IZ0, IZ1, IZ2: Single;
  R0, G0, B0, R1, G1, B1, R2, G2, B2: Single;
  SV0, SV1, SV2: TScreenVertex;
  FlatCol: TColor32;
Begin
  For I := 0 To High(M.Triangles) Do
    Begin
      Tri := M.Triangles[I];
      V0 := Mat4MulPoint(ModelMat, M.Vertices[Tri.I0].Pos);
      V1 := Mat4MulPoint(ModelMat, M.Vertices[Tri.I1].Pos);
      V2 := Mat4MulPoint(ModelMat, M.Vertices[Tri.I2].Pos);
      If IsBackface(V0, V1, V2) Then
        Continue;

      N0 := Vec3Normalize(Mat4MulDir(ModelMat, M.Vertices[Tri.I0].Normal));
      N1 := Vec3Normalize(Mat4MulDir(ModelMat, M.Vertices[Tri.I1].Normal));
      N2 := Vec3Normalize(Mat4MulDir(ModelMat, M.Vertices[Tri.I2].Normal));
      InTri[0] := MakeClipVtx(V0, N0, Tri.Color);
      InTri[1] := MakeClipVtx(V1, N1, Tri.Color);
      InTri[2] := MakeClipVtx(V2, N2, Tri.Color);

      ClipTriangleNearPlane(InTri, NEAR_CLIP_Z, OutTris, OutCount);
      For J := 0 To OutCount - 1 Do
        Begin
          If Not ProjectToScreen(
             OutTris[J][0].Pos, ProjMat, Fb.Width, Fb.Height, S0, IZ0
             ) Then
            Continue;
          If Not ProjectToScreen(
             OutTris[J][1].Pos, ProjMat, Fb.Width, Fb.Height, S1, IZ1
             ) Then
            Continue;
          If Not ProjectToScreen(
             OutTris[J][2].Pos, ProjMat, Fb.Width, Fb.Height, S2, IZ2
             ) Then
            Continue;

          If FlatMode Then
            Begin
              FN := FaceNormal(
                    OutTris[J][0].Pos, OutTris[J][1].Pos, OutTris[J][2].Pos
                    );
              FlatCol := ShadeLambert(FN, Light, Tri.Color);
              FillScreenVtx(SV0, S0, IZ0, 0.0, 0.0, 0.0);
              FillScreenVtx(SV1, S1, IZ1, 0.0, 0.0, 0.0);
              FillScreenVtx(SV2, S2, IZ2, 0.0, 0.0, 0.0);
              FillTriangleFlatZ(Fb, Zb, SV0, SV1, SV2, FlatCol);
            End
          Else
            Begin
              ShadeLambertRGB(OutTris[J][0].Normal, Light, Tri.Color, R0, G0, B0);
              ShadeLambertRGB(OutTris[J][1].Normal, Light, Tri.Color, R1, G1, B1);
              ShadeLambertRGB(OutTris[J][2].Normal, Light, Tri.Color, R2, G2, B2);
              FillScreenVtx(SV0, S0, IZ0, R0, G0, B0);
              FillScreenVtx(SV1, S1, IZ1, R1, G1, B1);
              FillScreenVtx(SV2, S2, IZ2, R2, G2, B2);
              FillTriangleGouraudZ(Fb, Zb, SV0, SV1, SV2);
            End;
        End;
    End;
End;

Procedure RenderGouraud(Var Fb: TFramebuffer; Var State: TModuleState);

Var 
  ProjMat, SphereMat, TorusMat: TMat4;
  Light: TDirectionalLight;
Begin
  EnsureMeshes;

  FbClear(Fb, ColorRGB(12, 16, 26));
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  EnsureDepthBuf(Fb.Width, Fb.Height);

  ProjMat := Mat4Perspective(
             Pi / 3.0, Fb.Width / Fb.Height, NEAR_CLIP_Z, 100.0
             );
  Light := MakeDirectionalLight(
           Vec3(-0.45, 0.65, -0.6), 0.16, 0.84, ColorRGB(255, 255, 255)
           );

  SphereMat := Mat4Mul(
               Mat4Translate(-1.4, 0.0, 4.8),
               Mat4Mul(
               Mat4RotY(State.TimeSec * 0.6),
               Mat4RotX(State.TimeSec * 0.35)
               )
               );
  DrawMeshGouraud(
                  Fb, DepthBuf, ProjMat, SphereMat, SphereMesh, Light, State.AltMode
  );

  TorusMat := Mat4Mul(
              Mat4Translate(1.4, 0.0, 5.0),
              Mat4Mul(
              Mat4RotY(-State.TimeSec * 0.75),
              Mat4RotX(State.TimeSec * 0.55 + 0.5)
              )
              );
  DrawMeshGouraud(
                  Fb, DepthBuf, ProjMat, TorusMat, TorusMesh, Light, State.AltMode
  );
End;

Procedure RegisterGouraudModule;

Var 
  Desc: TModuleDesc;
Begin
  Desc.Id := 6;
  Desc.Name := '06_gouraud_shading';
  Desc.Title := 'Gouraud Shading';
  Desc.Summary := 'Smooth per-vertex normals and bilinear RGB interpolation';
  Desc.Render := @RenderGouraud;
  RegisterModule(Desc);
End;

initialization
RegisterGouraudModule;

finalization
If DepthBufReady Then
  ZbFree(DepthBuf);

End.
