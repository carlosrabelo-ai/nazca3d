
Program nazca3d;

{$MODE OBJFPC}{$H+}

Uses 
mod_01_wireframe,
mod_02_backface_culling,
mod_03_painters_algo,
mod_04_flat_shading,
mod_05_zbuffer,
mod_06_gouraud_shading,
mod_07_texture_mapping,
mod_08_phong_shading,
mod_09_raycasting,
mod_10_fixed_point,
runner;

Var 
  Args: array Of String;
  I, Code: Integer;
Begin
  RegisterWireframeModule;
  RegisterBackfaceCullingModule;
  RegisterPaintersModule;
  RegisterFlatShadingModule;
  RegisterZBufferModule;
  RegisterGouraudModule;
  RegisterTextureMappingModule;
  RegisterPhongModule;
  RegisterRaycastingModule;
  RegisterFixedPointModule;
  Args := Nil;
  SetLength(Args, ParamCount);
  For I := 1 To ParamCount Do
    Args[I - 1] := ParamStr(I);

  Code := RunApp(Args);
  If Code <> 0 Then
    Halt(Code);
End.
