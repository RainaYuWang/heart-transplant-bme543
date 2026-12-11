function tests = test_ray_report_exports
% MATLAB regression: first and subsequent rows in all six export schemas.
% Run: addpath('tests'); runtests('test_ray_report_exports')
tests=functiontests(localfunctions);
end

function testTwoStudiesAndAllExportSchemas(testCase)
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s'));
files=cell(1,2); originals=cell(1,2);
theta=(0:31)'*2*pi/32; u=[cos(theta) sin(theta)];
for study=1:2
    result=struct('schema_id','wall_radial_v1','dataset_id',sprintf('np%03d',66+study), ...
        'months_postop',66+study,'site','mid','frames',(1:3)','frame_range',[1 3], ...
        'measurements',{{[];[];[]}},'status',{{'measured';'skipped';'measured'}}, ...
        'plane_spacing_mm',[1 1],'calibration_status','cm_assumed_by_user_not_DICOM_verified', ...
        'is_demo',false,'frame_interval_s',nan);
    for frame=[1 3]
        m=wall.radialThickness([30 30]+10*u,[30 30]+(14+study+frame/10)*u,[1 1]);
        m.frame=frame; result.measurements{frame}=m;
    end
    files{study}=fullfile(folder,sprintf('np%03d_mid_radial.mat',66+study));
    save(files{study},'result','-v7'); originals{study}=readBytes(files{study});
end
ray=compare_wall_ray_counts(files,folder,false,'percent');
panel=plot_wall_results_panels(files,folder,false,'percent');
verifyNumElements(testCase,ray.method_summary,6);
verifyNumElements(testCase,ray.paired_differences,6);
verifyNumElements(testCase,panel.summary,2);
verifyEqual(testCase,[ray.method_summary.NValid],repmat(2,1,6));
verifyEqual(testCase,[ray.paired_differences.NPaired],repmat(2,1,6));
verifyEqual(testCase,[panel.summary.NValid],[2 2]);
rayTables={'summary_by_ray_count.csv',6;'paired_differences.csv',6; ...
    'frame_means.csv',6;'all_32_ray_distances.csv',192};
for k=1:size(rayTables,1)
    t=readtable(fullfile(ray.output_folder,rayTables{k,1}));
    verifyEqual(testCase,height(t),rayTables{k,2});
end
panelTables={'summary_metrics.csv',2;'plotted_frame_values.csv',6};
for k=1:size(panelTables,1)
    t=readtable(fullfile(panel.output_folder,panelTables{k,1}));
    verifyEqual(testCase,height(t),panelTables{k,2});
end
t=readtable(fullfile(ray.output_folder,'frame_means.csv'));
verifyTrue(testCase,all(isnan(t.Mean32_mm(t.Frame==2))));
for k=1:2, verifyEqual(testCase,readBytes(files{k}),originals{k}); end
verifyTrue(testCase,isfile([panel.figure_paths{1} '.fig']));
end

function bytes=readBytes(path)
fid=fopen(path,'rb'); assert(fid>=0); cleanup=onCleanup(@() fclose(fid)); bytes=fread(fid,inf,'*uint8');
end
