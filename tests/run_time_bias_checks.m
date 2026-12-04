function run_time_bias_checks
% Portable core checks (MATLAB or Octave), without DICOM, tables or desktop UI.
t=walltime.timeAxis((0:56)'*.04,57,'Scanner volume interval');
selected=t.volume_time_s(2:20)-t.volume_time_s(2);
assert(abs(selected(1))<1e-12 && abs(selected(end)-.72)<1e-12);
assert(abs(t.constant_interval_s-.04)<1e-12);
t=walltime.timeAxis([10;10.03;10.08;10.10],4,'Volume timestamps');
assert(max(abs(t.volume_time_s-[0;.03;.08;.10]))<1e-12 && isnan(t.constant_interval_s));
mustFail(@() walltime.timeAxis([0;1;1],3,'test'),'walltime:Time');
mustFail(@() walltime.timeAxis([0;nan;2],3,'test'),'walltime:Time');
mustFail(@() walltime.timeAxis([0;2;1],3,'test'),'walltime:Time');
mustFail(@() walltime.timeAxis([0;1],3,'test'),'walltime:Time');
mustFail(@() walltime.timeAxis([0;1],2,''),'walltime:Time');
[c,~]=walltime.timingCandidates(struct('NumberOfFrames','4','FrameTime','40', ...
    'FrameTimeVector','0\30\50\20'),4);
assert(numel(c)==2 && max(abs(c(1).time_s-[0;.03;.08;.10]))<1e-12);
assert(max(abs(c(2).time_s-[0;.04;.08;.12]))<1e-12);
[c,~]=walltime.timingCandidates(struct('NumberOfFrames',100,'FrameTime',40),4);
assert(isempty(c));
[c,~]=walltime.timingCandidates(struct('NumberOfFrames',4,'ActualFrameDuration',40,'CineRate',25),4);
assert(isempty(c));
[c,~]=walltime.timingCandidates(struct('NumberOfFrames',4,'FrameTimeVector',[20;30;40;50]),4);
assert(isempty(c));
[c,~]=walltime.timingCandidates(struct('NumberOfFrames',4,'FrameTimeVector',[0;30;0;50]),4);
assert(isempty(c));

original=fixture(); unchanged=original; seen=[]; snapshots={}; mode='normal';
a=walltime.endpointSession(original,@draw,@checkpoint);
assert(isequal(seen,[7 5]) && numel(snapshots)==3 && a.complete);
assert(isequal(original,unchanged) && ~a.reference_contours_shown);
assert(strcmp(snapshots{2}.status{1},'measured') && strcmp(snapshots{2}.status{2},'not_measured'));
n=walltime.biasNumbers(a);
assert(isequal(n.original_mm,[12;10]) && isequal(n.repeated_mm,[13;11]));
assert(isequal(n.difference_mm,[1;1]) && abs(n.difference_percent(1)-100/12)<1e-10);
assert(n.original_last_minus_first_mm==2 && n.repeated_last_minus_first_mm==2 && n.change_in_gap_mm==0);
mode='skip'; seen=[]; snapshots={}; a=walltime.endpointSession(original,@draw,@checkpoint);
assert(isequal(seen,[7 5]) && ~a.complete && strcmp(a.status{1},'skipped'));
n=walltime.biasNumbers(a); assert(isnan(n.repeated_last_minus_first_mm));
mode='stop'; seen=[]; snapshots={}; a=walltime.endpointSession(original,@draw,@checkpoint);
assert(isequal(seen,7) && numel(snapshots)==1 && ~a.complete);
original.status{3}='skipped';
mustFail(@() walltime.endpointSession(original,@draw,@checkpoint),'walltime:Endpoints');
fprintf('PASS: physical time, variable intervals, metadata safeguards, last-first order, hidden references, gaps, stopping and bias arithmetic.\n');

    function [m,status]=draw(img,spacing,frame,range,previous,label,limits)
        assert(isempty(previous) && isequal(limits,[0 255]) && isequal(range,[5 7]));
        assert(isequal(spacing,[.6 .6]) && isequal(img,double(uint8(ones(20)*frame))));
        assert(~isempty(strfind(label,'Independent redraw')));
        seen(end+1)=frame;
        if strcmp(mode,'stop'), m=[]; status='not_measured'; return; end
        if strcmp(mode,'skip') && frame==7, m=[]; status='skipped'; return; end
        m=original.measurements{frame-4}; m.mean_mm=m.mean_mm+1; status='measured';
    end
    function checkpoint(audit)
        snapshots{end+1}=audit;
    end
end

function original=fixture()
original=struct('dataset_id','test','site','mid','slice',20,'plane_spacing_mm',[.6 .6], ...
    'frames',(5:7)','frame_range',[5 7],'measurements',{cell(3,1)}, ...
    'status',{{'measured';'not_measured';'measured'}});
for k=[1 3]
    original.measurements{k}=struct('frame',k+4,'mean_mm',k+9, ...
        'preview_uint8',uint8(ones(20)*(k+4)), ...
        'inner_pixel',[5 5;10 5;10 10;5 10],'outer_pixel',[2 2;14 2;14 14;2 14]);
end
end

function mustFail(action,id)
caught=false;
try, action(); catch err, caught=strcmp(err.identifier,id); end
assert(caught,['Expected error: ' id]);
end
