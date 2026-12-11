function run_ray_report_checks
% Portable numerical/file-reader checks; no new patient tracing or report figures.
theta=(0:255)'*2*pi/256; unit=[cos(theta) sin(theta)]; spacing=[.5 1.7];
m=wall.radialThickness(([40 50]+10*unit)./spacing,([40 50]+15*unit)./spacing,spacing);
m.frame=2; original=m;
[v,notes]=wallreport.raysFromSaved(m,spacing);
assert(numel(v)==32 && max(abs(v-5))<1e-5 && all(cellfun(@isempty,notes)));
assert(max(abs(v(1:4:32)-m.thickness_mm))<1e-8 && isequaln(m,original));
fprintf('PASS: nested angles, physical spacing, saved-center geometry, no source mutation\n');
r=struct('dataset','np067','label','Normal reference p067','site','mid','file','test.mat', ...
    'frames',(2:4)','values',[m.mean_mm;nan;m.mean_mm],'status',{{'measured';'skipped';'measured'}}, ...
    'measurements',{{m;[];m}},'spacing',spacing);
r.measurements{3}.frame=4;
a=wallreport.analyzeRays(r);
assert(all(all(isfinite(a.means_mm([1 3],:)))) && all(isnan(a.means_mm(2,:))));
assert(max(abs(a.difference_from_original8_mm([1 3])))<1e-8);
bad=r; bad.measurements{1}.thickness_mm(1)=bad.measurements{1}.thickness_mm(1)+1;
b=wallreport.analyzeRays(bad); assert(all(isnan(b.means_mm(1,:))));
assert(~isempty(strfind(b.frame_notes{1},'Original8')));
fprintf('PASS: original-eight agreement guard and skipped-frame gaps\n');
% A concave outer boundary can have multiple intersections. Do not choose one silently.
q=m; q.center_mm=[2 6]; q.spacing_mm=[1 1]; q.inner_pixel=[2 6]+.5*unit;
q.outer_pixel=[0 0;10 0;10 10;7 10;7 4;4 4;4 10;0 10];
[v,notes]=wallreport.raysFromSaved(q,[1 1]); assert(isnan(v(1)) && ~isempty(notes{1}));
s=wallreport.curveStats((2:5)',[10;nan;20;15]);
assert(s.NValid==3 && s.Mean_mm==15 && s.MinimumFrame==2 && s.MaximumFrame==4 && s.PeakToTrough_percent==100);
s=wallreport.pairStats((1:4)',[10;nan;30;40],[9;20;nan;38]);
assert(s.NPaired==2 && s.MeanAbsoluteDifference_mm==1.5 && s.MaximumDifferenceFrame==4);
assert(s.PeakFrameA_CommonFrames==4 && s.PeakFrameB_CommonFrames==4);
fprintf('PASS: ambiguous intersections, extrema/range, and common-frame paired differences\n');
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s'));
row=struct('Dataset','np067','MonthsPostop',67,'Site','mid','Frame',2,'MeanThickness_mm',10, ...
    'Status','measured','SourceUnitAssumption','cm assumed; not DICOM verified','Synthetic',0,'Time_s',.04);
rows=repmat(row,3,1); rows(2).Frame=3; rows(2).MeanThickness_mm=nan; rows(2).Status='skipped'; rows(2).Time_s=.08;
rows(3).Frame=4; rows(3).Time_s=.12;
path=fullfile(folder,'np067_mid_radial.csv'); wallreport.writeCSV(path,rows);
r=wallreport.readRecord(path);
assert(strcmp(r.label,'Normal reference p067') && strcmp(r.group,'Normal reference') && r.months==67);
assert(isnan(r.values(2)) && max(abs(r.time_s-[0;.04;.08]))<1e-12);
[x,label]=wallreport.xAxis(r,'percent'); assert(isequal(x,[0;50;100]));
r.time_s=[]; caught=false;
try, wallreport.xAxis(r,'time'); catch err, caught=strcmp(err.identifier,'wallreport:Time'); end
assert(caught);
fprintf('PASS: CSV round-trip, reference identity, preserved metadata, interval/time axes\n');
fprintf('All ray/report checks passed. Native MATLAB UI and FIG exports require MATLAB.\n');
end
