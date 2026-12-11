function [selection,ds] = preview_heart(input)
% PREVIEW_HEART Browse a DICOM before choosing the wall-thickness frame range.
% [selection,heart] = preview_heart;      Select any single DICOM.
% [selection,heart] = preview_heart(ds);  Reuse an already resampled dataset.
% No contours or measurements are created or changed. Playback is not a clock.
selection=[]; ds=[]; source='';
if nargin<1 || isempty(input)
    [name,parent]=uigetfile('*.dcm','Select a heart to preview (e.g. p067, p068, p069, p040)');
    if isequal(name,0), return; end
    input=fullfile(parent,name);
end
if isstruct(input), ds=input; label='Loaded dataset';
else, source=char(input); ds=resampleDicom(source); [~,name,ext]=fileparts(source); label=[name ext]; end
required={'data','width','height','depth','NumVolumes','widthspan','heightspan','depthspan'};
assert(isstruct(ds) && isscalar(ds) && all(isfield(ds,required)), ...
    'heartPreview:Data','Use a DICOM or the structure returned by resampleDicom.');
dims=[ds.width ds.height ds.depth ds.NumVolumes];
assert(all(isfinite(dims)) && all(dims==fix(dims)) && all(dims(1:3)>=2) && dims(4)>=1 && ...
    isnumeric(ds.data) && isreal(ds.data) && ndims(ds.data)<=4 && ...
    isequal(dims,[size(ds.data,1) size(ds.data,2) size(ds.data,3) size(ds.data,4)]), ...
    'heartPreview:Data','Invalid resampled dimensions.');
spacing=[ds.widthspan ds.heightspan ds.depthspan]./dims(1:3);
assert(all(isfinite(spacing) & spacing>0),'heartPreview:Spacing','Invalid voxel spacing.');
count=ds.NumVolumes; frame=1; longSlice=round(ds.height/2); shortSlice=round(ds.depth/2);
first=nan; last=nan;
firstVolume=ds.data(:,:,:,1); limits=double([min(firstVolume(:)) max(firstVolume(:))]);
assert(all(isfinite(limits)),'heartPreview:Data','Nonfinite image values.');
if limits(1)==limits(2), limits=limits+[-.5 .5]; end
fig=figure('Name',['Preview heart | ' label],'NumberTitle','off','Color','w', ...
    'WindowState','maximized','CloseRequestFcn',@cancel);
cleanup=onCleanup(@() dispose(fig));
longAx=axes('Parent',fig,'Position',[.04 .40 .43 .52]);
shortAx=axes('Parent',fig,'Position',[.53 .40 .43 .52]);
longSlider=uicontrol(fig,'Style','slider','Units','normalized','Position',[.05 .33 .32 .035], ...
    'Min',1,'Max',ds.height,'Value',longSlice,'SliderStep',[1 min(10,ds.height-1)]/(ds.height-1),'Callback',@changeLong);
longEdit=uicontrol(fig,'Style','edit','Units','normalized','Position',[.39 .32 .07 .05], ...
    'String',num2str(longSlice),'Callback',@typeLong);
shortSlider=uicontrol(fig,'Style','slider','Units','normalized','Position',[.54 .33 .32 .035], ...
    'Min',1,'Max',ds.depth,'Value',shortSlice,'SliderStep',[1 min(10,ds.depth-1)]/(ds.depth-1),'Callback',@changeShort);
shortEdit=uicontrol(fig,'Style','edit','Units','normalized','Position',[.88 .32 .07 .05], ...
    'String',num2str(shortSlice),'Callback',@typeShort);
frameSlider=uicontrol(fig,'Style','slider','Units','normalized','Position',[.17 .235 .49 .04], ...
    'Min',1,'Max',max(2,count),'Value',1,'SliderStep',[1 min(5,max(1,count-1))]/max(1,count-1), ...
    'Callback',@slideFrame);
if count==1, frameSlider.Enable='off'; end
uicontrol(fig,'Style','text','Units','normalized','Position',[.04 .235 .12 .04],'String','Original frame');
frameEdit=uicontrol(fig,'Style','edit','Units','normalized','Position',[.68 .23 .07 .05],'String','1','Callback',@typeFrame);
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.77 .23 .085 .05], ...
    'String','Previous','Callback',@(~,~) moveFrame(-1));
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.87 .23 .085 .05], ...
    'String','Next','Callback',@(~,~) moveFrame(1));
play=uicontrol(fig,'Style','togglebutton','Units','normalized','Position',[.04 .15 .16 .055], ...
    'String','Play to last frame','Callback',@playFrames);
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.22 .15 .21 .055], ...
    'String','Mark current as FIRST','Callback',@markFirst);
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.45 .15 .21 .055], ...
    'String','Mark current as LAST','Callback',@markLast);
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.68 .15 .27 .055], ...
    'String','Finish preview / return range','Callback',@finish);
summary=uicontrol(fig,'Style','text','Units','normalized','Position',[.04 .085 .92 .05], ...
    'HorizontalAlignment','left','FontSize',12);
uicontrol(fig,'Style','text','Units','normalized','Position',[.04 .015 .92 .06], ...
    'String',{'Playback speed is for viewing only; it is not the acquisition frame rate.'; ...
    'Data-axis views are not anatomical reformats. A marked range is not a verified cardiac cycle.'});
refresh(); waitfor(fig);

    function refresh()
        [img,sp]=wall.contourImage(ds,2,longSlice,frame,spacing);
        imagesc(longAx,img,limits); axis(longAx,'image'); daspect(longAx,[1/sp(1) 1/sp(2) 1]);
        title(longAx,sprintf('Long-axis data view | Slice %d/%d | Frame %d/%d',longSlice,ds.height,frame,count));
        [img,sp]=wall.contourImage(ds,3,shortSlice,frame,spacing);
        imagesc(shortAx,img,limits); axis(shortAx,'image'); daspect(shortAx,[1/sp(1) 1/sp(2) 1]);
        title(shortAx,sprintf('Short-axis data view | Slice %d/%d | Frame %d/%d',shortSlice,ds.depth,frame,count));
        colormap(fig,gray); frameSlider.Value=frame; frameEdit.String=num2str(frame);
        longSlider.Value=longSlice; longEdit.String=num2str(longSlice);
        shortSlider.Value=shortSlice; shortEdit.String=num2str(shortSlice);
        summary.String=sprintf('%s | Available frames: 1-%d | Marked FIRST: %g | Marked LAST: %g',label,count,first,last);
    end
    function slideFrame(~,~), frame=round(frameSlider.Value); refresh(); end
    function typeFrame(~,~)
        v=str2double(frameEdit.String); if valid(v,count), frame=v; end; refresh();
    end
    function moveFrame(step), frame=max(1,min(count,frame+step)); refresh(); end
    function changeLong(~,~), longSlice=round(longSlider.Value); refresh(); end
    function changeShort(~,~), shortSlice=round(shortSlider.Value); refresh(); end
    function typeLong(~,~)
        v=str2double(longEdit.String); if valid(v,ds.height), longSlice=v; end; refresh();
    end
    function typeShort(~,~)
        v=str2double(shortEdit.String); if valid(v,ds.depth), shortSlice=v; end; refresh();
    end
    function markFirst(~,~), pausePlay(); first=frame; refresh(); end
    function markLast(~,~), pausePlay(); last=frame; refresh(); end
    function pausePlay(), play.Value=0; play.String='Play to last frame'; end
    function playFrames(~,~)
        if play.Value==0, pausePlay(); return; end
        play.String='Pause';
        while isgraphics(fig) && play.Value && frame<count
            frame=frame+1; refresh(); drawnow; pause(.15);
        end
        if isgraphics(fig), pausePlay(); end
    end
    function finish(~,~)
        pausePlay();
        if ~valid(first,count) || ~valid(last,count) || first>last
            summary.String='Mark FIRST and LAST frames with FIRST <= LAST, or close to cancel.'; return;
        end
        selection=struct('source_file',source,'frame_range',[first last], ...
            'long_axis_slice',longSlice,'short_axis_slice',shortSlice,'available_frames',count, ...
            'cycle_coverage_confirmed',false);
        fprintf('Preview selection: frames %d-%d (inclusive). This is not an automatically verified cycle.\n',first,last);
        fprintf('Use these values as First frame and Last frame in wall_radial.\n');
        delete(fig);
    end
    function cancel(~,~), selection=[]; delete(fig); end
end

function yes=valid(v,n)
yes=isscalar(v) && isfinite(v) && v==fix(v) && v>=1 && v<=n;
end

function dispose(fig)
if isgraphics(fig), delete(fig); end
end
