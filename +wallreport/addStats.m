function row = addStats(row,stats)
names=fieldnames(stats);
for k=1:numel(names), row.(names{k})=stats.(names{k}); end
end
