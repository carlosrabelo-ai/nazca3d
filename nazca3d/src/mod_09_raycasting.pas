
Unit mod_09_raycasting;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
module_api;

Procedure RegisterRaycastingModule;
Procedure RenderRaycastingModule(Var Fb: TFramebuffer; Var State: TModuleState);

Implementation

Uses 
raycaster,
texture;

Var 
  GridMap: TGridMap;
  Cam: TRayCamera;
  WallTex: array[0..3] Of TTexture;
  AssetsReady: Boolean = False;

Function TintTexture(Const Src: TTexture; MulR, MulG, MulB: Integer): TTexture;

Var 
  I: Integer;
  C: TColor32;
  R, G, B: Integer;
Begin
  TexInit(Result, Src.Width, Src.Height);
  For I := 0 To High(Src.Pixels) Do
    Begin
      C := Src.Pixels[I];
      R := (ColorR(C) * MulR) Div 255;
      G := (ColorG(C) * MulG) Div 255;
      B := (ColorB(C) * MulB) Div 255;
      If R > 255 Then
        R := 255;
      If G > 255 Then
        G := 255;
      If B > 255 Then
        B := 255;
      Result.Pixels[I] := ColorRGB(Byte(R), Byte(G), Byte(B));
    End;
End;

Procedure EnsureAssets;
Begin
  If Not AssetsReady Then
    Begin
      GridMap := MapCreateDefault16x16;
      RayCamInit(Cam, 2.5, 2.5, 0.92, 0.39, 0.66);
      WallTex[0] := TexCreateBrick(64);
      WallTex[1] := TexCreateCheckerboard(
                    64, 8, ColorRGB(220, 224, 232), ColorRGB(52, 62, 82)
                    );
      WallTex[2] := TexCreateUVGrid(64);
      WallTex[3] := TintTexture(WallTex[0], 175, 215, 235);
      AssetsReady := True;
    End;
End;

Procedure RenderRaycastingModule(
                                 Var Fb: TFramebuffer;
                                 Var State: TModuleState
);

Var 
  Fwd, Strafe, Rot, MoveSpeed, RotSpeed: Double;
  HasInput: Boolean;
  ActiveCam: TRayCamera;
Begin
  EnsureAssets;

  MoveSpeed := 3.0 * State.Dt;
  RotSpeed := 2.0 * State.Dt;
  Fwd := 0.0;
  Strafe := 0.0;
  Rot := 0.0;

  If State.Input.KeyW Or State.Input.KeyUp Then
    Fwd := Fwd + MoveSpeed;
  If State.Input.KeyS Or State.Input.KeyDown Then
    Fwd := Fwd - MoveSpeed;
  If State.Input.KeyD Then
    Strafe := Strafe + MoveSpeed;
  If State.Input.KeyA Then
    Strafe := Strafe - MoveSpeed;
  If State.Input.KeyRight Then
    Rot := Rot + RotSpeed;
  If State.Input.KeyLeft Then
    Rot := Rot - RotSpeed;

  HasInput := 
              (Fwd <> 0.0) Or (Strafe <> 0.0) Or (Rot <> 0.0);

  If HasInput Then
    Begin
      If Rot <> 0.0 Then
        RayCamRotate(Cam, Rot);
      If (Fwd <> 0.0) Or (Strafe <> 0.0) Then
        RayCamMove(Cam, GridMap, Fwd, Strafe);
      ActiveCam := Cam;
    End
  Else
    Begin
      ActiveCam := Cam;
      RayCamRotate(ActiveCam, 0.35 * Sin(State.TimeSec * 0.6));
    End;

  RenderRaycaster(Fb, GridMap, ActiveCam, WallTex, Not State.AltMode);
End;

Procedure RegisterRaycastingModule;

Var 
  Desc: TModuleDesc;
Begin
  Desc.Id := 9;
  Desc.Name := '09_raycasting';
  Desc.Title := 'Raycasting 2.5D (DDA)';
  Desc.Summary := 'Wolfenstein 3D-style grid raycasting with textured walls';
  Desc.Render := @RenderRaycastingModule;
  RegisterModule(Desc);
End;

initialization
RegisterRaycastingModule;

finalization
If AssetsReady Then
  Begin
    TexFree(WallTex[3]);
    TexFree(WallTex[2]);
    TexFree(WallTex[1]);
    TexFree(WallTex[0]);
  End;

End.
