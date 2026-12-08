function tests = test_radial_workflow
tests=functiontests(localfunctions);
end

function testCircleKnownThicknessAndCenter(testCase)
[inner,outer]=circles([50 60],20,28);
m=wall.radialThickness(inner,outer,[1 1]);
verifyEqual(testCase,m.center_mm,[50 60],'AbsTol',1e-5);
verifyEqual(testCase,m.thickness_mm,8*ones(8,1),'AbsTol',1e-5);
verifyEqual(testCase,m.mean_mm,8,'AbsTol',1e-5);
end

function testPhysicalAnglesWithUnequalSpacing(testCase)
[inner,outer]=circles([50 60],20,28);
m=wall.radialThickness(inner./[.5 2],outer./[.5 2],[.5 2]);
verifyEqual(testCase,m.center_pixel,[100 30],'AbsTol',1e-5);
verifyEqual(testCase,m.thickness_mm,8*ones(8,1),'AbsTol',1e-5);
verifyEqual(testCase,m.inner_hit_pixel(3,:),[100 20],'AbsTol',1e-5);
end

function testRayDistanceNotCircleRadiusDifference(testCase)
[inner,outer]=circles([0 0],10,20); outer=outer+[3 0];
m=wall.radialThickness(inner,outer,[1 1]);
angle=(0:45:315)'; expected=3*cosd(angle)+sqrt(20^2-9*sind(angle).^2)-10;
verifyEqual(testCase,m.thickness_mm,expected,'AbsTol',.02);
verifyGreaterThan(testCase,max(m.thickness_mm)-min(m.thickness_mm),5.9);
end

function testSquaresVerticesDirectionsAndDrawingOrder(testCase)
inner=[-2 -2;2 -2;2 2;-2 2]; outer=inner*2;
a=wall.radialThickness(inner,outer,[1 1]);
b=wall.radialThickness(flipud(circshift(inner,2)),flipud(outer),[1 1]);
expected=repmat([2;2*sqrt(2)],4,1);
verifyEqual(testCase,a.thickness_mm,expected,'AbsTol',1e-5);
verifyEqual(testCase,b.thickness_mm,a.thickness_mm,'AbsTol',1e-5);
inner=[-2 -2;-1.99 -2;-1.98 -2;-1.97 -2;2 -2;2 2;-2 2];
c=wall.radialThickness(inner,outer,[1 1]);
verifyEqual(testCase,c.center_mm,a.center_mm,'AbsTol',1e-5);
end

function testInvalidContoursAndMultipleIntersections(testCase)
outer=[0 0;10 0;10 10;0 10];
verifyError(testCase,@() wall.radialThickness([2 2;8 8;2 8;8 2],outer,[1 1]),'wall:Ring');
verifyError(testCase,@() wall.radialThickness([0 2;4 2;4 4;0 4],outer,[1 1]),'wall:NestedRings');
[inner,~]=circles([2 6],.5,1);
outer=[0 0;10 0;10 10;7 10;7 4;4 4;4 10;0 10];
verifyError(testCase,@() wall.radialThickness(inner,outer,[1 1]),'wall:RayHits');
end

function testOuterCompletionAutomaticallyFinishesEachFrame(testCase)
inner=[40 40;60 40;60 60;40 60]; outer=[30 30;70 30;70 70;30 70];
for frame=1:3
    s=wall.radialInput([],'start',[],[1 1]);
    s=draw(s,inner);
    verifyEqual(testCase,s.stage,2); verifyFalse(testCase,s.finished);
    verifyFalse(testCase,isempty(s.fit));
    s=draw(s,outer);
    verifyTrue(testCase,s.finished); verifyEqual(testCase,s.status,'measured');
    verifySize(testCase,s.measurement.thickness_mm,[8 1]);
    stopped=wall.radialInput(s,'stop',[],[1 1]);
    verifyEqual(testCase,stopped.status,'measured'); % Late callbacks cannot erase a committed frame.
end
end

function testInvalidOuterCanBeRedrawnWithoutAdvancing(testCase)
inner=[40 40;60 40;60 60;40 60]; outer=[30 30;70 30;70 70;30 70];
s=draw(wall.radialInput([],'start',[],[1 1]),inner);
s=draw(s,inner);
verifyEqual(testCase,s.stage,0); verifyFalse(testCase,s.finished); verifyNotEmpty(testCase,s.message);
s=wall.radialInput(s,'redraw_outer',[],[1 1]);
verifyEqual(testCase,s.stage,2); verifyNotEmpty(testCase,s.points{1});
s=draw(s,outer); verifyTrue(testCase,s.finished);
s=wall.radialInput([],'start',[],[1 1]); s=wall.radialInput(s,'point',[1 1],[1 1]);
s=wall.radialInput(s,'undo',[],[1 1]); verifyEmpty(testCase,s.points{1});
s=wall.radialInput(s,'skip',[],[1 1]); verifyEqual(testCase,s.status,'skipped'); verifyEmpty(testCase,s.measurement);
end

function testRequestedRangeNormalizationPreservesPartialCycle(testCase)
verifyEqual(testCase,wall.cyclePhase([11;12;13],[11 15]),[0;25;50]);
verifyTrue(testCase,isnan(wall.cyclePhase(5,[5 5])));
end

function testCheckpointRoundTripAndDuplicateDetection(testCase)
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s'));
plan=examplePlan(); r=wall.newRadialResult(plan,2);
[inner,outer]=circles([50 50],20,28); m=wall.radialThickness(inner,outer,[1 1]);
m.frame=11; m.preview_uint8=zeros(100,'uint8');
r.measurements{1}=m; r.status{1}='measured'; r.status{2}='skipped';
r=wall.saveRadialResult(r,folder);
[loaded,inventory]=wall.loadRadialResults(folder);
verifyEqual(testCase,inventory.MeasuredFrames,1); verifyFalse(testCase,r.complete);
verifyEqual(testCase,loaded{1}.measurements{1}.thickness_mm,m.thickness_mm);
verifyEqual(testCase,loaded{1}.table.SelectedCycle_percent,[0;50;100]);
verifyTrue(testCase,all(isnan(loaded{1}.table.MeanThickness_mm(2:3))));
verifyEqual(testCase,loaded{1}.table.MeanThickness_cm(1),m.mean_mm/10);
copyfile(fullfile(folder,'11mo_mid_radial.mat'),fullfile(folder,'duplicate_radial.mat'));
verifyError(testCase,@() wall.loadRadialResults(folder),'wall:Duplicate');
end

function testNineResultsRecognizedByMetadata(testCase)
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s'));
months=[11 15 21];
for k=1:3
    plan=examplePlan(); plan.months_postop=months(k); plan.dataset_id=sprintf('%dmo',months(k));
    for j=1:3
        r=wall.newRadialResult(plan,j); wall.saveRadialResult(r,folder);
    end
end
[results,inventory]=wall.loadRadialResults(folder);
verifyEqual(testCase,numel(results),9); verifyEqual(testCase,height(inventory),9);
verifyEqual(testCase,numel(unique(inventory.Dataset)),3);
verifyEqual(testCase,numel(unique(inventory.Site)),3);
end

function s=draw(s,p)
for k=1:size(p,1), s=wall.radialInput(s,'point',p(k,:),[1 1]); end
s=wall.radialInput(s,'finish',p(end,:),[1 1]);
end

function [inner,outer]=circles(center,r1,r2)
t=(0:127)'*2*pi/128; u=[cos(t) sin(t)]; inner=center+r1*u; outer=center+r2*u;
end

function plan=examplePlan()
plan=struct('dataset_id','11mo','months_postop',11,'slices',[3 5 7], ...
    'frame_range',[11 13],'frame_interval_s',nan,'phase_anchor','ED', ...
    'source_dimensions',[100 100 10 20],'source_file','synthetic', ...
    'raw_spacing',[.1 .1 .1],'spacing_mm',[1 1 1]);
end
