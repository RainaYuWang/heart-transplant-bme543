function [values, notes] = raysFromSaved(m, spacing)
% Thirty-two nested physical rays using the SAVED center and polygons.
% No circle refitting, contour smoothing, interpolation, or boundary editing.
spacing=reshape(double(spacing),1,[]);
assert(numel(spacing)==2 && all(isfinite(spacing) & spacing>0), ...
    'wallreport:Spacing','Two positive physical pixel spacings are required.');
assert(all(isfield(m,{'inner_pixel','outer_pixel','center_mm'})), ...
    'wallreport:Geometry','Saved contours and center_mm are required.');
center=reshape(double(m.center_mm),1,[]);
assert(numel(center)==2 && all(isfinite(center)),'wallreport:Center','Invalid saved center.');
if isfield(m,'spacing_mm')
    assert(max(abs(m.spacing_mm(:)-spacing(:)))<1e-8*max(spacing), ...
        'wallreport:Spacing','Measurement and result spacings disagree.');
end
inner=wall.ringPolygon(double(m.inner_pixel).*spacing);
outer=wall.ringPolygon(double(m.outer_pixel).*spacing);
tol=1e-8*max([1;abs(inner(:));abs(outer(:))]);
[inside,on]=inpolygon(center(1),center(2),inner(:,1),inner(:,2));
assert(inside && ~on,'wallreport:Center','The saved center must be inside the inner contour.');
[inside,on]=inpolygon(inner(:,1),inner(:,2),outer(:,1),outer(:,2));
assert(all(inside & ~on),'wallreport:Contours','Contours must be strictly nested.');
for i=1:size(inner,1)
    for j=1:size(outer,1)
        assert(~wall.segmentsMeet(inner(i,:),inner(mod(i,size(inner,1))+1,:), ...
            outer(j,:),outer(mod(j,size(outer,1))+1,:),tol), ...
            'wallreport:Contours','Inner and outer contours touch or cross.');
    end
end
angles=(0:31)'*(360/32); values=nan(32,1); notes=repmat({''},32,1);
for k=1:32
    direction=[cosd(angles(k)) -sind(angles(k))];
    [ri,ni]=hit(inner,center,direction,tol);
    [ro,no]=hit(outer,center,direction,tol);
    if ~isempty(ni), notes{k}=['Inner: ' ni];
    elseif ~isempty(no), notes{k}=['Outer: ' no];
    elseif ro-ri<=tol, notes{k}='Nonpositive radial thickness';
    else, values(k)=ro-ri;
    end
end
end

function [radius,note]=hit(p,center,direction,tol)
radius=nan; note=''; edge=p([2:end 1],:)-p; offset=p-center;
den=direction(1)*edge(:,2)-direction(2)*edge(:,1);
parallel=abs(den)<=tol;
collinear=parallel & abs(offset(:,1)*direction(2)-offset(:,2)*direction(1))<=tol;
if any(collinear & max(sum(offset.*direction,2),sum((offset+edge).*direction,2))>tol)
    note='Ray overlaps a contour edge'; return;
end
t=nan(size(den)); u=t; valid=~parallel;
t(valid)=(offset(valid,1).*edge(valid,2)-offset(valid,2).*edge(valid,1))./den(valid);
u(valid)=(offset(valid,1)*direction(2)-offset(valid,2)*direction(1))./den(valid);
edgeTol=tol./sqrt(sum(edge.^2,2));
hits=sort(t(valid & t>tol & u>=-edgeTol & u<=1+edgeTol));
if ~isempty(hits), hits=hits([true;diff(hits)>tol]); end
if numel(hits)~=1, note=sprintf('%d positive intersections (one required)',numel(hits));
else, radius=hits(1);
end
end
