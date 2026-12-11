function writeCSV(path,rows)
% Write a struct array of scalar numeric/logical/text columns using base MATLAB.
assert(~isempty(rows),'wallreport:CSV','No rows to export.');
names=fieldnames(rows); fid=fopen(path,'wt');
assert(fid>=0,'wallreport:CSV','Cannot write %s.',path); cleanup=onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',strjoin(names,','));
for k=1:numel(rows)
    cells=cell(1,numel(names));
    for j=1:numel(names)
        v=rows(k).(names{j});
        if isnumeric(v)||islogical(v)
            assert(isscalar(v),'wallreport:CSV','CSV fields must be scalar.'); cells{j}=sprintf('%.17g',v);
        else
            cells{j}=['"' strrep(char(v),'"','""') '"'];
        end
    end
    fprintf(fid,'%s\n',strjoin(cells,','));
end
end
