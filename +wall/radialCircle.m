function fit = radialCircle(innerPixel,spacing)
% Geometric least-squares circle fit to 240 uniform physical arc samples.
% Fits a center only for radial measurement; does not replace the boundary.
validateattributes(spacing,{'numeric'},{'real','finite','positive','numel',2});
spacing=reshape(spacing,1,2);
p=wall.ringPolygon(double(innerPixel).*spacing);
closed=[p;p(1,:)]; arc=[0;cumsum(sqrt(sum(diff(closed).^2,2)))];
sampleArc=((0:239)'+.5)*arc(end)/240;
samples=interp1(arc,closed,sampleArc);
origin=mean(samples,1); scale=sqrt(mean(sum((samples-origin).^2,2)));
x=(samples-origin)/scale;
A=[2*x ones(size(x,1),1)];
assert(rank(A)==3,'wall:Circle','The inner contour is too degenerate for a circle fit.');
seed=A\sum(x.^2,2);
options=optimset('Display','off','MaxIter',1000,'MaxFunEvals',3000,'TolX',1e-10,'TolFun',1e-12);
[center,~,exitflag]=fminsearch(@(c) radialVariance(x,c),seed(1:2)',options);
assert(exitflag>0 && all(isfinite(center)),'wall:Circle','Circle fitting did not converge. Redraw the inner contour.');
center=origin+scale*center;
dist=sqrt(sum((samples-center).^2,2)); radius=mean(dist);
[inside,on]=inpolygon(center(1),center(2),p(:,1),p(:,2));
assert(inside && ~on,'wall:Circle','The fitted center lies outside the cavity. Redraw the inner contour or use a different slice.');
fit=struct('center_mm',center,'center_pixel',center./spacing,'radius_mm',radius, ...
    'fit_rms_mm',sqrt(mean((dist-radius).^2)),'fit_sample_count',240, ...
    'inner_pixel',p./spacing,'spacing_mm',spacing);
end

function value=radialVariance(x,c)
d=sqrt(sum((x-c).^2,2)); value=mean((d-mean(d)).^2);
end
