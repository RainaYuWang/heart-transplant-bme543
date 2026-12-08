function results = wall_radial_time(ds, source)
% WALL_RADIAL_TIME Separate experiment: thickness versus physical time.
% wall_radial_time       Choose new tracing or add time to an existing MAT.
% wall_radial_time(ds)   Trace an already resampled 4-D dataset.
% wall_radial_time(ds, sourceDicomPath) also inspects that DICOM's timing.
% Original entry points and result files are never replaced.
results={}; if nargin<2, source=''; end
if nargin==0
    mode=questdlg('Choose a time-axis experiment. Existing contour results can be reused.', ...
        'Wall thickness over time','New tracing','Use saved tracing','Cancel','Use saved tracing');
    if strcmp(mode,'Use saved tracing')
        [result,path]=walltime.readResult(); if isempty(result), return; end
        timing=walltime.chooseTiming(result.source_file,result.source_dimensions(4));
        if isempty(timing), fprintf('No confirmed timing. No time plot created.\n'); return; end
        folder=walltime.uniqueFolder(fileparts(path),'wall_time_');
        result.timing=timing; result.original_result_file=path;
        result=walltime.saveTimeResult(result,folder);
        walltime.exportTimeFigure(result,folder); results={result};
        fprintf('Separate time results saved to:\n%s\n',folder); return;
    elseif ~strcmp(mode,'New tracing'), return;
    end
    [name,parent]=uigetfile({'*.dcm','DICOM files';'*.*','All files'},'Select ONE source study');
    if isequal(name,0), return; end
    source=fullfile(parent,name); ds=resampleDicom(source);
end
required={'data','width','height','depth','NumVolumes','widthspan','heightspan','depthspan'};
assert(isstruct(ds) && isscalar(ds) && all(isfield(ds,required)),'walltime:Data','Use a resampleDicom dataset.');
dims=[ds.width ds.height ds.depth ds.NumVolumes];
assert(isnumeric(ds.data) && isreal(ds.data) && ndims(ds.data)<=4 && ...
    all(isfinite(dims)) && all(dims==fix(dims)) && all(dims(1:3)>=3) && dims(4)>=2 && ...
    isequal(dims,[size(ds.data,1) size(ds.data,2) size(ds.data,3) size(ds.data,4)]), ...
    'walltime:Data','Expected at least two valid 3-D volumes.');
raw=[ds.widthspan ds.heightspan ds.depthspan]./dims(1:3);
assert(all(isfinite(raw) & raw>0),'walltime:Data','Invalid spatial spacing.');
timing=walltime.chooseTiming(source,dims(4));
if isempty(timing), fprintf('No confirmed timing. No time plot or tracing started.\n'); return; end
answer=inputdlg({'Months after transplant','Dataset ID (letters, digits, underscore, hyphen)', ...
    'First frame (inclusive)','Last frame (inclusive)','First-frame cardiac phase (unknown if unsure)'}, ...
    'Time tracing setup',1,{'','','1',num2str(dims(4)),'unknown'});
if isempty(answer), return; end
months=str2double(answer{1}); id=strtrim(answer{2});
assert(isfinite(months) && months>=0,'walltime:Identity','Enter nonnegative months.');
if isempty(id), id=strrep(sprintf('%gmo',months),'.','p'); end
assert(~isempty(regexp(id,'^[A-Za-z0-9_-]+$','once')),'walltime:Identity','Invalid dataset ID.');
range=[str2double(answer{3}) str2double(answer{4})];
assert(all(isfinite(range)) && all(range==fix(range)) && range(1)>=1 && range(2)<=dims(4) && range(2)>range(1), ...
    'walltime:Range','Select at least two consecutive frames within the dataset.');
parent=uigetdir(pwd,'Select a parent folder for a NEW time experiment');
if isequal(parent,0), return; end
slices=wall.chooseRadialSlices(ds,range(1),raw*10); if isempty(slices), return; end
folder=walltime.uniqueFolder(parent,'wall_time_');
anchor=strtrim(answer{5}); if isempty(anchor), anchor='unknown'; end
plan=struct('dataset_id',id,'months_postop',months,'frame_range',range,'frame_interval_s',nan, ...
    'phase_anchor',anchor,'slices',slices,'source_dimensions',dims,'source_file',source, ...
    'raw_spacing',raw,'spacing_mm',raw*10,'timing',timing);
save(fullfile(folder,[id '_time_plan.mat']),'plan');
results=cell(1,3); names={'apical','mid','basal'}; visited=false(1,3);
while ~all(visited)
    available=find(~visited);
    [index,ok]=listdlg('ListString',names(available),'SelectionMode','single', ...
        'PromptString','Choose one location. Cancel keeps saved results.','Name','Time tracing');
    if ~ok, break; end
    site=available(index); result=wall.newRadialResult(plan,site); result.timing=timing;
    result=walltime.saveTimeResult(result,folder);
    [result,stopped]=walltime.timeSession(ds,result,folder);
    results{site}=result; visited(site)=true; walltime.exportTimeFigure(result,folder);
    if stopped, break; end
end
fprintf('Separate time results saved to:\n%s\n',folder);
end
