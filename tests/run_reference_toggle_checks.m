function run_reference_toggle_checks
% Mid-contour toggles must preserve geometry and automatic frame completion.
spacing=[.5 .8]; inner=[10 10;20 10;20 20;10 20]; outer=[5 5;25 5;25 25;5 25];
s=wall.radialInput([],'start',[],spacing);
assert(~s.referenceVisible && ~s.referenceEverShown);
for k=1:2, s=wall.radialInput(s,'point',inner(k,:),spacing); end
before=s;
s=toggleTwice(s,spacing);
assert(isequal(s.points{1},inner(1:2,:)) && s.stage==1 && isempty(s.fit));
assert(s.referenceEverShown && ~s.referenceVisible);
for k=3:4, s=wall.radialInput(s,'point',inner(k,:),spacing); end
s=wall.radialInput(s,'finish',[],spacing); assert(s.stage==2);
s=wall.radialInput(s,'point',outer(1,:),spacing);
s=wall.radialInput(s,'point',outer(2,:),spacing);
s=toggleTwice(s,spacing);
% Undo after toggling must still remove the most recent drawn point.
s=wall.radialInput(s,'undo',[],spacing); assert(isequal(s.points{2},outer(1,:)));
for k=2:4, s=wall.radialInput(s,'point',outer(k,:),spacing); end
s=wall.radialInput(s,'finish',[],spacing);
baseline=wall.radialThickness(inner,outer,spacing);
assert(s.finished && strcmp(s.status,'measured'));
assert(max(abs(s.measurement.thickness_mm-baseline.thickness_mm))<1e-10);
after=wall.radialInput(s,'toggle_reference',[],spacing);
assert(isequal(after,s),'A late toggle must not modify a completed frame.');
fresh=wall.radialInput([],'start',[],spacing);
assert(~fresh.referenceVisible && ~fresh.referenceEverShown,'Each new frame must start hidden.');
% Reference visibility does not reset when explicitly redrawing this frame.
shown=wall.radialInput(before,'toggle_reference',[],spacing);
shown=wall.radialInput(shown,'redraw_inner',[],spacing);
assert(shown.referenceVisible && isempty(shown.points{1}));
% Toggling also leaves an invalid-geometry error available for correction.
bad=wall.radialInput(fresh,'finish',[],spacing); assert(bad.stage==0);
toggleTwice(bad,spacing);
fprintf('PASS: reference toggles preserve partial inner/outer contours, fits, undo, errors and final measurements; each frame starts hidden.\n');
end

function s=toggleTwice(s,spacing)
original=rmfield(s,{'referenceVisible','referenceEverShown'});
initial=s.referenceVisible;
for k=1:2
    s=wall.radialInput(s,'toggle_reference',[],spacing);
    assert(isequal(rmfield(s,{'referenceVisible','referenceEverShown'}),original));
end
assert(s.referenceVisible==initial && s.referenceEverShown);
end
