function fig = plotRadialResult(result)
% Per-location curve and selectable saved contour/ray audit view.
fig=figure('Name',[result.dataset_id ' | ' result.site ' | radial thickness'], ...
    'NumberTitle','off','WindowState','maximized');
ax=axes(fig,'Position',[.05 .19 .43 .71]);
curve=axes(fig,'Position',[.56 .19 .40 .71]);
plot(curve,result.table.Frame,result.table.MeanThickness_mm,'-o','LineWidth',1.4);
xlabel(curve,'Frame'); ylabel(curve,'Mean of 8 radial thicknesses (mm)'); grid(curve,'on');
title(curve,sprintf('%s | %s | %d/%d measured frames',result.dataset_id,result.site, ...
    sum(strcmp(result.status,'measured')),numel(result.frames)),'Interpreter','none');
if result.is_demo, title(curve,['SYNTHETIC DEMO | ' result.dataset_id ' | ' result.site],'Interpreter','none'); end
uicontrol(fig,'Style','text','Units','normalized','Position',[.1 .01 .8 .06], ...
    'String','Manual contours | Radial thickness, not normal thickness | Source spacing assumes cm (unverified) | 10 mm = 1 cm');
measured=find(strcmp(result.status,'measured'));
if isempty(measured), axis(ax,'off'); text(ax,.1,.5,'No measured frames yet. Saved range contains gaps.'); return; end
choices=arrayfun(@(k) sprintf('Frame %d',result.frames(k)),measured,'UniformOutput',false);
selector=uicontrol(fig,'Style','popupmenu','String',choices,'Units','normalized', ...
    'Position',[.13 .09 .24 .05],'Callback',@showFrame);
showFrame();

    function showFrame(varargin)
        m=result.measurements{measured(selector.Value)};
        cla(ax); imagesc(ax,m.preview_uint8,[0 255]); axis(ax,'image'); colormap(ax,gray);
        daspect(ax,[1/result.plane_spacing_mm(1) 1/result.plane_spacing_mm(2) 1]);
        wall.drawRadialOverlay(ax,m,result.plane_spacing_mm);
        title(ax,{sprintf('Frame %d | Mean %.2f mm = %.3f cm',m.frame,m.mean_mm,m.mean_mm/10), ...
            'Yellow: fitted circle/center. Green: 8 measured wall segments.'});
    end
end
