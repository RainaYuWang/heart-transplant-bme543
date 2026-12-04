function audit = endpointSession(original,drawer,checkpoint)
% Two independent redraws, LAST then FIRST. No previous contour is supplied.
% Injected callbacks make ordering and stop/checkpoint behavior testable.
n=numel(original.frames);
assert(n>=2 && numel(original.measurements)==n && numel(original.status)==n, ...
    'walltime:Endpoints','At least two distinct frames are required.');
indices=[n 1];
for k=indices
    assert(strcmp(original.status{k},'measured') && ~isempty(original.measurements{k}), ...
        'walltime:Endpoints','The exact first and last selected frames must both have saved measurements.');
    m=original.measurements{k};
    assert(all(isfield(m,{'frame','preview_uint8','mean_mm','inner_pixel','outer_pixel'})) && ...
        m.frame==original.frames(k) && isa(m.preview_uint8,'uint8') && ismatrix(m.preview_uint8) && ...
        ~isempty(m.preview_uint8) && isfinite(m.mean_mm) && m.mean_mm>0, ...
        'walltime:Endpoints','An endpoint is missing its saved image or measurement.');
end
audit=struct('schema_id','wall_endpoint_bias_v1','dataset_id',original.dataset_id, ...
    'site',original.site,'slice',original.slice,'plane_spacing_mm',original.plane_spacing_mm, ...
    'frame_range',original.frame_range,'frames',original.frames(indices), ...
    'order','Last selected frame, then first selected frame', ...
    'reference_contours_shown',false,'original_measurements',{original.measurements(indices)}, ...
    'repeated_measurements',{cell(2,1)},'status',{{'not_measured';'not_measured'}},'complete',false);
checkpoint(audit);
for pass=1:2
    old=original.measurements{indices(pass)};
    [m,status]=drawer(double(old.preview_uint8),original.plane_spacing_mm,old.frame, ...
        original.frame_range,[],sprintf('%s | %s | Independent redraw %d/2: %s', ...
        original.dataset_id,original.site,pass,endpointName(pass)),[0 255]);
    assert(ismember(status,{'measured','skipped','not_measured'}),'walltime:State','Unexpected drawing status.');
    if strcmp(status,'not_measured'), break; end
    if strcmp(status,'measured')
        assert(~isempty(m) && m.frame==old.frame && isfinite(m.mean_mm) && m.mean_mm>0, ...
            'walltime:State','The repeated measurement is invalid or belongs to a different frame.');
        audit.repeated_measurements{pass}=m;
    end
    audit.status{pass}=status;
    audit.complete=all(strcmp(audit.status,'measured'));
    checkpoint(audit);
end
end

function name=endpointName(pass)
if pass==1, name='LAST frame first'; else, name='FIRST frame second'; end
end
