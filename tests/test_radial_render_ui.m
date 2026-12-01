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

function disposeTimer(t)
if isvalid(t), stop(t); delete(t); end
end
