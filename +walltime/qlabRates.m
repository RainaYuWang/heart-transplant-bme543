function rates = qlabRates(source)
% Read this project's p045 rates by HISTORY MONTH, never by row order.
% Source is the supplied XLSX, or an equivalent cell grid for core tests.
if iscell(source)
    cells=source; workbook='Preloaded Dataset Info cells';
else
    workbook=char(source); cells=readcell(workbook,'Sheet','Dataset Info');
end
assert(size(cells,1)>=2 && size(cells,2)>=4,'walltime:Workbook','Dataset Info must contain ID, Frame Rate and History.');
headers=cellfun(@textValue,cells(1,:),'UniformOutput',false);
idcol=find(strcmpi(headers,'ID'),1); ratecol=find(strcmpi(headers,'Frame Rate'),1);
historycol=find(strcmpi(headers,'History'),1);
assert(~isempty(idcol) && ~isempty(ratecol) && ~isempty(historycol), ...
    'walltime:Workbook','Missing ID, Frame Rate or History columns in Dataset Info.');
rates=struct('workbook',workbook,'postop',struct('months',{},'fps',{},'cell',{},'history',{}), ...
    'normal_fps',nan,'normal_cell','','normal_status','p002 row not found', ...
    'interpretation','Workbook Frame Rate interpreted as frames/second for successive 3-D volumes.');
currentID='';
for row=2:size(cells,1)
    id=textValue(cells{row,idcol});
    if ~isempty(id), currentID=lower(id); end
    if ~ismember(currentID,{'p045','p002'}), continue; end
    value=cells{row,ratecol};
    if isnumeric(value) && isscalar(value), fps=double(value); else, fps=str2double(textValue(value)); end
    address=sprintf('Dataset Info!%s%d',columnName(ratecol),row);
    if strcmp(currentID,'p002')
        if isempty(rates.normal_cell), rates.normal_cell=address; end
        if isfinite(fps) && fps>0
            assert(~isfinite(rates.normal_fps) || rates.normal_fps==fps,'walltime:Workbook','Conflicting p002 rates.');
            rates.normal_fps=fps; rates.normal_cell=address; rates.normal_status='Rate supplied';
        elseif ~isfinite(rates.normal_fps), rates.normal_status='p002 frame rate is blank or invalid'; end
        continue;
    end
    history=textValue(cells{row,historycol});
    token=regexpi(history,'(\d+(?:\.\d+)?)\s*mo','tokens','once');
    if isempty(token), continue; end
    months=str2double(token{1});
    assert(isfinite(fps) && fps>0,'walltime:Workbook','Missing/invalid p045 frame rate for %g months at %s.',months,address);
    assert(~any([rates.postop.months]==months),'walltime:Workbook','Multiple p045 rows describe %g months; resolve the ambiguity.',months);
    rates.postop(end+1)=struct('months',months,'fps',fps,'cell',address,'history',history);
end
assert(all(ismember([11 15 21],[rates.postop.months])),'walltime:Workbook','Expected p045 histories for 11, 15 and 21 months.');
end

function value=textValue(value)
if ischar(value), value=strtrim(value);
elseif isstring(value) && isscalar(value) && ~ismissing(value), value=strtrim(char(value));
else, value=''; end
end

function label=columnName(index)
label='';
while index>0
    digit=mod(index-1,26); label=[char(65+digit) label]; index=floor((index-1)/26);
end
end
