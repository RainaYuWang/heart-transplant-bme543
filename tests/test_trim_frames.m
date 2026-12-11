function tests = test_trim_frames
% MATLAB integration test: native table, MAT/CSV/FIG export, no tracing UI.
tests=functiontests(localfunctions);
end

function testSubsetPreservesMeasurementsAndSource(testCase)
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s'));
visibility=get(groot,'defaultFigureVisible');
set(groot,'defaultFigureVisible','off');
figCleanup=onCleanup(@() restoreFigures(visibility));
plan=struct('dataset_id','trim_test','months_postop',0,'frame_range',[1 5], ...
    'frame_interval_s',.04,'phase_anchor','ED','slices',[3 5 7], ...
    'source_dimensions',[20 20 10 5],'source_file','not_required.dcm', ...
    'raw_spacing',[.06 .06 .06],'spacing_mm',[.6 .6 .6]);
result=wall.newRadialResult(plan,2);
theta=(0:31)'*2*pi/32;
for k=[1 2 4 5]
    m=wall.radialThickness([10 10]+3*[cos(theta) sin(theta)], ...
        [10 10]+(6+k/10)*[cos(theta) sin(theta)],[.6 .6]);
    m.frame=k; m.preview_uint8=repmat(uint8(k),20,20);
    result.measurements{k}=m; result.status{k}='measured';
end
result.status{3}='skipped';
result.table=wall.radialTable(result); result.time_s=(0:4)'*.04;
source=fullfile(folder,'trim_test_mid_radial.mat'); save(source,'result','-v7.3');
before=readBytes(source);
[trimmed,output]=wall_trim_frames(source,[2 4],folder);
verifyEqual(testCase,trimmed.frames,(2:4)');
verifyEqual(testCase,trimmed.measurements,result.measurements(2:4));
verifyEqual(testCase,trimmed.status,result.status(2:4));
verifyEqual(testCase,trimmed.source_dimensions,result.source_dimensions);
verifyEqual(testCase,trimmed.table.SelectedCycle_percent,[0;50;100]);
verifyEqual(testCase,trimmed.time_s,[0;.04;.08],'AbsTol',1e-12);
verifyEqual(testCase,trimmed.table.Time_s,trimmed.time_s,'AbsTol',1e-12);
verifyEqual(testCase,trimmed.phase_anchor,'unknown');
verifyTrue(testCase,isnan(trimmed.table.MeanThickness_mm(2)));
verifyEqual(testCase,readBytes(source),before);
stem=fullfile(output,'trim_test_mid_radial');
loaded=load([stem '.mat']); verifyEqual(testCase,loaded.result,trimmed);
for extension={'.csv','.fig','.png'}
    verifyTrue(testCase,isfile([stem extension{1}]));
end
verifyError(testCase,@() wall_trim_frames(source,[0 4],folder),'wall:TrimRange');
verifyError(testCase,@() wall_trim_frames(source,[4 2],folder),'wall:TrimRange');
end

function bytes=readBytes(path)
fid=fopen(path,'rb'); cleanup=onCleanup(@() fclose(fid)); bytes=fread(fid,inf,'*uint8');
end

function restoreFigures(visibility)
close(findall(groot,'Type','figure','Name','Trimmed wall thickness'));
set(groot,'defaultFigureVisible',visibility);
end
