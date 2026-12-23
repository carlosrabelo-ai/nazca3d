
Unit test_clip3d;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestClip3dSuite;

Implementation

Uses 
clip3d,
math3d,
mesh,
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

Procedure TestClip3dSuite;
Begin
  RunTestGroup('clip3d');
  TestFaceNormalAndCulling;
End;

End.
