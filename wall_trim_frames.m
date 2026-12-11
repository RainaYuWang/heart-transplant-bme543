function [result, folder] = wall_trim_frames(sourceFile, frameRange, outputParent)
% WALL_TRIM_FRAMES Save a shorter interval without redrawing or remeasuring.
% Run wall_trim_frames, select the original *_radial.mat, enter first/last
% ORIGINAL frame numbers, and choose an output parent folder.
% Example: wall_trim_frames('hc040_mid_radial.mat', [2 20])
% This file is standalone. No DICOM, toolbox, or +wall folder is required.
result=[]; folder='';
if nargin<1 || isempty(sourceFile) || ~isfile(sourceFile)
    [name,parent]=uigetfile('*.mat','Select the saved radial result MAT (not the plan)');
    if isequal(name,0), return; end
    sourceFile=fullfile(parent,name);
end
saved=load(sourceFile,'result');
assert(isfield(saved,'result') && isstruct(saved.result) && isscalar(saved.result) && ...
    isfield(saved.result,'schema_id') && strcmp(saved.result.schema_id,'wall_radial_v1'), ...
    'wall:TrimInput','Select a saved wall_radial result, not a plan or FIG.');
original=saved.result;
if nargin<2 || isempty(frameRange)
    defaults=arrayfun(@num2str,original.frame_range(:),'UniformOutput',false);
    answer=inputdlg({'First original frame to keep','Last original frame to keep (inclusive)'}, ...
        'Keep an existing measured interval',1,defaults);
    if isempty(answer), return; end
    frameRange=[str2double(answer{1}) str2double(answer{2})];
end
trimmed=trimResult(original,frameRange,sourceFile);
if nargin<3 || isempty(outputParent)
    outputParent=uigetdir(fileparts(sourceFile),'Choose where to save the NEW result folder');
    if isequal(outputParent,0), return; end
end
assert(isfolder(outputParent),'wall:TrimOutput','The output parent folder must exist.');
base=fullfile(outputParent,sprintf('frames_%d_%d_%s',frameRange(1),frameRange(2),datestr(now,'yyyymmdd_HHMMSS')));
folder=base; suffix=0;
while isfolder(folder) || isfile(folder)
    suffix=suffix+1; folder=sprintf('%s_%d',base,suffix);
end
[ok,msg]=mkdir(folder); assert(ok,'wall:TrimOutput','%s',msg);
result=trimmed;
stem=fullfile(folder,sprintf('%s_%s_radial',result.dataset_id,result.site));
save([stem '.mat'],'result','-v7.3');
fprintf('Saved %d original frames (%d-%d), with unchanged contours and thicknesses.\n%s\n', ...
    numel(result.frames),result.frames(1),result.frames(end),[stem '.mat']);
writetable(result.table,[stem '.csv']);
fig=figure('Name','Trimmed wall thickness','NumberTitle','off','Color','w');
ax=axes('Parent',fig);
plot(ax,result.frames,result.table.MeanThickness_mm,'-o','LineWidth',1.4);
xlabel(ax,'Original frame'); ylabel(ax,'Mean of 8 radial thicknesses (mm)'); grid(ax,'on');
xlim(ax,[result.frames(1) result.frames(end)]);
title(ax,sprintf('%s | %s | Frames %d-%d',result.dataset_id,result.site, ...
    result.frames(1),result.frames(end)),'Interpreter','none');
savefig(fig,[stem '.fig']); print(fig,[stem '.png'],'-dpng','-r160');
fprintf('CSV, FIG and PNG saved in the same folder. The original file is unchanged.\n');
end

function result = trimResult(original,frameRange,sourceFile)
assert(isnumeric(frameRange) && numel(frameRange)==2 && all(isfinite(frameRange)) && ...
    all(frameRange==fix(frameRange)) && frameRange(1)<frameRange(2), ...
    'wall:TrimRange','Enter two increasing integer frame numbers.');
frameRange=reshape(frameRange,1,2);
frames=original.frames(:); n=numel(frames);
assert(numel(original.measurements)==n && numel(original.status)==n && ...
    isequal(frames,(original.frame_range(1):original.frame_range(2))'), ...
    'wall:TrimInput','The saved result has inconsistent frame fields.');
[found,idx]=ismember((frameRange(1):frameRange(2))',frames);
assert(all(found),'wall:TrimRange','The requested interval is outside the saved result.');
assert(istable(original.table) && height(original.table)==n && ...
    isequal(original.table.Frame(:),frames), ...
    'wall:TrimInput','The saved result table does not match its frame numbers.');
result=original;
result.frames=frames(idx); result.frame_range=frameRange;
result.measurements=original.measurements(idx); result.measurements=result.measurements(:);
result.status=original.status(idx); result.status=result.status(:);
result.table=original.table(idx,:);
result.table.SelectedCycle_percent=100*(result.frames-frameRange(1))/diff(frameRange);
% A changed first frame does not inherit the original ED/ES annotation.
if frameRange(1)~=original.frame_range(1)
    result.phase_anchor='unknown';
    if ismember('PhaseAnchor',result.table.Properties.VariableNames)
        result.table.PhaseAnchor=repmat({'unknown'},numel(idx),1);
    end
end
if isfield(original,'time_s')
    assert(numel(original.time_s)==n,'wall:TrimTime','Invalid saved time vector.');
    result.time_s=original.time_s(idx); result.time_s=result.time_s(:)-result.time_s(1);
end
if ismember('Time_s',result.table.Properties.VariableNames)
    result.table.Time_s=result.table.Time_s-result.table.Time_s(1);
end
% Keep source dimensions, full acquisition timing, preview images, ray
% geometry, and previous-reference provenance unchanged.
result.complete=all(~strcmp(result.status,'not_measured'));
result.updated_at=datestr(now,30);
revision=struct('source_result',sourceFile,'original_frame_range',original.frame_range, ...
    'retained_frame_range',frameRange,'original_phase_anchor',original.phase_anchor, ...
    'created_at',result.updated_at,'method','Subset only; no redrawing or remeasurement');
if ~isfield(result,'frame_range_revisions'), result.frame_range_revisions={}; end
result.frame_range_revisions{end+1}=revision;
end
