
Unit mod_01_wireframe;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
module_api;

Procedure RegisterWireframeModule;
Procedure RenderWireframe(Var Fb: TFramebuffer; Var State: TModuleState);

Implementation

Uses 
math3d,
mesh,
raster2d;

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

Procedure RenderWireframe(Var Fb: TFramebuffer; Var State: TModuleState);

Var 
  BgCol, EdgeCol, BoxCol: TColor32;
  ModelMat, ProjMat: TMat4;
  MinX, MinY, MaxX, MaxY: Integer;
  I: Integer;
  Tri: TTriangle;
  V0, V1, V2: TVec3;
  S0, S1, S2: TVec2;
  InvZ0, InvZ1, InvZ2: Single;
  Ok0, Ok1, Ok2: Boolean;
Begin
  EnsureCube;

  BgCol := ColorRGB(14, 18, 28);
  EdgeCol := ColorRGB(110, 235, 255);
  BoxCol := ColorRGB(245, 185, 55);
  FbClear(Fb, BgCol);

  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  If State.AltMode Then
    Begin
      MinX := Fb.Width Div 4;
      MinY := Fb.Height Div 4;
      MaxX := (3 * Fb.Width) Div 4;
      MaxY := (3 * Fb.Height) Div 4;
      DrawRectOutline(Fb, MinX, MinY, MaxX, MaxY, BoxCol);
    End
  Else
    Begin
      MinX := 0;
      MinY := 0;
      MaxX := Fb.Width - 1;
      MaxY := Fb.Height - 1;
    End;

  ModelMat := Mat4Mul(
              Mat4Translate(0.0, 0.0, 4.0),
              Mat4Mul(Mat4RotY(State.TimeSec * 0.9), Mat4RotX(State.TimeSec * 0.55))
              );
  ProjMat := Mat4Perspective(Pi / 3.0, Fb.Width / Fb.Height, 0.1, 100.0);

  For I := 0 To High(CubeMesh.Triangles) Do
    Begin
      Tri := CubeMesh.Triangles[I];
      V0 := Mat4MulPoint(ModelMat, CubeMesh.Vertices[Tri.I0].Pos);
      V1 := Mat4MulPoint(ModelMat, CubeMesh.Vertices[Tri.I1].Pos);
      V2 := Mat4MulPoint(ModelMat, CubeMesh.Vertices[Tri.I2].Pos);

      If (V0.Z <= 0.1) Or (V1.Z <= 0.1) Or (V2.Z <= 0.1) Then
        Continue;

      Ok0 := ProjectToScreen(V0, ProjMat, Fb.Width, Fb.Height, S0, InvZ0);
      Ok1 := ProjectToScreen(V1, ProjMat, Fb.Width, Fb.Height, S1, InvZ1);
      Ok2 := ProjectToScreen(V2, ProjMat, Fb.Width, Fb.Height, S2, InvZ2);
      If Not (Ok0 And Ok1 And Ok2) Then
        Continue;

      DrawLineClipped(
                      Fb, Round(S0.X), Round(S0.Y), Round(S1.X), Round(S1.Y),
      MinX, MinY, MaxX, MaxY, EdgeCol
      );
      DrawLineClipped(
                      Fb, Round(S1.X), Round(S1.Y), Round(S2.X), Round(S2.Y),
      MinX, MinY, MaxX, MaxY, EdgeCol
      );
      DrawLineClipped(
                      Fb, Round(S2.X), Round(S2.Y), Round(S0.X), Round(S0.Y),
      MinX, MinY, MaxX, MaxY, EdgeCol
      );
    End;
End;

Procedure RegisterWireframeModule;

Var 
  Desc: TModuleDesc;
Begin
  Desc.Id := 1;
  Desc.Name := '01_wireframe';
  Desc.Title := 'Wireframe & 2D Clipping';
  Desc.Summary := 'Perspective projection, 4x4 matrices, Bresenham, clip';
  Desc.Render := @RenderWireframe;
  RegisterModule(Desc);
End;

initialization
RegisterWireframeModule;

End.
