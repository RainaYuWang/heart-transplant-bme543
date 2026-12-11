function s = curveStats(frames,values)
% Descriptive frame averages, not time-weighted or population statistics.
valid=isfinite(values); x=frames(valid); y=values(valid);
s=struct('NRequested',numel(frames),'NValid',numel(y),'Mean_mm',nan, ...
    'Minimum_mm',nan,'Maximum_mm',nan,'MinimumFrame',nan,'MaximumFrame',nan, ...
    'PeakToTrough_mm',nan,'PeakToTrough_percent',nan);
if isempty(y), return; end
[s.Minimum_mm,i]=min(y); [s.Maximum_mm,j]=max(y);
s.MinimumFrame=x(i); s.MaximumFrame=x(j); s.Mean_mm=mean(y);
if numel(y)>=2
    s.PeakToTrough_mm=max(y)-min(y);
    if min(y)>0, s.PeakToTrough_percent=100*(max(y)-min(y))/min(y); end
end
end
