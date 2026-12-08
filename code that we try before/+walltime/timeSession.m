function [result,stopped] = timeSession(ds,result,folder)
% Same contour interaction and eight rays as the original workflow.
stopped=false; previous=[];
first=wall.contourImage(ds,3,result.slice,result.frames(1),result.spacing_mm);
limits=[min(first(:)) max(first(:))]; if diff(limits)==0, limits=limits+[-.5 .5]; end
for k=1:numel(result.frames)
    if strcmp(result.status{k},'measured'), previous=result.measurements{k}; continue; end
    if strcmp(result.status{k},'skipped'), continue; end
    img=wall.contourImage(ds,3,result.slice,result.frames(k),result.spacing_mm);
    label=sprintf('%s | %s | %.6g s',result.dataset_id,result.site,result.time_s(k));
    [m,status]=wall.radialFrame(img,result.plane_spacing_mm,result.frames(k), ...
        result.frame_range,previous,label,limits);
    if strcmp(status,'not_measured'), stopped=true; break; end
    result.status{k}=status;
    if strcmp(status,'measured'), result.measurements{k}=m; previous=m; end
    result=walltime.saveTimeResult(result,folder);
end
result=walltime.saveTimeResult(result,folder);
end
