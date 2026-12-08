function result = saveTimeResult(result,folder)
% Save a separate MAT checkpoint and CSV with physical elapsed time.
timing=walltime.timeAxis(result.timing.volume_time_s,result.source_dimensions(4),result.timing.source);
result.time_s=timing.volume_time_s(result.frames)-timing.volume_time_s(result.frame_range(1));
result.frame_interval_s=nan; % The legacy table must not invent a constant clock.
result.table=wall.radialTable(result);
result.table.Time_s=result.time_s;
result.table.TimingSource=repmat({result.timing.source},numel(result.frames),1);
result.complete=all(~strcmp(result.status,'not_measured'));
result.updated_at=datestr(now,30);
stem=fullfile(folder,sprintf('%s_%s_radial_time',result.dataset_id,result.site));
temporary=[tempname(folder) '.mat']; cleanup=onCleanup(@() removeTemp(temporary));
save(temporary,'result','-v7.3');
[ok,message]=movefile(temporary,[stem '.mat'],'f'); assert(ok,'walltime:Save','%s',message);
try
    writetable(result.table,[stem '.csv']);
catch err
    warning('walltime:CSV','MAT checkpoint saved; CSV export failed: %s',err.message);
end
end

function removeTemp(path)
if isfile(path), delete(path); end
end
