function report = diagnose_dicom_timing(filename, outputFile)
% DIAGNOSE_DICOM_TIMING Header-only timing inspection; does not call dicominfo.
% Run diagnose_dicom_timing, select the ORIGINAL DICOM, then save the TXT.
% No pixel payload, patient identifiers, dates or file paths are exported.
% Two bounded scans: standard explicit little endian and legacy Sonos layout.
% Neither scan verifies that a time value represents a 3-D volume interval.
report=[];
if nargin<1 || isempty(filename)
    [name,folder]=uigetfile({'*.dcm','DICOM files';'*.*','All files'},'Select the original DICOM for timing inspection');
    if isequal(name,0), return; end
    filename=fullfile(folder,name);
end
report=struct('ReportVersion',2,'Format','Header-only DICOM timing inspection', ...
    'StandardExplicitLE',scan(filename,false),'LegacySonos',scan(filename,true), ...
    'Notes',{{'No dicominfo call and no pixel payload reading.', ...
    'A scan that does not reach PixelData cannot establish that a field is absent.', ...
    'Skipped sequences may contain additional timing information.', ...
    'FrameTime and FrameTimeVector are in milliseconds when standard tag semantics apply.', ...
    'CineRate, RecommendedDisplayFrameRate, HeartRate and ActualFrameDuration do not establish a volume interval.', ...
    'All repeated recognized values are retained, not silently overwritten.', ...
    'Invalid numeric values are recorded and skipped by their declared length; they are never used as timing.', ...
    'LegacySonos follows the supplied readDicom3D OB handling; it is not a general DICOM parser.'}});
displayScan('Standard explicit little endian',report.StandardExplicitLE);
displayScan('Legacy Sonos reader-compatible layout',report.LegacySonos);
if nargin<2
    [name,folder]=uiputfile('*.txt','Save the timing report','dicom_timing_report_v2.txt');
    if isequal(name,0), return; end
    outputFile=fullfile(folder,name);
end
if ~isempty(outputFile)
    fid=fopen(outputFile,'wt'); assert(fid>=0,'walltime:Report','Cannot write the report.');
    cleanup=onCleanup(@() fclose(fid));
    fprintf(fid,'%s\n',jsonencode(report));
end
end

function out=scan(filename,legacy)
out=struct('Status','not_read','ReachedPixelData',false,'Fields',struct(), ...
    'TagLayout',{{}},'SequenceValuesSkipped',false,'InvalidNumericValues',{{}});
fid=fopen(filename,'rb','ieee-le');
assert(fid>=0,'walltime:Report','Cannot open the selected DICOM.');
cleanup=onCleanup(@() fclose(fid));
fseek(fid,0,'eof'); fileSize=ftell(fid); fseek(fid,128,'bof');
if ~strcmp(char(fread(fid,4,'*char').'),'DICM')
    out.Status='missing_DICM_preamble'; return;
end
validVR={'AE','AS','AT','CS','DA','DS','DT','FL','FD','IS','LO','LT','OB','OD','OF','OL', ...
    'OV','OW','PN','SH','SL','SQ','SS','ST','SV','TM','UC','UI','UL','UN','UR','US','UT','UV'};
longVR={'OB','OD','OF','OL','OV','OW','SQ','UC','UR','UT','UN'};
headerLimit=min(fileSize,4*1024*1024);
for k=1:2000
    if ftell(fid)+4>headerLimit, out.Status='header_scan_limit_or_truncated'; return; end
    tags=fread(fid,2,'uint16');
    if numel(tags)~=2, out.Status='truncated_tag'; return; end
    tag=sprintf('%04X_%04X',tags);
    if strcmp(tag,'7FE0_0010')
        out.Status='reached_pixel_data'; out.ReachedPixelData=true; return;
    end
    vr=char(fread(fid,2,'*char').'); shortLength=fread(fid,1,'uint16');
    if isempty(shortLength) || ~ismember(vr,validVR)
        out.Status='unsupported_layout_or_VR'; return;
    end
    len=shortLength;
    if ~legacy && ismember(vr,longVR)
        if shortLength~=0, out.Status='invalid_reserved_bytes'; return; end
        len=fread(fid,1,'uint32');
    elseif legacy && ismember(vr,setdiff(longVR,{'OB'}))
        out.Status='long_VR_not_supported_by_legacy_scan'; return;
    end
    if isempty(len) || len==double(intmax('uint32'))
        out.Status='undefined_length_not_supported'; return;
    end
    valueStart=ftell(fid); next=valueStart+len;
    if legacy && strcmp(vr,'OB'), next=next+6; end
    if next>headerLimit || next>fileSize
        out.Status='value_length_exceeds_header_limit_or_file'; return;
    end
    out.TagLayout{end+1}=sprintf('%s %s %d',tag,vr,len);
    name=''; expected='';
    switch tag
        case '0028_0008', name='NumberOfFrames'; expected='IS';
        case '0018_1063', name='FrameTime'; expected='DS';
        case '0018_1065', name='FrameTimeVector'; expected='DS';
        case '0018_0040', name='CineRate'; expected='IS';
        case '0008_2144', name='RecommendedDisplayFrameRate'; expected='IS';
        case '0018_1242', name='ActualFrameDuration'; expected='IS';
        case '0018_1088', name='HeartRate'; expected='IS';
        case '0018_1062', name='NominalInterval'; expected='IS';
        case '0028_0010', name='Rows'; expected='US';
        case '0028_0011', name='Columns'; expected='US';
        case '3001_1001', name='LegacyDepth'; expected='UL';
    end
    if ~isempty(name) && strcmp(vr,expected)
        value=[];
        if strcmp(vr,'US') && len==2, value=fread(fid,1,'uint16');
        elseif strcmp(vr,'UL') && len==4, value=fread(fid,1,'uint32');
        elseif ismember(vr,{'IS','DS'}) && len>0 && len<=65534
            raw=strtrim(char(fread(fid,len,'*char').')); raw(raw==char(0))=[];
            parts=strsplit(raw,'\'); value=str2double(parts);
        end
        if isempty(value) || any(~isfinite(value))
            % A valid declared field length still gives the next tag position.
            % Preserve bounded raw bytes ONLY for recognized numeric fields,
            % then continue to find frame counts and later timing fields.
            fseek(fid,valueStart,'bof'); bytes=fread(fid,min(len,64),'*uint8').';
            printable=char(bytes); printable(bytes<32 | bytes>126)='.';
            issue=struct('Field',name,'Tag',tag,'VR',vr,'DeclaredLength',len, ...
                'ValueOffset',valueStart,'RawHex',strtrim(sprintf('%02X ',bytes)), ...
                'PrintableASCII',printable,'RawValueTruncated',len>64);
            out.InvalidNumericValues{end+1}=issue;
        else
            if ~isfield(out.Fields,name), out.Fields.(name)={}; end
            out.Fields.(name){end+1}=value;
        end
    end
    if strcmp(vr,'SQ'), out.SequenceValuesSkipped=true; end
    if fseek(fid,next,'bof')~=0, out.Status='seek_failed'; return; end
end
out.Status='tag_count_limit';
end

function displayScan(label,s)
fprintf('\n%s\nStatus: %s\nReached PixelData: %d\n',label,s.Status,s.ReachedPixelData);
names=fieldnames(s.Fields);
for k=1:numel(names)
    occurrences=s.Fields.(names{k});
    for j=1:numel(occurrences)
        v=occurrences{j};
        if numel(v)>12, text=sprintf('%d values, first 6: %s',numel(v),mat2str(v(1:6)));
        else, text=mat2str(v); end
        fprintf('%s [%d]: %s\n',names{k},j,text);
    end
end
for k=1:numel(s.InvalidNumericValues)
    issue=s.InvalidNumericValues{k};
    fprintf('INVALID %s: text="%s"; hex=%s; skipped, not used as timing.\n', ...
        issue.Field,issue.PrintableASCII,issue.RawHex);
end
fprintf('Sequences skipped: %d\n',s.SequenceValuesSkipped);
end
