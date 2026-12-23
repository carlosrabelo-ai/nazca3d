
Unit test_clip3d;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestClip3dSuite;

Implementation

Uses 
clip3d,
framebuffer,
math3d,
mesh,
mod_02_backface_culling,
module_api,
test_harness;

Procedure TestFaceNormalAndCulling;

Var 
  V0, V1, V2, N: TVec3;
  Cube: TMesh;
  TMat: TMat4;
  I, VisibleCount, CulledCount: Integer;
  T: TTriangle;
  P0, P1, P2: TVec3;
Begin
  V0 := Vec3(-1.0, -1.0, 5.0);
  V1 := Vec3(-1.0, 1.0, 5.0);
  V2 := Vec3(1.0, 1.0, 5.0);

  N := FaceNormal(V0, V1, V2);
  CheckFloatNear(N.X, 0.0, 1e-5, 'Front CW normal X');
  CheckFloatNear(N.Y, 0.0, 1e-5, 'Front CW normal Y');
  CheckFloatNear(N.Z, -1.0, 1e-5, 'Front CW normal Z');
  Check(Not IsBackface(V0, V1, V2), 'Front CW triangle is visible');

  N := FaceNormal(V0, V2, V1);
  CheckFloatNear(N.Z, 1.0, 1e-5, 'Reversed CCW normal Z');
  Check(IsBackface(V0, V2, V1), 'Reversed CCW triangle is culled');

  Check(IsBackface(
        Vec3(0.0, 0.0, 2.0),
  Vec3(0.0, 1.0, 2.0),
  Vec3(0.0, 0.0, 5.0)
  ), 'Edge-on triangle (dot = 0) is culled');

  Cube := MeshCreateCube;
  TMat := Mat4Translate(0.0, 0.0, 5.0);
  VisibleCount := 0;
  CulledCount := 0;
  For I := 0 To High(Cube.Triangles) Do
    Begin
      T := Cube.Triangles[I];
      P0 := Mat4MulPoint(TMat, Cube.Vertices[T.I0].Pos);
      P1 := Mat4MulPoint(TMat, Cube.Vertices[T.I1].Pos);
      P2 := Mat4MulPoint(TMat, Cube.Vertices[T.I2].Pos);
      If IsBackface(P0, P1, P2) Then
        Inc(CulledCount)
      Else
        Inc(VisibleCount);
    End;
  CheckIntEq(VisibleCount, 2, 'Centered cube has 2 visible front triangles');
  CheckIntEq(CulledCount, 10, 'Centered cube culls 10 triangles');
End;

Function MakeVtx(X, Y, Z, U, V: Single; Col: TColor32): TClipVertex;
Begin
  Result.Pos := Vec3(X, Y, Z);
  Result.WorldPos := Vec3(X, Y, Z + 10.0);
  Result.Normal := Vec3(0.0, 0.0, -1.0);
  Result.U := U;
  Result.V := V;
  Result.Color := Col;
  Result.InvZ := 0.0;
End;

Procedure TestLerpAndNearClip;

Var 
  A, B, Mid: TClipVertex;
  Tri: TClipTri;
  OutTris: array[0..1] Of TClipTri;
  OutCount, I, J: Integer;
  ZNear: Single;
  FoundMid: Boolean;
  N: TVec3;
Begin
  ZNear := 1.0;
  A := MakeVtx(-1.0, 0.0, -1.0, 0.0, 0.2, ColorRGB(0, 100, 200));
  B := MakeVtx(1.0, 2.0, 3.0, 1.0, 0.6, ColorRGB(200, 100, 0));
  Mid := LerpClipVertex(A, B, 0.5);
  CheckFloatNear(Mid.Pos.X, 0.0, 1e-5, 'Lerp Pos X');
  CheckFloatNear(Mid.Pos.Y, 1.0, 1e-5, 'Lerp Pos Y');
  CheckFloatNear(Mid.Pos.Z, 1.0, 1e-5, 'Lerp Pos Z');
  CheckFloatNear(Mid.U, 0.5, 1e-5, 'Lerp U');
  CheckFloatNear(Mid.V, 0.4, 1e-5, 'Lerp V');
  CheckColorEq(Mid.Color, ColorRGB(100, 100, 100), 'Lerp Color');

  Tri[0] := MakeVtx(-1.0, -1.0, 2.0, 0.0, 1.0, ColorRGB(255, 0, 0));
  Tri[1] := MakeVtx(0.0, 1.0, 3.0, 0.5, 0.0, ColorRGB(0, 255, 0));
  Tri[2] := MakeVtx(1.0, -1.0, 4.0, 1.0, 1.0, ColorRGB(0, 0, 255));
  ClipTriangleNearPlane(Tri, ZNear, OutTris, OutCount);
  CheckIntEq(OutCount, 1, 'All in front yields 1 triangle');
  CheckFloatNear(OutTris[0][0].Pos.Z, 2.0, 1e-5, 'Unclipped v0 Z');
  CheckFloatNear(OutTris[0][2].Pos.Z, 4.0, 1e-5, 'Unclipped v2 Z');

  Tri[0] := MakeVtx(-1.0, -1.0, -2.0, 0.0, 0.0, ColorRGB(255, 0, 0));
  Tri[1] := MakeVtx(0.0, 1.0, 0.0, 0.5, 0.0, ColorRGB(0, 255, 0));
  Tri[2] := MakeVtx(1.0, -1.0, 0.5, 1.0, 0.0, ColorRGB(0, 0, 255));
  ClipTriangleNearPlane(Tri, ZNear, OutTris, OutCount);
  CheckIntEq(OutCount, 0, 'All behind yields 0 triangles');

  Tri[0] := MakeVtx(0.0, 0.0, -1.0, 0.0, 0.0, ColorRGB(0, 0, 0));
  Tri[1] := MakeVtx(-1.0, 1.0, 3.0, 1.0, 0.0, ColorRGB(200, 0, 0));
  Tri[2] := MakeVtx(1.0, 1.0, 3.0, 1.0, 1.0, ColorRGB(0, 200, 0));
  ClipTriangleNearPlane(Tri, ZNear, OutTris, OutCount);
  CheckIntEq(OutCount, 2, '1 vertex behind yields 2 triangles');
  FoundMid := False;
  For I := 0 To OutCount - 1 Do
    For J := 0 To 2 Do
      Begin
        Check(OutTris[I][J].Pos.Z >= ZNear - 1e-5, 'Clipped vtx >= ZNear');
        If (Abs(OutTris[I][J].Pos.Z - ZNear) < 1e-4) And
           (Abs(OutTris[I][J].U - 0.5) < 1e-4) Then
          FoundMid := True;
      End;
  Check(FoundMid, '1-behind clip interpolates U = 0.5 at ZNear');

  Tri[0] := MakeVtx(-1.0, -1.0, 0.0, 0.0, 1.0, ColorRGB(0, 0, 0));
  Tri[1] := MakeVtx(0.0, 1.0, 2.0, 1.0, 0.0, ColorRGB(255, 255, 255));
  Tri[2] := MakeVtx(1.0, -1.0, 0.0, 0.0, 1.0, ColorRGB(0, 0, 0));
  ClipTriangleNearPlane(Tri, ZNear, OutTris, OutCount);
  CheckIntEq(OutCount, 1, '2 vertices behind yields 1 triangle');
  CheckFloatNear(OutTris[0][0].Pos.Z, ZNear, 1e-5, '2-behind v0 Z = ZNear');
  CheckFloatNear(OutTris[0][0].U, 0.5, 1e-5, '2-behind v0 U = 0.5');
  CheckFloatNear(OutTris[0][2].Pos.Z, ZNear, 1e-5, '2-behind v2 Z = ZNear');
  CheckFloatNear(OutTris[0][2].U, 0.5, 1e-5, '2-behind v2 U = 0.5');
  N := FaceNormal(OutTris[0][0].Pos, OutTris[0][1].Pos, OutTris[0][2].Pos);
  Check(N.Z < 0.0, '2-behind clip preserves CW front winding');
End;

Procedure TestBackfaceModule;

Var 
  Idx, IdIdx, I: Integer;
  FbCulled, FbUnculled, FbNear: TFramebuffer;
  State: TModuleState;
  BgCol, BackCol: TColor32;
  NonBgCulled, NonBgUnculled, NonBgNear: Integer;
  RedCulled, RedUnculled: Integer;
Begin
  RegisterBackfaceCullingModule;
  Check(FindModuleByNameOrId('02_backface_culling', Idx),
  '02_backface_culling found by name');
  Check(FindModuleByNameOrId('2', IdIdx), '02_backface_culling found by id');
  CheckIntEq(IdIdx, Idx, 'Name and id lookup match');

  BgCol := ColorRGB(16, 20, 32);
  BackCol := ColorRGB(185, 70, 70);
  FbInit(FbCulled, 320, 240);
  FbInit(FbUnculled, 320, 240);
  FbInit(FbNear, 320, 240);
  Try
    State := Default(TModuleState);
    State.TimeSec := 0.5;
    State.AltMode := False;
    RenderBackfaceCulling(FbCulled, State);

    State.AltMode := True;
    RenderBackfaceCulling(FbUnculled, State);

    State.TimeSec := (1.5 * Pi) / 0.7;
    State.AltMode := True;
    RenderBackfaceCulling(FbNear, State);

    NonBgCulled := 0;
    NonBgUnculled := 0;
    NonBgNear := 0;
    RedCulled := 0;
    RedUnculled := 0;
    For I := 0 To High(FbCulled.Pixels) Do
      Begin
        If FbCulled.Pixels[I] <> BgCol Then
          Inc(NonBgCulled);
        If FbUnculled.Pixels[I] <> BgCol Then
          Inc(NonBgUnculled);
        If FbNear.Pixels[I] <> BgCol Then
          Inc(NonBgNear);
        If FbCulled.Pixels[I] = BackCol Then
          Inc(RedCulled);
        If FbUnculled.Pixels[I] = BackCol Then
          Inc(RedUnculled);
      End;

    Check(NonBgCulled > 200, 'Culled frame draws front edges');
    Check(NonBgUnculled > NonBgCulled, 'Unculled frame draws more pixels');
    CheckIntEq(RedCulled, 0, 'Culled mode draws zero red back-face pixels');
    Check(RedUnculled > 100, 'Unculled mode draws red back-face pixels');
    Check(NonBgNear > 200, 'Near-plane crossing frame renders cleanly');
  Finally
    FbFree(FbCulled);
    FbFree(FbUnculled);
    FbFree(FbNear);
End;
End;

Procedure TestClip3dSuite;
Begin
  RunTestGroup('clip3d');
  TestFaceNormalAndCulling;
  TestLerpAndNearClip;
  TestBackfaceModule;
End;

End.
