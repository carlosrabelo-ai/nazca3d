
Unit raycaster;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
texture;

Type 
  TGridMap = Record
    Width: Integer;
    Height: Integer;
    Cells: array Of Byte;
  End;

  TRayCamera = Record
    PosX, PosY: Double;
    DirX, DirY: Double;
    PlaneX, PlaneY: Double;
  End;

  TRayHit = Record
    Hit: Boolean;
    MapX, MapY: Integer;
    WallType: Byte;
    Side: Integer;
    PerpWallDist: Double;
    WallX: Double;
  End;

Function MapCreateDefault16x16: TGridMap;
Function MapGetCell(Const Map: TGridMap; X, Y: Integer): Byte;
Procedure RayCamInit(
                     out Cam: TRayCamera;
                     PosX, PosY, DirX, DirY, PlaneLen: Double
);
Procedure RayCamRotate(Var Cam: TRayCamera; AngleRad: Double);
Procedure RayCamMove(
                     Var Cam: TRayCamera;
                     Const Map: TGridMap;
                     ForwardDist, StrafeDist: Double
);
Function CastRayDDA(
                    Const Map: TGridMap;
                    Const Cam: TRayCamera;
                    CameraX: Double
): TRayHit;
Procedure RenderRaycaster(
                          Var Fb: TFramebuffer;
                          Const Map: TGridMap;
                          Const Cam: TRayCamera;
                          Const Textures: Array Of TTexture;
                          ShowMinimap: Boolean
);

Implementation

Uses 
Math,
raster2d;

Const 
  WALL_PAD = 0.2;

Function MapCreateDefault16x16: TGridMap;

Const 
  Layout: array[0..15] Of String = (
                                    '1111111111111111',
                                    '1000000000000001',
                                    '1000002200033001',
                                    '1000002000030001',
                                    '1004000000000001',
                                    '1004000000220001',
                                    '1000000000220001',
                                    '1000033000000001',
                                    '1000030000004401',
                                    '1000000000004001',
                                    '1022000040000001',
                                    '1020000044000001',
                                    '1000000000033001',
                                    '1000300000030001',
                                    '1000000000000001',
                                    '1111111111111111'
                                   );

Var 
  X, Y: Integer;
Begin
  Result.Width := 16;
  Result.Height := 16;
  Result.Cells := Nil;
  SetLength(Result.Cells, 256);
  For Y := 0 To 15 Do
    For X := 0 To 15 Do
      Result.Cells[Y * 16 + X] := Byte(Ord(Layout[Y][X + 1]) - Ord('0'));
End;

Function MapGetCell(Const Map: TGridMap; X, Y: Integer): Byte;
Begin
  If (X < 0) Or (X >= Map.Width) Or (Y < 0) Or (Y >= Map.Height) Or
     (Length(Map.Cells) < Map.Width * Map.Height) Then
    Exit(1);
  Result := Map.Cells[Y * Map.Width + X];
End;

Procedure RayCamInit(
                     out Cam: TRayCamera;
                     PosX, PosY, DirX, DirY, PlaneLen: Double
);

Var 
  Len: Double;
Begin
  Len := Sqrt(DirX * DirX + DirY * DirY);
  If Len < 1e-12 Then
    Begin
      DirX := 1.0;
      DirY := 0.0;
    End
  Else
    Begin
      DirX := DirX / Len;
      DirY := DirY / Len;
    End;
  Cam.PosX := PosX;
  Cam.PosY := PosY;
  Cam.DirX := DirX;
  Cam.DirY := DirY;
  Cam.PlaneX := -DirY * PlaneLen;
  Cam.PlaneY := DirX * PlaneLen;
End;

Procedure RayCamRotate(Var Cam: TRayCamera; AngleRad: Double);

Var 
  CA, SA, OldDirX, OldPlaneX: Double;
Begin
  CA := Cos(AngleRad);
  SA := Sin(AngleRad);
  OldDirX := Cam.DirX;
  Cam.DirX := Cam.DirX * CA - Cam.DirY * SA;
  Cam.DirY := OldDirX * SA + Cam.DirY * CA;
  OldPlaneX := Cam.PlaneX;
  Cam.PlaneX := Cam.PlaneX * CA - Cam.PlaneY * SA;
  Cam.PlaneY := OldPlaneX * SA + Cam.PlaneY * CA;
End;

Function IsWalkable(Const Map: TGridMap; X, Y: Double): Boolean;
Begin
  Result := 
            (MapGetCell(Map, Floor(X - WALL_PAD), Floor(Y - WALL_PAD)) = 0) And
            (MapGetCell(Map, Floor(X + WALL_PAD), Floor(Y - WALL_PAD)) = 0) And
            (MapGetCell(Map, Floor(X - WALL_PAD), Floor(Y + WALL_PAD)) = 0) And
            (MapGetCell(Map, Floor(X + WALL_PAD), Floor(Y + WALL_PAD)) = 0);
End;

Procedure RayCamMove(
                     Var Cam: TRayCamera;
                     Const Map: TGridMap;
                     ForwardDist, StrafeDist: Double
);

Var 
  PLen, SX, SY, DX, DY, NX, NY: Double;
  Step, Steps, I: Integer;
Begin
  PLen := Sqrt(Cam.PlaneX * Cam.PlaneX + Cam.PlaneY * Cam.PlaneY);
  If PLen > 1e-12 Then
    Begin
      SX := Cam.PlaneX / PLen;
      SY := Cam.PlaneY / PLen;
    End
  Else
    Begin
      SX := -Cam.DirY;
      SY := Cam.DirX;
    End;

  DX := Cam.DirX * ForwardDist + SX * StrafeDist;
  DY := Cam.DirY * ForwardDist + SY * StrafeDist;

  Steps := Max(1, Ceil(Sqrt(DX * DX + DY * DY) / 0.1));
  Step := Steps;
  DX := DX / Step;
  DY := DY / Step;

  For I := 1 To Steps Do
    Begin
      NX := Cam.PosX + DX;
      If IsWalkable(Map, NX, Cam.PosY) Then
        Cam.PosX := NX;
      NY := Cam.PosY + DY;
      If IsWalkable(Map, Cam.PosX, NY) Then
        Cam.PosY := NY;
    End;
End;

Function CastRayDDA(
                    Const Map: TGridMap;
                    Const Cam: TRayCamera;
                    CameraX: Double
): TRayHit;

Var 
  RayDirX, RayDirY, DeltaDistX, DeltaDistY: Double;
  SideDistX, SideDistY, PerpDist, WallX: Double;
  MapX, MapY, StepX, StepY, Side, Steps, MaxSteps: Integer;
  Cell: Byte;
Begin
  Result := Default(TRayHit);

  RayDirX := Cam.DirX + Cam.PlaneX * CameraX;
  RayDirY := Cam.DirY + Cam.PlaneY * CameraX;
  MapX := Floor(Cam.PosX);
  MapY := Floor(Cam.PosY);

  If Abs(RayDirX) < 1e-12 Then
    DeltaDistX := 1e30
  Else
    DeltaDistX := Abs(1.0 / RayDirX);
  If Abs(RayDirY) < 1e-12 Then
    DeltaDistY := 1e30
  Else
    DeltaDistY := Abs(1.0 / RayDirY);

  If RayDirX < 0.0 Then
    Begin
      StepX := -1;
      SideDistX := (Cam.PosX - MapX) * DeltaDistX;
    End
  Else
    Begin
      StepX := 1;
      SideDistX := (MapX + 1.0 - Cam.PosX) * DeltaDistX;
    End;

  If RayDirY < 0.0 Then
    Begin
      StepY := -1;
      SideDistY := (Cam.PosY - MapY) * DeltaDistY;
    End
  Else
    Begin
      StepY := 1;
      SideDistY := (MapY + 1.0 - Cam.PosY) * DeltaDistY;
    End;

  Side := 0;
  Cell := 0;
  MaxSteps := Map.Width + Map.Height + 16;
  For Steps := 1 To MaxSteps Do
    Begin
      If SideDistX < SideDistY Then
        Begin
          SideDistX := SideDistX + DeltaDistX;
          Inc(MapX, StepX);
          Side := 0;
        End
      Else
        Begin
          SideDistY := SideDistY + DeltaDistY;
          Inc(MapY, StepY);
          Side := 1;
        End;

      Cell := MapGetCell(Map, MapX, MapY);
      If Cell > 0 Then
        Begin
          Result.Hit := True;
          Break;
        End;
    End;

  If Side = 0 Then
    PerpDist := SideDistX - DeltaDistX
  Else
    PerpDist := SideDistY - DeltaDistY;
  If PerpDist < 1e-4 Then
    PerpDist := 1e-4;

  If Side = 0 Then
    WallX := Cam.PosY + PerpDist * RayDirY
  Else
    WallX := Cam.PosX + PerpDist * RayDirX;
  WallX := WallX - Floor(WallX);

  Result.MapX := MapX;
  Result.MapY := MapY;
  Result.WallType := Cell;
  Result.Side := Side;
  Result.PerpWallDist := PerpDist;
  Result.WallX := WallX;
End;

Procedure DrawMinimap(
                      Var Fb: TFramebuffer;
                      Const Map: TGridMap;
                      Const Cam: TRayCamera
);

Const 
  CELL_SZ = 5;
  OFF_X = 8;
  OFF_Y = 8;

Var 
  MX, MY, PX, PY, DX, DY, EndX, EndY: Integer;
  Cell: Byte;
  Col: TColor32;
Begin
  For MY := 0 To Map.Height - 1 Do
    For MX := 0 To Map.Width - 1 Do
      Begin
        Cell := MapGetCell(Map, MX, MY);
        Case Cell Of 
          0: Col := ColorRGB(18, 22, 32);
          1: Col := ColorRGB(175, 90, 75);
          2: Col := ColorRGB(210, 215, 225);
          3: Col := ColorRGB(90, 195, 215);
          Else
            Col := ColorRGB(205, 165, 85);
        End;
        For PY := 0 To CELL_SZ - 1 Do
          For PX := 0 To CELL_SZ - 1 Do
            FbPutPixel(
                       Fb, OFF_X + MX * CELL_SZ + PX, OFF_Y + MY * CELL_SZ + PY, Col
            );
      End;

  DX := OFF_X + Round(Cam.PosX * CELL_SZ);
  DY := OFF_Y + Round(Cam.PosY * CELL_SZ);
  EndX := DX + Round(Cam.DirX * CELL_SZ * 1.8);
  EndY := DY + Round(Cam.DirY * CELL_SZ * 1.8);
  DrawLine(Fb, DX, DY, EndX, EndY, ColorRGB(255, 230, 80));
  For PY := -1 To 1 Do
    For PX := -1 To 1 Do
      FbPutPixel(Fb, DX + PX, DY + PY, ColorRGB(255, 70, 70));
End;

Procedure RenderRaycaster(
                          Var Fb: TFramebuffer;
                          Const Map: TGridMap;
                          Const Cam: TRayCamera;
                          Const Textures: Array Of TTexture;
                          ShowMinimap: Boolean
);

Var 
  X, Y, HalfH, LineH, DrawStart, DrawEnd, TexIdx, RowOffset: Integer;
  T: Single;
  CamX, VCoord: Double;
  Hit: TRayHit;
  Col: TColor32;
Begin
  If (Fb.Width <= 0) Or (Fb.Height <= 0) Then
    Exit;

  HalfH := Fb.Height Div 2;
  For Y := 0 To Fb.Height - 1 Do
    Begin
      If Y < HalfH Then
        Begin
          T := Y / Max(1, HalfH);
          Col := ColorRGB(
                 Byte(Round(18 + 20 * T)),
                 Byte(Round(22 + 24 * T)),
                 Byte(Round(44 + 26 * T))
                 );
        End
      Else
        Begin
          T := (Y - HalfH) / Max(1, Fb.Height - HalfH);
          Col := ColorRGB(
                 Byte(Round(36 + 34 * T)),
                 Byte(Round(30 + 26 * T)),
                 Byte(Round(26 + 20 * T))
                 );
        End;
      RowOffset := Y * Fb.Width;
      For X := 0 To Fb.Width - 1 Do
        Fb.Pixels[RowOffset + X] := Col;
    End;

  For X := 0 To Fb.Width - 1 Do
    Begin
      CamX := 2.0 * X / Fb.Width - 1.0;
      Hit := CastRayDDA(Map, Cam, CamX);
      If Not Hit.Hit Then
        Continue;

      LineH := Trunc(Fb.Height / Hit.PerpWallDist);
      If LineH < 1 Then
        LineH := 1;
      DrawStart := -LineH Div 2 + HalfH;
      DrawEnd := LineH Div 2 + HalfH;
      If DrawStart < 0 Then
        DrawStart := 0;
      If DrawEnd >= Fb.Height Then
        DrawEnd := Fb.Height - 1;

      TexIdx := 0;
      If Length(Textures) > 0 Then
        TexIdx := (Integer(Hit.WallType) - 1) Mod Length(Textures);
      If TexIdx < 0 Then
        TexIdx := 0;

      For Y := DrawStart To DrawEnd Do
        Begin
          VCoord := (Y - (-LineH / 2.0 + HalfH)) / LineH;
          If Length(Textures) > 0 Then
            Col := TexSampleNearest(
                   Textures[TexIdx], Single(Hit.WallX), Single(VCoord)
                   )
          Else
            Col := ColorRGB(180, 120, 90);
          If Hit.Side = 1 Then
            Col := ((Col shr 1) And $007F7F7F) Or $FF000000;
          Fb.Pixels[Y * Fb.Width + X] := Col;
        End;
    End;

  If ShowMinimap Then
    DrawMinimap(Fb, Map, Cam);
End;

End.
