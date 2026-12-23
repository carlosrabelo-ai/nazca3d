
Unit test_math3d;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestMath3dSuite;

Implementation

Uses 
math3d,
test_harness;

Procedure TestVectors;

Var 
  A, B, C, N: TVec3;
Begin
  A := Vec3(1.0, 2.0, 3.0);
  B := Vec3(4.0, -1.0, 2.0);
  C := Vec3Add(A, B);
  CheckFloatNear(C.X, 5.0, 1e-5, 'Vec3Add X');
  CheckFloatNear(C.Y, 1.0, 1e-5, 'Vec3Add Y');
  CheckFloatNear(C.Z, 5.0, 1e-5, 'Vec3Add Z');

  C := Vec3Sub(A, B);
  CheckFloatNear(C.X, -3.0, 1e-5, 'Vec3Sub X');
  CheckFloatNear(C.Y, 3.0, 1e-5, 'Vec3Sub Y');
  CheckFloatNear(C.Z, 1.0, 1e-5, 'Vec3Sub Z');

  C := Vec3Scale(A, 2.5);
  CheckFloatNear(C.X, 2.5, 1e-5, 'Vec3Scale X');
  CheckFloatNear(C.Y, 5.0, 1e-5, 'Vec3Scale Y');
  CheckFloatNear(C.Z, 7.5, 1e-5, 'Vec3Scale Z');

  CheckFloatNear(Vec3Dot(A, B), 8.0, 1e-5, 'Vec3Dot');

  C := Vec3Cross(Vec3(1.0, 0.0, 0.0), Vec3(0.0, 1.0, 0.0));
  CheckFloatNear(C.X, 0.0, 1e-5, 'Vec3Cross X');
  CheckFloatNear(C.Y, 0.0, 1e-5, 'Vec3Cross Y');
  CheckFloatNear(C.Z, 1.0, 1e-5, 'Vec3Cross Z');

  CheckFloatNear(Vec3Len(Vec3(3.0, 4.0, 0.0)), 5.0, 1e-5, 'Vec3Len');
  N := Vec3Normalize(Vec3(3.0, 4.0, 0.0));
  CheckFloatNear(N.X, 0.6, 1e-5, 'Vec3Normalize X');
  CheckFloatNear(N.Y, 0.8, 1e-5, 'Vec3Normalize Y');
  CheckFloatNear(Vec3Len(N), 1.0, 1e-5, 'Vec3Normalize unit length');

  N := Vec3Normalize(Vec3(0.0, 0.0, 0.0));
  CheckFloatNear(N.X, 0.0, 1e-5, 'Vec3Normalize zero X');
  CheckFloatNear(N.Y, 0.0, 1e-5, 'Vec3Normalize zero Y');
  CheckFloatNear(N.Z, 0.0, 1e-5, 'Vec3Normalize zero Z');
End;

Procedure TestMatricesAndRotations;

Var 
  I, T, S, RY, RX, RZ, AB_C, A_BC, Inv: TMat4;
  P, D: TVec3;
  R, C: Integer;
Begin
  I := Mat4Identity;
  T := Mat4Translate(3.0, -2.0, 5.0);
  S := Mat4Scale(2.0, 3.0, 4.0);
  RY := Mat4RotY(Pi * 0.5);
  RX := Mat4RotX(0.4);
  RZ := Mat4RotZ(-0.3);

  P := Mat4MulPoint(I, Vec3(1.0, 2.0, 3.0));
  CheckFloatNear(P.X, 1.0, 1e-5, 'Identity X');
  CheckFloatNear(P.Y, 2.0, 1e-5, 'Identity Y');
  CheckFloatNear(P.Z, 3.0, 1e-5, 'Identity Z');

  P := Mat4MulPoint(T, Vec3(1.0, 2.0, 3.0));
  CheckFloatNear(P.X, 4.0, 1e-5, 'Translate point X');
  CheckFloatNear(P.Y, 0.0, 1e-5, 'Translate point Y');
  CheckFloatNear(P.Z, 8.0, 1e-5, 'Translate point Z');

  D := Mat4MulDir(T, Vec3(1.0, 2.0, 3.0));
  CheckFloatNear(D.X, 1.0, 1e-5, 'Translate ignores dir X');
  CheckFloatNear(D.Y, 2.0, 1e-5, 'Translate ignores dir Y');
  CheckFloatNear(D.Z, 3.0, 1e-5, 'Translate ignores dir Z');

  P := Mat4MulPoint(RY, Vec3(0.0, 0.0, 1.0));
  CheckFloatNear(P.X, 1.0, 1e-5, 'RotY(Pi/2) maps +Z to +X (X)');
  CheckFloatNear(P.Y, 0.0, 1e-5, 'RotY(Pi/2) maps +Z to +X (Y)');
  CheckFloatNear(P.Z, 0.0, 1e-5, 'RotY(Pi/2) maps +Z to +X (Z)');

  P := Mat4MulPoint(RY, Vec3(1.0, 0.0, 0.0));
  CheckFloatNear(P.X, 0.0, 1e-5, 'RotY(Pi/2) maps +X to -Z (X)');
  CheckFloatNear(P.Z, -1.0, 1e-5, 'RotY(Pi/2) maps +X to -Z (Z)');

  Inv := Mat4Mul(RX, Mat4RotX(-0.4));
  CheckFloatNear(Inv[0, 0], 1.0, 1e-5, 'RotX inverse [0,0]');
  CheckFloatNear(Inv[1, 1], 1.0, 1e-5, 'RotX inverse [1,1]');
  CheckFloatNear(Inv[1, 2], 0.0, 1e-5, 'RotX inverse [1,2]');
  CheckFloatNear(Inv[2, 2], 1.0, 1e-5, 'RotX inverse [2,2]');

  AB_C := Mat4Mul(Mat4Mul(T, RY), S);
  A_BC := Mat4Mul(T, Mat4Mul(RY, S));
  For R := 0 To 3 Do
    For C := 0 To 3 Do
      CheckFloatNear(AB_C[R, C], A_BC[R, C], 1e-4, 'Mat4Mul associativity');

  P := Mat4MulPoint(RZ, Vec3(1.0, 0.0, 0.0));
  CheckFloatNear(Vec3Len(P), 1.0, 1e-5, 'RotZ preserves length');
End;

Procedure TestPerspectiveAndProjection;

Var 
  Proj: TMat4;
  NearC, FarC: TVec4;
  S0, S1, S2: TVec2;
  InvZ: Single;
Begin
  Proj := Mat4Perspective(Pi / 3.0, 640.0 / 480.0, 0.1, 100.0);

  NearC := Mat4MulVec4(Proj, Vec4(0.0, 0.0, 0.1, 1.0));
  CheckFloatNear(NearC.W, 0.1, 1e-5, 'Perspective near clip.W = zNear');
  CheckFloatNear(NearC.Z / NearC.W, 0.0, 1e-4, 'Perspective near ndc.z = 0');

  FarC := Mat4MulVec4(Proj, Vec4(0.0, 0.0, 100.0, 1.0));
  CheckFloatNear(FarC.W, 100.0, 1e-4, 'Perspective far clip.W = zFar');
  CheckFloatNear(FarC.Z / FarC.W, 1.0, 1e-4, 'Perspective far ndc.z = 1');

  Check(ProjectToScreen(Vec3(0.0, 0.0, 4.0), Proj, 640, 480, S0, InvZ),
  'Center point projects cleanly');
  CheckFloatNear(S0.X, 320.0, 1e-3, 'Center X = W/2');
  CheckFloatNear(S0.Y, 240.0, 1e-3, 'Center Y = H/2');
  CheckFloatNear(InvZ, 0.25, 1e-5, 'InvZ = 1/4');

  Check(ProjectToScreen(Vec3(1.0, 1.0, 4.0), Proj, 640, 480, S1, InvZ),
  'Upper-right point projects cleanly');
  Check(S1.X > S0.X, '+X projects right');
  Check(S1.Y < S0.Y, '+Y projects up (smaller screen Y)');

  Check(Not ProjectToScreen(Vec3(0.0, 0.0, 0.0), Proj, 640, 480, S2, InvZ),
  'ProjectToScreen rejects z = 0');
  Check(Not ProjectToScreen(Vec3(0.0, 0.0, -2.0), Proj, 640, 480, S2, InvZ),
  'ProjectToScreen rejects z < 0');
End;

Procedure TestMath3dSuite;
Begin
  RunTestGroup('math3d');
  TestVectors;
  TestMatricesAndRotations;
  TestPerspectiveAndProjection;
End;

End.
