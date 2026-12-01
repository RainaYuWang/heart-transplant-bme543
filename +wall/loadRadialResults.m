function [results,inventory] = loadRadialResults(folder)
% Load only this workflow's results; use embedded IDs, not filename parsing.
files=dir(fullfile(folder,'*_radial.mat')); results=cell(numel(files),1);
assert(~isempty(files),'wall:Compare','No *_radial.mat result files were found in this folder.');
dataset=cell(numel(files),1); site=dataset; paths=dataset; months=zeros(numel(files),1);
measured=months; requested=months; complete=false(numel(files),1); keys=cell(0,1);
for k=1:numel(files)
    path=fullfile(files(k).folder,files(k).name); saved=load(path,'result');
    assert(isfield(saved,'result'),'wall:Compare','Missing result structure in %s.',files(k).name);
    r=saved.result;
    required={'schema_id','is_demo','dataset_id','months_postop','site','slice','selected_slices','source_dimensions', ...
        'raw_spacing','spacing_mm','plane_spacing_mm','frame_range','frames','angle_deg','phase_anchor', ...
        'frame_interval_s','calibration_status','measurements','status'};
    assert(isstruct(r) && isscalar(r) && all(isfield(r,required)) && strcmp(r.schema_id,'wall_radial_v1'), ...
        'wall:Compare','Unsupported result format in %s.',files(k).name);
    assert(ischar(r.dataset_id) && ~isempty(regexp(r.dataset_id,'^[A-Za-z0-9_-]+$','once')) && ...
        isscalar(r.months_postop) && isfinite(r.months_postop) && r.months_postop>=0 && ...
        ismember(r.site,{'apical','mid','basal'}) && isequal(r.angle_deg(:),(0:45:315)'), ...
        'wall:Compare','Invalid study/site identity or ray directions in %s.',files(k).name);
    assert(isequal(r.frames(:),(r.frame_range(1):r.frame_range(2))') && ...
        numel(r.status)==numel(r.frames) && numel(r.measurements)==numel(r.frames) && ...
        all(ismember(r.status,{'measured','skipped','not_measured'})), ...
        'wall:Compare','Invalid frame range/status in %s.',files(k).name);
    assert(strcmp(r.calibration_status,'cm_assumed_by_user_not_DICOM_verified'), ...
        'wall:Compare','Do not mix different calibration conventions in a comparison.');
    for j=1:numel(r.frames)
        m=r.measurements{j};
        if strcmp(r.status{j},'measured')
            assert(~isempty(m) && numel(m.thickness_mm)==8 && all(isfinite(m.thickness_mm) & m.thickness_mm>0) && ...
                isfinite(m.mean_mm) && abs(m.mean_mm-mean(m.thickness_mm))<1e-8 && m.frame==r.frames(j), ...
                'wall:Compare','A measured frame has invalid ray data in %s.',files(k).name);
        else
            assert(isempty(m),'wall:Compare','An unmeasured frame contains measurements in %s.',files(k).name);
        end
    end
    key=[r.dataset_id '/' r.site];
    assert(~any(strcmp(keys,key)),'wall:Duplicate','Duplicate result for %s. Keep one version per dataset and site in the comparison folder.',key);
    keys{end+1,1}=key;
    for j=1:k-1
        other=results{j};
        assert(isequal(other.is_demo,r.is_demo),'wall:Compare','Do not mix synthetic demos with patient measurements.');
        if strcmp(other.dataset_id,r.dataset_id)
            assert(other.months_postop==r.months_postop && isequal(other.selected_slices,r.selected_slices) && ...
                isequal(other.frame_range,r.frame_range) && strcmpi(other.phase_anchor,r.phase_anchor) && ...
                isequal(other.source_dimensions,r.source_dimensions) && isequal(other.spacing_mm,r.spacing_mm), ...
                'wall:Compare','Results for study %s use different study setups. Finish/redraw all locations with the matching setup.',r.dataset_id);
        end
    end
    r.table=wall.radialTable(r); r.complete=all(~strcmp(r.status,'not_measured')); results{k}=r;
    dataset{k}=r.dataset_id; site{k}=r.site; months(k)=r.months_postop; paths{k}=path;
    measured(k)=sum(strcmp(r.status,'measured')); requested(k)=numel(r.frames); complete(k)=r.complete;
end
inventory=table(dataset,months,site,measured,requested,complete,paths, ...
    'VariableNames',{'Dataset','MonthsPostop','Site','MeasuredFrames','RequestedFrames','AllFramesVisited','File'});
end
