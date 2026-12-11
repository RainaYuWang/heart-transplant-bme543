function a = analyzeRays(r)
% Preserve gaps; compare only paired valid frames. Thirty-two is not truth.
n=numel(r.frames);
a=struct('dataset',r.dataset,'label',r.label,'site',r.site,'source_file',r.file, ...
    'frames',r.frames,'counts',[8 16 32],'angles_deg',(0:31)'*11.25, ...
    'ray_values_mm',nan(n,32),'means_mm',nan(n,3),'original8_mm',r.values, ...
    'difference_from_original8_mm',nan(n,1),'frame_notes',{repmat({''},n,1)}, ...
    'ray_notes',{cell(n,32)});
for k=1:n
    if ~strcmp(r.status{k},'measured')
        a.frame_notes{k}=['Source status: ' r.status{k}]; continue;
    end
    try
        m=r.measurements{k};
        assert(~isempty(m) && m.frame==r.frames(k),'wallreport:Frame','Saved measurement frame mismatch.');
        [v,notes]=wallreport.raysFromSaved(m,r.spacing);
        eight=v(1:4:32);
        assert(all(isfinite(eight)) && numel(m.thickness_mm)==8, ...
            'wallreport:Original8','The original eight directions could not be reproduced.');
        tolerance=1e-6*max([1;abs(m.thickness_mm(:))]);
        assert(max(abs(eight-m.thickness_mm(:)))<=tolerance && ...
            abs(mean(eight)-r.values(k))<=tolerance, ...
            'wallreport:Original8','Recalculated eight-ray values disagree with the saved measurement.');
        a.ray_values_mm(k,:)=v'; a.ray_notes(k,:)=notes';
        a.difference_from_original8_mm(k)=mean(eight)-r.values(k);
        for j=1:3
            selected=v(1:(32/a.counts(j)):32);
            if all(isfinite(selected)), a.means_mm(k,j)=mean(selected); end
        end
        if all(isfinite(v)), a.frame_notes{k}='All 32 rays valid; original 8 reproduced';
        else, a.frame_notes{k}='Additional ray(s) ambiguous; affected method kept as a gap'; end
    catch err
        a.frame_notes{k}=[err.identifier ': ' err.message];
    end
end
end
