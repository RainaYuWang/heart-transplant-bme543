function drawRadialOverlay(ax,m,spacing)
% Display fitted center/circle and eight actual inner-to-outer measurements.
hold(ax,'on');
p=[m.inner_pixel;m.inner_pixel(1,:)]; q=[m.outer_pixel;m.outer_pixel(1,:)];
plot(ax,p(:,1),p(:,2),'c-','LineWidth',1.3);
plot(ax,q(:,1),q(:,2),'-','Color',[1 .55 .1],'LineWidth',1.3);
t=linspace(0,2*pi,161)'; circle=m.center_pixel+m.radius_mm*[cos(t) sin(t)]./spacing;
plot(ax,circle(:,1),circle(:,2),'y:');
plot(ax,m.center_pixel(1),m.center_pixel(2),'y+','LineWidth',2,'MarkerSize',10);
for k=1:8
    p=[m.center_pixel;m.outer_hit_pixel(k,:)];
    plot(ax,p(:,1),p(:,2),':','Color',[.6 .6 .6]);
    p=[m.inner_hit_pixel(k,:);m.outer_hit_pixel(k,:)];
    plot(ax,p(:,1),p(:,2),'g-o','LineWidth',1.5,'MarkerSize',3);
end
end
