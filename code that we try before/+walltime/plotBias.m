function fig = plotBias(audit)
fig=figure('Name','Endpoint redraw: last first, then first','NumberTitle','off','WindowState','maximized');
n=walltime.biasNumbers(audit);
for pass=1:2
    ax=subplot(2,2,pass,'Parent',fig); old=audit.original_measurements{pass};
    imagesc(ax,old.preview_uint8,[0 255]); colormap(ax,gray); axis(ax,'image'); hold(ax,'on');
    daspect(ax,[1/audit.plane_spacing_mm(1) 1/audit.plane_spacing_mm(2) 1]);
    for name={'inner_pixel','outer_pixel'}
        p=old.(name{1}); p=[p;p(1,:)]; plot(ax,p(:,1),p(:,2),'--','Color',[.7 .7 .7],'LineWidth',1.4);
    end
    if strcmp(audit.status{pass},'measured')
        wall.drawRadialOverlay(ax,audit.repeated_measurements{pass},audit.plane_spacing_mm);
    end
    title(ax,{sprintf('Draw %d: Frame %d | %s',pass,audit.frames(pass),audit.status{pass}), ...
        'Gray dashed: original; cyan/orange: independent redraw'},'Interpreter','none');
end
ax=subplot(2,2,3,'Parent',fig);
bar(ax,[n.original_mm([2 1]) n.repeated_mm([2 1])]);
set(ax,'XTick',1:2,'XTickLabel',{'First selected frame','Last selected frame'});
ylabel(ax,'Mean of 8 radial thicknesses (mm)'); grid(ax,'on');
legend(ax,{'Original tracing','Independent redraw'},'Location','best');
title(ax,'Compare each frame with its own original measurement');
ax=subplot(2,2,4,'Parent',fig); axis(ax,'off');
lines={sprintf('Original last - first: %+.3f mm',n.original_last_minus_first_mm); ...
    sprintf('Redrawn last - first: %+.3f mm',n.repeated_last_minus_first_mm); ...
    sprintf('Change in endpoint gap: %+.3f mm',n.change_in_gap_mm); ...
    sprintf('Last frame redraw - original: %+.3f mm (%+.2f%%)',n.difference_mm(1),n.difference_percent(1)); ...
    sprintf('First frame redraw - original: %+.3f mm (%+.2f%%)',n.difference_mm(2),n.difference_percent(2)); ...
    'NaN means an endpoint was not redrawn.'; ...
    'One paired redraw checks repeatability; it does not prove an order effect.'; ...
    'First and last frames are not guaranteed to be the same cardiac phase.'; ...
    'No forced endpoint matching. Source length spacing assumes cm (unverified).'};
text(ax,0,1,lines,'Units','normalized','VerticalAlignment','top','Interpreter','none','FontSize',10);
end
