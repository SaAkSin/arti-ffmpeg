{ Puts the components on the palette of the IDE. Programs do not use this unit. }
unit FFmpegReg;

interface

procedure Register;

implementation

{$R FFmpegReg.dcr}

uses
  Classes, ArtiFFmpeg.Components;

procedure Register;
begin
  RegisterComponents('Media', [TFFMediaInfo, TFFThumbnailer]);
end;

end.
