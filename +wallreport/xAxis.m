function [x,label] = xAxis(r,mode)
switch mode
    case 'percent'
        x=100*(r.frames-r.frames(1))/(r.frames(end)-r.frames(1)); label='Selected interval (%)';
    case 'frame', x=r.frames; label='Original frame';
    case 'time'
        assert(~isempty(r.time_s),'wallreport:Time', ...
            'No saved physical timing for %s. Use percent/frame, or supply a timed result; no frame rate is guessed.',r.label);
        x=r.time_s; label='Elapsed time (s)';
    otherwise, error('wallreport:Axis','Unknown horizontal axis.');
end
end
