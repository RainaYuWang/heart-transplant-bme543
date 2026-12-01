function hit = segmentsMeet(a,b,c,d,tol)
% Inclusive finite segment intersection, including collinear contact.
r=b-a; s=d-c; cross=@(u,v) u(1)*v(2)-u(2)*v(1);
den=cross(r,s);
if abs(den)<=tol*(norm(r)+norm(s))
    hit=false;
    if abs(cross(c-a,r))>tol*norm(r), return; end
    u=[dot(c-a,r) dot(d-a,r)]/dot(r,r);
    hit=max(0,min(u))<=min(1,max(u))+tol/norm(r);
else
    t=cross(c-a,s)/den; u=cross(c-a,r)/den;
    hit=t>=-tol/norm(r) && t<=1+tol/norm(r) && u>=-tol/norm(s) && u<=1+tol/norm(s);
end
end
