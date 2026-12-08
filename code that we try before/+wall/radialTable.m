function t = radialTable(result)
% One row for every requested frame, including explicit gaps after stopping.
n=numel(result.frames); values=nan(n,8); means=nan(n,1); centers=nan(n,2); radii=nan(n,1); residual=nan(n,1);
for k=1:n
    m=result.measurements{k}; if isempty(m), continue; end
    values(k,:)=m.thickness_mm(:)'; means(k)=m.mean_mm;
    centers(k,:)=m.center_pixel; radii(k)=m.radius_mm; residual(k)=m.fit_rms_mm;
end
t=table(result.frames,wall.cyclePhase(result.frames,result.frame_range), ...
    repmat({result.dataset_id},n,1),repmat(result.months_postop,n,1),repmat({result.site},n,1), ...
    repmat(result.slice,n,1),means,means/10,centers(:,1),centers(:,2),radii,residual,result.status, ...
    'VariableNames',{'Frame','SelectedCycle_percent','Dataset','MonthsPostop','Site','Slice', ...
    'MeanThickness_mm','MeanThickness_cm','CenterColumn_pixel','CenterRow_pixel', ...
    'FittedRadius_mm','CircleFitRMS_mm','Status'});
for k=1:8, t.(sprintf('Ray%03d_mm',result.angle_deg(k)))=values(:,k); end
t.PhaseAnchor=repmat({result.phase_anchor},n,1);
t.SourceUnitAssumption=repmat({'cm assumed; not DICOM verified'},n,1);
t.Synthetic=repmat(result.is_demo,n,1);
if isfinite(result.frame_interval_s)
    t.Time_s=(result.frames-result.frame_range(1))*result.frame_interval_s;
end
end
