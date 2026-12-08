function [result,outputFolder] = wall_retrace_frame(resultPath,frame)
% WALL_RETRACE_FRAME Review one suspected outlier by redrawing its contours.
% wall_retrace_frame             Select a saved *_radial.mat and one frame.
% wall_retrace_frame(path,13)     Review original frame 13, not row 13.
% No DICOM required: uses the stored display image, slice and spacing.
% Old contours are hidden. Complete the outer contour to save a new version.
% Skip/close preserves the old measurement. Original files are never replaced.
result=[]; outputFolder=''; if nargin<1, resultPath=''; end
[original,resultPath]=walltime.readResult(resultPath); if isempty(original), return; end
result=original;
assert(~isempty(regexp(original.dataset_id,'^[A-Za-z0-9_-]+$','once')) && ...
    ismember(original.site,{'apical','mid','basal'}),'wall:ReviewIdentity','Unsupported dataset ID or site.');
indices=find(strcmp(original.status,'measured'));
assert(~isempty(indices),'wall:ReviewFrame','No measured frames are available to redraw.');
if nargin<2 || isempty(frame)
    labels=arrayfun(@(k) sprintf('Frame %d',original.frames(k)),indices,'UniformOutput',false);
    [choice,ok]=listdlg('PromptString','Select ONE original frame to review', ...
        'ListString',labels,'SelectionMode','single','ListSize',[320 300],'Name','Single-frame review');
    if ~ok, return; end
    frame=original.frames(indices(choice));
end
answer=inputdlg({'Why are you reviewing this frame? (e.g. unclear outer boundary)'}, ...
    'Record the review reason',1,{'Suspected contour placement error'});
if isempty(answer), return; end
parent=uigetdir(fileparts(resultPath),'Choose where to save a NEW reviewed version');
if isequal(parent,0), return; end
[candidate,revision]=wall.retraceOneFrame(original,frame,answer{1},@wall.radialFrame);
if isempty(revision)
    fprintf('No replacement saved. Original frame %d is unchanged.\n',frame); return;
end
outputFolder=walltime.uniqueFolder(parent,'wall_frame_review_');
candidate.review_parent_result_file=resultPath;
result=wall.saveRadialResult(candidate,outputFolder);
% Preserve an existing physical clock as an additional time-format export.
if isfield(result,'timing') && isstruct(result.timing) && isfield(result.timing,'volume_time_s')
    walltime.saveTimeResult(result,outputFolder);
end
writeReviewNote(resultPath,result,revision,outputFolder);
try
    fig=wall.plotRadialResult(result);
    stem=fullfile(outputFolder,sprintf('%s_%s_radial',result.dataset_id,result.site));
    savefig(fig,[stem '.fig']); exportgraphics(fig,[stem '.png'],'Resolution',160);
    fig=reviewPlot(original,result,revision);
    savefig(fig,fullfile(outputFolder,'single_frame_before_after.fig'));
    exportgraphics(fig,fullfile(outputFolder,'single_frame_before_after.png'),'Resolution',160);
catch err
    warning('wall:ReviewFigure','Revised MAT/CSV saved; figure export failed: %s',err.message);
end
fprintf('Frame %d: %.4f -> %.4f mm (%+.4f mm). Other frames are unchanged.\n', ...
    frame,revision.original_mm,revision.revised_mm,revision.change_mm);
fprintf('New reviewed result saved to:\n%s\n',outputFolder);
end

function fig=reviewPlot(original,result,revision)
before=nan(size(original.frames)); after=before;
for k=1:numel(before)
    if strcmp(original.status{k},'measured'), before(k)=original.measurements{k}.mean_mm; end
    if strcmp(result.status{k},'measured'), after(k)=result.measurements{k}.mean_mm; end
end
fig=figure('Name','Single-frame review: before and after','NumberTitle','off','Color','w');
ax=axes('Parent',fig); hold(ax,'on');
plot(ax,original.frames,before,'--o','Color',[.65 .65 .65],'DisplayName','Before this review');
plot(ax,result.frames,after,'-o','Color',[0 .447 .741],'DisplayName','After this review');
plot(ax,revision.frame,revision.revised_mm,'d','MarkerSize',10,'LineWidth',1.5, ...
    'Color',[.85 .325 .098],'DisplayName','Redrawn frame');
xlabel(ax,'Original frame number'); ylabel(ax,'Mean of eight radial thicknesses (mm)'); grid(ax,'on');
title(ax,{sprintf('%s | %s | Frame %d redrawn',result.dataset_id,result.site,revision.frame), ...
    'Only the selected frame changed; source-cm calibration remains unverified'},'Interpreter','none');
legend(ax,'show','Location','best');
end

function writeReviewNote(source,result,revision,folder)
fid=fopen(fullfile(folder,'REVIEW_NOTE.txt'),'wt');
if fid<0, warning('wall:ReviewNote','Review history is in the MAT, but the text note could not be written.'); return; end
cleanup=onCleanup(@() fclose(fid));
fprintf(fid,['Parent result: %s\nDataset: %s | Site: %s | Slice: %d\n' ...
    'Reviewed frame: %d\nReason: %s\nBefore: %.15g mm\nAfter: %.15g mm\nChange: %+.15g mm\n' ...
    'Saved display image used; original contours and numbers hidden during redraw.\n' ...
    'All other frame measurements, frame IDs, timing and spatial calibration retained.\n' ...
    'The result.single_frame_revisions cell array retains old and new contours and values.\n' ...
    'This is a new measurement, not proof that the original point was an error.\n' ...
    'For comparison, use only one chosen version per study/site in a separate comparison folder.\n' ...
    'Run compare_wall_results_time on that folder to regenerate workbook-time plots.\n'], ...
    source,result.dataset_id,result.site,result.slice,revision.frame,revision.reason, ...
    revision.original_mm,revision.revised_mm,revision.change_mm);
end
