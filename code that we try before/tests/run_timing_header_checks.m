function run_timing_header_checks
% Portable synthetic binary fixtures; no uploaded DICOM or patient data.
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s'));
standard=fullfile(folder,'standard.dcm'); writeFixture(standard,false,false);
r=diagnose_dicom_timing(standard,'');
assert(r.StandardExplicitLE.ReachedPixelData);
assert(r.StandardExplicitLE.Fields.NumberOfFrames{1}==3);
assert(isequal(r.StandardExplicitLE.Fields.FrameTimeVector{1},[0 40 50]));
assert(isequal(r.StandardExplicitLE.Fields.FrameTime,{40,41}));
assert(~isfield(r.StandardExplicitLE.Fields,'PatientName'));
legacy=fullfile(folder,'legacy.dcm'); writeFixture(legacy,true,false);
r=diagnose_dicom_timing(legacy,'');
assert(r.LegacySonos.ReachedPixelData && r.LegacySonos.Fields.NumberOfFrames{1}==3);
assert(~r.StandardExplicitLE.ReachedPixelData);
broken=fullfile(folder,'broken.dcm'); writeFixture(broken,false,true);
r=diagnose_dicom_timing(broken,''); assert(~r.StandardExplicitLE.ReachedPixelData);
invalid=fullfile(folder,'invalid_numeric.dcm'); writeFixture(invalid,true,false,true);
r=diagnose_dicom_timing(invalid,'');
assert(r.ReportVersion==2 && r.LegacySonos.ReachedPixelData);
assert(r.LegacySonos.Fields.NumberOfFrames{1}==3);
assert(numel(r.LegacySonos.InvalidNumericValues)==1);
issue=r.LegacySonos.InvalidNumericValues{1};
assert(strcmp(issue.Field,'FrameTime') && strcmp(issue.PrintableASCII,'1.#INF0000'));
assert(isequal(r.LegacySonos.Fields.FrameTime,{40,41}));
assert(isempty(strfind(jsonencode(r),'PRIVATE NAME')));
fprintf('PASS: standard/legacy headers, invalid numeric field recovery, duplicates, pixel stop, privacy and corrupt lengths.\n');
end

function writeFixture(path,legacy,broken,invalidNumber)
if nargin<4, invalidNumber=false; end
fid=fopen(path,'wb','ieee-le'); cleanup=onCleanup(@() fclose(fid));
fwrite(fid,zeros(1,128),'uint8'); fwrite(fid,'DICM','char');
if legacy
    % Original Sonos reader skips six additional bytes after a short OB value.
    fwrite(fid,[2 1],'uint16'); fwrite(fid,'OB','char'); fwrite(fid,2,'uint16');
    fwrite(fid,[0 1 2 3 4 5 6 7],'uint8');
end
tag(fid,[16 16],'PN','PRIVATE NAME');
if invalidNumber, tag(fid,[24 hex2dec('1063')],'DS','1.#INF0000'); end
tag(fid,[40 8],'IS','3 ');
tag(fid,[24 hex2dec('1063')],'DS','40');
tag(fid,[24 hex2dec('1063')],'DS','41');
tag(fid,[24 hex2dec('1065')],'DS','0\40\50 ');
if broken
    fwrite(fid,[8 8],'uint16'); fwrite(fid,'LO','char'); fwrite(fid,60000,'uint16'); return;
end
fwrite(fid,[hex2dec('7FE0') hex2dec('0010')],'uint16');
% Deliberately omit pixel VR/length/payload. The scanner must stop at the tag.
end

function tag(fid,pair,vr,value)
fwrite(fid,pair,'uint16'); fwrite(fid,vr,'char'); fwrite(fid,numel(value),'uint16'); fwrite(fid,value,'char');
end
