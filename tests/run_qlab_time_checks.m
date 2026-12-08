function run_qlab_time_checks
% Portable checks; synthetic CSV fixtures only.
c={'ID','Machine','Frame Rate','History'; ...
 'p001','Philips',99,'normal'; 'p002','Philips',[],'normal'; ...
 'p045','Philips',21,'cardiac transplant (15 mo post op)'; ...
 '', '',29,'11 mo post-op'; '', '',34,'21 mo post-op'};
r=walltime.qlabRates(c);
assert(isequal([r.postop.months],[15 11 21]));
assert(isequal([r.postop.fps],[21 29 34]) && isnan(r.normal_fps));
bad=c; bad{5,3}=0; rejects(@() walltime.qlabRates(bad),'walltime:Workbook');
bad=c; bad{6,4}='11 mo post-op'; rejects(@() walltime.qlabRates(bad),'walltime:Workbook');
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s'));
input=fullfile(folder,'input'); mkdir(input);
fixture(fullfile(input,'11_mid_radial.csv'),'11mo2_',11,'mid',2,[10 nan 12 13]);
fixture(fullfile(input,'11_basal_radial.csv'),'11mo_',11,'basal',1,[8 9 10 11]);
fixture(fullfile(input,'15_mid_radial.csv'),'15mo_',15,'mid',1,[9 10 11]);
fixture(fullfile(input,'21_mid_radial.csv'),'21mo_',21,'mid',1,[11 12 13]);
fixture(fullfile(input,'normal_radial.csv'),'NHP002',0,'mid',1,[8 9 10]);
r=compare_wall_results_time(input,c,fullfile(folder,'output'),false);
assert(numel(r.records)==5 && numel(r.included_indices)==4 && numel(r.figures)==6);
for k=1:numel(r.figures), close(r.figures{k}); end
mid=r.records{find(cellfun(@(x) x.months==11 && strcmp(x.site,'mid'),r.records))};
assert(max(abs(mid.time_s-[0;1;2;3]/29))<1e-12);
assert(max(abs(mid.acquisition_time_s-[1;2;3;4]/29))<1e-12);
assert(isequaln(mid.values,[10;nan;12;13]));
normal=r.records{find(cellfun(@(x) x.is_reference,r.records))};
assert(~normal.included && all(isnan(normal.time_s)));
assert(isfile(fullfile(r.output_folder,'mid_11_15_21_months_time.png')));
assert(isfile(fullfile(r.output_folder,'thickness_over_time.csv')));
copyfile(fullfile(input,'11_mid_radial.csv'),fullfile(input,'duplicate_radial.csv'));
rejects(@() compare_wall_results_time(input,c,[],false),'walltime:Duplicate');
fprintf('PASS: history-based rates, missing normal rate, invalid/duplicate rates, gaps, frame offsets, unchanged thickness, outputs and duplicate results.\n');
end
function rejects(f,identifier)
caught=false; try, f(); catch e, caught=strcmp(e.identifier,identifier); end
assert(caught,['Expected ' identifier]);
end
function fixture(path,dataset,month,site,start,values)
fid=fopen(path,'wt'); cleanup=onCleanup(@() fclose(fid));
fprintf(fid,['Frame,SelectedCycle_percent,Dataset,MonthsPostop,Site,Slice,MeanThickness_mm,' ...
 'MeanThickness_cm,Status,Ray000_mm,Ray045_mm,Ray090_mm,Ray135_mm,Ray180_mm,Ray225_mm,' ...
 'Ray270_mm,Ray315_mm,PhaseAnchor,SourceUnitAssumption,Synthetic\n']);
for k=1:numel(values)
 status='measured'; if isnan(values(k)), status='not_measured'; end
 fprintf(fid,'%d,%.15g,%s,%d,%s,50,%.15g,%.15g,%s',start+k-1,100*(k-1)/(numel(values)-1),dataset,month,site,values(k),values(k)/10,status);
 fprintf(fid,',%.15g',repmat(values(k),1,8));
 fprintf(fid,',unverified,cm assumed; not DICOM verified,0\n');
end
end
