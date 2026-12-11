function report = compare_wall_ray_counts(inputSource,outputParent,showFigures,axisMode)
% COMPARE_WALL_RAY_COUNTS Reuse saved contours/centers for 8/16/32 rays.
% Run without arguments to choose a results folder, axis, and output parent.
% Example: compare_wall_ray_counts('C:\data\RESULT','C:\data',true,'percent')
% inputSource can also be a cell array of explicit MAT paths (one final
% version per dataset/site). Requires +wallreport, +wall, and +walltime.
% No DICOM loading, new tracing, circle refitting or source-file editing.
report=[];
if nargin<1, inputSource=[]; end
if nargin<2, outputParent=[]; end
if nargin<3, showFigures=true; end
if nargin<4, axisMode=[]; end
[records,folder,axisMode]=wallreport.setup(inputSource,outputParent,true,showFigures,axisMode,'wall_ray_counts_');
if isempty(records), return; end
analysis=cell(size(records)); methodRows=struct([]); pairRows=struct([]);
frameRows=struct([]); rayRows=struct([]); counts=[8 16 32]; pairs=[1 2;1 3;2 3];
for k=1:numel(records)
    r=records{k}; a=wallreport.analyzeRays(r); analysis{k}=a;
    base=struct('Dataset',r.dataset,'Label',r.label,'Group',r.group,'Site',r.site);
    for c=1:3
        row=base; row.RayCount=counts(c);
        row=wallreport.addStats(row,wallreport.curveStats(r.frames,a.means_mm(:,c)));
        row.SourceFile=r.file;
        % MATLAB requires the first row to establish the struct's fields.
        if isempty(methodRows), methodRows=row; else, methodRows(end+1)=row; end
    end
    for c=1:size(pairs,1)
        i=pairs(c,1); j=pairs(c,2); row=base; row.RaysA=counts(i); row.RaysB=counts(j);
        row=wallreport.addStats(row,wallreport.pairStats(r.frames,a.means_mm(:,i),a.means_mm(:,j)));
        row.SourceFile=r.file;
        if isempty(pairRows), pairRows=row; else, pairRows(end+1)=row; end
    end
    for f=1:numel(r.frames)
        row=base; row.Frame=r.frames(f); row.SelectedInterval_percent=100*(f-1)/(numel(r.frames)-1);
        row.Time_s=nan; if ~isempty(r.time_s), row.Time_s=r.time_s(f); end
        row.SourceStatus=r.status{f}; row.Original8_mm=r.values(f);
        row.Mean8_mm=a.means_mm(f,1); row.Mean16_mm=a.means_mm(f,2); row.Mean32_mm=a.means_mm(f,3);
        row.Recalculated8MinusOriginal8_mm=a.difference_from_original8_mm(f);
        row.Note=a.frame_notes{f}; row.SourceFile=r.file;
        if isempty(frameRows), frameRows=row; else, frameRows(end+1)=row; end
        for angle=1:32
            rr=base; rr.Frame=r.frames(f); rr.Angle_deg=a.angles_deg(angle);
            rr.Thickness_mm=a.ray_values_mm(f,angle); rr.Note=a.ray_notes{f,angle};
            if isempty(rr.Note) && ~isfinite(rr.Thickness_mm), rr.Note=a.frame_notes{f}; end
            if isempty(rayRows), rayRows=rr; else, rayRows(end+1)=rr; end
        end
    end
    fprintf('%s / %s: valid frames 8=%d, 16=%d, 32=%d (of %d)\n', ...
        r.label,r.site,sum(isfinite(a.means_mm(:,1))),sum(isfinite(a.means_mm(:,2))), ...
        sum(isfinite(a.means_mm(:,3))),numel(r.frames));
end
wallreport.writeCSV(fullfile(folder,'summary_by_ray_count.csv'),methodRows);
wallreport.writeCSV(fullfile(folder,'paired_differences.csv'),pairRows);
wallreport.writeCSV(fullfile(folder,'frame_means.csv'),frameRows);
wallreport.writeCSV(fullfile(folder,'all_32_ray_distances.csv'),rayRows);
report=struct('analysis',{analysis},'method_summary',methodRows,'paired_differences',pairRows, ...
    'axis_mode',axisMode,'output_folder',folder);
save(fullfile(folder,'ray_count_analysis.mat'),'report','-v7');
wallreport.writeNotes(folder,'rays');
fprintf('Numerical results saved to %s\n',folder);
ys=cellfun(@(a) a.means_mm,analysis,'UniformOutput',false);
report.figure_paths=wallreport.plotPages(records,ys,axisMode,'sensitivity',folder,showFigures);
ys=cellfun(@(a) a.means_mm(:,1:2)-a.means_mm(:,3),analysis,'UniformOutput',false);
report.difference_figure_paths=wallreport.plotPages(records,ys,axisMode,'differences',folder,showFigures);
end
