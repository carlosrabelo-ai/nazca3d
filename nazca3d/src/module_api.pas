
Unit module_api;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer;

Type 
  TInputState = Record
    KeyW: Boolean;
    KeyA: Boolean;
    KeyS: Boolean;
    KeyD: Boolean;
    KeyLeft: Boolean;
    KeyRight: Boolean;
    KeyUp: Boolean;
    KeyDown: Boolean;
  End;

  TModuleState = Record
    TimeSec: Double;
    Dt: Double;
    FrameIndex: Integer;
    Paused: Boolean;
    AltMode: Boolean;
    SubMode: Boolean;
    Input: TInputState;
  End;

  TModuleRenderProc = Procedure (Var Fb: TFramebuffer; Var State: TModuleState);

  TModuleDesc = Record
    Id: Integer;
    Name: String;
    Title: String;
    Summary: String;
    Render: TModuleRenderProc;
  End;

Procedure RegisterModule(Const Desc: TModuleDesc);
Procedure UnregisterModuleById(Id: Integer);
Function GetModuleCount: Integer;
Function GetModuleByIndex(Idx: Integer): TModuleDesc;
Function FindModuleByNameOrId(Const Query: String; out Idx: Integer): Boolean;
Function GetDefaultModuleIndex: Integer;

Implementation

Uses 
SysUtils;

Var 
  Modules: array Of TModuleDesc;

Procedure SortModulesById;

Var 
  I, J: Integer;
  Key: TModuleDesc;
Begin
  For I := 1 To High(Modules) Do
    Begin
      Key := Modules[I];
      J := I - 1;
      While (J >= 0) And (Modules[J].Id > Key.Id) Do
        Begin
          Modules[J + 1] := Modules[J];
          Dec(J);
        End;
      Modules[J + 1] := Key;
    End;
End;

Function ParseNonNegInt(Const S: String; out Value: Integer): Boolean;

Var 
  I: Integer;
  Acc: Int64;
Begin
  Result := False;
  Value := -1;
  If Length(S) = 0 Then
    Exit;
  Acc := 0;
  For I := 1 To Length(S) Do
    Begin
      If (S[I] < '0') Or (S[I] > '9') Then
        Exit;
      Acc := Acc * 10 + (Ord(S[I]) - Ord('0'));
      If Acc > High(Integer) Then
        Exit;
    End;
  Value := Integer(Acc);
  Result := True;
End;

Procedure RenderTestCardModule(Var Fb: TFramebuffer; Var State: TModuleState);

Var 
  X, Y, RowOffset: Integer;
  IsLight: Boolean;
Begin
  If Not State.AltMode Then
    Begin
      FbRenderTestCard(Fb);
      Exit;
    End;

  If (Fb.Width <= 0) Or (Fb.Height <= 0) Or
     (Length(Fb.Pixels) < Fb.Width * Fb.Height) Then
    Exit;

  For Y := 0 To Fb.Height - 1 Do
    Begin
      RowOffset := Y * Fb.Width;
      For X := 0 To Fb.Width - 1 Do
        Begin
          IsLight := (((X shr 4) + (Y shr 4)) And 1) = 0;
          If IsLight Then
            Fb.Pixels[RowOffset + X] := ColorRGB(230, 234, 240)
          Else
            Fb.Pixels[RowOffset + X] := ColorRGB(28, 34, 48);
        End;
    End;
End;

Procedure RegisterModule(Const Desc: TModuleDesc);

Var 
  I, ExistingIdx: Integer;
  LowerName: String;
Begin
  ExistingIdx := -1;
  LowerName := LowerCase(Desc.Name);
  For I := 0 To High(Modules) Do
    Begin
      If (Modules[I].Id = Desc.Id) Or (LowerCase(Modules[I].Name) = LowerName) Then
        Begin
          ExistingIdx := I;
          Break;
        End;
    End;

  If ExistingIdx >= 0 Then
    Modules[ExistingIdx] := Desc
  Else
    Begin
      SetLength(Modules, Length(Modules) + 1);
      Modules[High(Modules)] := Desc;
    End;

  SortModulesById;
End;

Procedure UnregisterModuleById(Id: Integer);

Var 
  I, FoundIdx: Integer;
Begin
  FoundIdx := -1;
  For I := 0 To High(Modules) Do
    Begin
      If Modules[I].Id = Id Then
        Begin
          FoundIdx := I;
          Break;
        End;
    End;
  If FoundIdx < 0 Then
    Exit;

  For I := FoundIdx To High(Modules) - 1 Do
    Modules[I] := Modules[I + 1];
  SetLength(Modules, Length(Modules) - 1);
End;

Function GetModuleCount: Integer;
Begin
  Result := Length(Modules);
End;

Function GetModuleByIndex(Idx: Integer): TModuleDesc;
Begin
  Result := Modules[Idx];
End;

Function FindModuleByNameOrId(Const Query: String; out Idx: Integer): Boolean;

Var 
  I, QueryId: Integer;
  LowerQuery: String;
Begin
  Idx := -1;
  Result := False;
  If Length(Query) = 0 Then
    Exit;

  LowerQuery := LowerCase(Query);
  For I := 0 To High(Modules) Do
    Begin
      If LowerCase(Modules[I].Name) = LowerQuery Then
        Begin
          Idx := I;
          Result := True;
          Exit;
        End;
    End;

  If ParseNonNegInt(Query, QueryId) Then
    Begin
      For I := 0 To High(Modules) Do
        Begin
          If Modules[I].Id = QueryId Then
            Begin
              Idx := I;
              Result := True;
              Exit;
            End;
        End;
    End;
End;

Function GetDefaultModuleIndex: Integer;

Var 
  I, FirstTutorialIdx, TestCardIdx: Integer;
Begin
  FirstTutorialIdx := -1;
  TestCardIdx := -1;

  For I := 0 To High(Modules) Do
    Begin
      If LowerCase(Modules[I].Name) = '01_wireframe' Then
        Begin
          Result := I;
          Exit;
        End;
      If (FirstTutorialIdx < 0) And (Modules[I].Id >= 1) Then
        FirstTutorialIdx := I;
      If (TestCardIdx < 0) And (Modules[I].Id = 0) Then
        TestCardIdx := I;
    End;

  If FirstTutorialIdx >= 0 Then
    Result := FirstTutorialIdx
  Else If TestCardIdx >= 0 Then
         Result := TestCardIdx
  Else If Length(Modules) > 0 Then
         Result := 0
  Else
    Result := -1;
End;

Var 
  TestCardDesc: TModuleDesc;

  initialization
  Modules := Nil;
  TestCardDesc.Id := 0;
  TestCardDesc.Name := '00_testcard';
  TestCardDesc.Title := 'Test Card';
  TestCardDesc.Summary := 'Diagnostic ARGB8888 gradient framebuffer';
  TestCardDesc.Render := @RenderTestCardModule;
  RegisterModule(TestCardDesc);

End.
