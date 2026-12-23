
Unit test_module_api;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestModuleApiSuite;

Implementation

Uses 
framebuffer,
module_api,
test_harness;

Procedure DummyRender(Var Fb: TFramebuffer; Var State: TModuleState);
Begin
  If State.AltMode Then
    FbClear(Fb, ColorRGB(10, 20, 30))
  Else
    FbClear(Fb, ColorRGB(30, 20, 10));
End;

Procedure TestBuiltInAndLookup;

Var 
  Idx: Integer;
  Desc: TModuleDesc;
  Fb: TFramebuffer;
  State: TModuleState;
  GradPx, AltPx: TColor32;
Begin
  Check(GetModuleCount >= 1, 'Built-in testcard module registered');
  Check(FindModuleByNameOrId('00_testcard', Idx), 'Find by exact name 00_testcard');
  Desc := GetModuleByIndex(Idx);
  CheckIntEq(Desc.Id, 0, '00_testcard has Id 0');
  Check(Desc.Title = 'Test Card', '00_testcard has expected title');

  Check(FindModuleByNameOrId('00_TESTCARD', Idx), 'Find is case-insensitive');
  Check(FindModuleByNameOrId('0', Idx), 'Find by numeric id 0');
  Check(FindModuleByNameOrId('00', Idx), 'Find by zero-padded id 00');
  CheckIntEq(GetDefaultModuleIndex, Idx, 'Default falls back to 00_testcard');

  Check(Not FindModuleByNameOrId('nonexistent', Idx), 'Unknown name returns False');
  CheckIntEq(Idx, -1, 'Unknown name sets Idx to -1');
  Check(Not FindModuleByNameOrId('99', Idx), 'Unknown numeric id returns False');
  CheckIntEq(Idx, -1, 'Unknown id sets Idx to -1');

  FillChar(State, SizeOf(State), 0);
  FbInit(Fb, 32, 32);
  Try
    Desc.Render(Fb, State);
    GradPx := FbGetPixel(Fb, 20, 20);
    State.AltMode := True;
    Desc.Render(Fb, State);
    AltPx := FbGetPixel(Fb, 20, 20);
    Check(GradPx <> AltPx, '00_testcard AltMode produces distinct output');
  Finally
    FbFree(Fb);
End;
End;

Procedure TestRegistrationAndReplacement;

Var 
  BaseCount, Idx, DefIdx: Integer;
  M1, M2, M2Repl: TModuleDesc;
Begin
  BaseCount := GetModuleCount;
  Try
    M2.Id := 2;
    M2.Name := '02_sample';
    M2.Title := 'Sample Two';
    M2.Summary := 'Summary two';
    M2.Render := @DummyRender;
    RegisterModule(M2);
    CheckIntEq(GetModuleCount, BaseCount + 1, 'Registering new module increments count');
    Check(FindModuleByNameOrId('2', Idx), 'Find registered module by id 2');
    Check(FindModuleByNameOrId('02', Idx), 'Find registered module by id 02');
    Check(FindModuleByNameOrId('02_SAMPLE', Idx), 'Find registered module case-insensitive');
    CheckIntEq(GetDefaultModuleIndex, Idx, 'Default picks first tutorial module when 01 missing');

    M1.Id := 1;
    M1.Name := '01_wireframe';
    M1.Title := 'Wireframe';
    M1.Summary := 'Wireframe summary';
    M1.Render := @DummyRender;
    RegisterModule(M1);
    CheckIntEq(GetModuleCount, BaseCount + 2, 'Registering second module increments count');
    DefIdx := GetDefaultModuleIndex;
    Check(GetModuleByIndex(DefIdx).Name = '01_wireframe', 'Default prefers 01_wireframe');
    Check(GetModuleByIndex(1).Id < GetModuleByIndex(2).Id, 'Registry remains sorted by Id');

    M2Repl.Id := 2;
    M2Repl.Name := '02_sample';
    M2Repl.Title := 'Updated Two';
    M2Repl.Summary := 'Updated summary';
    M2Repl.Render := @DummyRender;
    RegisterModule(M2Repl);
    CheckIntEq(GetModuleCount, BaseCount + 2, 'Replacing by Id keeps count unchanged');
    Check(FindModuleByNameOrId('02_sample', Idx), 'Find replaced module');
    Check(GetModuleByIndex(Idx).Title = 'Updated Two', 'Replaced module updates Title');

    M2Repl.Title := 'Renamed Two';
    M2Repl.Summary := 'Renamed summary';
    RegisterModule(M2Repl);
    CheckIntEq(GetModuleCount, BaseCount + 2, 'Replacing by Name keeps count unchanged');
    Check(FindModuleByNameOrId('02_sample', Idx), 'Find renamed-title module');
    Check(GetModuleByIndex(Idx).Title = 'Renamed Two', 'Replaced module updates Title again');
  Finally
    UnregisterModuleById(1);
    UnregisterModuleById(2);
End;
CheckIntEq(GetModuleCount, BaseCount, 'Cleanup restores initial module count');
End;

Procedure TestModuleApiSuite;
Begin
  RunTestGroup('module_api');
  TestBuiltInAndLookup;
  TestRegistrationAndReplacement;
End;

End.
