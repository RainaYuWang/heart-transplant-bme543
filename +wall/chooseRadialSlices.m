function slices = chooseRadialSlices(ds,frame,spacing)
% Select apical/mid/basal slices in the same fixed-depth view as LV volume.
slices=[]; chosen=nan(1,3); names={'Apical','Mid','Basal'};
fig=figure('Name','Select three short-axis levels','NumberTitle','off','WindowState','maximized', ...
    'UserData','selecting','CloseRequestFcn',@cancel);
cleanup=onCleanup(@() dispose(fig));
ax=axes(fig,'Position',[.04 .17 .70 .77]);
slider=uicontrol(fig,'Style','slider','Units','normalized','Position',[.06 .07 .55 .04], ...
    'Min',1,'Max',ds.depth,'Value',round(ds.depth/2), ...
    'SliderStep',[1/(ds.depth-1) min(1,10/(ds.depth-1))],'Callback',@refresh);
edit=uicontrol(fig,'Style','edit','Units','normalized','Position',[.63 .06 .10 .06], ...
    'String',num2str(round(ds.depth/2)),'Callback',@typed);
summary=uicontrol(fig,'Style','text','Units','normalized','Position',[.77 .56 .21 .25], ...
    'HorizontalAlignment','left','FontSize',12);
for k=1:3
    uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.77 .49-(k-1)*.08 .21 .06], ...
        'String',['Set ' names{k} ' to current slice'],'Callback',@(~,~) assign(k));
end
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.77 .16 .21 .09], ...
    'String','Use these three levels','Callback',@finish);
refresh(); waitfor(fig,'UserData','done'); dispose(fig);

    function refresh(varargin)
        index=round(slider.Value); slider.Value=index; edit.String=num2str(index);
        [img,sp]=wall.contourImage(ds,3,index,frame,spacing);
        imagesc(ax,img); colormap(ax,gray); axis(ax,'image'); daspect(ax,[1/sp(1) 1/sp(2) 1]);
        title(ax,{sprintf('Short-axis data view | Frame %d | Depth slice %d / %d',frame,index,ds.depth), ...
            'Choose three distinct levels with CLOSED myocardial rings. Data-axis planes are not oblique anatomical reformats.'});
        summary.String={sprintf('Apical: %g',chosen(1));sprintf('Mid: %g',chosen(2));sprintf('Basal: %g',chosen(3)); ...
            'Apical: near apex, with visible cavity.';'Mid: middle of the ventricle.';'Basal: near valves, below the valve plane.'};
    end
    function typed(varargin)
        v=str2double(edit.String);
        if isfinite(v) && v==fix(v) && v>=1 && v<=ds.depth, slider.Value=v; end
        refresh();
    end
    function assign(k)
        chosen(k)=round(slider.Value); refresh();
    end
    function finish(varargin)
        if any(isnan(chosen)) || numel(unique(chosen))~=3
            summary.String='Select three distinct slices before continuing.'; return;
        end
        if ~((chosen(1)<chosen(2) && chosen(2)<chosen(3)) || (chosen(1)>chosen(2) && chosen(2)>chosen(3)))
            summary.String='The Mid slice must lie between Apical and Basal. Check the assignments.'; return;
        end
        slices=chosen; fig.UserData='done';
    end
    function cancel(varargin)
        slices=[]; fig.UserData='done';
    end
end

function dispose(fig)
if isgraphics(fig), delete(fig); end
end
