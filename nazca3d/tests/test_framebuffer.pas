
Unit test_framebuffer;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestFramebufferSuite;

Implementation

Uses 
Classes,
framebuffer,
ppm,
SysUtils,
test_harness;

Procedure TestColorPacking;

Var 
  C: TColor32;
Begin
  C := ColorARGB($AB, $12, $34, $56);
  CheckIntEq(ColorA(C), $AB, 'ColorA extracts alpha');
  CheckIntEq(ColorR(C), $12, 'ColorR extracts red');
  CheckIntEq(ColorG(C), $34, 'ColorG extracts green');
  CheckIntEq(ColorB(C), $56, 'ColorB extracts blue');
  CheckColorEq(ColorRGB($FE, $01, $80), $FFFE0180, 'ColorRGB sets opaque alpha');
End;

Procedure TestFramebufferLifecycleAndBounds;

Var 
  Fb: TFramebuffer;
Begin
  FbInit(Fb, 0, 10);
  CheckIntEq(Fb.Width, 0, 'FbInit rejects zero width');
  CheckIntEq(Fb.Height, 0, 'FbInit resets height on invalid width');
  CheckIntEq(Length(Fb.Pixels), 0, 'FbInit leaves pixels empty on invalid dims');

  FbInit(Fb, -4, -2);
  CheckIntEq(Length(Fb.Pixels), 0, 'FbInit rejects negative dims');

  FbInit(Fb, 8, 6);
  CheckIntEq(Fb.Width, 8, 'FbInit sets width');
  CheckIntEq(Fb.Height, 6, 'FbInit sets height');
  CheckIntEq(Length(Fb.Pixels), 48, 'FbInit allocates W*H pixels');
  CheckColorEq(FbGetPixel(Fb, 0, 0), ColorRGB(0, 0, 0), 'FbInit clears to black');

  FbClear(Fb, ColorRGB(10, 20, 30));
  CheckColorEq(FbGetPixel(Fb, 7, 5), ColorRGB(10, 20, 30), 'FbClear fills last pixel');

  FbPutPixel(Fb, 3, 2, ColorRGB(200, 100, 50));
  CheckColorEq(FbGetPixel(Fb, 3, 2), ColorRGB(200, 100, 50), 'FbPutPixel writes in-bounds pixel');

  FbPutPixel(Fb, -1, 0, ColorRGB(255, 0, 0));
  FbPutPixel(Fb, 0, -1, ColorRGB(255, 0, 0));
  FbPutPixel(Fb, 8, 0, ColorRGB(255, 0, 0));
  FbPutPixel(Fb, 0, 6, ColorRGB(255, 0, 0));
  CheckColorEq(FbGetPixel(Fb, -1, 0), 0, 'FbGetPixel returns 0 for x < 0');
  CheckColorEq(FbGetPixel(Fb, 0, -1), 0, 'FbGetPixel returns 0 for y < 0');
  CheckColorEq(FbGetPixel(Fb, 8, 0), 0, 'FbGetPixel returns 0 for x >= width');
  CheckColorEq(FbGetPixel(Fb, 0, 6), 0, 'FbGetPixel returns 0 for y >= height');
  CheckColorEq(FbGetPixel(Fb, 0, 0), ColorRGB(10, 20, 30),
  'Out-of-bounds put does not corrupt origin');

  FbFree(Fb);
  CheckIntEq(Fb.Width, 0, 'FbFree resets width');
  CheckIntEq(Fb.Height, 0, 'FbFree resets height');
  CheckIntEq(Length(Fb.Pixels), 0, 'FbFree releases pixel array');
End;

Procedure TestRenderTestCard;

Var 
  Fb: TFramebuffer;
Begin
  FbInit(Fb, 16, 16);
  Try
    FbRenderTestCard(Fb);
    CheckColorEq(FbGetPixel(Fb, 0, 0), ColorRGB(0, 0, 0), 'Test card top-left corner');
    CheckColorEq(FbGetPixel(Fb, 15, 0), ColorRGB(255, 0, 15), 'Test card top-right corner');
    CheckColorEq(FbGetPixel(Fb, 0, 15), ColorRGB(0, 255, 15), 'Test card bottom-left corner');
    CheckColorEq(FbGetPixel(Fb, 15, 15), ColorRGB(255, 255, 0), 'Test card bottom-right corner');
  Finally
    FbFree(Fb);
End;
End;

Procedure TestPpmWrite;

Var 
  Fb: TFramebuffer;
  ErrMsg, TmpPath, BadPath: String;
  Stream: TFileStream;
  Data: array Of Byte;
  Header: RawByteString;
  ExpectedLen: Integer;
Begin
  TmpPath := GetTempDir(False) + 'nazca3d_test_fb.ppm';
  BadPath := '/nonexistent_dir_nazca3d/out.ppm';
  FbInit(Fb, 4, 3);
  Try
    FbClear(Fb, ColorRGB(12, 34, 56));
    FbPutPixel(Fb, 0, 0, ColorRGB(255, 0, 128));
    Check(PpmWriteFile(Fb, TmpPath, ErrMsg), 'PpmWriteFile succeeds on valid path');
    Check(ErrMsg = '', 'PpmWriteFile clears ErrMsg on success');

    Header := 'P6'#10'4 3'#10'255'#10;
    ExpectedLen := Length(Header) + 4 * 3 * 3;
    Data := Nil;
    Stream := TFileStream.Create(TmpPath, fmOpenRead);
    Try
      CheckIntEq(Stream.Size, ExpectedLen, 'PPM file size matches header + W*H*3');
      SetLength(Data, Stream.Size);
      Stream.ReadBuffer(Data[0], Length(Data));
    Finally
      Stream.Free;
End;
CheckIntEq(Data[0], Ord('P'), 'PPM header byte 0');
CheckIntEq(Data[1], Ord('6'), 'PPM header byte 1');
CheckIntEq(Data[Length(Header)], 255, 'PPM pixel (0,0) R');
CheckIntEq(Data[Length(Header) + 1], 0, 'PPM pixel (0,0) G');
CheckIntEq(Data[Length(Header) + 2], 128, 'PPM pixel (0,0) B');
CheckIntEq(Data[Length(Header) + 3], 12, 'PPM pixel (1,0) R');
CheckIntEq(Data[Length(Header) + 4], 34, 'PPM pixel (1,0) G');
CheckIntEq(Data[Length(Header) + 5], 56, 'PPM pixel (1,0) B');
DeleteFile(TmpPath);

Check(Not PpmWriteFile(Fb, BadPath, ErrMsg), 'PpmWriteFile fails on invalid path');
Check(ErrMsg = 'Error: failed to write PPM file: ' + BadPath,
      'PpmWriteFile returns exact error message');
Finally
  FbFree(Fb);
End;
End;

Procedure TestFramebufferSuite;
Begin
  RunTestGroup('framebuffer');
  TestColorPacking;
  TestFramebufferLifecycleAndBounds;
  TestRenderTestCard;
  TestPpmWrite;
End;

End.
