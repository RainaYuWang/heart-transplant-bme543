function paths = plotPages(records,ys,mode,kind,folder,showFigures)
% Up to six panels per page; same vertical scale within each anatomical site.
paths={}; sites=unique(cellfun(@(r) r.site,records,'UniformOutput',false),'stable');
if showFigures, visibility='on'; else, visibility='off'; end
for si=1:numel(sites)
    indices=find(cellfun(@(r) strcmp(r.site,sites{si}),records));
    allValues=[];
    for k=indices, v=ys{k}; allValues=[allValues;v(isfinite(v))]; end
    if isempty(allValues), limits=[0 1];
    else
        if strcmp(kind,'differences'), allValues=[allValues;0]; end
        lo=min(allValues); hi=max(allValues); pad=max(.1,.12*(hi-lo)); limits=[lo-pad hi+pad];
    end
    if strcmp(mode,'time')
        maxTime=max(cellfun(@(r) r.time_s(end),records(indices)));
    end
    for page=1:ceil(numel(indices)/6)
        chosen=indices((page-1)*6+1:min(page*6,numel(indices)));
        fig=figure('Color','w','Name',kind,'NumberTitle','off','Visible',visibility, ...
            'Position',[80 60 1180 280*ceil(numel(chosen)/2)+100]);
        for j=1:numel(chosen)
            k=chosen(j); r=records{k}; y=ys{k}; [x,xlabelText]=wallreport.xAxis(r,mode);
            ax=subplot(ceil(numel(chosen)/2),min(2,numel(chosen)),j,'Parent',fig); hold(ax,'on');
            if strcmp(kind,'results')
                plot(ax,x,y,'-o','Color',[.12 .44 .70],'LineWidth',1.25,'MarkerSize',3);
                s=wallreport.curveStats(r.frames,y);
                if s.NValid>0
                    plot(ax,[x(1) x(end)],[s.Mean_mm s.Mean_mm],'--','Color',[.35 .35 .35]);
                    plot(ax,x(r.frames==s.MinimumFrame),s.Minimum_mm,'v','Color',[.12 .55 .30],'MarkerFaceColor',[.12 .55 .30]);
                    plot(ax,x(r.frames==s.MaximumFrame),s.Maximum_mm,'^','Color',[.75 .20 .15],'MarkerFaceColor',[.75 .20 .15]);
                end
                label=sprintf('%s | %s | %d/%d frames\nMean %.2f | Min %.2f | Max %.2f mm | Variation %.1f%%', ...
                    r.label,r.site,s.NValid,numel(r.frames),s.Mean_mm,s.Minimum_mm,s.Maximum_mm,s.PeakToTrough_percent);
                if j==1 && s.NValid>0, legend(ax,{'Thickness','Frame mean','Minimum','Maximum'},'Location','best','FontSize',8); end
                ylabel(ax,'Mean radial wall thickness (mm)');
            elseif strcmp(kind,'sensitivity')
                colors=[.12 .44 .70;.85 .35 .10;.20 .60 .35]; styles={'-o','--s',':^'};
                for c=1:3, plot(ax,x,y(:,c),styles{c},'Color',colors(c,:),'LineWidth',1.3,'MarkerSize',3); end
                counts=sum(isfinite(y),1);
                label=sprintf('%s | %s\nValid frames: 8 rays %d, 16 rays %d, 32 rays %d / %d', ...
                    r.label,r.site,counts(1),counts(2),counts(3),numel(r.frames));
                if j==1, legend(ax,{'8 rays','16 rays','32 rays'},'Location','best','FontSize',8); end
                ylabel(ax,'Mean radial wall thickness (mm)');
            else
                plot(ax,x,y(:,1),'-o','Color',[.12 .44 .70],'LineWidth',1.2,'MarkerSize',3);
                plot(ax,x,y(:,2),'--s','Color',[.85 .35 .10],'LineWidth',1.2,'MarkerSize',3);
                plot(ax,[x(1) x(end)],[0 0],':','Color',[.4 .4 .4]);
                label=sprintf('%s | %s\nPaired frames: 8 vs 32 = %d; 16 vs 32 = %d', ...
                    r.label,r.site,sum(isfinite(y(:,1))),sum(isfinite(y(:,2))));
                if j==1, legend(ax,{'8 minus 32','16 minus 32','Zero'},'Location','best','FontSize',8); end
                ylabel(ax,'Signed difference (mm)');
            end
            parts=strsplit(label,sprintf('\n'));
            title(ax,parts{1},'Interpreter','none','FontSize',10);
            if exist('subtitle','file') || exist('subtitle','builtin')
                subtitle(ax,parts{2},'Interpreter','none','FontSize',8);
            else
                % Portable rendering fallback; MATLAB R2022a uses subtitle.
                text(ax,.02,.02,parts{2},'Units','normalized','VerticalAlignment','bottom', ...
                    'Interpreter','none','FontSize',8,'BackgroundColor','w');
            end
            xlabel(ax,xlabelText); grid(ax,'on');
            ylim(ax,limits); xlim(ax,[x(1) x(end)]);
            if strcmp(mode,'percent'), xlim(ax,[0 100]);
            elseif strcmp(mode,'time'), xlim(ax,[0 maxTime]); end
            set(ax,'FontSize',9); hold(ax,'off');
        end
        site=regexprep(sites{si},'[^A-Za-z0-9_-]','_');
        stem=fullfile(folder,sprintf('%s_%s_page_%02d',kind,site,page));
        savefig(fig,[stem '.fig']); print(fig,[stem '.png'],'-dpng','-r180');
        set(fig,'PaperPositionMode','auto'); print(fig,[stem '.pdf'],'-dpdf','-bestfit');
        paths{end+1}=stem;
        if ~showFigures, close(fig); end
    end
end
end
