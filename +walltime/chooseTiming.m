function timing = chooseTiming(source,count)
% Ask for the physical volume clock; no guessed clock or frame-index fallback.
timing=[]; info=struct(); metadataPath=source;
if isempty(source) || ~isfile(source)
    choice=questdlg('Inspect a source DICOM for timing, or enter known volume timing?', ...
        'Volume timing source','Select DICOM','Enter timing','Cancel','Select DICOM');
    if strcmp(choice,'Select DICOM')
        [name,folder]=uigetfile({'*.dcm','DICOM files';'*.*','All files'},'Select the matching source DICOM');
        if isequal(name,0), return; end
        metadataPath=fullfile(folder,name);
    elseif ~strcmp(choice,'Enter timing'), return;
    end
end
readNote='No DICOM metadata was read.';
if ~isempty(metadataPath) && isfile(metadataPath)
    [previousWarning,previousWarningId]=lastwarn;
    warningCleanup=onCleanup(@() lastwarn(previousWarning,previousWarningId));
    try
        lastwarn('');
        info=dicominfo(metadataPath);
        [metadataWarning,metadataWarningId]=lastwarn;
        if isempty(metadataWarning)
            readNote=['Metadata read without warnings from: ' metadataPath];
        else
            info=struct();
            readNote=sprintf(['dicominfo reported a warning (%s). Its metadata will not be used as a timing source. ' ...
                'Run diagnose_dicom_timing to inspect the raw header.'],metadataWarningId);
        end
    catch err
        readNote=['DICOM metadata could not be read: ' err.message];
    end
    clear warningCleanup;
end
[candidates,notes]=walltime.timingCandidates(info,count);
notes=[{readNote};notes(:)];
fprintf('\nVolume timing inspection:\n'); fprintf('  %s\n',notes{:});
labels=[{candidates.label} {'Enter a known constant VOLUME interval (ms)', ...
    'Import one timestamp per VOLUME (numeric CSV/TXT, seconds)'}];
[selection,ok]=listdlg('ListString',labels,'SelectionMode','single', ...
    'PromptString',{'Select a timing source. Cancel if timing is unknown.', ...
    'Timing must describe 3-D volumes, not slices or playback speed.'}, ...
    'ListSize',[650 180],'Name','Physical time axis');
if ~ok, return; end
if selection<=numel(candidates)
    candidate=candidates(selection);
    choice=questdlg(sprintf(['%s\n\nNumberOfFrames matches %d volumes, but this alone does not prove the mapping.\n' ...
        'Can you confirm this timing describes consecutive 3-D volumes in the loaded order?'],candidate.label,count), ...
        'Confirm volume timing','Yes, confirmed','Not sure','Not sure');
    if ~strcmp(choice,'Yes, confirmed'), return; end
    values=candidate.time_s; provenance=[candidate.label ' | ' metadataPath];
else
    if selection==numel(candidates)+1
        answer=inputdlg({'Known interval between 3-D volumes (ms)', ...
            'Timing source (scanner export, acquisition protocol, etc.)'},'Known volume interval',1,{'',''});
        if isempty(answer), return; end
        dt=str2double(answer{1});
        assert(isfinite(dt) && dt>0,'walltime:Time','The volume interval must be positive.');
        values=(0:count-1)'*dt/1000; provenance=strtrim(answer{2});
    else
        [name,folder]=uigetfile({'*.csv;*.txt','Numeric timestamp files'}, ...
            sprintf('Select %d timestamps in seconds: one column, no header',count));
        if isequal(name,0), return; end
        path=fullfile(folder,name); values=readmatrix(path);
        assert(iscolumn(values) && numel(values)==count,'walltime:Time', ...
            'Timestamp file must have exactly %d rows and one numeric column, with no header.',count);
        answer=inputdlg({'Confirm the source of these 3-D volume timestamps'}, ...
            'Timestamp provenance',1,{''});
        if isempty(answer), return; end
        provenance=strtrim(answer{1});
        assert(~isempty(provenance),'walltime:Time','Record the source of the timestamps.');
        provenance=[provenance ' | timestamps: ' path];
    end
end
timing=walltime.timeAxis(values,count,provenance);
timing.metadata_notes=notes;
end
