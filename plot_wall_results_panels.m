function report = plot_wall_results_panels(inputSource,outputParent,showFigures,axisMode)
% PLOT_WALL_RESULTS_PANELS Separate panels for ORIGINAL saved 8-ray results.
% One panel per study/site, at most six panels per page; shared y-axis by site.
% Run without arguments to choose a folder, horizontal axis, and output parent.
% Reads MAT or CSV; needs no DICOM and never asks for a new tracing.
% Optional: plot_wall_results_panels('C:\data\RESULT','C:\data',true,'percent')
% MAT is preferred over its matching CSV. Explicit file lists are supported.
report=[];
if nargin<1, inputSource=[]; end
if nargin<2, outputParent=[]; end
if nargin<3, showFigures=true; end
if nargin<4, axisMode=[]; end
[records,folder,axisMode]=wallreport.setup(inputSource,outputParent,false,showFigures,axisMode,'wall_result_panels_');
if isempty(records), return; end
summary=struct([]); frames=struct([]);
for k=1:numel(records)
    r=records{k}; base=struct('Dataset',r.dataset,'Label',r.label,'Group',r.group,'Site',r.site);
    row=base; row.FirstFrame=r.frames(1); row.LastFrame=r.frames(end);
    row=wallreport.addStats(row,wallreport.curveStats(r.frames,r.values));
    row.OriginalMonthsPostop=r.months; row.Calibration=r.unit; row.SourceFile=r.file;
    % Establish fields from the first row before indexed struct assignment.
    if isempty(summary), summary=row; else, summary(end+1)=row; end
    for j=1:numel(r.frames)
        row=base; row.Frame=r.frames(j); row.SelectedInterval_percent=100*(j-1)/(numel(r.frames)-1);
        row.Time_s=nan; if ~isempty(r.time_s), row.Time_s=r.time_s(j); end
        row.MeanThickness_mm=r.values(j); row.SourceStatus=r.status{j};
        if isempty(frames), frames=row; else, frames(end+1)=row; end
    end
end
wallreport.writeCSV(fullfile(folder,'summary_metrics.csv'),summary);
wallreport.writeCSV(fullfile(folder,'plotted_frame_values.csv'),frames);
report=struct('summary',summary,'axis_mode',axisMode,'output_folder',folder);
save(fullfile(folder,'panel_summary.mat'),'report','-v7');
wallreport.writeNotes(folder,'panels');
fprintf('Original 8-ray summaries saved to %s\n',folder);
ys=cellfun(@(r) r.values,records,'UniformOutput',false);
report.figure_paths=wallreport.plotPages(records,ys,axisMode,'results',folder,showFigures);
end
