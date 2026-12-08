function fig = plotTimeResult(result)
% Physical elapsed time, with gaps retained and no phase alignment.
fig=figure('Name',[result.dataset_id ' | ' result.site ' | thickness over time'], ...
    'NumberTitle','off','WindowState','maximized');
ax=axes(fig,'Position',[.055 .22 .42 .68]);
curve=axes(fig,'Position',[.56 .22 .40 .68]);
values=result.table.MeanThickness_mm;
values(~strcmp(result.status,'measured'))=nan;
plot(curve,result.time_s,values,'-o','LineWidth',1.4); grid(curve,'on');
xlabel(curve,'Elapsed time from selected first volume (s)');
ylabel(curve,'Mean of 8 radial thicknesses (mm)');
title(curve,sprintf('%s | %s | frames %d-%d',result.dataset_id,result.site,result.frame_range),'Interpreter','none');
uicontrol(fig,'Style','text','Units','normalized','Position',[.05 .01 .9 .11], ...
    'HorizontalAlignment','left','String',{['Timing source: ' result.timing.source]; ...
    'One timestamp per 3-D volume, as confirmed by the user. Time zero is not automatically ED.'; ...
    'No smoothing or phase alignment. Source length spacing assumes cm (unverified); 10 mm = 1 cm.'});
indices=find(strcmp(result.status,'measured'));
if isempty(indices), axis(ax,'off'); text(ax,.1,.5,'No measured frames.'); return; end
choices=arrayfun(@(k) sprintf('Frame %d | %.6g s',result.frames(k),result.time_s(k)),indices,'UniformOutput',false);
selector=uicontrol(fig,'Style','popupmenu','String',choices,'Units','normalized', ...
    'Position',[.1 .14 .35 .04],'Callback',@render); render();
    function render(varargin)
        m=result.measurements{indices(selector.Value)};
        cla(ax); imagesc(ax,m.preview_uint8,[0 255]); axis(ax,'image'); colormap(ax,gray);
        daspect(ax,[1/result.plane_spacing_mm(1) 1/result.plane_spacing_mm(2) 1]);
        wall.drawRadialOverlay(ax,m,result.plane_spacing_mm);
        title(ax,sprintf('Frame %d | %.3f mm',m.frame,m.mean_mm));
    end
end
