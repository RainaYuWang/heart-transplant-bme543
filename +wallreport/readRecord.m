function r = readRecord(path)
% Read saved measurements only. Never execute FIGs or load a DICOM.
[~,~,ext]=fileparts(path);
r=struct('file',path,'dataset','','months',nan,'site','','label','','group','Other', ...
    'frames',[],'values',[],'status',{{}},'unit','','time_s',[], ...
    'measurements',{{}},'spacing',[],'is_mat',strcmpi(ext,'.mat'));
if r.is_mat
    s=load(path,'result');
    assert(isfield(s,'result') && isstruct(s.result) && isscalar(s.result), ...
        'wallreport:Input','Select a result MAT, not a plan: %s',path);
    q=s.result;
    required={'schema_id','dataset_id','months_postop','site','frames','frame_range', ...
        'measurements','status','plane_spacing_mm','calibration_status','is_demo'};
    assert(all(isfield(q,required)) && strcmp(q.schema_id,'wall_radial_v1'), ...
        'wallreport:Schema','Unsupported radial result: %s',path);
    assert(~q.is_demo,'wallreport:Demo','Do not mix demo and measured results.');
    r.dataset=q.dataset_id; r.months=q.months_postop; r.site=q.site;
    r.frames=q.frames(:); r.status=q.status(:); r.measurements=q.measurements(:);
    r.spacing=q.plane_spacing_mm; r.unit=q.calibration_status;
    assert(isequal(r.frames,(q.frame_range(1):q.frame_range(2))') && ...
        numel(r.measurements)==numel(r.frames),'wallreport:Frames','Inconsistent frame fields in %s.',path);
    r.values=nan(size(r.frames));
    for k=1:numel(r.frames)
        if strcmp(r.status{k},'measured')
            m=r.measurements{k};
            assert(isstruct(m) && isfield(m,'mean_mm') && isfield(m,'frame') && ...
                m.frame==r.frames(k),'wallreport:Measurement','Missing/mismatched measurement in %s.',path);
            r.values(k)=m.mean_mm;
        end
    end
    if isfield(q,'time_s') && ~isempty(q.time_s), r.time_s=q.time_s(:);
    elseif isfield(q,'timing') && isfield(q.timing,'volume_time_s')
        t=q.timing.volume_time_s(:);
        assert(numel(t)>=max(r.frames),'wallreport:Time','Incomplete acquisition clock.');
        r.time_s=t(r.frames);
    elseif isfield(q,'frame_interval_s') && isfinite(q.frame_interval_s) && q.frame_interval_s>0
        r.time_s=(r.frames-r.frames(1))*q.frame_interval_s;
    end
else
    [names,columns]=readCSV(path);
    required={'Dataset','MonthsPostop','Site','Frame','MeanThickness_mm','Status','SourceUnitAssumption','Synthetic'};
    assert(all(ismember(required,names)),'wallreport:Schema','Missing radial CSV columns in %s.',path);
    get=@(name) columns{find(strcmp(names,name),1)};
    r.dataset=constantText(get('Dataset')); r.site=constantText(get('Site'));
    months=str2double(get('MonthsPostop')); assert(all(months==months(1)),'wallreport:CSV','Mixed study metadata.');
    r.months=months(1); r.frames=str2double(get('Frame'));
    r.values=str2double(get('MeanThickness_mm')); r.status=strtrim(get('Status'));
    r.unit=constantText(get('SourceUnitAssumption'));
    synthetic=strtrim(get('Synthetic'));
    assert(all(strcmp(synthetic,'0')|strcmpi(synthetic,'false')),'wallreport:Demo','Synthetic/unknown export found.');
    if ismember('Time_s',names), r.time_s=str2double(get('Time_s')); end
end
if any(strcmp(r.unit,{'cm assumed; not DICOM verified','cm_assumed_by_user_not_DICOM_verified'}))
    r.unit='cm_assumed_by_user_not_DICOM_verified';
end
n=numel(r.frames);
assert(n>=2 && all(isfinite(r.frames)) && all(r.frames>=1 & r.frames==fix(r.frames)) && ...
    all(diff(r.frames)==1) && numel(r.status)==n && numel(r.values)==n, ...
    'wallreport:Frames','Require at least two contiguous original frame rows, including gaps: %s',path);
assert(all(ismember(r.status,{'measured','skipped','not_measured'})), ...
    'wallreport:Status','Unknown measurement status in %s.',path);
measured=strcmp(r.status,'measured');
assert(all(isfinite(r.values(measured)) & r.values(measured)>0), ...
    'wallreport:Values','Measured thickness must be finite and positive: %s',path);
r.values(~measured)=nan;
if ~isempty(r.time_s)
    assert(numel(r.time_s)==n && all(isfinite(r.time_s)) && all(diff(r.time_s)>0), ...
        'wallreport:Time','Saved timing must increase and cover every selected frame: %s',path);
    r.time_s=r.time_s(:)-r.time_s(1);
end
[r.label,r.group]=identity(r.dataset,r.months);
end

function [names,columns]=readCSV(path)
fid=fopen(path,'rt'); assert(fid>=0,'wallreport:CSV','Cannot read %s.',path);
cleanup=onCleanup(@() fclose(fid)); header=fgetl(fid);
assert(ischar(header),'wallreport:CSV','Empty CSV.');
header(double(header)==65279)=[]; header=strrep(header,char([239 187 191]),'');
names=strsplit(strtrim(header),',');
columns=textscan(fid,repmat('%q',1,numel(names)),'Delimiter',',','Whitespace','', ...
    'EndOfLine','\n','ReturnOnError',false);
assert(~isempty(columns{1}) && all(cellfun(@numel,columns)==numel(columns{1})), ...
    'wallreport:CSV','CSV rows have inconsistent lengths.');
end

function text=constantText(values)
values=strtrim(values); assert(numel(unique(values))==1,'wallreport:CSV','Mixed dataset metadata.');
text=values{1};
end

function [label,group]=identity(dataset,months)
% Explicit project IDs, not an inference from wall thickness or visit number.
d=lower(strtrim(dataset)); label=dataset; group='Other';
normal=regexp(d,'^(?:np|nhp|p)0*(2|67|68|69)(?:\D|$)','tokens','once');
if ~isempty(normal)
    label=sprintf('Normal reference p%03d',str2double(normal{1})); group='Normal reference';
elseif ~isempty(regexp(d,'^(?:hc|p)0*40(?:\D|$)','once'))
    label='HCM p040'; group='HCM';
elseif (~isempty(regexp(d,'^p0*45(?:\D|$)','once')) || ...
        ~isempty(regexp(d,'^(11|15|21)\s*mo','once'))) && ismember(months,[11 15 21])
    label=sprintf('Post-op %g months',months); group='Post-transplant';
end
end
