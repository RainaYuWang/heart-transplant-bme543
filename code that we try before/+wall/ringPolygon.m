function p = ringPolygon(p)
% Validate and canonicalize a simple closed polygon; never repair its shape.
validateattributes(p,{'numeric'},{'real','finite','2d','size',[nan 2]});
tol=1e-9*max([1;abs(p(:))]);
assert(size(p,1)>=3,'wall:Ring','Draw at least three distinct vertices.');
p=p([true;sqrt(sum(diff(p).^2,2))>tol],:);
if size(p,1)>1 && norm(p(end,:)-p(1,:))<=tol, p(end,:)=[]; end
assert(size(p,1)>=3 && polyarea(p(:,1),p(:,2))>tol^2, ...
    'wall:Ring','The contour must enclose a nonzero area.');
n=size(p,1);
for i=1:n
    a=p(i,:); b=p(mod(i,n)+1,:); c=p(mod(i+1,n)+1,:);
    r=b-a; s=c-b;
    assert(~(abs(r(1)*s(2)-r(2)*s(1))<=tol*(norm(r)+norm(s)) && dot(r,s)<0), ...
        'wall:Ring','A contour doubles back on itself. Redraw it.');
    for j=i+2:n
        if i==1 && j==n, continue; end
        assert(~wall.segmentsMeet(a,b,p(j,:),p(mod(j,n)+1,:),tol), ...
            'wall:Ring','A contour crosses or touches itself. Redraw it.');
    end
end
q=p([2:end 1],:);
if sum(p(:,1).*q(:,2)-q(:,1).*p(:,2))<0, p=flipud(p); end
[~,order]=sortrows(p,[1 2]); k=order(1); p=p([k:end 1:k-1],:);
end
