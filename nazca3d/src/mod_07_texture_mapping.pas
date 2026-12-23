
Unit mod_07_texture_mapping;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
module_api;

Procedure RegisterTextureMappingModule;
Procedure RenderTextureMapping(Var Fb: TFramebuffer; Var State: TModuleState);

Implementation

Uses 
clip3d,
math3d,
mesh,
raster_tex,
raster_z,
texture,
zbuffer;

Const 
  NEAR_CLIP_Z = 0.2;

Var 
  CubeMesh: TMesh;
  ChkTex: TTexture;
  GridTex: TTexture;
  AssetsReady: Boolean = False;
  DepthBuf: TZBuffer;
  DepthBufReady: Boolean = False;

Procedure EnsureAssets;
Begin
  If Not AssetsReady Then
    Begin
      CubeMesh := MeshCreateCube;
      ChkTex := TexCreateCheckerboard(
                128, 16, ColorRGB(235, 238, 245), ColorRGB(38, 52, 82)
                );
      GridTex := TexCreateUVGrid(128);
      AssetsReady := True;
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

Function MakeClipVtx(Const Pos: TVec3; U, V: Single): TClipVertex;
Begin
  Result.Pos := Pos;
  Result.WorldPos := Pos;
  Result.Normal := Vec3(0.0, 0.0, -1.0);
  Result.U := U;
  Result.V := V;
  Result.Color := ColorRGB(255, 255, 255);
  Result.InvZ := 0.0;
End;

Procedure FillScreenVtx(
                        out SV: TScreenVertex;
                        Const S: TVec2;
                        InvZ, U, V: Single
);
Begin
  SV := Default(TScreenVertex);
  SV.X := S.X;
  SV.Y := S.Y;
  SV.InvZ := InvZ;
  SV.U := U;
  SV.V := V;
End;

Procedure DrawClippedTexTri(
                            Var Fb: TFramebuffer;
                            Var Zb: TZBuffer;
                            Const ProjMat: TMat4;
                            Const InTri: TClipTri;
                            Const Tex: TTexture;
                            AffineMode: Boolean
);

Var 
  OutTris: array[0..1] Of TClipTri;
  OutCount, J: Integer;
  S0, S1, S2: TVec2;
  IZ0, IZ1, IZ2: Single;
  SV0, SV1, SV2: TScreenVertex;
Begin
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

      FillScreenVtx(SV0, S0, IZ0, OutTris[J][0].U, OutTris[J][0].V);
      FillScreenVtx(SV1, S1, IZ1, OutTris[J][1].U, OutTris[J][1].V);
      FillScreenVtx(SV2, S2, IZ2, OutTris[J][2].U, OutTris[J][2].V);

      If AffineMode Then
        FillTriangleTexAffineZ(Fb, Zb, SV0, SV1, SV2, Tex)
      Else
        FillTriangleTexPerspZ(Fb, Zb, SV0, SV1, SV2, Tex);
    End;
End;

Procedure DrawGroundQuad(
                         Var Fb: TFramebuffer;
                         Var Zb: TZBuffer;
                         Const ProjMat: TMat4;
                         Const Tex: TTexture;
                         AffineMode: Boolean
);

Var 
  P0, P1, P2, P3: TVec3;
  T0, T1: TClipTri;
Begin
  P0 := Vec3(-4.2, -1.2, 1.6);
  P1 := Vec3(-4.2, -1.2, 11.0);
  P2 := Vec3(4.2, -1.2, 11.0);
  P3 := Vec3(4.2, -1.2, 1.6);

  T0[0] := MakeClipVtx(P0, 0.0, 0.0);
  T0[1] := MakeClipVtx(P1, 0.0, 3.0);
  T0[2] := MakeClipVtx(P2, 3.0, 3.0);
  DrawClippedTexTri(Fb, Zb, ProjMat, T0, Tex, AffineMode);

  T1[0] := MakeClipVtx(P0, 0.0, 0.0);
  T1[1] := MakeClipVtx(P2, 3.0, 3.0);
  T1[2] := MakeClipVtx(P3, 3.0, 0.0);
  DrawClippedTexTri(Fb, Zb, ProjMat, T1, Tex, AffineMode);
End;

Procedure DrawTexturedCube(
                           Var Fb: TFramebuffer;
                           Var Zb: TZBuffer;
                           Const ProjMat, ModelMat: TMat4;
                           Const M: TMesh;
                           Const Tex: TTexture;
                           AffineMode: Boolean
);

Var 
  I: Integer;
  Tri: TTriangle;
  V0, V1, V2: TVec3;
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

      InTri[0] := MakeClipVtx(V0, M.Vertices[Tri.I0].U, M.Vertices[Tri.I0].V);
      InTri[1] := MakeClipVtx(V1, M.Vertices[Tri.I1].U, M.Vertices[Tri.I1].V);
      InTri[2] := MakeClipVtx(V2, M.Vertices[Tri.I2].U, M.Vertices[Tri.I2].V);
      DrawClippedTexTri(Fb, Zb, ProjMat, InTri, Tex, AffineMode);
    End;
End;

Procedure RenderTextureMapping(Var Fb: TFramebuffer; Var State: TModuleState);

Var 
  ProjMat, CubeMat: TMat4;
Begin
  EnsureAssets;

  FbClear(Fb, ColorRGB(14, 18, 28));
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  EnsureDepthBuf(Fb.Width, Fb.Height);

  ProjMat := Mat4Perspective(
             Pi / 3.0, Fb.Width / Fb.Height, NEAR_CLIP_Z, 100.0
             );

  DrawGroundQuad(Fb, DepthBuf, ProjMat, ChkTex, State.AltMode);

  CubeMat := Mat4Mul(
             Mat4Translate(0.0, 0.35, 4.4),
             Mat4Mul(
             Mat4Scale(0.95, 0.95, 0.95),
             Mat4Mul(
             Mat4RotY(State.TimeSec * 0.7),
             Mat4RotX(State.TimeSec * 0.45)
             )
             )
             );
  DrawTexturedCube(
                   Fb, DepthBuf, ProjMat, CubeMat, CubeMesh, GridTex, State.AltMode
  );
End;

Procedure RegisterTextureMappingModule;

Var 
  Desc: TModuleDesc;
Begin
  Desc.Id := 7;
  Desc.Name := '07_texture_mapping';
  Desc.Title := 'Texture Mapping (Affine vs Persp)';
  Desc.Summary := 
                  'UV texture mapping: PS1-style affine vs Quake-style perspective-correct';
  Desc.Render := @RenderTextureMapping;
  RegisterModule(Desc);
End;

initialization
RegisterTextureMappingModule;

finalization
If DepthBufReady Then
  ZbFree(DepthBuf);
If AssetsReady Then
  Begin
    TexFree(ChkTex);
    TexFree(GridTex);
  End;

End.
