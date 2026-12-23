
Unit test_raycasting;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestRaycastingSuite;

Implementation

Uses 
framebuffer,
Math,
mod_09_raycasting,
module_api,
raycaster,
test_harness,
texture;

Procedure TestMapAndCamera;

Var 
  Map: TGridMap;
  Cam: TRayCamera;
  Dot: Double;
Begin
  Map := MapCreateDefault16x16;
  CheckIntEq(Map.Width, 16, 'Default map width = 16');
  CheckIntEq(Map.Height, 16, 'Default map height = 16');
  CheckIntEq(MapGetCell(Map, 0, 0), 1, 'Top-left border is wall');
  CheckIntEq(MapGetCell(Map, 15, 15), 1, 'Bottom-right border is wall');
  CheckIntEq(MapGetCell(Map, 2, 2), 0, 'Spawn cell (2,2) is open');
  CheckIntEq(MapGetCell(Map, -1, 2), 1, 'OOB X=-1 returns wall');
  CheckIntEq(MapGetCell(Map, 16, 2), 1, 'OOB X=16 returns wall');
  CheckIntEq(MapGetCell(Map, 2, -1), 1, 'OOB Y=-1 returns wall');
  CheckIntEq(MapGetCell(Map, 2, 16), 1, 'OOB Y=16 returns wall');

  RayCamInit(Cam, 2.5, 2.5, 1.0, 0.0, 0.66);
  Dot := Cam.DirX * Cam.PlaneX + Cam.DirY * Cam.PlaneY;
  CheckFloatNear(Dot, 0.0, 1e-6, 'Camera dir and plane perpendicular');

  RayCamRotate(Cam, Pi / 2.0);
  CheckFloatNear(Cam.DirX, 0.0, 1e-5, 'Rotate 90 deg DirX ~ 0');
  CheckFloatNear(Cam.DirY, 1.0, 1e-5, 'Rotate 90 deg DirY ~ 1');

  RayCamInit(Cam, 2.5, 2.5, 1.0, 0.0, 0.66);
  RayCamMove(Cam, Map, 10.0, 0.0);
  CheckIntEq(
             MapGetCell(Map, Floor(Cam.PosX), Floor(Cam.PosY)),
  0,
  'RayCamMove stops before entering wall'
  );
  Check(Cam.PosX < 6.0, 'RayCamMove stopped by pillar at x=6');
End;

Function MakeFlatWallRoom: TGridMap;

Var 
  X, Y: Integer;
Begin
  Result.Width := 10;
  Result.Height := 10;
  Result.Cells := Nil;
  SetLength(Result.Cells, 100);
  For Y := 0 To 9 Do
    For X := 0 To 9 Do
      If (X = 0) Or (X = 9) Or (Y = 0) Or (Y = 9) Or (X = 6) Then
        Result.Cells[Y * 10 + X] := 1
      Else
        Result.Cells[Y * 10 + X] := 0;
End;

Procedure TestCastRayDDA;

Const 
  CamXs: array[0..4] Of Double = (-0.9, -0.5, 0.0, 0.5, 0.9);

Var 
  Map: TGridMap;
  Cam: TRayCamera;
  Hit: TRayHit;
  I: Integer;
Begin
  Map := MakeFlatWallRoom;
  RayCamInit(Cam, 2.5, 4.5, 1.0, 0.0, 0.66);

  Hit := CastRayDDA(Map, Cam, 0.0);
  Check(Hit.Hit, 'Center ray hits wall');
  CheckIntEq(Hit.Side, 0, 'X-aligned ray hits Side=0');
  CheckIntEq(Hit.MapX, 6, 'Hits wall at MapX=6');
  CheckFloatNear(Hit.PerpWallDist, 3.5, 1e-4, 'Exact perp distance = 3.5');

  For I := 0 To 4 Do
    Begin
      Hit := CastRayDDA(Map, Cam, CamXs[I]);
      CheckFloatNear(
                     Hit.PerpWallDist, 3.5, 1e-3, 'Fisheye-free flat wall distance'
      );
    End;

  RayCamInit(Cam, 2.5, 4.5, 0.0, 1.0, 0.66);
  Hit := CastRayDDA(Map, Cam, 0.0);
  Check(Hit.Hit, 'Y-aligned ray hits wall');
  CheckIntEq(Hit.Side, 1, 'Y-aligned ray hits Side=1');
  CheckFloatNear(Hit.PerpWallDist, 4.5, 1e-4, 'Exact Y perp distance = 4.5');
End;

Procedure TestRenderRaycaster;

Var 
  FbNoMap, FbMap: TFramebuffer;
  Map: TGridMap;
  Cam: TRayCamera;
  Tex: array[0..0] Of TTexture;
  CeilPx, WallPx, FloorPx: TColor32;
  I, DiffCount: Integer;
Begin
  Map := MapCreateDefault16x16;
  RayCamInit(Cam, 2.5, 2.5, 1.0, 0.0, 0.66);
  Tex[0] := TexCreateBrick(64);
  FbInit(FbNoMap, 160, 120);
  FbInit(FbMap, 160, 120);
  Try
    RenderRaycaster(FbNoMap, Map, Cam, Tex, False);
    RenderRaycaster(FbMap, Map, Cam, Tex, True);

    CeilPx := FbGetPixel(FbNoMap, 80, 4);
    WallPx := FbGetPixel(FbNoMap, 80, 60);
    FloorPx := FbGetPixel(FbNoMap, 80, 115);

    Check(CeilPx <> WallPx, 'Ceiling color differs from wall center');
    Check(FloorPx <> WallPx, 'Floor color differs from wall center');
    Check(CeilPx <> FloorPx, 'Ceiling color differs from floor');

    DiffCount := 0;
    For I := 0 To High(FbNoMap.Pixels) Do
      If FbNoMap.Pixels[I] <> FbMap.Pixels[I] Then
        Inc(DiffCount);
    Check(DiffCount > 500, 'Minimap overlay changes framebuffer');
  Finally
    FbFree(FbMap);
    FbFree(FbNoMap);
    TexFree(Tex[0]);
End;
End;

Procedure TestRaycastingModule;

Var 
  Idx, IdIdx, I, DiffCount, IdleDiff: Integer;
  FbMapOn, FbMapOff, FbLater: TFramebuffer;
  State: TModuleState;
  CeilPx, WallPx, FloorPx: TColor32;
Begin
  RegisterRaycastingModule;
  Check(
        FindModuleByNameOrId('09_raycasting', Idx),
  '09_raycasting found by name'
  );
  Check(
        FindModuleByNameOrId('9', IdIdx),
  '09_raycasting found by id'
  );
  CheckIntEq(IdIdx, Idx, 'Name and id lookup match');

  FbInit(FbMapOn, 320, 240);
  FbInit(FbMapOff, 320, 240);
  FbInit(FbLater, 320, 240);
  Try
    State := Default(TModuleState);
    State.Dt := 1.0 / 60.0;
    State.TimeSec := 0.25;
    State.AltMode := False;
    RenderRaycastingModule(FbMapOn, State);

    State.AltMode := True;
    RenderRaycastingModule(FbMapOff, State);

    State.TimeSec := 2.0;
    RenderRaycastingModule(FbLater, State);

    CeilPx := FbGetPixel(FbMapOff, 160, 4);
    WallPx := FbGetPixel(FbMapOff, 160, 120);
    FloorPx := FbGetPixel(FbMapOff, 160, 235);
    Check(CeilPx <> WallPx, 'Module ceiling != wall');
    Check(FloorPx <> WallPx, 'Module floor != wall');
    Check(CeilPx <> FloorPx, 'Module ceiling != floor');

    DiffCount := 0;
    IdleDiff := 0;
    For I := 0 To High(FbMapOn.Pixels) Do
      Begin
        If FbMapOn.Pixels[I] <> FbMapOff.Pixels[I] Then
          Inc(DiffCount);
        If FbMapOff.Pixels[I] <> FbLater.Pixels[I] Then
          Inc(IdleDiff);
      End;
    Check(DiffCount > 500, 'AltMode toggles minimap overlay');
    CheckIntEq(IdleDiff, 0, 'Camera stays still without input');
  Finally
    FbFree(FbLater);
    FbFree(FbMapOff);
    FbFree(FbMapOn);
End;
End;

Procedure TestRaycastingSuite;
Begin
  RunTestGroup('raycasting');
  TestMapAndCamera;
  TestCastRayDDA;
  TestRenderRaycaster;
  TestRaycastingModule;
End;

End.
