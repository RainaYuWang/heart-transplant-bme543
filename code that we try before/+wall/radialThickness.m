function m = radialThickness(innerPixel,outerPixel,spacing)
% Eight physical radial distances: outer intersection minus inner intersection.
% Fixed angles: 0:45:315 degrees; right=0, up=90 in the displayed image.
fit=wall.radialCircle(innerPixel,spacing); spacing=fit.spacing_mm;
inner=fit.inner_pixel.*spacing; outer=wall.ringPolygon(double(outerPixel).*spacing);
tol=1e-8*max([1;abs(inner(:));abs(outer(:))]);
[inside,on]=inpolygon(inner(:,1),inner(:,2),outer(:,1),outer(:,2));
assert(all(inside & ~on),'wall:NestedRings','The outer contour must strictly enclose the inner contour.');
for i=1:size(inner,1)
    for j=1:size(outer,1)
        assert(~wall.segmentsMeet(inner(i,:),inner(mod(i,size(inner,1))+1,:), ...
            outer(j,:),outer(mod(j,size(outer,1))+1,:),tol), ...
            'wall:NestedRings','The inner and outer contours must not touch or cross.');
    end
end
angles=(0:45:315)'; directions=[cosd(angles) -sind(angles)];
ri=zeros(8,1); ro=zeros(8,1);
for k=1:8
    ri(k)=oneHit(inner,fit.center_mm,directions(k,:),tol);
    ro(k)=oneHit(outer,fit.center_mm,directions(k,:),tol);
end
assert(all(ro-ri>tol),'wall:RadialOrder','Every outer intersection must lie beyond its inner intersection.');
m=fit; m.outer_pixel=outer./spacing; m.angle_deg=angles;
m.inner_radius_mm=ri; m.outer_radius_mm=ro;
m.inner_hit_pixel=(fit.center_mm+ri.*directions)./spacing;
m.outer_hit_pixel=(fit.center_mm+ro.*directions)./spacing;
m.thickness_mm=ro-ri; m.mean_mm=mean(m.thickness_mm);
end

function radius=oneHit(p,center,direction,tol)
a=p; edge=p([2:end 1],:)-a; offset=a-center;
den=direction(1)*edge(:,2)-direction(2)*edge(:,1);
parallel=abs(den)<=tol;
collinear=parallel & abs(offset(:,1)*direction(2)-offset(:,2)*direction(1))<=tol;
if any(collinear & max(sum(offset.*direction,2),sum((offset+edge).*direction,2))>tol)
    error('wall:RayHits','A ray overlaps a contour edge. Adjust that contour slightly.');
end
t=nan(size(den)); u=t; valid=~parallel;
t(valid)=(offset(valid,1).*edge(valid,2)-offset(valid,2).*edge(valid,1))./den(valid);
u(valid)=(offset(valid,1)*direction(2)-offset(valid,2)*direction(1))./den(valid);
edgeTol=tol./sqrt(sum(edge.^2,2));
hits=sort(t(valid & t>tol & u>=-edgeTol & u<=1+edgeTol));
% A ray through a polygon vertex intersects two edges at the same location.
if ~isempty(hits), hits=hits([true;diff(hits)>tol]); end
assert(numel(hits)==1,'wall:RayHits', ...
    'A ray has missing or multiple boundary intersections. Redraw the contours or choose a clearer slice; all eight rays are required.');
radius=hits(1);
end
