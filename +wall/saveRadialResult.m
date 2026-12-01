function result = saveRadialResult(result,folder)
% Checkpoint every measured/skipped frame. MAT is authoritative; CSV is derived.
result.complete=all(~strcmp(result.status,'not_measured'));
result.updated_at=datestr(now,30); result.table=wall.radialTable(result);
stem=sprintf('%s_%s_radial',result.dataset_id,result.site);
matPath=fullfile(folder,[stem '.mat']); csvPath=fullfile(folder,[stem '.csv']);
temporary=[tempname(folder) '.mat'];
cleanup=onCleanup(@() removeTemp(temporary));
save(temporary,'result','-v7.3');
[ok,message]=movefile(temporary,matPath,'f');
assert(ok,'wall:Save','Could not save the MAT checkpoint: %s',message);
temporaryCSV=[tempname(folder) '.csv'];
cleanupCSV=onCleanup(@() removeTemp(temporaryCSV));
try
    writetable(result.table,temporaryCSV);
    [ok,message]=movefile(temporaryCSV,csvPath,'f');
    assert(ok,'wall:Save','%s',message);
catch err
    warning('wall:CSV','MAT checkpoint saved. CSV could not be updated (close Excel if open): %s',err.message);
end
end

function removeTemp(path)
if isfile(path), delete(path); end
end
