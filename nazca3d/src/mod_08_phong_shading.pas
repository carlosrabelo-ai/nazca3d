
Unit mod_08_phong_shading;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
module_api;

Procedure RegisterPhongModule;
Procedure RenderPhong(Var Fb: TFramebuffer; Var State: TModuleState);

Implementation

Uses 
clip3d,
lighting,
math3d,
mesh,
raster_gouraud,
raster_phong,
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
      SphereMesh := MeshCreateSphere(8, 12);
      TorusMesh := MeshCreateTorus(14, 8, 0.85, 0.32);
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

Procedure DrawMeshPhong(
                        Var Fb: TFramebuffer;
                        Var Zb: TZBuffer;
                        Const ProjMat, ModelMat: TMat4;
                        Const M: TMesh;
                        Const CamPos: TVec3;
                        Const Light: TDirectionalLight;
                        Const Mat: TPhongMaterial;
                        GouraudMode: Boolean
);

Var 
  I, J, K, OutCount: Integer;
  Tri: TTriangle;
  V0, V1, V2, N0, N1, N2: TVec3;
  InTri: TClipTri;
  OutTris: array[0..1] Of TClipTri;
  S: array[0..2] Of TVec2;
  IZ: array[0..2] Of Single;
  SV: array[0..2] Of TScreenVertex;
  C: TColor32;
  Ok: Boolean;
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
      InTri[0] := MakeClipVtx(V0, N0, Mat.BaseColor);
      InTri[1] := MakeClipVtx(V1, N1, Mat.BaseColor);
      InTri[2] := MakeClipVtx(V2, N2, Mat.BaseColor);

      ClipTriangleNearPlane(InTri, NEAR_CLIP_Z, OutTris, OutCount);
      For J := 0 To OutCount - 1 Do
        Begin
          Ok := True;
          For K := 0 To 2 Do
            If Not ProjectToScreen(
               OutTris[J][K].Pos, ProjMat, Fb.Width, Fb.Height, S[K], IZ[K]
               ) Then
              Begin
                Ok := False;
                Break;
              End;
          If Not Ok Then
            Continue;

          For K := 0 To 2 Do
            Begin
              SV[K] := Default(TScreenVertex);
              SV[K].X := S[K].X;
              SV[K].Y := S[K].Y;
              SV[K].InvZ := IZ[K];
              SV[K].NX := OutTris[J][K].Normal.X;
              SV[K].NY := OutTris[J][K].Normal.Y;
              SV[K].NZ := OutTris[J][K].Normal.Z;
              SV[K].WX := OutTris[J][K].Pos.X;
              SV[K].WY := OutTris[J][K].Pos.Y;
              SV[K].WZ := OutTris[J][K].Pos.Z;
              If GouraudMode Then
                Begin
                  C := ShadePhong(
                       OutTris[J][K].Pos, OutTris[J][K].Normal, CamPos, Light, Mat
                       );
                  SV[K].R := ColorR(C);
                  SV[K].G := ColorG(C);
                  SV[K].B := ColorB(C);
                End;
            End;

          If GouraudMode Then
            FillTriangleGouraudZ(Fb, Zb, SV[0], SV[1], SV[2])
          Else
            FillTrianglePhongZ(
                               Fb, Zb, SV[0], SV[1], SV[2], CamPos, Light, Mat
            );
        End;
    End;
End;

Procedure RenderPhong(Var Fb: TFramebuffer; Var State: TModuleState);

Var 
  ProjMat, SphereMat, TorusMat: TMat4;
  CamPos: TVec3;
  Light: TDirectionalLight;
  SphereMatP, TorusMatP: TPhongMaterial;
Begin
  EnsureMeshes;

  FbClear(Fb, ColorRGB(10, 14, 22));
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  EnsureDepthBuf(Fb.Width, Fb.Height);

  ProjMat := Mat4Perspective(
             Pi / 3.0, Fb.Width / Fb.Height, NEAR_CLIP_Z, 100.0
             );
  CamPos := Vec3(0.0, 0.0, 0.0);
  Light := MakeDirectionalLight(
           Vec3(-0.35, 0.55, -0.75), 0.14, 0.72, ColorRGB(255, 250, 240)
           );
  SphereMatP := MakePhongMaterial(
                ColorRGB(50, 120, 225), ColorRGB(255, 255, 255),
                0.14, 0.72, 0.85, 48.0
                );
  TorusMatP := MakePhongMaterial(
               ColorRGB(220, 90, 75), ColorRGB(255, 248, 235),
               0.14, 0.72, 0.85, 48.0
               );

  SphereMat := Mat4Mul(
               Mat4Translate(-1.35, 0.0, 4.8),
               Mat4Mul(
               Mat4RotY(State.TimeSec * 0.55),
               Mat4RotX(State.TimeSec * 0.35)
               )
               );
  DrawMeshPhong(
                Fb, DepthBuf, ProjMat, SphereMat, SphereMesh,
                CamPos, Light, SphereMatP, State.AltMode
  );

  TorusMat := Mat4Mul(
              Mat4Translate(1.35, 0.0, 5.0),
              Mat4Mul(
              Mat4RotY(-State.TimeSec * 0.7),
              Mat4RotX(State.TimeSec * 0.5 + 0.55)
              )
              );
  DrawMeshPhong(
                Fb, DepthBuf, ProjMat, TorusMat, TorusMesh,
                CamPos, Light, TorusMatP, State.AltMode
  );
End;

Procedure RegisterPhongModule;

Var 
  Desc: TModuleDesc;
Begin
  Desc.Id := 8;
  Desc.Name := '08_phong_shading';
  Desc.Title := 'Phong Shading (Per-Pixel Specular)';
  Desc.Summary := 
                  'Perspective-correct normal interpolation and specular highlights';
  Desc.Render := @RenderPhong;
  RegisterModule(Desc);
End;

initialization
RegisterPhongModule;

finalization
If DepthBufReady Then
  ZbFree(DepthBuf);

End.
