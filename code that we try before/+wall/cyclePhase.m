function phase = cyclePhase(frames,range)
% Normalize against the REQUESTED range, never the last measured frame.
if diff(range)==0, phase=nan(size(frames));
else, phase=100*(frames-range(1))/diff(range); end
end
