function audit = wall_endpoint_bias(resultPath)
% WALL_ENDPOINT_BIAS Independently redraw LAST frame, then FIRST frame.
% wall_endpoint_bias             Choose a previous *_radial.mat result
% audit=wall_endpoint_bias(path)  Use an explicit result MAT path
% Uses saved image previews: no DICOM or timing information is needed.
% Original contours and measurements are hidden until both passes finish.
% All files are saved separately; the original MAT/CSV/FIG files are untouched.
audit=[]; if nargin<1, resultPath=''; end
[original,resultPath]=walltime.readResult(resultPath); if isempty(original), return; end
% Validate exact endpoints before creating a new output folder or opening UI.
walltime.endpointSession(original,@stopImmediately,@(~) []);
folder=walltime.uniqueFolder(fileparts(resultPath),'endpoint_bias_');
checkpoint=@(a) walltime.saveBias(a,folder,resultPath);
audit=walltime.endpointSession(original,@wall.radialFrame,checkpoint);
audit.original_result_file=resultPath; audit.numbers=walltime.biasNumbers(audit);
audit.output_folder=folder;
walltime.saveBias(audit,folder,resultPath);
fig=walltime.plotBias(audit);
try
    savefig(fig,fullfile(folder,'endpoint_bias.fig'));
    exportgraphics(fig,fullfile(folder,'endpoint_bias.png'),'Resolution',160);
catch err
    warning('walltime:Figure','Bias measurements saved; figure export failed: %s',err.message);
end
fprintf('Endpoint redraw saved separately to:\n%s\n',folder);
fprintf('Original last - first: %+.3f mm; redraw last - first: %+.3f mm.\n', ...
    audit.numbers.original_last_minus_first_mm,audit.numbers.repeated_last_minus_first_mm);
end

function [m,status]=stopImmediately(varargin)
m=[]; status='not_measured';
end
