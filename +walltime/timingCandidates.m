function [candidates,notes] = timingCandidates(info,count)
% Metadata produces CANDIDATES, never an automatically verified volume clock.
candidates=struct('label',{},'time_s',{});
notes={'DICOM timing is not automatically verified as the 3-D volume clock.'};
if ~isstruct(info) || ~isscalar(info)
    notes{end+1}='No readable DICOM metadata.'; return;
end
fields={'NumberOfFrames','FrameTime','FrameTimeVector','ActualFrameDuration','CineRate','RecommendedDisplayFrameRate'};
for k=1:numel(fields)
    if isfield(info,fields{k})
        v=numericValue(info.(fields{k}));
        if numel(v)>12, description=sprintf('%d values',numel(v)); else, description=mat2str(v'); end
        notes{end+1}=sprintf('%s: %s',fields{k},description);
    end
end
if ~isfield(info,'NumberOfFrames')
    notes{end+1}='NumberOfFrames is missing from parsed metadata; the volume mapping cannot be checked.';
    return;
end
if ~isequal(numericValue(info.NumberOfFrames),double(count))
    notes{end+1}=sprintf('NumberOfFrames does not match NumVolumes (%d); metadata timing will not be offered.',count);
    return;
end
if isfield(info,'FrameTimeVector')
    v=numericValue(info.FrameTimeVector);
    if numel(v)==count && all(isfinite(v)) && abs(v(1))<1e-9 && all(v(2:end)>0)
        candidates(end+1)=struct('label','DICOM FrameTimeVector (ms increments; confirm volume mapping)', ...
            'time_s',cumsum(v)/1000);
    else
        notes{end+1}='FrameTimeVector is invalid or does not describe every volume.';
    end
end
if isfield(info,'FrameTime')
    dt=numericValue(info.FrameTime);
    if isscalar(dt) && isfinite(dt) && dt>0
        candidates(end+1)=struct('label',sprintf('DICOM FrameTime = %.9g ms (confirm volume mapping)',dt), ...
            'time_s',(0:count-1)'*dt/1000);
    end
end
notes{end+1}='Display frame rates and exposure duration are not used as volume intervals.';
end

function v=numericValue(v)
if ischar(v) || isstring(v)
    v=sscanf(strrep(char(v),'\',' '),'%f');
elseif isnumeric(v), v=double(v(:));
else, v=nan;
end
end
