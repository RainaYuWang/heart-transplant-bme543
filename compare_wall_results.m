function report = compare_wall_results(inputPath, outputFolder, showFigures)
% COMPARE_WALL_RESULTS Standalone comparison of the supplied RESULT exports.
% report = compare_wall_results                 Choose the RESULT folder
% report = compare_wall_results('C:\data\RESULT')
% report = compare_wall_results('C:\data\RESULT.zip') % Optional archive input
% Optional: compare_wall_results(inputPath, outputFolder, false) hides figures.
%
% Reads *_radial.csv recursively; requires no DICOM, MAT files or +wall folder.
% Compares Mid at 11/15/21 months and Basal versus Mid at 11 months.
% Keeps missing frames as gaps. A one-frame result cannot define a cycle curve.
% MATLAB R2022a+ recommended; uses base MATLAB. All text/output is English.
report=[];
if nargin<3, showFigures=true; end
if nargin<1 || isempty(inputPath)
    inputPath=uigetdir(pwd,'Select the RESULT folder containing *_radial.csv files');
    if isequal(inputPath,0), return; end
end
inputPath=char(inputPath);
if nargin<2 || isempty(outputFolder)
    if isfolder(inputPath), parent=inputPath; else, parent=fileparts(inputPath); end
    if isempty(parent), parent=pwd; end
    base=fullfile(parent,['wall_comparison_' datestr(now,'yyyymmdd_HHMMSS')]);
    outputFolder=base; suffix=0;
    while isfolder(outputFolder)
        suffix=suffix+1; outputFolder=sprintf('%s_%d',base,suffix);
    end
end
outputFolder=char(outputFolder);
if isfolder(inputPath)
    sourceFolder=inputPath;
else
    [~,~,extension]=fileparts(inputPath);
    assert(isfile(inputPath) && strcmpi(extension,'.zip'),'wallCompare:Input', ...
        'Choose a ZIP archive or an extracted results folder.');
    sourceFolder=tempname; mkdir(sourceFolder);
    extractionCleanup=onCleanup(@() removeFolder(sourceFolder));
    unzip(inputPath,sourceFolder);
end
paths=findCSVs(sourceFolder);
assert(~isempty(paths),'wallCompare:Input','No *_radial.csv files were found.');
records=cell(numel(paths),1); keys=cell(0,1);
for k=1:numel(paths)
    r=readExport(paths{k});
    key=sprintf('%s/%s',r.dataset,r.site);
    assert(~any(strcmp(keys,key)),'wallCompare:Duplicate', ...
        'Duplicate dataset/site %s. Keep only one version in the input folder.',key);
    keys{end+1,1}=key;
    r.included=false;
    if nnz(r.measured)<2
        r.reason='Fewer than 2 measured frames; no cycle curve';
    elseif ~(strcmp(r.site,'mid') && ismember(r.months,[11 15 21])) && ...
            ~(strcmp(r.site,'basal') && r.months==11)
        r.reason='Outside requested Mid 11/15/21 and Basal 11 comparison';
    else
        r.included=true;
        if all(r.measured), r.reason='Included: complete measured range';
        else, r.reason='Included: partial range; missing frames remain gaps'; end
    end
    records{k}=r;
end
included=find(cellfun(@(r) r.included,records));
assert(~isempty(included),'wallCompare:Input','No eligible measured results were found.');
units=cellfun(@(r) r.unit,records(included),'UniformOutput',false);
assert(numel(unique(units))==1,'wallCompare:Units','Do not combine different source-unit conventions.');
assert(~any(cellfun(@(r) r.synthetic,records(included))),'wallCompare:Synthetic', ...
    'This comparison is for measured results; synthetic exports were found.');
for month=[11 15 21]
    for site={'mid','basal'}
        matches=select(records,month,site{1});
        assert(numel(matches)<=1,'wallCompare:Duplicate', ...
            'Multiple eligible results for month %g / %s. Select one study per month.',month,site{1});
    end
end
midIndices=[];
for month=[11 15 21], midIndices=[midIndices select(records,month,'mid')]; end
regionalIndices=[select(records,11,'mid') select(records,11,'basal')];
regionalIdentityNote='';
if numel(regionalIndices)==2 && ...
        ~strcmp(records{regionalIndices(1)}.dataset,records{regionalIndices(2)}.dataset)
    regionalIdentityNote=sprintf(['Study labels differ: Mid=%s; Basal=%s. ' ...
        'Verify the same source acquisition before interpreting original frame numbers together.'], ...
        records{regionalIndices(1)}.dataset,records{regionalIndices(2)}.dataset);
    warning('wallCompare:StudyLabels','%s',regionalIdentityNote);
end
if ~isfolder(outputFolder), mkdir(outputFolder); end
writeInventory(records,fullfile(outputFolder,'file_inventory.csv'));
writeSummary(records(included),fullfile(outputFolder,'comparison_summary.csv'));
writeFrames(records(included),fullfile(outputFolder,'included_frames.csv'));
writeNotes(fullfile(outputFolder,'READ_ME.txt'),regionalIdentityNote);
allValues=[];
for k=included(:)', allValues=[allValues;records{k}.values(records{k}.measured)]; end
padding=max(1,.08*(max(allValues)-min(allValues)));
yLimits=[max(0,min(allValues)-padding) max(allValues)+padding];
figures={};
if numel(midIndices)>=2
    labels=cellfun(@(r) sprintf('%g months - Mid (%d/%d frames)',r.months,nnz(r.measured),numel(r.frames)), ...
        records(midIndices),'UniformOutput',false);
    figures{end+1}=makePlot(records(midIndices),labels,true, ...
        'Mid-ventricular thickness across postoperative studies', ...
        fullfile(outputFolder,'mid_11_15_21_months'),yLimits,showFigures);
else
    fprintf('Mid comparison needs at least two eligible postoperative studies.\n');
end
if numel(regionalIndices)==2
    labels=cellfun(@(r) sprintf('%s - %s (%d/%d frames)',displaySite(r.site),r.dataset,nnz(r.measured),numel(r.frames)), ...
        records(regionalIndices),'UniformOutput',false);
    figures{end+1}=makePlot(records(regionalIndices),labels,false, ...
        '11 months: Mid versus Basal wall thickness', ...
        fullfile(outputFolder,'11_months_mid_vs_basal'),yLimits,showFigures,regionalIdentityNote);
else
    fprintf('11-month regional comparison requires both Mid and Basal.\n');
end
report=struct('records',{records},'included_indices',included,'figures',{figures}, ...
    'output_folder',outputFolder,'regional_identity_note',regionalIdentityNote);
fprintf('\nResult inventory:\n');
for k=1:numel(records)
    r=records{k}; fprintf('  %g months / %s: %d/%d measured. %s\n',r.months,r.site,nnz(r.measured),numel(r.frames),r.reason);
end
fprintf('Saved comparisons and CSV summaries to:\n%s\n',outputFolder);
end

function paths=findCSVs(folder)
paths={}; entries=dir(folder);
for k=1:numel(entries)
    name=entries(k).name;
    if any(strcmp(name,{'.','..','__MACOSX'})), continue; end
    path=fullfile(folder,name);
    if entries(k).isdir
        if strncmp(name,'wall_comparison_',16) || strncmp(name,'comparisons_',12), continue; end
        paths=[paths findCSVs(path)];
    elseif ~isempty(regexp(name,'_radial\.csv$','once'))
        paths{end+1}=path;
    end
end
end

function r=readExport(path)
fid=fopen(path,'rt'); assert(fid~=-1,'wallCompare:Read','Cannot open %s.',path);
cleanup=onCleanup(@() fclose(fid));
header=fgetl(fid); assert(ischar(header),'wallCompare:Read','Empty CSV: %s.',path);
header(double(header)==65279)=[]; header=strrep(header,char([239 187 191]),'');
names=strsplit(strtrim(header),',');
columns=textscan(fid,repmat('%q',1,numel(names)),'Delimiter',',','Whitespace','', ...
    'EndOfLine','\n','ReturnOnError',false);
required={'Frame','SelectedCycle_percent','Dataset','MonthsPostop','Site','Slice', ...
    'MeanThickness_mm','MeanThickness_cm','Status','PhaseAnchor','SourceUnitAssumption','Synthetic'};
rayNames=arrayfun(@(a) sprintf('Ray%03d_mm',a),0:45:315,'UniformOutput',false);
assert(all(ismember([required rayNames],names)),'wallCompare:Schema','Missing required CSV columns in %s.',path);
n=numel(columns{1}); assert(n>0 && all(cellfun(@numel,columns)==n),'wallCompare:Read','Inconsistent or empty rows in %s.',path);
get=@(name) columns{find(strcmp(names,name),1)};
frames=str2double(get('Frame'));
assert(all(isfinite(frames) & frames>=1 & frames==fix(frames)) && numel(unique(frames))==n, ...
    'wallCompare:Frames','Invalid or duplicate frame numbers in %s.',path);
[frames,order]=sort(frames);
dataset=oneValue(get('Dataset'),path); site=lower(oneValue(get('Site'),path));
months=str2double(oneValue(get('MonthsPostop'),path)); slice=str2double(oneValue(get('Slice'),path));
assert(isfinite(months) && months>=0 && isfinite(slice) && slice>=1 && slice==fix(slice), ...
    'wallCompare:Identity','Invalid month or slice in %s.',path);
unit=oneValue(get('SourceUnitAssumption'),path); anchor=oneValue(get('PhaseAnchor'),path);
syntheticValue=lower(oneValue(get('Synthetic'),path));
assert(ismember(syntheticValue,{'0','1','false','true'}),'wallCompare:Schema','Invalid Synthetic flag in %s.',path);
status=get('Status'); status=cellfun(@(s) lower(strtrim(s)),status(order),'UniformOutput',false);
assert(all(ismember(status,{'measured','skipped','not_measured'})),'wallCompare:Status','Unexpected measurement status in %s.',path);
values=str2double(get('MeanThickness_mm')); values=values(order);
cm=str2double(get('MeanThickness_cm')); cm=cm(order);
phase=str2double(get('SelectedCycle_percent')); phase=phase(order);
rays=zeros(n,8);
for j=1:8, v=str2double(get(rayNames{j})); rays(:,j)=v(order); end
measured=strcmp(status,'measured');
assert(all(isfinite(values(measured)) & values(measured)>0) && ...
    all(all(isfinite(rays(measured,:)) & rays(measured,:)>0)), ...
    'wallCompare:Values','Invalid measured thickness in %s.',path);
assert(all(abs(values(measured)-mean(rays(measured,:),2))<1e-6), ...
    'wallCompare:Mean','Saved means do not match the eight ray measurements in %s.',path);
assert(all(isfinite(cm(measured))) && all(abs(cm(measured)-values(measured)/10)<1e-6), ...
    'wallCompare:Units','The mm/cm conversion is inconsistent in %s.',path);
if frames(end)>frames(1)
    expected=100*(frames-frames(1))/(frames(end)-frames(1));
    assert(all(isfinite(phase)) && all(abs(phase-expected)<1e-6), ...
        'wallCompare:Phase','Saved cycle percentages do not match the exported range in %s.',path);
end
% Preserve the full requested interval and insert gaps for absent CSV rows.
fullFrames=(frames(1):frames(end))'; index=frames-frames(1)+1;
fullValues=nan(size(fullFrames)); fullStatus=repmat({'not_measured'},numel(fullFrames),1);
values(~measured)=nan; fullValues(index)=values; fullStatus(index)=status;
if numel(fullFrames)>1, fullPhase=100*(fullFrames-fullFrames(1))/(fullFrames(end)-fullFrames(1));
else, fullPhase=nan; end
[~,filename,extension]=fileparts(path);
r=struct('file',[filename extension],'dataset',dataset,'months',months,'site',site,'slice',slice, ...
    'frames',fullFrames,'phase',fullPhase,'values',fullValues,'status',{fullStatus}, ...
    'measured',strcmp(fullStatus,'measured'),'anchor',anchor,'unit',unit, ...
    'synthetic',ismember(syntheticValue,{'1','true'}));
end

function value=oneValue(values,path)
values=cellfun(@strtrim,values,'UniformOutput',false); values=unique(values);
assert(numel(values)==1 && ~isempty(values{1}),'wallCompare:Metadata','Inconsistent or empty metadata in %s.',path);
value=values{1};
end

function indices=select(records,months,site)
indices=find(cellfun(@(r) r.included && r.months==months && strcmp(r.site,site),records))';
end

function fig=makePlot(records,labels,usePhase,name,stem,yLimits,showFigures,identityNote)
if nargin<8, identityNote=''; end
visibility='off'; if showFigures, visibility='on'; end
fig=figure('Name',name,'NumberTitle','off','Color','w','Visible',visibility,'Position',[100 100 1100 700]);
ax=axes('Parent',fig,'Position',[.09 .22 .87 .65]); hold(ax,'on');
colors=[0 .447 .741;.85 .325 .098;.466 .674 .188];
handles=cell(numel(records),1);
for k=1:numel(records)
    r=records{k}; x=r.frames; if usePhase, x=r.phase; end
    handles{k}=plot(ax,x,r.values,'-o','Color',colors(mod(k-1,3)+1,:), ...
        'LineWidth',1.6,'MarkerSize',4,'DisplayName',labels{k});
end
if usePhase
    xlabel(ax,'Selected frame interval (%)'); xlim(ax,[0 100]);
else
    xlabel(ax,'Original frame number');
end
ylabel(ax,'Mean of eight radial wall thicknesses (mm)'); ylim(ax,yLimits);
grid(ax,'on'); box(ax,'on'); title(ax,name,'Interpreter','none');
legend(ax,[handles{:}],labels,'Location','northeast','Interpreter','none');
footer=axes('Parent',fig,'Position',[.07 .02 .9 .16],'Visible','off');
notes={'Measured curves; no smoothing, interpolation, or automatic phase alignment.'; ...
    'ED is a user-entered label, not a verified phase. Missing frames remain gaps.'; ...
    'Source spacing assumes cm (unverified); displayed thickness is mm. 10 mm = 1 cm.'};
if ~isempty(identityNote)
    notes{end+1}='Different study labels: verify the same acquisition before comparing original frame numbers.';
end
for k=1:numel(notes)
    text(footer,0,.95-(k-1)*.24,notes{k},'Units','normalized', ...
        'FontSize',9,'Interpreter','none','VerticalAlignment','top');
end
set(fig,'PaperPositionMode','auto');
print(fig,[stem '.png'],'-dpng','-r180');
savefig(fig,[stem '.fig']);
end

function writeInventory(records,path)
fid=openOutput(path); cleanup=onCleanup(@() fclose(fid));
fprintf(fid,'File,Dataset,MonthsPostop,Site,Slice,FirstFrame,LastFrame,MeasuredFrames,RequestedFrames,Included,Reason\n');
for k=1:numel(records)
    r=records{k}; fprintf(fid,'%s,%s,%.15g,%s,%d,%d,%d,%d,%d,%d,%s\n', ...
        quoteCSV(r.file),quoteCSV(r.dataset),r.months,quoteCSV(r.site),r.slice,r.frames(1),r.frames(end), ...
        nnz(r.measured),numel(r.frames),r.included,quoteCSV(r.reason));
end
end

function writeSummary(records,path)
fid=openOutput(path); cleanup=onCleanup(@() fclose(fid));
fprintf(fid,['Dataset,MonthsPostop,Site,Slice,MeasuredFrames,RequestedFrames,MeanAcrossMeasuredFrames_mm,' ...
    'MeanAcrossMeasuredFrames_cm,MinimumObserved_mm,MaximumObserved_mm,PeakMinusTrough_mm,' ...
    'PeakMinusTroughRelativeToMinimum_percent,MinimumFrame,MaximumFrame,MaximumSelectedInterval_percent,' ...
    'PhaseAnchor,SourceUnitAssumption\n']);
for k=1:numel(records)
    r=records{k}; index=find(r.measured); v=r.values(index);
    [minimum,imin]=min(v); [maximum,imax]=max(v);
    fprintf(fid,'%s,%.15g,%s,%d,%d,%d,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%d,%d,%.15g,%s,%s\n', ...
        quoteCSV(r.dataset),r.months,quoteCSV(r.site),r.slice,numel(v),numel(r.frames), ...
        mean(v),mean(v)/10,minimum,maximum,maximum-minimum,100*(maximum-minimum)/minimum, ...
        r.frames(index(imin)),r.frames(index(imax)),r.phase(index(imax)),quoteCSV(r.anchor),quoteCSV(r.unit));
end
end

function writeFrames(records,path)
fid=openOutput(path); cleanup=onCleanup(@() fclose(fid));
fprintf(fid,'Dataset,MonthsPostop,Site,Slice,Frame,SelectedInterval_percent,MeanThickness_mm,MeanThickness_cm,Status,PhaseAnchor,SourceUnitAssumption\n');
for k=1:numel(records)
    r=records{k};
    for j=1:numel(r.frames)
        fprintf(fid,'%s,%.15g,%s,%d,%d,%.15g,%.15g,%.15g,%s,%s,%s\n', ...
            quoteCSV(r.dataset),r.months,quoteCSV(r.site),r.slice,r.frames(j),r.phase(j),r.values(j),r.values(j)/10, ...
            quoteCSV(r.status{j}),quoteCSV(r.anchor),quoteCSV(r.unit));
    end
end
end

function writeNotes(path,identityNote)
fid=openOutput(path); cleanup=onCleanup(@() fclose(fid));
fprintf(fid,['This comparison reads the exported CSV values without changing their units or boundaries.\n' ...
    'Included groups: Mid at 11/15/21 months; Basal at 11 months, when at least two measured frames exist.\n' ...
    'The inventory lists every source file and explains exclusions.\n' ...
    'Across-study x-axis: 0-100%% of the FULL exported frame range, not the measured subset.\n' ...
    'Within the 11-month study, the x-axis retains original frame numbers.\n' ...
    'No smoothing, interpolation, automatic ED/ES detection, or phase shifting is applied.\n' ...
    'An ED label in the CSV is user-supplied; normalization does not verify cardiac-phase alignment.\n' ...
    'Summary mean is the arithmetic mean across measured frame means, not a population estimate.\n' ...
    'Peak-minus-trough variation is descriptive; it is NOT EF or verified ED-to-ES systolic thickening.\n' ...
    'Source spacing assumes cm and has not been independently calibrated; 10 mm = 1 cm.\n' ...
    'These radial measurements depend on boundary selection and corresponding anatomical slices.\n' ...
    'No normal-range clipping or inference of clinical improvement is performed.\n']);
if ~isempty(identityNote), fprintf(fid,'\nStudy-label check: %s\n',identityNote); end
end

function fid=openOutput(path)
fid=fopen(path,'wt'); assert(fid~=-1,'wallCompare:Write','Cannot write %s. Close any open copy or choose another output folder.',path);
end

function s=quoteCSV(s)
s=['"' strrep(char(s),'"','""') '"'];
end

function s=displaySite(site)
s=site; s(1)=upper(s(1));
end

function removeFolder(folder)
if isfolder(folder), rmdir(folder,'s'); end
end
