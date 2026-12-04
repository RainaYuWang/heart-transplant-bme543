function tests = test_time_bias_exports
% MATLAB-only table/MAT integration checks; no interactive desktop needed.
tests=functiontests(localfunctions);
end

function testTimeTableAndOriginalPreserved(testCase)
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s'));
plan=struct('dataset_id','test','months_postop',11,'frame_range',[2 4],'frame_interval_s',nan, ...
    'phase_anchor','unknown','slices',[3 5 7],'source_dimensions',[20 20 10 5], ...
    'source_file','','raw_spacing',[.06 .06 .06],'spacing_mm',[.6 .6 .6]);
result=wall.newRadialResult(plan,2);
theta=(0:31)'*2*pi/32;
for k=[1 3]
    m=wall.radialThickness([10 10]+3*[cos(theta) sin(theta)], ...
        [10 10]+6*[cos(theta) sin(theta)],[.6 .6]);
    m.frame=result.frames(k); m.preview_uint8=zeros(20,'uint8');
    result.measurements{k}=m; result.status{k}='measured';
end
originalPath=fullfile(folder,'test_mid_radial.mat'); save(originalPath,'result');
before=readBytes(originalPath);
result.timing=walltime.timeAxis([0;.04;.09;.13;.20],5,'Synthetic volume timestamps');
output=walltime.uniqueFolder(folder,'wall_time_');
result=walltime.saveTimeResult(result,output);
verifyEqual(testCase,result.table.Time_s,[0;.05;.09],'AbsTol',1e-12);
verifyTrue(testCase,isnan(result.table.MeanThickness_mm(2)));
verifyEqual(testCase,readBytes(originalPath),before);
[loaded,~]=walltime.readResult(fullfile(output,'test_mid_radial_time.mat'));
verifyEqual(testCase,loaded.timing,result.timing);
audit=walltime.endpointSession(result,@sameMeasurement,@(~) []);
auditFolder=walltime.uniqueFolder(folder,'endpoint_bias_');
walltime.saveBias(audit,auditFolder,originalPath);
t=readtable(fullfile(auditFolder,'endpoint_repeatability.csv'));
verifyEqual(testCase,t.Frame,[4;2]); verifyEqual(testCase,t.RepeatedMinusOriginal_mm,[0;0]);
verifyEqual(testCase,readBytes(originalPath),before);
    function [m,status]=sameMeasurement(~,~,frame,varargin)
        m=result.measurements{find(result.frames==frame,1)}; status='measured';
    end
end

function bytes=readBytes(path)
fid=fopen(path,'rb'); cleanup=onCleanup(@() fclose(fid)); bytes=fread(fid,inf,'*uint8');
end
