function run_single_frame_review_checks
% No UI/files: verify only the requested original frame is replaced.
a=(0:63)'*2*pi/64+.013;
inner=[25+10*cos(a),25+10*sin(a)]; outer=[25+15*cos(a),25+15*sin(a)];
m=wall.radialThickness(inner,outer,[.6 .8]);
original=struct('dataset_id','test','site','mid','slice',12, ...
 'frames',(5:8)','frame_range',[5 8],'plane_spacing_mm',[.6 .8], ...
 'frame_interval_s',.04,'status',{{'measured';'measured';'skipped';'measured'}}, ...
 'measurements',{cell(4,1)},'table','cached old table');
for k=[1 2 4]
 original.measurements{k}=m; original.measurements{k}.frame=original.frames(k);
 original.measurements{k}.preview_uint8=uint8(reshape(mod(1:2500,256),50,50));
end
unchanged=original; mode='measure';
[r,audit]=wall.retraceOneFrame(original,6,'Review outer wall',@draw);
assert(isequaln(original,unchanged));
assert(isequaln(r.measurements([1 3 4]),original.measurements([1 3 4])));
assert(isequal(r.frames,original.frames) && isequal(r.status,original.status));
assert(isequal(r.plane_spacing_mm,original.plane_spacing_mm) && r.frame_interval_s==.04);
assert(audit.frame==6 && audit.change_mm>0 && numel(r.single_frame_revisions)==1);
assert(~isfield(r,'table') && ~audit.reference_contours_shown);
assert(r.measurements{2}.mean_mm<100 && abs(r.measurements{2}.mean_mm-mean(r.measurements{2}.thickness_mm))<1e-12);
assert(isequal(r.measurements{2}.preview_uint8,original.measurements{2}.preview_uint8));
assert(isequal(audit.original_measurement,original.measurements{2}));
[r2,audit2]=wall.retraceOneFrame(r,6,'Second independent review',@draw);
assert(numel(r2.single_frame_revisions)==2);
assert(isequaln(r2.single_frame_revisions{1},r.single_frame_revisions{1}));
assert(isequaln(audit2.original_measurement,r.measurements{2}));
for state={'skip','stop'}
 mode=state{1}; [r,audit]=wall.retraceOneFrame(original,6,'Review',@draw);
 assert(isempty(audit) && isequaln(r,original));
end
mode='wrong'; mustFail(@() wall.retraceOneFrame(original,6,'Review',@draw),'wall:ReviewState');
mode='measure'; mustFail(@() wall.retraceOneFrame(original,7,'Review',@draw),'wall:ReviewFrame');
mustFail(@() wall.retraceOneFrame(original,13,'Review',@draw),'wall:ReviewFrame');
mustFail(@() wall.retraceOneFrame(original,6,' ',@draw),'wall:ReviewReason');
bad=original; bad.measurements{2}=rmfield(bad.measurements{2},'preview_uint8');
mustFail(@() wall.retraceOneFrame(bad,6,'Review',@draw),'wall:ReviewImage');
fprintf('PASS: one-frame isolation, original preservation, eight-ray recalculation, original spacing/image/timing, cancel/skip, revision history and invalid frame rejection.\n');
    function [measurement,status]=draw(img,spacing,frame,range,previous,label,limits)
        assert(frame==6 && isequal(range,[5 8]) && isempty(previous));
        assert(isequal(spacing,[.6 .8]) && isequal(limits,[0 255]));
        assert(isequal(img,double(original.measurements{2}.preview_uint8)));
        assert(~isempty(strfind(label,'SINGLE-FRAME REVIEW')));
        if strcmp(mode,'skip'), measurement=[]; status='skipped'; return; end
        if strcmp(mode,'stop'), measurement=[]; status='not_measured'; return; end
        measurement=struct('frame',6,'inner_pixel',inner,'outer_pixel',[25+16*cos(a),25+16*sin(a)],'mean_mm',999);
        if strcmp(mode,'wrong'), measurement.frame=5; end
        status='measured';
    end
end
function mustFail(action,id)
caught=false; try, action(); catch e, caught=strcmp(e.identifier,id); end
assert(caught,['Expected ' id]);
end
