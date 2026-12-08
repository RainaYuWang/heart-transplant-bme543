function [result,stopped] = radialSession(ds,result,folder)
% One location, one selected range. Resume only never-visited frames.
stopped=false; previous=[]; spacing=result.plane_spacing_mm;
[initialImage,~]=wall.contourImage(ds,3,result.slice,result.frames(1),result.spacing_mm);
limits=[min(initialImage(:)) max(initialImage(:))];
if diff(limits)==0, limits=limits+[-.5 .5]; end
label=sprintf('%s | %s | Slice %d',result.dataset_id,result.site,result.slice);
for k=1:numel(result.frames)
    if strcmp(result.status{k},'measured'), previous=result.measurements{k}; continue; end
    if strcmp(result.status{k},'skipped'), continue; end
    img=wall.contourImage(ds,3,result.slice,result.frames(k),result.spacing_mm);
    [m,state]=wall.radialFrame(img,spacing,result.frames(k),result.frame_range,previous,label,limits);
    if strcmp(state,'not_measured'), stopped=true; break; end
    result.status{k}=state;
    if strcmp(state,'measured'), result.measurements{k}=m; previous=m; end
    try
        result=wall.saveRadialResult(result,folder);
    catch err
        result.table=wall.radialTable(result); stopped=true;
        warning('wall:Checkpoint','Checkpoint failed. Stopping with current data in the returned result: %s',err.message);
        return;
    end
    fprintf('%s: frame %d (%d/%d), %s; checkpoint saved.\n',label,result.frames(k),k,numel(result.frames),state);
end
result=wall.saveRadialResult(result,folder);
end
