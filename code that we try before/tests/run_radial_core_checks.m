function run_radial_core_checks
% Portable numerical/state checks: MATLAB or GNU Octave, no GUI or tables.
% MATLAB: addpath('tests'); run_radial_core_checks
t=(0:127)'*2*pi/128; u=[cos(t) sin(t)];
inner=[50 60]+20*u; outer=[50 60]+28*u;
m=wall.radialThickness(inner,outer,[1 1]);
assert(max(abs(m.center_mm-[50 60]))<1e-5);
assert(max(abs(m.thickness_mm-8))<1e-5);
assert(abs(m.mean_mm-8)<1e-5);
fprintf('PASS: known circular thickness, fitted center and eight rays\n');
m=wall.radialThickness(inner./[.5 2],outer./[.5 2],[.5 2]);
assert(max(abs(m.thickness_mm-8))<1e-5);
assert(max(abs(m.inner_hit_pixel(3,:)-[100 20]))<1e-5);
fprintf('PASS: anisotropic spacing and physical 90-degree ray\n');
m=wall.radialThickness(10*u,20*u+[3 0],[1 1]);
angles=(0:45:315)'; expected=3*cosd(angles)+sqrt(400-9*sind(angles).^2)-10;
assert(max(abs(m.thickness_mm-expected))<.02);
fprintf('PASS: intersections use actual contours, not the fitted circle radius\n');
p=[-2 -2;2 -2;2 2;-2 2]; q=p*2;
a=wall.radialThickness(p,q,[1 1]);
b=wall.radialThickness(flipud(circshift(p,2)),flipud(q),[1 1]);
c=wall.radialThickness([-2 -2;-1.99 -2;-1.98 -2;2 -2;2 2;-2 2],q,[1 1]);
assert(max(abs(a.thickness_mm-repmat([2;2*sqrt(2)],4,1)))<1e-5);
assert(max(abs(a.thickness_mm-b.thickness_mm))<1e-5);
assert(max(abs(a.center_mm-c.center_mm))<1e-5);
fprintf('PASS: vertex hits, contour order and uneven vertex density\n');
expectError(@() wall.radialThickness([2 2;8 8;2 8;8 2],[0 0;10 0;10 10;0 10],[1 1]),'wall:Ring');
expectError(@() wall.radialThickness([0 2;4 2;4 4;0 4],[0 0;10 0;10 10;0 10],[1 1]),'wall:NestedRings');
expectError(@() wall.radialThickness([2 6]+.5*u,[0 0;10 0;10 10;7 10;7 4;4 4;4 10;0 10],[1 1]),'wall:RayHits');
fprintf('PASS: crossing/touching contours and multiple ray intersections rejected\n');
for frame=1:20
    s=wall.radialInput([],'start',[],[1 1]); s=draw(s,p);
    assert(s.stage==2 && ~s.finished && ~isempty(s.fit));
    s=draw(s,q);
    assert(s.finished && strcmp(s.status,'measured') && numel(s.measurement.thickness_mm)==8);
    after=wall.radialInput(s,'stop',[],[1 1]); assert(strcmp(after.status,'measured'));
end
fprintf('PASS: 20 consecutive frame states finish automatically after the outer contour\n');
s=draw(wall.radialInput([],'start',[],[1 1]),p); s=draw(s,p);
assert(s.stage==0 && ~s.finished && ~isempty(s.message));
s=wall.radialInput(s,'redraw_outer',[],[1 1]); s=draw(s,q);
assert(s.finished && strcmp(s.status,'measured'));
s=wall.radialInput([],'start',[],[1 1]); s=wall.radialInput(s,'skip',[],[1 1]);
assert(s.finished && strcmp(s.status,'skipped') && isempty(s.measurement));
s=wall.radialInput([],'start',[],[1 1]); s=wall.radialInput(s,'stop',[],[1 1]);
assert(s.finished && strcmp(s.status,'not_measured') && isempty(s.measurement));
assert(isequal(wall.cyclePhase([11;12;13],[11 15]),[0;25;50]));
assert(isnan(wall.cyclePhase(5,[5 5])));
fprintf('PASS: redraw, skip, stop, partial-cycle normalization and single-frame handling\n');
fprintf('All 7 core check groups passed. GUI and MAT/CSV round-trip need MATLAB tests.\n');
end

function s=draw(s,p)
for k=1:size(p,1), s=wall.radialInput(s,'point',p(k,:),[1 1]); end
s=wall.radialInput(s,'finish',p(end,:),[1 1]);
end

function expectError(f,id)
caught=false;
try, f(); catch err, caught=strcmp(err.identifier,id); end
assert(caught,['Expected ' id]);
end
