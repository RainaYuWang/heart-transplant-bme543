function records = loadRecords(inputSource, matOnly, interactive)
% Folder search or explicit file list; choose duplicates, never pool versions.
records={};
if ischar(inputSource) || (isstring(inputSource)&&isscalar(inputSource))
    inputSource=char(inputSource);
    if isfolder(inputSource), paths=findFiles(inputSource,matOnly);
    else, paths={inputSource}; end
elseif iscell(inputSource), paths=inputSource;
else, paths=cellstr(inputSource);
end
paths=unique(paths,'stable');
assert(~isempty(paths),'wallreport:Input','No saved radial result files found in the selected folder.');
% Prefer the MAT over its matching CSV; no duplicate measurements are pooled.
keep=true(size(paths));
for k=1:numel(paths)
    [p,n,e]=fileparts(paths{k});
    if strcmpi(e,'.csv') && any(strcmp(paths,fullfile(p,[n '.mat']))), keep(k)=false; end
end
paths=paths(keep);
for k=1:numel(paths)
    [~,~,e]=fileparts(paths{k});
    assert(~matOnly || strcmpi(e,'.mat'),'wallreport:Contours','8/16/32 comparison needs result MATs with saved contours, not CSV/FIG files.');
    records{end+1}=wallreport.readRecord(paths{k});
end
keys=cellfun(@(r) sprintf('%s|%s|%g',lower(r.dataset),lower(r.site),r.months),records,'UniformOutput',false);
keep=true(size(records));
for key=unique(keys,'stable')
    indices=find(strcmp(keys,key{1}));
    if numel(indices)<=1, continue; end
    assert(interactive,'wallreport:Duplicate','Duplicate dataset/site versions found for %s. Supply an explicit file list with one version each.',key{1});
    choices=cellfun(@(r) sprintf('%s | frames %d-%d | %s',r.label,r.frames(1),r.frames(end),r.file), ...
        records(indices),'UniformOutput',false);
    [choice,ok]=listdlg('PromptString','Choose ONE final version of this dataset/site', ...
        'ListString',choices,'SelectionMode','single','ListSize',[850 220]);
    if ~ok, records={}; return; end
    keep(indices)=false; keep(indices(choice))=true;
end
records=records(keep);
units=cellfun(@(r) r.unit,records,'UniformOutput',false);
assert(numel(unique(units))==1,'wallreport:Units','The selected files use different spatial calibration conventions.');
sortKeys=cell(size(records));
groups={'Normal reference','Post-transplant','HCM','Other'};
for k=1:numel(records)
    r=records{k}; rank=find(strcmp(groups,r.group),1);
    sortKeys{k}=sprintf('%s|%d|%08.2f|%s',r.site,rank,r.months,r.dataset);
end
[~,order]=sort(sortKeys); records=records(order);
end

function paths=findFiles(folder,matOnly)
paths={}; entries=dir(folder);
for k=1:numel(entries)
    name=entries(k).name; path=fullfile(folder,name);
    if entries(k).isdir
        if startsWith(name,'.') || any(strcmp(name,{'original_source','code that we try before','__MACOSX'})) || ...
            startsWith(name,'wall_ray_counts_') || startsWith(name,'wall_result_panels_'), continue; end
        paths=[paths findFiles(path,matOnly)];
    elseif ~isempty(regexpi(name,'_radial(?:_time)?\.mat$','once')) || ...
            (~matOnly && ~isempty(regexpi(name,'_radial(?:_time)?\.csv$','once')))
        paths{end+1}=path;
    end
end
end
