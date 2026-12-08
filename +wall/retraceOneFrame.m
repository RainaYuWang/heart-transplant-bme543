function [result,revision] = retraceOneFrame(original,frame,reason,drawer)
% Redraw exactly one measured frame using its saved display image.
% Cancellation/skip returns the original result unchanged. No files are written.
% The drawer is injectable for tests; production uses wall.radialFrame.
result=original; revision=[];
assert(isnumeric(frame) && isscalar(frame) && isfinite(frame) && frame==fix(frame), ...
    'wall:ReviewFrame','Specify one original integer frame number.');
index=find(original.frames==frame);
assert(numel(index)==1 && strcmp(original.status{index},'measured'), ...
    'wall:ReviewFrame','Choose an already measured frame from this result.');
reason=strtrim(char(reason));
assert(~isempty(reason),'wall:ReviewReason','Record why this frame is being reviewed.');
old=original.measurements{index};
assert(isstruct(old) && all(isfield(old,{'frame','preview_uint8','mean_mm'})) && ...
    old.frame==frame && isa(old.preview_uint8,'uint8') && ismatrix(old.preview_uint8) && ...
    ~isempty(old.preview_uint8),'wall:ReviewImage','This frame has no valid saved image. Use its original radial MAT result.');
label=sprintf('%s | %s | SINGLE-FRAME REVIEW | Slice %d',original.dataset_id,original.site,original.slice);
[m,status]=drawer(double(old.preview_uint8),original.plane_spacing_mm,frame, ...
    original.frame_range,[],label,[0 255]);
assert(ismember(status,{'measured','skipped','not_measured'}),'wall:ReviewState','Unknown drawing status.');
if ~strcmp(status,'measured'), return; end
assert(isstruct(m) && isscalar(m) && all(isfield(m,{'frame','inner_pixel','outer_pixel'})) && ...
    m.frame==frame,'wall:ReviewState','The redraw belongs to a different frame or is incomplete.');
% Recompute all dependent geometry from contours, with the ORIGINAL spacing.
% A typed thickness value or another frame's scalar cannot replace this result.
replacement=wall.radialThickness(m.inner_pixel,m.outer_pixel,original.plane_spacing_mm);
replacement.frame=frame; replacement.preview_uint8=old.preview_uint8;
replacement.previous_reference_shown=false; replacement.previous_reference_frame=nan;
revision=struct('schema_id','wall_single_frame_revision_v1','frame',frame, ...
    'reason',reason,'created_at',datestr(now,30),'reference_contours_shown',false, ...
    'image_source','Saved uint8 display image from the selected result MAT', ...
    'original_measurement',old,'revised_measurement',replacement, ...
    'original_mm',old.mean_mm,'revised_mm',replacement.mean_mm, ...
    'change_mm',replacement.mean_mm-old.mean_mm);
result.measurements{index}=replacement;
if ~isfield(result,'single_frame_revisions'), result.single_frame_revisions={}; end
result.single_frame_revisions{end+1}=revision;
% Cached tables are regenerated when saving; all other measurements are intact.
if isfield(result,'table'), result=rmfield(result,'table'); end
end
