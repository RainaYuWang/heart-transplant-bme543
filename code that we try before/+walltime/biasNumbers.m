function numbers = biasNumbers(audit)
% Signed differences are descriptive, not a statistical test of bias.
old=nan(2,1); repeated=nan(2,1);
for k=1:2
    old(k)=audit.original_measurements{k}.mean_mm;
    if strcmp(audit.status{k},'measured')
        repeated(k)=audit.repeated_measurements{k}.mean_mm;
    end
end
numbers=struct('original_mm',old,'repeated_mm',repeated,'difference_mm',repeated-old, ...
    'difference_percent',100*(repeated-old)./old, ...
    'original_last_minus_first_mm',old(1)-old(2), ...
    'repeated_last_minus_first_mm',repeated(1)-repeated(2), ...
    'original_gap_percent_of_first',100*(old(1)-old(2))/old(2), ...
    'repeated_gap_percent_of_first',100*(repeated(1)-repeated(2))/repeated(2));
numbers.change_in_gap_mm=numbers.repeated_last_minus_first_mm-numbers.original_last_minus_first_mm;
end
