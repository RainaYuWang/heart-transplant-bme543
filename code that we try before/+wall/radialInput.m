function state = radialInput(state,action,point,spacing)
% Explicit drawing state machine, shared by the GUI and regression tests.
% Only finishing a VALID outer contour yields a measured frame automatically.
if isempty(state)
    state=struct('points',{{zeros(0,2),zeros(0,2)}},'stage',1,'fit',[], ...
        'finished',false,'status','not_measured','measurement',[],'message','', ...
        'referenceVisible',false,'referenceEverShown',false);
end
if state.finished, return; end
switch action
    case 'start'
        return;
    case 'toggle_reference'
        % Display-only action: keep vertices, fitted center, stage and errors.
        state.referenceVisible=~state.referenceVisible;
        state.referenceEverShown=state.referenceEverShown || state.referenceVisible;
        return;
    case {'point','finish'}
        if state.stage==0, return; end
        if ~isempty(point)
            validateattributes(point,{'numeric'},{'real','finite','size',[1 2]});
            p=state.points{state.stage};
            if isempty(p) || norm(p(end,:)-point)>1e-6, state.points{state.stage}(end+1,:)=point; end
        end
        if strcmp(action,'point'), return; end
        try
            if state.stage==1
                state.fit=wall.radialCircle(state.points{1},spacing);
                state.points{1}=state.fit.inner_pixel; state.stage=2;
            else
                state.measurement=wall.radialThickness(state.points{1},state.points{2},spacing);
                state.status='measured'; state.finished=true;
            end
            state.message='';
        catch err
            state.stage=0; state.message=err.message;
        end
    case 'undo'
        if state.stage>0 && ~isempty(state.points{state.stage}), state.points{state.stage}(end,:)=[]; end
    case {'redraw_inner','redraw_outer'}
        if strcmp(action,'redraw_inner') || isempty(state.fit)
            state.points={zeros(0,2),zeros(0,2)}; state.fit=[]; state.stage=1;
        else
            state.points{2}=zeros(0,2); state.stage=2;
        end
        state.message='';
    case {'skip','stop'}
        state.measurement=[]; state.finished=true;
        if strcmp(action,'skip'), state.status='skipped'; else, state.status='not_measured'; end
    otherwise
        error('wall:Input','Unknown radial drawing action.');
end
end
