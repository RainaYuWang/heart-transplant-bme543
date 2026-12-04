function [m,status] = radialFrame(img,spacing,frame,range,previous,label,limits)
% Sequential point drawing. Completing the OUTER polygon commits this frame.
% No ROI wait, uiwait/uiresume or result-confirmation callback is used.
% Previous-frame references start hidden on EVERY frame; toggle mid-drawing.
m=[]; status='not_measured'; state=wall.radialInput([],'start',[],spacing);
fig=figure('Name',sprintf('%s | Frame %d (%d/%d)',label,frame,frame-range(1)+1,diff(range)+1), ...
    'NumberTitle','off','WindowState','maximized','Color',[.1 .1 .1], ...
    'Tag','wallRadialFrame','UserData','drawing','CloseRequestFcn',@stop, ...
    'WindowButtonDownFcn',@click,'WindowButtonMotionFcn',@motion,'WindowKeyPressFcn',@key);
cleanup=onCleanup(@() dispose(fig));
ax=axes(fig,'Position',[.035 .08 .69 .84],'Tag','wallRadialDrawAxes');
preview=axes(fig,'Position',[.77 .65 .20 .25],'Tag','wallRadialReferencePreview');
message=uicontrol(fig,'Style','text','Units','normalized','Position',[.755 .39 .23 .23], ...
    'HorizontalAlignment','left','BackgroundColor',[.1 .1 .1],'ForegroundColor','w','FontSize',11);
buttonLabels={'Redraw inner (restart frame)','Redraw outer','Skip frame','Stop and keep saved frames'};
callbacks={@(~,~) redraw(1),@(~,~) redraw(2),@skip,@stop};
buttons=gobjects(4,1);
for b=1:4
    buttons(b)=uicontrol(fig,'Style','pushbutton','Units','normalized', ...
        'Position',[.755 .265-(b-1)*.055 .23 .045],'String',buttonLabels{b},'Callback',callbacks{b});
end
referenceButton=uicontrol(fig,'Style','togglebutton','Units','normalized', ...
    'Position',[.755 .325 .23 .05],'String','Show previous reference','Value',0, ...
    'Tag','wallRadialReferenceToggle','Callback',@toggleReference);
uicontrol(fig,'Style','text','Units','normalized','Position',[.755 .01 .23 .06], ...
    'BackgroundColor',[.1 .1 .1],'ForegroundColor','w','String', ...
    'Source spacing assumes cm (unverified). 10 mm = 1 cm.');
axis(preview,'off');
previewObjects=gobjects(0); previewBuilt=false;
notice='Previous reference hidden. Show it only when needed.';
if isempty(previous)
    notice='No previous measured frame';
    set(referenceButton,'Enable','off','String','No previous reference');
end
referenceNotice=uicontrol(fig,'Style','text','Units','normalized', ...
    'Position',[.77 .73 .20 .10],'String',notice, ...
    'BackgroundColor',[.1 .1 .1],'ForegroundColor','w','FontSize',11, ...
    'Tag','wallRadialReferenceNotice');
live=[]; contourLines=gobjects(2,1); referenceLines=gobjects(0); render();
% Only our explicit completion/skip/stop changes this property. Unrelated
% MATLAB UI resume events cannot end this frame or the selected range.
waitfor(fig,'UserData','done');
dispose(fig); % Delete synchronously before the caller starts the next frame.

    function render()
        cla(ax); imagesc(ax,img,limits); colormap(ax,gray); axis(ax,'image'); hold(ax,'on');
        daspect(ax,[1/spacing(1) 1/spacing(2) 1]); ax.XColor='w'; ax.YColor='w';
        xlim(ax,[.5 size(img,2)+.5]); ylim(ax,[.5 size(img,1)+.5]);
        referenceLines=gobjects(0);
        if ~isempty(previous)
            for c=1:2
                if c==1, p=previous.inner_pixel; else, p=previous.outer_pixel; end
                p=[p;p(1,:)];
                referenceLines(c)=plot(ax,p(:,1),p(:,2),'--','Color',[.55 .55 .55], ...
                    'HitTest','off','PickableParts','none','Visible','off', ...
                    'Tag',sprintf('wallRadialReference%d',c));
            end
        end
        colors={[0 .9 1],[1 .55 .1]};
        for c=1:2
            p=state.points{c};
            if ~isempty(p) && (c<state.stage || state.stage==0), p=[p;p(1,:)]; end
            % plot([],[]) can return no handles. A NaN placeholder creates
            % exactly one invisible line, including on initial draw/redraw.
            if isempty(p), p=[nan nan]; end
            contourLines(c)=plot(ax,p(:,1),p(:,2),'-o','Color',colors{c},'MarkerSize',3, ...
                'LineWidth',1.3,'HitTest','off','Tag',sprintf('wallRadialContour%d',c));
        end
        if ~isempty(state.fit)
            t=linspace(0,2*pi,161)'; circle=state.fit.center_pixel+state.fit.radius_mm*[cos(t) sin(t)]./spacing;
            plot(ax,circle(:,1),circle(:,2),'y:','HitTest','off');
            plot(ax,state.fit.center_pixel(1),state.fit.center_pixel(2),'y+','MarkerSize',12,'LineWidth',2,'HitTest','off');
            radius=hypot(size(img,2)*spacing(1),size(img,1)*spacing(2));
            angles=(0:45:315)'; ends=state.fit.center_pixel+radius*[cosd(angles) -sind(angles)]./spacing;
            plot(ax,[repmat(state.fit.center_pixel(1),8,1) ends(:,1)]', ...
                [repmat(state.fit.center_pixel(2),8,1) ends(:,2)]',':','Color',[.6 .6 .2],'HitTest','off');
        end
        live=plot(ax,nan,nan,'w:','HitTest','off');
        if state.stage==1, instruction='Draw INNER contour: click points, double-click to finish';
        elseif state.stage==2, instruction='Draw OUTER contour: double-click saves and advances automatically';
        else, instruction='Invalid geometry: use Redraw inner / Redraw outer, or Skip'; end
        title(ax,{sprintf('%s | Frame %d | %d of %d | Range %d-%d', ...
            label,frame,frame-range(1)+1,diff(range)+1,range),instruction},'Color','w','Interpreter','none');
        message.String={'Click to add vertices. Double-click to finish a contour.'; ...
            'Right-click or Backspace: undo the last point.'; ...
            'Inner contour: cyan. Outer contour: orange.'; ...
            'Yellow circle/center: fitted to the inner contour.'; ...
            'Previous references start hidden. Use Show/Hide previous reference at any point.'; ...
            'Finishing the outer contour saves all eight measurements and opens the next frame.'};
        if ~isempty(state.fit)
            message.String=[message.String; {sprintf('Center: column %.1f, row %.1f | fitted radius %.2f mm', ...
                state.fit.center_pixel,state.fit.radius_mm)}];
        end
        updateReferenceVisibility();
    end
    function toggleReference(varargin)
        if state.finished || isempty(previous), return; end
        state=wall.radialInput(state,'toggle_reference',[],spacing);
        % Never call render/cla here: preserve the image and in-progress lines,
        % zoom, points, fitted center and drawing stage while toggling.
        updateReferenceVisibility();
    end
    function updateReferenceVisibility()
        if isempty(previous), return; end
        if state.referenceVisible
            if ~previewBuilt
                % Create the reference preview only after an explicit request.
                imagesc(preview,previous.preview_uint8,[0 255]); axis(preview,'image'); colormap(preview,gray);
                daspect(preview,[1/spacing(1) 1/spacing(2) 1]);
                wall.drawRadialOverlay(preview,previous,spacing);
                title(preview,sprintf('Previous frame %d: %.2f mm / %.3f cm', ...
                    previous.frame,previous.mean_mm,previous.mean_mm/10),'Color','w');
                axis(preview,'off'); previewObjects=allchild(preview); previewBuilt=true;
            end
            visibility='on'; noticeVisibility='off'; labelText='Hide previous reference';
        else
            visibility='off'; noticeVisibility='on'; labelText='Show previous reference';
        end
        set(referenceLines(isgraphics(referenceLines)),'Visible',visibility);
        set(previewObjects(isgraphics(previewObjects)),'Visible',visibility);
        set(preview.Title,'Visible',visibility); % Hide the prior numeric result too.
        set(referenceNotice,'Visible',noticeVisibility);
        set(referenceButton,'Value',double(state.referenceVisible),'String',labelText);
    end
    function click(varargin)
        if state.finished || state.stage==0, return; end
        hit=hittest(fig);
        if ~(isequal(hit,ax) || isequal(ancestor(hit,'axes'),ax)), return; end
        p=ax.CurrentPoint; p=p(1,1:2);
        if any(p<[1 1]) || any(p>[size(img,2) size(img,1)]), return; end
        kind=fig.SelectionType;
        if strcmp(kind,'alt'), undo(); return; end
        if ~ismember(kind,{'normal','open'}), return; end
        % The first click of a double-click already added the last vertex.
        % Do not add a tiny extra edge if the mouse moved on the second click.
        if strcmp(kind,'open'), submit('finish',[]); else, submit('point',p); end
    end
    function submit(action,p)
        state=wall.radialInput(state,action,p,spacing);
        if state.finished
            m=state.measurement; status=state.status;
            if ~isempty(m)
                m.frame=frame;
                m.previous_reference_shown=state.referenceEverShown;
                m.previous_reference_frame=nan;
                if ~isempty(previous), m.previous_reference_frame=previous.frame; end
                m.preview_uint8=uint8(255*max(0,min(1,(img-limits(1))/diff(limits))));
            end
            fig.WindowButtonDownFcn=''; fig.WindowButtonMotionFcn=''; fig.WindowKeyPressFcn='';
            set(buttons,'Enable','off'); set(referenceButton,'Enable','off'); fig.UserData='done';
        elseif ismember(action,{'point','undo'})
            updateCurrentLine();
        else
            render();
            if ~isempty(state.message), message.String=['Cannot measure this frame: ' state.message]; end
        end
    end
    function motion(varargin)
        if state.finished || state.stage==0 || isempty(state.points{state.stage}) || isempty(live) || ~isgraphics(live), return; end
        p=ax.CurrentPoint; live.XData=[state.points{state.stage}(end,1) p(1,1)]; live.YData=[state.points{state.stage}(end,2) p(1,2)];
    end
    function undo()
        if state.stage>0, submit('undo',[]); end
    end
    function updateCurrentLine()
        % Preserve the image handle between clicks so a double-click remains
        % a double-click on the same graphics object.
        p=state.points{state.stage};
        if isempty(p), p=[nan nan]; end
        set(contourLines(state.stage),'XData',p(:,1),'YData',p(:,2));
        live.XData=nan; live.YData=nan;
    end
    function key(~,event)
        if state.finished, return; end
        if ismember(event.Key,{'backspace','delete'}), undo();
        elseif strcmp(event.Key,'escape'), redraw(max(1,state.stage)); end
    end
    function redraw(which)
        if state.finished, return; end
        if which==1, submit('redraw_inner',[]); else, submit('redraw_outer',[]); end
    end
    function skip(varargin)
        if ~state.finished, submit('skip',[]); end
    end
    function stop(varargin)
        if ~state.finished, submit('stop',[]); end
    end

end

function dispose(fig)
if isgraphics(fig), delete(fig); end
end
