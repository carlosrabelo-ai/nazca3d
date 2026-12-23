
Unit lighting;

{$MODE OBJFPC}{$H+}

Interface

Uses 
framebuffer,
math3d;

Type 
  TDirectionalLight = Record
    Dir: TVec3;
    Ambient: Single;
    Diffuse: Single;
    Color: TColor32;
  End;

  TPhongMaterial = Record
    BaseColor: TColor32;
    SpecularColor: TColor32;
    Ka: Single;
    Kd: Single;
    Ks: Single;
    Shininess: Single;
  End;

Function MakeDirectionalLight(
                              Const DirToLight: TVec3;
                              Ambient, Diffuse: Single;
                              Color: TColor32
): TDirectionalLight;

Function ShadeLambert(
                      Const Normal: TVec3;
                      Const Light: TDirectionalLight;
                      BaseColor: TColor32
): TColor32;

Procedure ShadeLambertRGB(
                          Const Normal: TVec3;
                          Const Light: TDirectionalLight;
                          BaseColor: TColor32;
                          out R, G, B: Single
);

Function MakePhongMaterial(
                           BaseColor, SpecularColor: TColor32;
                           Ka, Kd, Ks, Shininess: Single
): TPhongMaterial;

Function ShadePhong(
                    Const WorldPos, Normal, CamPos: TVec3;
                    Const Light: TDirectionalLight;
                    Const Mat: TPhongMaterial
): TColor32;

Implementation

Uses 
Math;

Function Clamp01(V: Single): Single;
Begin
  If V < 0.0 Then
    Result := 0.0
  Else If V > 1.0 Then
         Result := 1.0
  Else
    Result := V;
End;

Function ClampByte(V: Single): Byte;

Var 
  R: Integer;
Begin
  R := Round(V);
  If R < 0 Then
    Result := 0
  Else If R > 255 Then
         Result := 255
  Else
    Result := Byte(R);
End;

Function MakeDirectionalLight(
                              Const DirToLight: TVec3;
                              Ambient, Diffuse: Single;
                              Color: TColor32
): TDirectionalLight;
Begin
  Result.Dir := Vec3Normalize(DirToLight);
  Result.Ambient := Ambient;
  Result.Diffuse := Diffuse;
  Result.Color := Color;
End;

Function ShadeLambert(
                      Const Normal: TVec3;
                      Const Light: TDirectionalLight;
                      BaseColor: TColor32
): TColor32;

Var 
  N: TVec3;
  NdotL, Intensity: Single;
  R, G, B: Byte;
Begin
  N := Vec3Normalize(Normal);
  NdotL := Vec3Dot(N, Light.Dir);
  If NdotL < 0.0 Then
    NdotL := 0.0;

  Intensity := Clamp01(Light.Ambient + NdotL * Light.Diffuse);
  R := ClampByte(
       ColorR(BaseColor) * (ColorR(Light.Color) / 255.0) * Intensity
       );
  G := ClampByte(
       ColorG(BaseColor) * (ColorG(Light.Color) / 255.0) * Intensity
       );
  B := ClampByte(
       ColorB(BaseColor) * (ColorB(Light.Color) / 255.0) * Intensity
       );
  Result := ColorRGB(R, G, B);
End;

Function Clamp255(V: Single): Single;
Begin
  If V < 0.0 Then
    Result := 0.0
  Else If V > 255.0 Then
         Result := 255.0
  Else
    Result := V;
End;

Procedure ShadeLambertRGB(
                          Const Normal: TVec3;
                          Const Light: TDirectionalLight;
                          BaseColor: TColor32;
                          out R, G, B: Single
);

Var 
  N: TVec3;
  NdotL, Intensity: Single;
Begin
  N := Vec3Normalize(Normal);
  NdotL := Vec3Dot(N, Light.Dir);
  If NdotL < 0.0 Then
    NdotL := 0.0;

  Intensity := Clamp01(Light.Ambient + NdotL * Light.Diffuse);
  R := Clamp255(
       ColorR(BaseColor) * (ColorR(Light.Color) / 255.0) * Intensity
       );
  G := Clamp255(
       ColorG(BaseColor) * (ColorG(Light.Color) / 255.0) * Intensity
       );
  B := Clamp255(
       ColorB(BaseColor) * (ColorB(Light.Color) / 255.0) * Intensity
       );
End;

Function MakePhongMaterial(
                           BaseColor, SpecularColor: TColor32;
                           Ka, Kd, Ks, Shininess: Single
): TPhongMaterial;
Begin
  Result.BaseColor := BaseColor;
  Result.SpecularColor := SpecularColor;
  Result.Ka := Ka;
  Result.Kd := Kd;
  Result.Ks := Ks;
  Result.Shininess := Shininess;
End;

Function ShadePhong(
                    Const WorldPos, Normal, CamPos: TVec3;
                    Const Light: TDirectionalLight;
                    Const Mat: TPhongMaterial
): TColor32;

Var 
  N, L, V, RVec: TVec3;
  NdotL, RdotV, Diff, Spec, LR, LG, LB: Single;
  OutR, OutG, OutB: Byte;
Begin
  N := Vec3Normalize(Normal);
  L := Light.Dir;
  V := Vec3Normalize(Vec3Sub(CamPos, WorldPos));
  NdotL := Vec3Dot(N, L);

  If NdotL <= 0.0 Then
    Begin
      Diff := 0.0;
      Spec := 0.0;
    End
  Else
    Begin
      Diff := NdotL;
      RVec := Vec3Normalize(Vec3Sub(Vec3Scale(N, 2.0 * NdotL), L));
      RdotV := Vec3Dot(RVec, V);
      If RdotV > 0.0 Then
        Spec := Power(RdotV, Mat.Shininess)
      Else
        Spec := 0.0;
    End;

  LR := ColorR(Light.Color) / 255.0;
  LG := ColorG(Light.Color) / 255.0;
  LB := ColorB(Light.Color) / 255.0;

  OutR := ClampByte(
          Mat.Ka * ColorR(Mat.BaseColor) +
          Mat.Kd * Diff * ColorR(Mat.BaseColor) * LR +
          Mat.Ks * Spec * ColorR(Mat.SpecularColor) * LR
          );
  OutG := ClampByte(
          Mat.Ka * ColorG(Mat.BaseColor) +
          Mat.Kd * Diff * ColorG(Mat.BaseColor) * LG +
          Mat.Ks * Spec * ColorG(Mat.SpecularColor) * LG
          );
  OutB := ClampByte(
          Mat.Ka * ColorB(Mat.BaseColor) +
          Mat.Kd * Diff * ColorB(Mat.BaseColor) * LB +
          Mat.Ks * Spec * ColorB(Mat.SpecularColor) * LB
          );
  Result := ColorRGB(OutR, OutG, OutB);
End;

End.
