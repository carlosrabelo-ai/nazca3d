
Unit test_mesh;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestMeshSuite;

Implementation

Uses 
Classes,
math3d,
mesh,
SysUtils,
test_harness;

Procedure CheckOutwardWinding(Const M: TMesh; Const LabelName: String);

Var 
  I: Integer;
  T: TTriangle;
  P0, P1, P2, N, Centroid: TVec3;
Begin
  For I := 0 To High(M.Triangles) Do
    Begin
      T := M.Triangles[I];
      P0 := M.Vertices[T.I0].Pos;
      P1 := M.Vertices[T.I1].Pos;
      P2 := M.Vertices[T.I2].Pos;
      N := Vec3Normalize(Vec3Cross(Vec3Sub(P1, P0), Vec3Sub(P2, P0)));
      Centroid := Vec3Scale(Vec3Add(Vec3Add(P0, P1), P2), 1.0 / 3.0);
      Check(Vec3Dot(N, Centroid) > 0.0,
      LabelName + ' tri ' + IntToStr(I) + ' outward CW');
    End;
End;

Procedure TestPrimitives;

Var 
  Cube, Pyr: TMesh;
  I: Integer;
  T: TTriangle;
  P0, P1, P2, N: TVec3;
Begin
  Cube := MeshCreateCube;
  CheckIntEq(Length(Cube.Vertices), 24, 'Cube has 24 vertices');
  CheckIntEq(Length(Cube.Triangles), 12, 'Cube has 12 triangles');
  CheckOutwardWinding(Cube, 'Cube');

  For I := 0 To High(Cube.Triangles) Do
    Begin
      T := Cube.Triangles[I];
      P0 := Cube.Vertices[T.I0].Pos;
      P1 := Cube.Vertices[T.I1].Pos;
      P2 := Cube.Vertices[T.I2].Pos;
      N := Vec3Normalize(Vec3Cross(Vec3Sub(P1, P0), Vec3Sub(P2, P0)));
      CheckFloatNear(Vec3Dot(N, Cube.Vertices[T.I0].Normal), 1.0, 1e-4,
      'Cube tri ' + IntToStr(I) + ' normal matches winding');
    End;

  Pyr := MeshCreatePyramid;
  CheckIntEq(Length(Pyr.Triangles), 6, 'Pyramid has 6 triangles');
  CheckOutwardWinding(Pyr, 'Pyramid');
End;

Procedure TestObjLoader;

Var 
  TmpPath, BadPath, ErrMsg: String;
  SL: TStringList;
  M: TMesh;
Begin
  TmpPath := GetTempDir(False) + 'nazca3d_test_obj.obj';
  BadPath := '/nonexistent_dir_nazca3d/model.obj';

  SL := TStringList.Create;
  Try
    SL.Add('# sample Wavefront OBJ');
    SL.Add('v -1.0 -1.0 0.0');
    SL.Add('v  0.0  1.0 0.0');
    SL.Add('v  1.0  1.0 0.0');
    SL.Add('v  1.0 -1.0 0.0');
    SL.Add('vt 0.0 1.0');
    SL.Add('vt 0.5 0.0');
    SL.Add('vt 1.0 1.0');
    SL.Add('vn 0.0 0.0 -1.0');
    SL.Add('f 1/1/1 2/2/1 4/3/1');
    SL.Add('f -4//-1 -3//-1 -2//-1 -1//-1');
    SL.SaveToFile(TmpPath);
  Finally
    SL.Free;
End;

Try
  Check(MeshLoadOBJ(TmpPath, M, ErrMsg), 'MeshLoadOBJ succeeds on valid OBJ');
  Check(ErrMsg = '', 'MeshLoadOBJ clears ErrMsg on success');
  CheckIntEq(Length(M.Triangles), 3, 'OBJ 1 tri + 1 quad = 3 triangles');
  CheckIntEq(Length(M.Vertices), 7, 'OBJ parsed 7 face vertices');
  CheckFloatNear(M.Vertices[0].Pos.X, -1.0, 1e-5, 'OBJ v0 X');
  CheckFloatNear(M.Vertices[0].U, 0.0, 1e-5, 'OBJ v0 U');
  CheckFloatNear(M.Vertices[0].V, 1.0, 1e-5, 'OBJ v0 V');
  CheckFloatNear(M.Vertices[0].Normal.Z, -1.0, 1e-5, 'OBJ v0 normal Z');
  CheckFloatNear(M.Vertices[4].Pos.Y, 1.0, 1e-5, 'OBJ negative index v Y');
Finally
  DeleteFile(TmpPath);
End;

Check(Not MeshLoadOBJ(BadPath, M, ErrMsg), 'MeshLoadOBJ fails on missing file');
Check(ErrMsg = 'Error: failed to load OBJ file: ' + BadPath,
      'MeshLoadOBJ exact error string');
CheckIntEq(Length(M.Triangles), 0, 'Failed OBJ leaves empty triangles');
End;

Procedure TestMeshSuite;
Begin
  RunTestGroup('mesh');
  TestPrimitives;
  TestObjLoader;
End;

End.
