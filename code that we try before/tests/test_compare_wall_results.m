function test_compare_wall_results
% Portable integration check with synthetic CSVs; no uploaded patient data.
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s'));
input=fullfile(folder,'input'); nested=fullfile(input,'RESULT'); mkdir(nested);
fixture(fullfile(nested,'11mo__mid_radial.csv'),11,'mid',5,[10 11 nan 13 14]);
fixture(fullfile(nested,'11mo__basal_radial.csv'),11,'basal',5,[8 9 10 11 12]);
fixture(fullfile(nested,'15mo__mid_radial.csv'),15,'mid',4,[9 10 11 12]);
fixture(fullfile(nested,'21mo__mid_radial.csv'),21,'mid',4,[11 12 13 14]);
fixture(fullfile(nested,'11mo__apical_radial.csv'),11,'apical',5,[7 nan nan nan nan]);
r=compare_wall_results(input,fullfile(folder,'output'),false);
assert(numel(r.records)==5 && numel(r.included_indices)==4 && numel(r.figures)==2);
for k=1:numel(r.figures), close(r.figures{k}); end
index=find(cellfun(@(x) x.months==11 && strcmp(x.site,'mid'),r.records));
mid=r.records{index};
assert(isnan(mid.values(3)) && ~mid.measured(3));
assert(isequal(mid.phase,[0;25;50;75;100]));
index=find(cellfun(@(x) strcmp(x.site,'apical'),r.records));
assert(~r.records{index}.included && nnz(r.records{index}.measured)==1);
assert(isfile(fullfile(r.output_folder,'mid_11_15_21_months.png')));
assert(isfile(fullfile(r.output_folder,'11_months_mid_vs_basal.png')));
assert(isfile(fullfile(r.output_folder,'comparison_summary.csv')));
% A repeat tracing may use a new dataset label for the same postoperative study.
% Keep the labels visible and flag unverified identity instead of aborting.
path=fullfile(nested,'11mo__mid_radial.csv'); contents=fileread(path);
contents=strrep(contents,'11mo_,','11mo2_,');
fid=fopen(path,'wt'); fprintf(fid,'%s',contents); fclose(fid);
r=compare_wall_results(nested,[],false);
assert(numel(r.figures)==2 && numel(r.included_indices)==4);
assert(~isempty(strfind(r.regional_identity_note,'11mo2_')));
assert(~isempty(strfind(fileread(fullfile(r.output_folder,'READ_ME.txt')),'Study-label check:')));
for k=1:numel(r.figures), close(r.figures{k}); end
% Re-running on the same folder must ignore its generated output directory.
r=compare_wall_results(nested,[],false);
assert(numel(r.records)==5);
for k=1:numel(r.figures), close(r.figures{k}); end
copyfile(fullfile(nested,'11mo__mid_radial.csv'),fullfile(nested,'duplicate_radial.csv'));
caught=false;
try
    compare_wall_results(input,fullfile(folder,'duplicates'),false);
catch err
    caught=strcmp(err.identifier,'wallCompare:Duplicate');
end
assert(caught,'Duplicate study/site files must be rejected.');
delete(fullfile(nested,'duplicate_radial.csv'));
% A saved mean inconsistent with its rays must not be silently plotted.
path=fullfile(nested,'21mo__mid_radial.csv'); contents=fileread(path);
contents=strrep(contents,',11,1.1,measured,11,',',99,9.9,measured,11,');
fid=fopen(path,'wt'); fprintf(fid,'%s',contents); fclose(fid);
caught=false;
try
    compare_wall_results(input,fullfile(folder,'bad_means'),false);
catch err
    caught=strcmp(err.identifier,'wallCompare:Mean');
end
assert(caught,'Incorrect saved means must be rejected.');
fprintf('PASS: folder comparison, renamed study labels, repeated runs, gaps, exclusions, outputs, duplicates and mean validation.\n');
end

function fixture(path,month,site,n,values)
fid=fopen(path,'wt'); cleanup=onCleanup(@() fclose(fid));
fprintf(fid,['Frame,SelectedCycle_percent,Dataset,MonthsPostop,Site,Slice,MeanThickness_mm,' ...
    'MeanThickness_cm,Status,Ray000_mm,Ray045_mm,Ray090_mm,Ray135_mm,Ray180_mm,Ray225_mm,' ...
    'Ray270_mm,Ray315_mm,PhaseAnchor,SourceUnitAssumption,Synthetic\n']);
for k=1:n
    status='measured'; if isnan(values(k)), status='not_measured'; end
    fprintf(fid,'%d,%.15g,%dmo_,%d,%s,50,%.15g,%.15g,%s',k,100*(k-1)/(n-1),month,month,site,values(k),values(k)/10,status);
    fprintf(fid,',%.15g',repmat(values(k),1,8));
    fprintf(fid,',ED,cm assumed; not DICOM verified,0\n');
end
end
