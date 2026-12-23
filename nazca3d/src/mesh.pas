
Unit mesh;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
math3d;

Type 
  TVertex = Record
    Pos: TVec3;
    Normal: TVec3;
    U: Single;
    V: Single;
    Color: TColor32;
  End;

  TTriangle = Record
    I0: Integer;
    I1: Integer;
    I2: Integer;
    Color: TColor32;
  End;

  TMesh = Record
    Vertices: array Of TVertex;
    Triangles: array Of TTriangle;
  End;

Function MeshCreateCube: TMesh;
Function MeshCreatePyramid: TMesh;
Procedure MeshComputeVertexNormals(Var M: TMesh);
Function MeshCreateSphere(Stacks, Slices: Integer): TMesh;
Function MeshCreateTorus(
                         MajorSegs, MinorSegs: Integer;
                         MajorR, MinorR: Single
): TMesh;
Function MeshLoadOBJ(
                     Const Path: String;
                     out Mesh: TMesh;
                     out ErrMsg: String
): Boolean;

Implementation

Uses 
Classes,
SysUtils;

Function MakeVertex(
                    Const Pos, Normal: TVec3;
                    U, V: Single;
                    Color: TColor32
): TVertex;
Begin
  Result.Pos := Pos;
  Result.Normal := Normal;
  Result.U := U;
  Result.V := V;
  Result.Color := Color;
End;

Procedure AddQuad(
                  Var M: TMesh;
                  Const P0, P1, P2, P3, Normal: TVec3;
                  Color: TColor32
);

Var 
  BaseV, BaseT: Integer;
Begin
  BaseV := Length(M.Vertices);
  SetLength(M.Vertices, BaseV + 4);
  M.Vertices[BaseV] := MakeVertex(P0, Normal, 0.0, 1.0, Color);
  M.Vertices[BaseV + 1] := MakeVertex(P1, Normal, 0.0, 0.0, Color);
  M.Vertices[BaseV + 2] := MakeVertex(P2, Normal, 1.0, 0.0, Color);
  M.Vertices[BaseV + 3] := MakeVertex(P3, Normal, 1.0, 1.0, Color);

  BaseT := Length(M.Triangles);
  SetLength(M.Triangles, BaseT + 2);
  M.Triangles[BaseT].I0 := BaseV;
  M.Triangles[BaseT].I1 := BaseV + 1;
  M.Triangles[BaseT].I2 := BaseV + 2;
  M.Triangles[BaseT].Color := Color;

  M.Triangles[BaseT + 1].I0 := BaseV;
  M.Triangles[BaseT + 1].I1 := BaseV + 2;
  M.Triangles[BaseT + 1].I2 := BaseV + 3;
  M.Triangles[BaseT + 1].Color := Color;
End;

Procedure AddTri(
                 Var M: TMesh;
                 Const P0, P1, P2: TVec3;
                 U0, V0, U1, V1, U2, V2: Single;
                 Color: TColor32
);

Var 
  BaseV, BaseT: Integer;
  N: TVec3;
Begin
  N := Vec3Normalize(Vec3Cross(Vec3Sub(P1, P0), Vec3Sub(P2, P0)));
  BaseV := Length(M.Vertices);
  SetLength(M.Vertices, BaseV + 3);
  M.Vertices[BaseV] := MakeVertex(P0, N, U0, V0, Color);
  M.Vertices[BaseV + 1] := MakeVertex(P1, N, U1, V1, Color);
  M.Vertices[BaseV + 2] := MakeVertex(P2, N, U2, V2, Color);

  BaseT := Length(M.Triangles);
  SetLength(M.Triangles, BaseT + 1);
  M.Triangles[BaseT].I0 := BaseV;
  M.Triangles[BaseT].I1 := BaseV + 1;
  M.Triangles[BaseT].I2 := BaseV + 2;
  M.Triangles[BaseT].Color := Color;
End;

Function MeshCreateCube: TMesh;
Begin
  Result.Vertices := Nil;
  Result.Triangles := Nil;

  { Front (z = -1, red) }
  AddQuad(Result,
          Vec3(-1.0, -1.0, -1.0), Vec3(-1.0, 1.0, -1.0),
  Vec3(1.0, 1.0, -1.0), Vec3(1.0, -1.0, -1.0),
  Vec3(0.0, 0.0, -1.0), ColorRGB(235, 75, 75));

  { Back (z = +1, cyan) }
  AddQuad(Result,
          Vec3(1.0, -1.0, 1.0), Vec3(1.0, 1.0, 1.0),
  Vec3(-1.0, 1.0, 1.0), Vec3(-1.0, -1.0, 1.0),
  Vec3(0.0, 0.0, 1.0), ColorRGB(65, 220, 235));

  { Left (x = -1, green) }
  AddQuad(Result,
          Vec3(-1.0, -1.0, 1.0), Vec3(-1.0, 1.0, 1.0),
  Vec3(-1.0, 1.0, -1.0), Vec3(-1.0, -1.0, -1.0),
  Vec3(-1.0, 0.0, 0.0), ColorRGB(80, 225, 115));

  { Right (x = +1, yellow) }
  AddQuad(Result,
          Vec3(1.0, -1.0, -1.0), Vec3(1.0, 1.0, -1.0),
  Vec3(1.0, 1.0, 1.0), Vec3(1.0, -1.0, 1.0),
  Vec3(1.0, 0.0, 0.0), ColorRGB(245, 215, 70));

  { Top (y = +1, blue) }
  AddQuad(Result,
          Vec3(-1.0, 1.0, -1.0), Vec3(-1.0, 1.0, 1.0),
  Vec3(1.0, 1.0, 1.0), Vec3(1.0, 1.0, -1.0),
  Vec3(0.0, 1.0, 0.0), ColorRGB(80, 140, 245));

  { Bottom (y = -1, magenta) }
  AddQuad(Result,
          Vec3(-1.0, -1.0, 1.0), Vec3(-1.0, -1.0, -1.0),
  Vec3(1.0, -1.0, -1.0), Vec3(1.0, -1.0, 1.0),
  Vec3(0.0, -1.0, 0.0), ColorRGB(225, 90, 220));
End;

Function MeshCreatePyramid: TMesh;

Var 
  Apex, FL, FR, BR, BL: TVec3;
Begin
  Result.Vertices := Nil;
  Result.Triangles := Nil;

  Apex := Vec3(0.0, 1.0, 0.0);
  FL := Vec3(-1.0, -1.0, -1.0);
  FR := Vec3(1.0, -1.0, -1.0);
  BR := Vec3(1.0, -1.0, 1.0);
  BL := Vec3(-1.0, -1.0, 1.0);

  AddTri(Result, FL, Apex, FR, 0.0, 1.0, 0.5, 0.0, 1.0, 1.0, ColorRGB(235, 90, 80));
  AddTri(Result, FR, Apex, BR, 0.0, 1.0, 0.5, 0.0, 1.0, 1.0, ColorRGB(245, 215, 70));
  AddTri(Result, BR, Apex, BL, 0.0, 1.0, 0.5, 0.0, 1.0, 1.0, ColorRGB(70, 215, 230));
  AddTri(Result, BL, Apex, FL, 0.0, 1.0, 0.5, 0.0, 1.0, 1.0, ColorRGB(90, 225, 120));

  AddQuad(Result, BL, FL, FR, BR, Vec3(0.0, -1.0, 0.0), ColorRGB(140, 110, 235));
End;

Function SplitSpaces(Const S: String; out Tokens: Array Of String): Integer;

Var 
  I, Len, StartPos: Integer;
Begin
  Result := 0;
  Len := Length(S);
  I := 1;
  While (I <= Len) And (Result <= High(Tokens)) Do
    Begin
      While (I <= Len) And ((S[I] = ' ') Or (S[I] = #9)) Do
        Inc(I);
      If I > Len Then
        Break;
      StartPos := I;
      While (I <= Len) And (S[I] <> ' ') And (S[I] <> #9) Do
        Inc(I);
      Tokens[Result] := Copy(S, StartPos, I - StartPos);
      Inc(Result);
    End;
End;

Function ResolveObjIndex(RawIdx, Count: Integer; out OutIdx: Integer): Boolean;
Begin
  OutIdx := -1;
  Result := False;
  If RawIdx > 0 Then
    OutIdx := RawIdx - 1
  Else If RawIdx < 0 Then
         OutIdx := Count + RawIdx
  Else
    Exit;
  Result := (OutIdx >= 0) And (OutIdx < Count);
End;

Function ParseFaceVertex(
                         Const Tok: String;
                         PosCount, UVCount, NrmCount: Integer;
                         out VIdx, UVIdx, NIdx: Integer
): Boolean;

Var 
  Slash1, Slash2, RawV, RawUV, RawN: Integer;
  SV, SUV, SN: String;
Begin
  VIdx := -1;
  UVIdx := -1;
  NIdx := -1;
  Result := False;

  Slash1 := Pos('/', Tok);
  If Slash1 = 0 Then
    Begin
      SV := Tok;
      SUV := '';
      SN := '';
    End
  Else
    Begin
      SV := Copy(Tok, 1, Slash1 - 1);
      Slash2 := Pos('/', Copy(Tok, Slash1 + 1, Length(Tok)));
      If Slash2 = 0 Then
        Begin
          SUV := Copy(Tok, Slash1 + 1, Length(Tok));
          SN := '';
        End
      Else
        Begin
          SUV := Copy(Tok, Slash1 + 1, Slash2 - 1);
          SN := Copy(Tok, Slash1 + Slash2 + 1, Length(Tok));
        End;
    End;

  If Not TryStrToInt(SV, RawV) Then
    Exit;
  If Not ResolveObjIndex(RawV, PosCount, VIdx) Then
    Exit;

  If SUV <> '' Then
    Begin
      If Not TryStrToInt(SUV, RawUV) Then
        Exit;
      If Not ResolveObjIndex(RawUV, UVCount, UVIdx) Then
        Exit;
    End;

  If SN <> '' Then
    Begin
      If Not TryStrToInt(SN, RawN) Then
        Exit;
      If Not ResolveObjIndex(RawN, NrmCount, NIdx) Then
        Exit;
    End;

  Result := True;
End;

Function MeshLoadOBJ(
                     Const Path: String;
                     out Mesh: TMesh;
                     out ErrMsg: String
): Boolean;

Var 
  Lines: TStringList;
  Positions: array Of TVec3;
  UVs: array Of TVec2;
  Normals: array Of TVec3;
  Tokens: array[0..31] Of String;
  FaceVerts: array Of Integer;
  Fmt: TFormatSettings;
  I, J, TokCount, BaseV, BaseT: Integer;
  VIdx, UVIdx, NIdx: Integer;
  FX, FY, FZ: Single;
  LineStr: String;
  Vtx: TVertex;
  DefaultCol: TColor32;
  P0, P1, P2, FaceN: TVec3;
Begin
  Mesh.Vertices := Nil;
  Mesh.Triangles := Nil;
  ErrMsg := 'Error: failed to load OBJ file: ' + Path;
  Result := False;

  If (Path = '') Or (Not FileExists(Path)) Then
    Exit;

  Fmt := DefaultFormatSettings;
  Fmt.DecimalSeparator := '.';
  DefaultCol := ColorRGB(210, 210, 215);
  Positions := Nil;
  UVs := Nil;
  Normals := Nil;
  FaceVerts := Nil;

  Lines := TStringList.Create;
  Try
    Try
      Lines.LoadFromFile(Path);
      For I := 0 To Lines.Count - 1 Do
        Begin
          LineStr := Trim(Lines[I]);
          If (LineStr = '') Or (LineStr[1] = '#') Then
            Continue;

          TokCount := SplitSpaces(LineStr, Tokens);
          If TokCount = 0 Then
            Continue;

          If Tokens[0] = 'v' Then
            Begin
              If (TokCount < 4) Or
                 (Not TryStrToFloat(Tokens[1], FX, Fmt)) Or
                 (Not TryStrToFloat(Tokens[2], FY, Fmt)) Or
                 (Not TryStrToFloat(Tokens[3], FZ, Fmt)) Then
                Exit;
              SetLength(Positions, Length(Positions) + 1);
              Positions[High(Positions)] := Vec3(FX, FY, FZ);
            End
          Else If Tokens[0] = 'vt' Then
                 Begin
                   If (TokCount < 3) Or
                      (Not TryStrToFloat(Tokens[1], FX, Fmt)) Or
                      (Not TryStrToFloat(Tokens[2], FY, Fmt)) Then
                     Exit;
                   SetLength(UVs, Length(UVs) + 1);
                   UVs[High(UVs)] := Vec2(FX, FY);
                 End
          Else If Tokens[0] = 'vn' Then
                 Begin
                   If (TokCount < 4) Or
                      (Not TryStrToFloat(Tokens[1], FX, Fmt)) Or
                      (Not TryStrToFloat(Tokens[2], FY, Fmt)) Or
                      (Not TryStrToFloat(Tokens[3], FZ, Fmt)) Then
                     Exit;
                   SetLength(Normals, Length(Normals) + 1);
                   Normals[High(Normals)] := Vec3Normalize(Vec3(FX, FY, FZ));
                 End
          Else If Tokens[0] = 'f' Then
                 Begin
                   If TokCount < 4 Then
                     Exit;
                   SetLength(FaceVerts, TokCount - 1);
                   BaseV := Length(Mesh.Vertices);
                   SetLength(Mesh.Vertices, BaseV + TokCount - 1);

                   For J := 1 To TokCount - 1 Do
                     Begin
                       If Not ParseFaceVertex(
                          Tokens[J],
                          Length(Positions), Length(UVs), Length(Normals),
                          VIdx, UVIdx, NIdx
                          ) Then
                         Exit;

                       Vtx.Pos := Positions[VIdx];
                       If UVIdx >= 0 Then
                         Begin
                           Vtx.U := UVs[UVIdx].X;
                           Vtx.V := UVs[UVIdx].Y;
                         End
                       Else
                         Begin
                           Vtx.U := 0.0;
                           Vtx.V := 0.0;
                         End;
                       If NIdx >= 0 Then
                         Vtx.Normal := Normals[NIdx]
                       Else
                         Vtx.Normal := Vec3(0.0, 0.0, 0.0);
                       Vtx.Color := DefaultCol;

                       Mesh.Vertices[BaseV + J - 1] := Vtx;
                       FaceVerts[J - 1] := BaseV + J - 1;
                     End;

                   For J := 1 To High(FaceVerts) - 1 Do
                     Begin
                       BaseT := Length(Mesh.Triangles);
                       SetLength(Mesh.Triangles, BaseT + 1);
                       Mesh.Triangles[BaseT].I0 := FaceVerts[0];
                       Mesh.Triangles[BaseT].I1 := FaceVerts[J];
                       Mesh.Triangles[BaseT].I2 := FaceVerts[J + 1];
                       Mesh.Triangles[BaseT].Color := DefaultCol;

                       P0 := Mesh.Vertices[FaceVerts[0]].Pos;
                       P1 := Mesh.Vertices[FaceVerts[J]].Pos;
                       P2 := Mesh.Vertices[FaceVerts[J + 1]].Pos;
                       FaceN := Vec3Normalize(Vec3Cross(Vec3Sub(P1, P0), Vec3Sub(P2, P0)));
                       If Vec3Len(Mesh.Vertices[FaceVerts[0]].Normal) <= 1e-6 Then
                         Mesh.Vertices[FaceVerts[0]].Normal := FaceN;
                       If Vec3Len(Mesh.Vertices[FaceVerts[J]].Normal) <= 1e-6 Then
                         Mesh.Vertices[FaceVerts[J]].Normal := FaceN;
                       If Vec3Len(Mesh.Vertices[FaceVerts[J + 1]].Normal) <= 1e-6 Then
                         Mesh.Vertices[FaceVerts[J + 1]].Normal := FaceN;
                     End;
                 End;
        End;

      ErrMsg := '';
      Result := True;
    Except
      Mesh.Vertices := Nil;
      Mesh.Triangles := Nil;
      ErrMsg := 'Error: failed to load OBJ file: ' + Path;
      Result := False;
End;
Finally
  Lines.Free;
  Positions := Nil;
  UVs := Nil;
  Normals := Nil;
  FaceVerts := Nil;
End;

If Not Result Then
  Begin
    Mesh.Vertices := Nil;
    Mesh.Triangles := Nil;
  End;
End;

Procedure MeshComputeVertexNormals(Var M: TMesh);

Var 
  I: Integer;
  T: TTriangle;
  E1, E2, FN: TVec3;
Begin
  For I := 0 To High(M.Vertices) Do
    M.Vertices[I].Normal := Vec3(0.0, 0.0, 0.0);

  For I := 0 To High(M.Triangles) Do
    Begin
      T := M.Triangles[I];
      E1 := Vec3Sub(M.Vertices[T.I1].Pos, M.Vertices[T.I0].Pos);
      E2 := Vec3Sub(M.Vertices[T.I2].Pos, M.Vertices[T.I0].Pos);
      FN := Vec3Cross(E1, E2);
      M.Vertices[T.I0].Normal := Vec3Add(M.Vertices[T.I0].Normal, FN);
      M.Vertices[T.I1].Normal := Vec3Add(M.Vertices[T.I1].Normal, FN);
      M.Vertices[T.I2].Normal := Vec3Add(M.Vertices[T.I2].Normal, FN);
    End;

  For I := 0 To High(M.Vertices) Do
    M.Vertices[I].Normal := Vec3Normalize(M.Vertices[I].Normal);
End;

Function MeshCreateSphere(Stacks, Slices: Integer): TMesh;

Var 
  I, J, VIdx, TIdx, Stride, I00, I01, I10, I11: Integer;
  Phi, Theta, SP, CP, ST, CT: Single;
  P: TVec3;
  Col: TColor32;
Begin
  If Stacks < 4 Then
    Stacks := 4;
  If Slices < 6 Then
    Slices := 6;

  Result.Vertices := Nil;
  Result.Triangles := Nil;
  Stride := Slices + 1;
  SetLength(Result.Vertices, (Stacks + 1) * Stride);
  Col := ColorRGB(90, 175, 240);

  For I := 0 To Stacks Do
    Begin
      Phi := Pi * (I / Stacks);
      SP := Sin(Phi);
      CP := Cos(Phi);
      For J := 0 To Slices Do
        Begin
          Theta := 2.0 * Pi * (J / Slices);
          ST := Sin(Theta);
          CT := Cos(Theta);
          P := Vec3(SP * CT, CP, SP * ST);
          VIdx := I * Stride + J;
          Result.Vertices[VIdx] := MakeVertex(
                                   P, Vec3Normalize(P), J / Slices, I / Stacks, Col
                                   );
        End;
    End;

  SetLength(Result.Triangles, Stacks * Slices * 2);
  TIdx := 0;
  For I := 0 To Stacks - 1 Do
    For J := 0 To Slices - 1 Do
      Begin
        I00 := I * Stride + J;
        I01 := I00 + 1;
        I10 := I00 + Stride;
        I11 := I10 + 1;
        If I > 0 Then
          Begin
            Result.Triangles[TIdx].I0 := I00;
            Result.Triangles[TIdx].I1 := I01;
            Result.Triangles[TIdx].I2 := I11;
            Result.Triangles[TIdx].Color := Col;
            Inc(TIdx);
          End;
        If I < Stacks - 1 Then
          Begin
            Result.Triangles[TIdx].I0 := I00;
            Result.Triangles[TIdx].I1 := I11;
            Result.Triangles[TIdx].I2 := I10;
            Result.Triangles[TIdx].Color := Col;
            Inc(TIdx);
          End;
      End;
  SetLength(Result.Triangles, TIdx);
End;

Function MeshCreateTorus(
                         MajorSegs, MinorSegs: Integer;
                         MajorR, MinorR: Single
): TMesh;

Var 
  I, J, VIdx, TIdx, Stride, I00, I01, I10, I11: Integer;
  UAng, VAng, CU, SU, CV, SV, Rad: Single;
  P, N: TVec3;
  Col: TColor32;
Begin
  If MajorSegs < 8 Then
    MajorSegs := 8;
  If MinorSegs < 6 Then
    MinorSegs := 6;

  Result.Vertices := Nil;
  Result.Triangles := Nil;
  Stride := MinorSegs + 1;
  SetLength(Result.Vertices, (MajorSegs + 1) * Stride);
  Col := ColorRGB(240, 145, 85);

  For I := 0 To MajorSegs Do
    Begin
      UAng := 2.0 * Pi * (I / MajorSegs);
      CU := Cos(UAng);
      SU := Sin(UAng);
      For J := 0 To MinorSegs Do
        Begin
          VAng := 2.0 * Pi * (J / MinorSegs);
          CV := Cos(VAng);
          SV := Sin(VAng);
          Rad := MajorR + MinorR * CV;
          P := Vec3(Rad * CU, MinorR * SV, Rad * SU);
          N := Vec3Normalize(Vec3(CV * CU, SV, CV * SU));
          VIdx := I * Stride + J;
          Result.Vertices[VIdx] := MakeVertex(
                                   P, N, I / MajorSegs, J / MinorSegs, Col
                                   );
        End;
    End;

  SetLength(Result.Triangles, MajorSegs * MinorSegs * 2);
  TIdx := 0;
  For I := 0 To MajorSegs - 1 Do
    For J := 0 To MinorSegs - 1 Do
      Begin
        I00 := I * Stride + J;
        I01 := I00 + 1;
        I10 := I00 + Stride;
        I11 := I10 + 1;

        Result.Triangles[TIdx].I0 := I00;
        Result.Triangles[TIdx].I1 := I01;
        Result.Triangles[TIdx].I2 := I11;
        Result.Triangles[TIdx].Color := Col;
        Inc(TIdx);

        Result.Triangles[TIdx].I0 := I00;
        Result.Triangles[TIdx].I1 := I11;
        Result.Triangles[TIdx].I2 := I10;
        Result.Triangles[TIdx].Color := Col;
        Inc(TIdx);
      End;
End;

End.
