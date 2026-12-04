function tests = test_radial_render_ui
% MATLAB desktop regression for empty-contour rendering and redraw callbacks.
tests=functiontests(localfunctions);
end

function testEmptyContoursSurviveInitialRenderAndRedraw(testCase)
assumeTrue(testCase,usejava('desktop'),'Requires an interactive MATLAB desktop.');
callbackError=[]; exercised=false; ticks=0;
figCleanup=onCleanup(@() delete(findall(groot,'Type','figure','Tag','wallRadialFrame')));
t=timer('ExecutionMode','fixedSpacing','Period',.2,'StartDelay',.2,'TimerFcn',@exercise);
timerCleanup=onCleanup(@() disposeTimer(t));
start(t);
[m,status]=wall.radialFrame(zeros(40),[1 1],1,[1 3],[],'Synthetic render regression',[0 1]);
clear timerCleanup;
if ~isempty(callbackError), rethrow(callbackError); end
verifyTrue(testCase,exercised);
verifyEmpty(testCase,m); verifyEqual(testCase,status,'not_measured');
verifyEmpty(testCase,findall(groot,'Type','figure','Tag','wallRadialFrame'));

    function exercise(varargin)
        ticks=ticks+1;
        f=findall(groot,'Type','figure','Tag','wallRadialFrame');
        if ticks>100
            callbackError=MException('wall:TestTimeout','Timed out waiting for radial frame rendering.');
            delete(f); stop(t); return;
        end
        if isempty(f), return; end
        f=f(1);
        if numel(findall(f,'Type','line','Tag','wallRadialContour2'))~=1, return; end
        try
            assertPlaceholders(f);
            referenceButton=findobj(f,'Tag','wallRadialReferenceToggle');
            assert(referenceButton.Value==0 && strcmp(referenceButton.Enable,'off'));
            for label={'Redraw inner (restart frame)','Redraw outer','Redraw inner (restart frame)'}
                button=findobj(f,'Style','pushbutton','String',label{1});
                callback=button.Callback; callback(button,[]);
                assertPlaceholders(f);
                assert(strcmp(f.UserData,'drawing'));
            end
            callback=f.WindowKeyPressFcn; callback(f,struct('Key','backspace'));
            assertPlaceholders(f);
            exercised=true;
            callback=f.CloseRequestFcn; callback(f,[]);
        catch err
            callbackError=err; delete(f); stop(t);
        end
    end
end

function assertPlaceholders(fig)
for k=1:2
    h=findall(fig,'Type','line','Tag',sprintf('wallRadialContour%d',k));
    assert(isscalar(h) && isgraphics(h));
    assert(isscalar(h.XData) && isnan(h.XData) && isscalar(h.YData) && isnan(h.YData));
end
end

function testReferenceTogglePreservesDrawingGraphics(testCase)
assumeTrue(testCase,usejava('desktop'),'Requires an interactive MATLAB desktop.');
previous=wall.radialThickness([10 10;20 10;20 20;10 20],[5 5;25 5;25 25;5 25],[1 1]);
previous.frame=1; previous.preview_uint8=zeros(40,'uint8');
callbackError=[]; exercised=false; ticks=0;
figCleanup=onCleanup(@() delete(findall(groot,'Type','figure','Tag','wallRadialFrame')));
t=timer('ExecutionMode','fixedSpacing','Period',.2,'StartDelay',.2,'TimerFcn',@exercise);
timerCleanup=onCleanup(@() disposeTimer(t)); start(t);
[m,status]=wall.radialFrame(zeros(40),[1 1],2,[1 3],previous,'Reference toggle regression',[0 1]);
clear timerCleanup;
if ~isempty(callbackError), rethrow(callbackError); end
verifyTrue(testCase,exercised); verifyEmpty(testCase,m); verifyEqual(testCase,status,'not_measured');

    function exercise(varargin)
        ticks=ticks+1;
        f=findall(groot,'Type','figure','Tag','wallRadialFrame');
        if ticks>100
            callbackError=MException('wall:TestTimeout','Reference test timed out.');
            delete(f); stop(t); return;
        end
        if isempty(f), return; end
        f=f(1); ax=findobj(f,'Tag','wallRadialDrawAxes');
        if numel(findall(ax,'Tag','wallRadialContour2'))~=1, return; end
        try
            button=findobj(f,'Tag','wallRadialReferenceToggle');
            preview=findobj(f,'Tag','wallRadialReferencePreview');
            ref=findall(ax,'Tag','wallRadialReference1');
            assert(button.Value==0 && strcmp(ref.Visible,'off'));
            assert(isempty(findall(preview,'Type','image')),'Preview must not exist before being requested.');
            mainImage=findall(ax,'Type','image');
            current=findall(ax,'Tag','wallRadialContour1');
            x=current.XData; y=current.YData;
            ax.XLim=[3 30]; ax.YLim=[4 31];
            callback=button.Callback;
            callback(button,[]);
            assert(button.Value==1 && strcmp(ref.Visible,'on'));
            thumb=findall(preview,'Type','image'); assert(isscalar(thumb) && strcmp(thumb.Visible,'on'));
            callback(button,[]);
            assert(button.Value==0 && strcmp(ref.Visible,'off') && strcmp(thumb.Visible,'off'));
            assert(strcmp(preview.Title.Visible,'off'));
            assert(isequal(mainImage,findall(ax,'Type','image')) && isgraphics(current));
            assert(isequaln(x,current.XData) && isequaln(y,current.YData));
            assert(isequal(ax.XLim,[3 30]) && isequal(ax.YLim,[4 31]));
            assert(strcmp(f.UserData,'drawing'));
            callback(button,[]);
            redraw=findobj(f,'Style','pushbutton','String','Redraw inner (restart frame)');
            redrawCallback=redraw.Callback; redrawCallback(redraw,[]);
            ref=findall(ax,'Tag','wallRadialReference1');
            assert(strcmp(ref.Visible,'on'),'Current-frame redraw should retain the chosen visibility.');
            exercised=true; closeCallback=f.CloseRequestFcn; closeCallback(f,[]);
        catch err
            callbackError=err; delete(f); stop(t);
        end
    end
end

function disposeTimer(t)
if isvalid(t), stop(t); delete(t); end
end
