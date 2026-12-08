function folder = uniqueFolder(parent,prefix)
% A separate output directory for every experiment; never replace old results.
base=fullfile(parent,[prefix datestr(now,'yyyymmdd_HHMMSS')]);
folder=base; suffix=0;
while isfolder(folder) || isfile(folder)
    suffix=suffix+1; folder=sprintf('%s_%d',base,suffix);
end
[ok,message]=mkdir(folder); assert(ok,'walltime:Save','Cannot create output directory: %s',message);
end
