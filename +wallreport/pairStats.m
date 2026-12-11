function s = pairStats(frames,a,b)
% Paired frames only; signed difference = A minus B.
valid=isfinite(a)&isfinite(b); x=frames(valid); a=a(valid); b=b(valid);
s=struct('NPaired',numel(a),'MeanSignedDifference_mm',nan, ...
    'MeanAbsoluteDifference_mm',nan,'MaximumAbsoluteDifference_mm',nan, ...
    'MaximumDifferenceFrame',nan,'MeanAbsoluteRelativeDifference_percent',nan, ...
    'PeakFrameA_CommonFrames',nan,'PeakFrameB_CommonFrames',nan);
if isempty(a), return; end
d=a-b; s.MeanSignedDifference_mm=mean(d); s.MeanAbsoluteDifference_mm=mean(abs(d));
[s.MaximumAbsoluteDifference_mm,i]=max(abs(d)); s.MaximumDifferenceFrame=x(i);
if all(b>0), s.MeanAbsoluteRelativeDifference_percent=mean(100*abs(d)./b); end
[~,i]=max(a); [~,j]=max(b); s.PeakFrameA_CommonFrames=x(i); s.PeakFrameB_CommonFrames=x(j);
end
