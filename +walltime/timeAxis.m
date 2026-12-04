function timing = timeAxis(values, count, source)
% Validated acquisition times in seconds, one timestamp per 3-D volume.
values=double(values(:));
assert(isscalar(count) && isfinite(count) && count>=2 && count==fix(count), ...
    'walltime:Time','At least two volumes are required.');
assert(numel(values)==count && all(isfinite(values)) && all(diff(values)>0), ...
    'walltime:Time','Supply one finite, strictly increasing timestamp per volume.');
assert(ischar(source) && ~isempty(strtrim(source)),'walltime:Time','Record the timing source.');
values=values-values(1);
timing=struct('volume_time_s',values,'source',source, ...
    'mapping_status','User confirmed: one timestamp per 3-D volume', ...
    'constant_interval_s',nan);
d=diff(values);
if max(abs(d-d(1)))<=max(1e-9,abs(d(1))*1e-6)
    timing.constant_interval_s=d(1);
end
end
