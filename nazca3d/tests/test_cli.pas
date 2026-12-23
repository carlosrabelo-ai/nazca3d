
Unit test_cli;

{$MODE OBJFPC}{$H+}

Interface

Procedure TestCliSuite;

Implementation

Uses 
cli,
test_harness;

Procedure TestDefaultsAndModes;

Var 
  Opts: TCliOptions;
  Err: String;
  Empty: array Of String;
Begin
  Empty := Nil;
  Check(ParseCliArgs(Empty, Opts, Err), 'Empty args succeed');
  Check(Opts.Mode = cmRun, 'Default mode is cmRun');
  Check(Opts.ModuleQuery = '', 'Default module query is empty');
  CheckIntEq(Opts.Width, 640, 'Default width is 640');
  CheckIntEq(Opts.Height, 480, 'Default height is 480');
  Check(Not Opts.Headless, 'Default headless is False');
  CheckIntEq(Opts.Frames, 0, 'Default frames is 0');
  Check(Not Opts.FramesSet, 'Default FramesSet is False');
  Check(Opts.DumpPath = '', 'Default DumpPath is empty');
  Check(Err = '', 'Default ErrMsg is empty');

  Check(ParseCliArgs(['-h'], Opts, Err) and (Opts.Mode = cmHelp), '-h selects cmHelp');
  Check(ParseCliArgs(['--help'], Opts, Err) and (Opts.Mode = cmHelp), '--help selects cmHelp');
  Check(ParseCliArgs(['-v'], Opts, Err) and (Opts.Mode = cmVersion), '-v selects cmVersion');
  Check(ParseCliArgs(['--version'], Opts, Err) and (Opts.Mode = cmVersion),
  '--version selects cmVersion');
  Check(ParseCliArgs(['--list'], Opts, Err) and (Opts.Mode = cmList), '--list selects cmList');
End;

Procedure TestFlagsAndHeadless;

Var 
  Opts: TCliOptions;
  Err: String;
Begin
  Check(ParseCliArgs(['--headless'], Opts, Err), '--headless succeeds');
  Check(Opts.Headless, 'Headless is True');
  CheckIntEq(Opts.Frames, 1, 'Headless defaults Frames to 1');

  Check(ParseCliArgs(['-m', '01_wireframe', '-w', '320', '-H', '240',
        '--headless', '--frames', '12', '--dump', 'out.ppm'], Opts, Err),
  'Short and long flags combined succeed');
  Check(Opts.ModuleQuery = '01_wireframe', 'ModuleQuery set via -m');
  CheckIntEq(Opts.Width, 320, 'Width set via -w');
  CheckIntEq(Opts.Height, 240, 'Height set via -H');
  CheckIntEq(Opts.Frames, 12, 'Frames set via --frames');
  Check(Opts.FramesSet, 'FramesSet is True');
  Check(Opts.DumpPath = 'out.ppm', 'DumpPath set via --dump');

  Check(ParseCliArgs(['--module', '5', '--width', '64', '--height', '64'], Opts, Err),
  'Minimum resolution 64x64 accepted');
  Check(ParseCliArgs(['--width', '3840', '--height', '2160'], Opts, Err),
  'Maximum resolution 3840x2160 accepted');

  Check(ParseCliArgs(['5'], Opts, Err) And (Opts.ModuleQuery = '5'),
  'Positional numeric module ID accepted');
  Check(
        ParseCliArgs(['08_phong_shading', '--headless'], Opts, Err) And
  (Opts.ModuleQuery = '08_phong_shading') And Opts.Headless,
  'Positional module name with flag accepted'
  );
  Check(
        ParseCliArgs(['12', '--headless'], Opts, Err) And
  (Opts.ModuleQuery = '12'),
  'Positional module ID > 10 accepted'
  );
End;

Procedure TestErrors;

Var 
  Opts: TCliOptions;
  Err: String;
Begin
  Check(Not ParseCliArgs(['--bogus'], Opts, Err), 'Unknown flag fails');
  Check(Err = 'Error: unknown option: --bogus', 'Exact unknown option error');

  Check(Not ParseCliArgs(['5', 'extra'], Opts, Err), 'Extra positional fails');
  Check(Err = 'Error: unknown option: extra', 'Exact extra positional error');

  Check(
        Not ParseCliArgs(['-m', '5', 'extra'], Opts, Err),
  'Positional after -m fails'
  );
  Check(Err = 'Error: unknown option: extra', 'Exact positional after -m err');

  Check(Not ParseCliArgs(['--dump'], Opts, Err), 'Missing --dump value fails');
  Check(Err = 'Error: missing value for --dump', 'Exact missing --dump value error');

  Check(Not ParseCliArgs(['-m'], Opts, Err), 'Missing -m value fails');
  Check(Err = 'Error: missing value for -m', 'Exact missing -m value error');

  Check(Not ParseCliArgs(['--width'], Opts, Err), 'Missing --width value fails');
  Check(Err = 'Error: missing value for --width', 'Exact missing --width value error');

  Check(Not ParseCliArgs(['-H'], Opts, Err), 'Missing -H value fails');
  Check(Err = 'Error: missing value for -H', 'Exact missing -H value error');

  Check(Not ParseCliArgs(['--frames'], Opts, Err), 'Missing --frames value fails');
  Check(Err = 'Error: missing value for --frames', 'Exact missing --frames value error');

  Check(Not ParseCliArgs(['--width', 'abc'], Opts, Err), 'Non-integer width fails');
  Check(Err = 'Error: invalid integer for --width: abc', 'Exact invalid integer error');

  Check(Not ParseCliArgs(['--width', '$100'], Opts, Err), 'Hex integer width fails');
  Check(Err = 'Error: invalid integer for --width: $100', 'Exact hex rejected error');

  Check(Not ParseCliArgs(['--height', '12.5'], Opts, Err), 'Float height fails');
  Check(Err = 'Error: invalid integer for --height: 12.5', 'Exact float rejected error');

  Check(Not ParseCliArgs(['--frames', '0x10'], Opts, Err), '0x hex frames fails');
  Check(Err = 'Error: invalid integer for --frames: 0x10', 'Exact 0x hex rejected error');

  Check(Not ParseCliArgs(['--frames', '0'], Opts, Err), 'Zero frames fails');
  Check(Err = 'Error: invalid frame count: 0 (expected >= 1)', 'Exact zero frames error');

  Check(Not ParseCliArgs(['--frames', '-2'], Opts, Err), 'Negative frames fails');
  Check(Err = 'Error: invalid frame count: -2 (expected >= 1)', 'Exact negative frames error');

  Check(Not ParseCliArgs(['--width', '63', '--height', '480'], Opts, Err), 'Width < 64 fails');
  Check(Err = 'Error: invalid resolution: 63x480 (expected 64..3840 x 64..2160)',
        'Exact low width resolution error');

  Check(Not ParseCliArgs(['--width', '3841', '--height', '480'], Opts, Err), 'Width > 3840 fails');
  Check(Err = 'Error: invalid resolution: 3841x480 (expected 64..3840 x 64..2160)',
        'Exact high width resolution error');

  Check(Not ParseCliArgs(['--width', '640', '--height', '63'], Opts, Err), 'Height < 64 fails');
  Check(Err = 'Error: invalid resolution: 640x63 (expected 64..3840 x 64..2160)',
        'Exact low height resolution error');

  Check(Not ParseCliArgs(['--width', '640', '--height', '2161'], Opts, Err), 'Height > 2160 fails');
  Check(Err = 'Error: invalid resolution: 640x2161 (expected 64..3840 x 64..2160)',
        'Exact high height resolution error');
End;

Procedure TestCliSuite;
Begin
  RunTestGroup('cli');
  TestDefaultsAndModes;
  TestFlagsAndHeadless;
  TestErrors;
End;

End.
