
Unit test_raycasting;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestRaycastingSuite;

Implementation

Uses 
Math,
raycaster,
test_harness;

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

Procedure TestRaycastingSuite;
Begin
  RunTestGroup('raycasting');
  TestMapAndCamera;
End;

End.
