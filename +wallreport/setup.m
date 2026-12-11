function [records, folder, axisMode] = setup(inputSource,outputParent,matOnly,showFigures,axisMode,prefix)
records={}; folder=''; interactive=isempty(inputSource);
if interactive
    if matOnly, prompt='Select folder containing FINAL *_radial.mat files (subfolders searched)';
    else, prompt='Select folder containing FINAL radial MAT or CSV files (subfolders searched)'; end
    inputSource=uigetdir(pwd,prompt);
    if isequal(inputSource,0), return; end
end
records=wallreport.loadRecords(inputSource,matOnly,interactive);
if isempty(records), return; end
if isempty(axisMode)
    axisMode='percent';
    if interactive
        [choice,ok]=listdlg('PromptString','Choose the horizontal axis', ...
            'ListString',{'Selected interval (%)','Original frame','Elapsed time (s; requires saved timing in EVERY file)'}, ...
            'SelectionMode','single','ListSize',[520 130],'InitialValue',1);
        if ~ok, records={}; return; end
        options={'percent','frame','time'}; axisMode=options{choice};
    end
end
assert(ismember(axisMode,{'percent','frame','time'}),'wallreport:Axis','Use percent, frame, or time.');
for k=1:numel(records), wallreport.xAxis(records{k},axisMode); end
if isempty(outputParent)
    outputParent=uigetdir(pwd,'Choose where to save the NEW output folder');
    if isequal(outputParent,0), records={}; return; end
end
assert(isfolder(outputParent),'wallreport:Output','The output parent folder does not exist.');
folder=walltime.uniqueFolder(outputParent,prefix);
assert(isscalar(showFigures),'wallreport:Options','showFigures must be scalar.');
end
