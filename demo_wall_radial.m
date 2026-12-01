function comparison = demo_wall_radial
% DEMO_WALL_RADIAL Nine SYNTHETIC site results and six comparison plots.
% No DICOM needed. Creates a separate folder under tempdir; never patient data.
folder=tempname; mkdir(folder);
months=[11 15 21]; t=(0:31)'*2*pi/32; direction=[cos(t) sin(t)];
[x,y]=meshgrid(1:160); distance=hypot(x-80,y-80)*.5;
for study=1:3
    n=8+study*2;
    plan=struct('dataset_id',sprintf('demo_%dmo',months(study)),'months_postop',months(study), ...
        'slices',[3 6 9],'frame_range',[1 n],'frame_interval_s',nan,'phase_anchor','Synthetic cycle start', ...
        'source_dimensions',[160 160 11 n],'source_file','SYNTHETIC DEMO', ...
        'raw_spacing',[.05 .05 .05],'spacing_mm',[.5 .5 .5]);
    for site=1:3
        result=wall.newRadialResult(plan,site); result.is_demo=true;
        for k=1:n
            if site==2 && k==5, result.status{k}='skipped'; continue; end
            phase=(k-1)/(n-1); contraction=sin(pi*phase)^2;
            radius=22-3*contraction; thickness=7+site+.4*study+2*contraction;
            inner=80+(radius/.5)*direction; outer=80+((radius+thickness)/.5)*direction;
            m=wall.radialThickness(inner,outer,[.5 .5]); m.frame=k;
            m.preview_uint8=uint8(200*(distance>=radius & distance<=radius+thickness));
            result.measurements{k}=m; result.status{k}='measured';
        end
        wall.saveRadialResult(result,folder);
    end
end
comparison=compare_wall_radial(folder);
wall.plotRadialResult(result);
fprintf('Synthetic result files: %s\n',folder);
end
