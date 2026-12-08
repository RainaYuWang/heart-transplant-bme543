function results = wall_radial(ds)
% WALL_RADIAL Three short-axis levels, eight rays, automatic frame progression.
% results = wall_radial          Select one DICOM (one postoperative study)
% results = wall_radial(heart1)  Use a loaded dataset without resampling again
% Run once per study; save all nine site results into the same folder.
% Then run compare_wall_radial. See docs/RADIAL_THICKNESS_GUIDE.md.
results=cell(1,3); source='';
if nargin==0
    [file,folder]=uigetfile('*.dcm','Select ONE postoperative study');
    if isequal(file,0), return; end
    source=fullfile(folder,file); ds=resampleDicom(source);
end
required={'data','width','height','depth','NumVolumes','widthspan','heightspan','depthspan'};
assert(isstruct(ds) && isscalar(ds) && all(isfield(ds,required)),'wall:Data','Use the structure returned by resampleDicom.');
dims=[ds.width ds.height ds.depth ds.NumVolumes];
assert(numel(dims)==4 && all(isfinite(dims)) && all(dims==fix(dims)) && ...
    all(dims(1:3)>=3) && dims(4)>=1 && isnumeric(ds.data) && isreal(ds.data) && ndims(ds.data)<=4 && ...
    isequal(dims,[size(ds.data,1) size(ds.data,2) size(ds.data,3) size(ds.data,4)]), ...
    'wall:Data','Invalid volume dimensions. Use the corrected resampleDicom.');
rawSpacing=[ds.widthspan ds.heightspan ds.depthspan]./dims(1:3);
assert(all(isfinite(rawSpacing) & rawSpacing>0),'wall:Spacing','Spacing must be finite and positive.');
spacing=10*rawSpacing; % Project cm assumption; convert locally to mm exactly once.
signature=double(ds.data(round(linspace(1,numel(ds.data),64)))); signature=signature(:)';
assert(all(isfinite(signature)),'wall:Data','Input contains nonfinite data.');
identity=inputdlg({'Months after transplant (for ordering studies, e.g. 11, 15, 21)', ...
    'Dataset ID (letters, digits, underscore or hyphen; blank uses e.g. 11mo)'}, ...
    'Identify this study',1,{'',''});
if isempty(identity), return; end
months=str2double(identity{1});
assert(isfinite(months) && months>=0,'wall:Identity','Enter a nonnegative postoperative month value.');
id=strtrim(identity{2}); if isempty(id), id=strrep(sprintf('%gmo',months),'.','p'); end
assert(~isempty(regexp(id,'^[A-Za-z0-9_-]+$','once')),'wall:Identity','Dataset ID can contain only letters, digits, underscore and hyphen.');
folder=uigetdir(pwd,'Choose ONE results folder for all studies and all three locations');
if isequal(folder,0), return; end
planPath=fullfile(folder,[id '_radial_plan.mat']); plan=[];
if isfile(planPath)
    saved=load(planPath,'plan');
    assert(isfield(saved,'plan') && isfield(saved.plan,'schema_id') && strcmp(saved.plan.schema_id,'wall_radial_plan_v1'), ...
        'wall:Plan','This plan file has an unsupported format. Use another dataset ID or output folder.');
    old=saved.plan;
    assert(isequal(old.source_dimensions,dims) && isequal(old.data_signature,signature) && ...
        isequal(old.raw_spacing,rawSpacing) && old.months_postop==months, ...
        'wall:StudyMismatch','This dataset ID belongs to different data or a different postoperative time. Use the matching study or a different ID.');
    answer=questdlg(sprintf('Saved %s: frames %d-%d; Apical/Mid/Basal slices %d/%d/%d.', ...
        id,old.frame_range,old.slices),'Study setup','Use saved setup','Choose new setup','Cancel','Use saved setup');
    if strcmp(answer,'Use saved setup'), plan=old;
    elseif ~strcmp(answer,'Choose new setup'), return; end
end
if isempty(plan)
    answer=inputdlg({'First frame (inclusive)','Last frame (inclusive)', ...
        'Known constant frame interval in ms (otherwise blank)', ...
        'Cycle start landmark (e.g. ED; use the same across studies; unknown if unsure)'}, ...
        'One cardiac cycle',1,{'1',num2str(ds.NumVolumes),'','unknown'});
    if isempty(answer), return; end
    range=[str2double(answer{1}) str2double(answer{2})];
    assert(all(isfinite(range)) && all(range==fix(range)) && range(1)>=1 && range(2)<=dims(4) && range(1)<=range(2), ...
        'wall:Range','Invalid inclusive frame range.');
    dt=nan;
    if ~isempty(strtrim(answer{3}))
        dt=str2double(answer{3})/1000; assert(isfinite(dt) && dt>0,'wall:Time','Frame interval must be positive or blank.');
    end
    anchor=strtrim(answer{4}); if isempty(anchor), anchor='unknown'; end
    slices=wall.chooseRadialSlices(ds,range(1),spacing);
    if isempty(slices), return; end
    plan=struct('schema_id','wall_radial_plan_v1','dataset_id',id,'months_postop',months, ...
        'frame_range',range,'frame_interval_s',dt,'phase_anchor',anchor,'slices',slices, ...
        'source_dimensions',dims,'source_file',source,'raw_spacing',rawSpacing,'spacing_mm',spacing,'data_signature',signature);
    save(planPath,'plan');
end
names={'apical','mid','basal'}; visited=false(1,3);
while true
    labels=cell(1,3);
    for k=1:3
        note=''; if visited(k), note=' (viewed/measured this session)'; end
        labels{k}=sprintf('%s | slice %d%s',names{k},plan.slices(k),note);
    end
    initial=find(~visited,1); if isempty(initial), initial=1; end
    [site,ok]=listdlg('PromptString',{'Choose ONE location to measure now.','Cancel finishes this study; saved results are retained.'}, ...
        'ListString',labels,'SelectionMode','single','InitialValue',initial,'ListSize',[430 140],'Name',id);
    if ~ok, return; end
    expected=wall.newRadialResult(plan,site); result=expected;
    path=fullfile(folder,sprintf('%s_%s_radial.mat',id,names{site}));
    if isfile(path)
        saved=load(path,'result');
        assert(isfield(saved,'result') && isfield(saved.result,'schema_id') && strcmp(saved.result.schema_id,'wall_radial_v1'), ...
            'wall:Result','Existing result format is unsupported. Use another output folder.');
        old=saved.result;
        assert(strcmp(old.dataset_id,id) && strcmp(old.site,names{site}) && old.months_postop==months && ...
            isequal(old.source_dimensions,dims) && isequal(old.raw_spacing,rawSpacing), ...
            'wall:StudyMismatch','The existing result belongs to a different study or location. Use its matching dataset ID/folder.');
        compatible=isequal(old.frame_range,expected.frame_range) && old.slice==expected.slice && ...
            isequal(old.selected_slices,expected.selected_slices) && strcmp(old.phase_anchor,expected.phase_anchor) && ...
            isequaln(old.frame_interval_s,expected.frame_interval_s) && isequal(old.spacing_mm,expected.spacing_mm);
        if compatible
            if old.complete, firstOption='View saved result'; else, firstOption='Resume saved result'; end
        else
            firstOption='View saved result';
        end
        choice=questdlg('This location already has saved data. Redraw replaces its files; resume preserves measured/skipped frames.', ...
            'Existing location',firstOption,'Redraw from start','Cancel',firstOption);
        if strcmp(choice,'View saved result')
            wall.plotRadialResult(old); results{site}=old; visited(site)=true; continue;
        elseif strcmp(choice,'Resume saved result')
            result=old;
        elseif ~strcmp(choice,'Redraw from start'), continue;
        end
    end
    result=wall.saveRadialResult(result,folder);
    [result,stopped]=wall.radialSession(ds,result,folder);
    results{site}=result; visited(site)=true;
    fig=wall.plotRadialResult(result);
    stem=fullfile(folder,sprintf('%s_%s_radial',id,names{site}));
    try
        savefig(fig,[stem '.fig']); exportgraphics(fig,[stem '.png'],'Resolution',150);
    catch err
        warning('wall:FigureExport','Measurements remain in the MAT checkpoint; figure export failed: %s',err.message);
    end
    if stopped || all(visited), return; end
end
end
