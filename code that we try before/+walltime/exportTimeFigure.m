function exportTimeFigure(result,folder)
fig=walltime.plotTimeResult(result);
stem=fullfile(folder,sprintf('%s_%s_radial_time',result.dataset_id,result.site));
try
    savefig(fig,[stem '.fig']); exportgraphics(fig,[stem '.png'],'Resolution',160);
catch err
    warning('walltime:Figure','Measurements remain saved; figure export failed: %s',err.message);
end
end
