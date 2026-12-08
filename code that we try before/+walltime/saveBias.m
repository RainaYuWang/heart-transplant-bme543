function saveBias(audit,folder,originalPath)
% Checkpoint before the first redraw and immediately after each completed pass.
audit.original_result_file=originalPath; audit.updated_at=datestr(now,30);
audit.numbers=walltime.biasNumbers(audit);
temporary=[tempname(folder) '.mat']; cleanup=onCleanup(@() removeTemp(temporary));
save(temporary,'audit','-v7.3');
[ok,message]=movefile(temporary,fullfile(folder,'endpoint_bias.mat'),'f');
assert(ok,'walltime:Save','%s',message);
n=audit.numbers;
t=table((1:2)',{'Last';'First'},audit.frames(:),n.original_mm,n.repeated_mm, ...
    n.difference_mm,n.difference_percent,audit.status(:), ...
    'VariableNames',{'DrawingOrder','Endpoint','Frame','Original_mm','Repeated_mm', ...
    'RepeatedMinusOriginal_mm','RepeatedMinusOriginal_percent','Status'});
try
    writetable(t,fullfile(folder,'endpoint_repeatability.csv'));
    gap=table(n.original_last_minus_first_mm,n.repeated_last_minus_first_mm,n.change_in_gap_mm, ...
        n.original_gap_percent_of_first,n.repeated_gap_percent_of_first, ...
        'VariableNames',{'OriginalLastMinusFirst_mm','RepeatedLastMinusFirst_mm', ...
        'ChangeInGap_mm','OriginalGap_percentOfFirst','RepeatedGap_percentOfFirst'});
    writetable(gap,fullfile(folder,'endpoint_gap.csv'));
catch err
    warning('walltime:CSV','MAT checkpoint saved; bias CSV export failed: %s',err.message);
end
end

function removeTemp(path)
if isfile(path), delete(path); end
end
