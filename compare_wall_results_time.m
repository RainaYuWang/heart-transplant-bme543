function report = compare_wall_results_time(inputFolder, workbookPath, outputFolder, showFigures)
% COMPARE_WALL_RESULTS_TIME Replot saved radial CSVs using the supplied XLSX.
% report = compare_wall_results_time  Choose RESULT folder, then the workbook.
% Source: Dataset Info, p045 histories at 11/15/21 months; p002 if available.
% No new tracing, DICOM reading, temporal smoothing or phase shifting.
% Original results and the old frame/percentage plotting code are untouched.
report=[]; if nargin<4, showFigures=true; end
if nargin<1 || isempty(inputFolder)
    inputFolder=uigetdir(pwd,'Select the RESULT folder containing *_radial.csv files');
    if isequal(inputFolder,0), return; end
end
if nargin<2 || isempty(workbookPath)
    [name,parent]=uigetfile('*.xlsx','Select README + 543 qlab volumes.xlsx');
    if isequal(name,0), return; end
    workbookPath=fullfile(parent,name);
end
rates=walltime.qlabRates(workbookPath);
paths=findCSVs(char(inputFolder));
assert(~isempty(paths),'walltime:Input','No *_radial.csv files found. Select the original results folder, not a FIG-only folder.');
records=cell(numel(paths),1); keys={};
for k=1:numel(paths)
    r=readExport(paths{k});
    r.fps=nan; r.rate_cell=''; r.rate_source=rates.workbook;
    r.included=false; r.time_s=nan(size(r.frames)); r.acquisition_time_s=r.time_s;
    r.is_reference=~isempty(regexpi(r.dataset,'^(nhp0*2|p0*2)(?:[^0-9]|$)','once'));
    if r.is_reference
        r.fps=rates.normal_fps; r.rate_cell=rates.normal_cell; r.reason=rates.normal_status;
    else
        match=find([rates.postop.months]==r.months);
        if numel(match)==1
            r.fps=rates.postop(match).fps; r.rate_cell=rates.postop(match).cell;
        end
        r.reason='No matching p045 postoperative month in workbook';
    end
    if nnz(r.measured)<2
        r.reason='Fewer than two measured frames';
    elseif r.synthetic
        error('walltime:Synthetic','Synthetic exports cannot enter this measured-data comparison: %s.',r.file);
    elseif isfinite(r.fps)
        r.included=true; r.reason='Time axis derived from workbook frame rate';
        r.time_s=(r.frames-r.frames(1))/r.fps;
        r.acquisition_time_s=(r.frames-1)/r.fps;
        if r.is_reference, key=['p002/' r.site]; else, key=sprintf('p045/%g/%s',r.months,r.site); end
        assert(~any(strcmp(keys,key)),'walltime:Duplicate','Multiple results for %s. Use a folder with only the versions to compare.',key);
        keys{end+1}=key;
    end
    records{k}=r;
end
included=find(cellfun(@(r) r.included,records));
assert(~isempty(included),'walltime:Input','No measured datasets have a usable workbook frame rate.');
units=cellfun(@(r) r.unit,records(included),'UniformOutput',false);
assert(numel(unique(units))==1,'walltime:Units','Do not combine different spatial calibration conventions.');
if nargin<3 || isempty(outputFolder)
    outputFolder=walltime.uniqueFolder(char(inputFolder),'wall_excel_time_');
elseif ~isfolder(outputFolder), mkdir(outputFolder);
end
outputFolder=char(outputFolder);
writeOutputs(records,rates,outputFolder);
allValues=[];
for k=included(:)', r=records{k}; allValues=[allValues;r.values(r.measured)]; end
padding=max(1,.08*(max(allValues)-min(allValues)));
yLimits=[max(0,min(allValues)-padding) max(allValues)+padding];
figures={};
for k=included(:)'
    r=records{k};
    figures{end+1}=makeTimePlot({r},{curveLabel(r)},false,[r.dataset ' | ' r.site], ...
        fullfile(outputFolder,[r.dataset '_' r.site '_time']),yLimits,showFigures);
end
mid=[];
for month=[11 15 21], mid=[mid select(records,month,'mid')]; end
if numel(mid)>=2
    labels=cellfun(@curveLabel,records(mid),'UniformOutput',false);
    figures{end+1}=makeTimePlot(records(mid),labels,false,'Mid-ventricular thickness across postoperative studies', ...
        fullfile(outputFolder,'mid_11_15_21_months_time'),yLimits,showFigures);
end
reference=find(cellfun(@(r) r.included && r.is_reference && strcmp(r.site,'mid'),records));
if ~isempty(reference) && ~isempty(mid)
    selected=[mid reference(:)']; labels=cellfun(@curveLabel,records(selected),'UniformOutput',false);
    figures{end+1}=makeTimePlot(records(selected),labels,false,'Mid-ventricular thickness with NHP002 reference', ...
        fullfile(outputFolder,'mid_with_reference_time'),yLimits,showFigures);
end
regional=[select(records,11,'mid') select(records,11,'basal')];
if numel(regional)==2
    labels=cellfun(@(r) sprintf('%s | %s | %g frames/s',r.site,r.dataset,r.fps),records(regional),'UniformOutput',false);
    figures{end+1}=makeTimePlot(records(regional),labels,true,'11 months: Mid versus Basal (common original-frame clock)', ...
        fullfile(outputFolder,'11_months_mid_vs_basal_time'),yLimits,showFigures);
end
report=struct('records',{records},'rates',rates,'included_indices',included, ...
    'output_folder',outputFolder,'figures',{figures});
fprintf('\nWorkbook timing conversion:\n');
for k=1:numel(records)
    r=records{k}; fprintf('%s / %s: %s',r.dataset,r.site,r.reason);
    if r.included, fprintf(' | %g frames/s | %.6f s selected span',r.fps,r.time_s(end)); end
    fprintf('\n');
end
if ~isfinite(rates.normal_fps), fprintf('NHP002/p002: workbook rate missing; no normal-reference seconds axis was fabricated.\n'); end
fprintf('New time plots and CSV files saved to:\n%s\n',outputFolder);
end

function paths=findCSVs(folder)
paths={}; entries=dir(folder);
for k=1:numel(entries)
    name=entries(k).name;
    if any(strcmp(name,{'.','..','__MACOSX'})), continue; end
    path=fullfile(folder,name);
    if entries(k).isdir
        if strncmp(name,'wall_',5) || strncmp(name,'comparisons_',12) || strncmp(name,'endpoint_bias_',14), continue; end
        paths=[paths findCSVs(path)];
    elseif ~isempty(regexp(name,'_radial\.csv$','once')), paths{end+1}=path;
    end
end
end

function indices=select(records,months,site)
indices=find(cellfun(@(r) r.included && ~r.is_reference && r.months==months && strcmp(r.site,site),records))';
end

function label=curveLabel(r)
if r.is_reference, name=r.dataset; else, name=sprintf('%g months',r.months); end
label=sprintf('%s | %g frames/s | frames %d-%d',name,r.fps,r.frames(1),r.frames(end));
end

function fig=makeTimePlot(records,labels,commonClock,name,stem,yLimits,showFigures)
visibility='off'; if showFigures, visibility='on'; end
fig=figure('Name',name,'NumberTitle','off','Color','w','Visible',visibility,'Position',[100 100 1100 700]);
ax=axes('Parent',fig,'Position',[.09 .22 .87 .65]); hold(ax,'on');
colors=[0 .447 .741;.85 .325 .098;.466 .674 .188;.3 .3 .3]; handles=cell(numel(records),1);
for k=1:numel(records)
    r=records{k}; x=r.time_s;
    if commonClock, x=r.acquisition_time_s; end
    handles{k}=plot(ax,x,r.values,'-o','Color',colors(mod(k-1,4)+1,:), ...
        'LineWidth',1.6,'MarkerSize',4,'DisplayName',labels{k});
end
if commonClock, xlabel(ax,'Time from original frame 1 (s)');
else, xlabel(ax,'Elapsed time from each selected first frame (s)'); end
ylabel(ax,'Mean of eight radial wall thicknesses (mm)'); ylim(ax,yLimits);
grid(ax,'on'); box(ax,'on'); title(ax,name,'Interpreter','none');
legend(ax,[handles{:}],labels,'Location','best','Interpreter','none');
footer=axes('Parent',fig,'Position',[.07 .035 .9 .12],'Visible','off');
notes={'Time from workbook Frame Rate (frames/s); missing measurements remain gaps.'; ...
    'No smoothing or cardiac-phase alignment. Different selected durations are retained.'; ...
    'Source length spacing assumes cm (unverified); displayed thickness is mm.'};
if commonClock, notes{2}='Common original-frame clock assumes the same 11-month acquisition; no forced start alignment.'; end
for k=1:numel(notes)
    text(footer,0,.95-(k-1)*.32,notes{k},'Units','normalized','FontSize',9, ...
        'Interpreter','none','VerticalAlignment','top');
end
set(fig,'PaperPositionMode','auto'); print(fig,[stem '.png'],'-dpng','-r180'); savefig(fig,[stem '.fig']);
end

function writeOutputs(records,rates,folder)
fid=openOutput(fullfile(folder,'time_axis_inventory.csv')); cleanup=onCleanup(@() fclose(fid));
fprintf(fid,'Dataset,Site,Included,Reason,Rate_framesPerSecond,Interval_ms,WorkbookCell,FirstFrame,LastFrame,SelectedSpan_s\n');
for k=1:numel(records)
    r=records{k};
    fprintf(fid,'%s,%s,%d,%s,%.15g,%.15g,%s,%d,%d,%.15g\n', ...
        quote(r.dataset),quote(r.site),r.included,quote(r.reason),r.fps,1000/r.fps,quote(r.rate_cell),r.frames(1),r.frames(end),r.time_s(end));
end
clear cleanup;
fid=openOutput(fullfile(folder,'thickness_over_time.csv')); cleanup=onCleanup(@() fclose(fid));
fprintf(fid,'Dataset,Site,Frame,ElapsedFromSelectedFirst_s,TimeFromOriginalFrame1_s,MeanThickness_mm,Status,Rate_framesPerSecond,WorkbookCell\n');
for k=1:numel(records)
    r=records{k}; if ~r.included, continue; end
    for j=1:numel(r.frames)
        fprintf(fid,'%s,%s,%d,%.15g,%.15g,%.15g,%s,%.15g,%s\n', ...
            quote(r.dataset),quote(r.site),r.frames(j),r.time_s(j),r.acquisition_time_s(j),r.values(j),quote(r.status{j}),r.fps,quote(r.rate_cell));
    end
end
clear cleanup;
fid=openOutput(fullfile(folder,'READ_ME.txt')); cleanup=onCleanup(@() fclose(fid));
fprintf(fid,['Workbook: %s\n%s\n' ...
    'p045 rates are matched by the postoperative month in History, not by row or file order.\n' ...
    'Elapsed time = (original frame - selected first frame) / rate. N frames span N-1 intervals.\n' ...
    'Per-study Mid/Basal comparison uses (frame - 1) / rate to preserve their relative starting frames.\n' ...
    'Time zero is not verified ED; equal seconds do not establish equal cardiac phase.\n' ...
    'No thickness values were rescaled, corrected for bias, smoothed or interpolated.\n' ...
    'The source-cm length assumption remains unverified.\n' ...
    'NHP002/p002 timing: %s (%s). A missing rate is never copied from another dataset.\n' ...
    'The old frame/percentage outputs remain separate.\n'],rates.workbook,rates.interpretation,rates.normal_status,rates.normal_cell);
end

function fid=openOutput(path)
fid=fopen(path,'wt'); assert(fid~=-1,'walltime:Write','Cannot write %s. Close Excel or choose another output folder.',path);
end

function s=quote(s)
s=['"' strrep(char(s),'"','""') '"'];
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
