
Unit mod_02_backface_culling;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
module_api;

Procedure RegisterBackfaceCullingModule;
Procedure RenderBackfaceCulling(
                                Var Fb: TFramebuffer;
                                Var State: TModuleState
);

Implementation

Uses 
clip3d,
math3d,
mesh,
raster2d;

Const 
  NEAR_CLIP_Z = 0.5;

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

Function MakeClipVertex(Const Pos: TVec3; Col: TColor32): TClipVertex;
Begin
  Result.Pos := Pos;
  Result.WorldPos := Pos;
  Result.Normal := Vec3(0.0, 0.0, -1.0);
  Result.U := 0.0;
  Result.V := 0.0;
  Result.Color := Col;
  Result.InvZ := 0.0;
End;

Procedure RenderBackfaceCulling(
                                Var Fb: TFramebuffer;
                                Var State: TModuleState
);

Var 
  BgCol, FrontCol, BackCol, DrawCol: TColor32;
  ModelMat, ProjMat: TMat4;
  ZCenter: Single;
  I, J, OutCount: Integer;
  Tri: TTriangle;
  V0, V1, V2: TVec3;
  InTri: TClipTri;
  OutTris: array[0..1] Of TClipTri;
  S0, S1, S2: TVec2;
  InvZ0, InvZ1, InvZ2: Single;
  Back: Boolean;
Begin
  EnsureCube;

  BgCol := ColorRGB(16, 20, 32);
  FrontCol := ColorRGB(90, 235, 145);
  BackCol := ColorRGB(185, 70, 70);
  FbClear(Fb, BgCol);

  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  ZCenter := 2.4 + 1.5 * Sin(State.TimeSec * 0.7);
  ModelMat := Mat4Mul(
              Mat4Translate(0.0, 0.0, ZCenter),
              Mat4Mul(Mat4RotY(State.TimeSec * 0.8), Mat4RotX(State.TimeSec * 0.45))
              );
  ProjMat := Mat4Perspective(
             Pi / 3.0, Fb.Width / Fb.Height, NEAR_CLIP_Z, 100.0
             );

  For I := 0 To High(CubeMesh.Triangles) Do
    Begin
      Tri := CubeMesh.Triangles[I];
      V0 := Mat4MulPoint(ModelMat, CubeMesh.Vertices[Tri.I0].Pos);
      V1 := Mat4MulPoint(ModelMat, CubeMesh.Vertices[Tri.I1].Pos);
      V2 := Mat4MulPoint(ModelMat, CubeMesh.Vertices[Tri.I2].Pos);

      Back := IsBackface(V0, V1, V2);
      If Back And (Not State.AltMode) Then
        Continue;

      If Back Then
        DrawCol := BackCol
      Else
        DrawCol := FrontCol;

      InTri[0] := MakeClipVertex(V0, DrawCol);
      InTri[1] := MakeClipVertex(V1, DrawCol);
      InTri[2] := MakeClipVertex(V2, DrawCol);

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

          DrawLine(Fb, Round(S0.X), Round(S0.Y), Round(S1.X), Round(S1.Y), DrawCol);
          DrawLine(Fb, Round(S1.X), Round(S1.Y), Round(S2.X), Round(S2.Y), DrawCol);
          DrawLine(Fb, Round(S2.X), Round(S2.Y), Round(S0.X), Round(S0.Y), DrawCol);
        End;
    End;
End;

Procedure RegisterBackfaceCullingModule;

Var 
  Desc: TModuleDesc;
Begin
  Desc.Id := 2;
  Desc.Name := '02_backface_culling';
  Desc.Title := 'Back-Face Culling & Near Clip';
  Desc.Summary := 'Cross/dot culling and Sutherland-Hodgman near-plane clip';
  Desc.Render := @RenderBackfaceCulling;
  RegisterModule(Desc);
End;

initialization
RegisterBackfaceCullingModule;

End.
