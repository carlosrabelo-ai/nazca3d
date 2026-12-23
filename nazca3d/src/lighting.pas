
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

Implementation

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
  R := ClampByte(ColorR(BaseColor) * (ColorR(Light.Color) / 255.0) * Intensity);
  G := ClampByte(ColorG(BaseColor) * (ColorG(Light.Color) / 255.0) * Intensity);
  B := ClampByte(ColorB(BaseColor) * (ColorB(Light.Color) / 255.0) * Intensity);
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

End.
