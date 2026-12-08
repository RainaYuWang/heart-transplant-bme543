function comparison = compare_wall_radial(folder)
% COMPARE_WALL_RADIAL Compare locations within studies and studies at each site.
% comparison = compare_wall_radial         Choose the shared results folder
% comparison = compare_wall_radial(folder) Read *_radial.mat in that folder
% Uses saved metadata; filenames may be renamed if they retain _radial.mat.
% Normalization does not align cardiac phase or track anatomical tissue.
comparison=[];
if nargin==0
    folder=uigetdir(pwd,'Select the folder containing the nine radial result MAT files');
    if isequal(folder,0), return; end
end
[results,inventory]=wall.loadRadialResults(folder); disp(inventory);
output=fullfile(folder,['comparisons_' datestr(now,'yyyymmdd_HHMMSS')]);
suffix=0; candidate=output;
while isfolder(candidate), suffix=suffix+1; candidate=sprintf('%s_%d',output,suffix); end
output=candidate; mkdir(output);
writetable(inventory,fullfile(output,'inventory.csv'));
summary=cellfun(@(r) r.table,results,'UniformOutput',false);
% Time_s is optional in individual exports; comparison uses selected-cycle %.
for k=1:numel(summary)
    if ismember('Time_s',summary{k}.Properties.VariableNames), summary{k}.Time_s=[]; end
end
writetable(vertcat(summary{:}),fullfile(output,'all_frame_measurements.csv'));
ids=unique(inventory.Dataset,'stable'); times=zeros(numel(ids),1);
for k=1:numel(ids), times(k)=inventory.MonthsPostop(find(strcmp(inventory.Dataset,ids{k}),1)); end
[~,order]=sort(times); ids=ids(order);
sites={'apical','mid','basal'}; figures=gobjects(0);
for k=1:numel(ids)
    chosen=cell(0,1); labels=cell(0,1);
    for j=1:3
        index=find(strcmp(inventory.Dataset,ids{k}) & strcmp(inventory.Site,sites{j}));
        if isempty(index)
            fprintf('Missing: %s / %s. No curve is fabricated.\n',ids{k},sites{j}); continue;
        end
        chosen{end+1,1}=results{index}; labels{end+1,1}=sites{j};
    end
    figures(end+1,1)=makePlot(chosen,labels,[ids{k} ' | three locations'],fullfile(output,[ids{k} '_locations']));
end
for j=1:3
    chosen=cell(0,1); labels=cell(0,1);
    for k=1:numel(ids)
        index=find(strcmp(inventory.Dataset,ids{k}) & strcmp(inventory.Site,sites{j}));
        if isempty(index), continue; end
        chosen{end+1,1}=results{index}; labels{end+1,1}=sprintf('%s (%g months)',ids{k},results{index}.months_postop);
    end
    if isempty(chosen), continue; end
    figures(end+1,1)=makePlot(chosen,labels,[sites{j} ' | postoperative studies'],fullfile(output,[sites{j} '_studies']));
end
comparison=struct('inventory',inventory,'figures',figures,'output_folder',output);
fprintf('Saved comparison figures and tables to %s\n',output);
end

function fig=makePlot(results,labels,name,stem)
fig=figure('Name',name,'NumberTitle','off','Position',[120 120 1100 650]);
ax=axes(fig,'Position',[.09 .18 .86 .67]); hold(ax,'on'); colors=lines(numel(results));
handles=gobjects(0);
for k=1:numel(results)
    r=results{k};
    if diff(r.frame_range)==0
        fprintf('Omitting single-frame cycle curve: %s / %s.\n',r.dataset_id,r.site); continue;
    end
    handles(end+1,1)=plot(ax,r.table.SelectedCycle_percent,r.table.MeanThickness_mm,'-o', ...
        'Color',colors(k,:),'LineWidth',1.5,'MarkerSize',3,'DisplayName',labels{k});
end
xlim(ax,[0 100]); xlabel(ax,'Selected cycle (%)'); ylabel(ax,'Mean of 8 radial thicknesses (mm)'); grid(ax,'on');
if ~isempty(handles), legend(ax,handles,'Location','best','Interpreter','none'); end
anchors=cellfun(@(r) lower(strtrim(r.phase_anchor)),results,'UniformOutput',false);
if ~isempty(anchors) && numel(unique(anchors))==1 && ~strcmp(anchors{1},'unknown')
    note=['Cycle start: ' results{1}.phase_anchor ' (user supplied; not automatically verified)'];
else
    note='Phase alignment unverified: selected ranges may start at different cardiac phases';
end
title(ax,{name,note},'Interpreter','none');
if results{1}.is_demo, title(ax,{['SYNTHETIC DEMO | ' name],note},'Interpreter','none'); end
uicontrol(fig,'Style','text','Units','normalized','Position',[.08 .02 .85 .09], ...
    'String',{'Missing frames remain gaps. Percent normalization does not align anatomy or cardiac phase.'; ...
    'Source spacing assumes cm (unverified). 10 mm = 1 cm. Compare corresponding anatomical levels.'});
savefig(fig,[stem '.fig']); exportgraphics(fig,[stem '.png'],'Resolution',180);
end
