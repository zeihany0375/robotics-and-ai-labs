function robotPlot(c,b,t,stem,head,folder)
if isempty(t),q=b.q;pos=b.currentPosition';active=1;done=0;else
 q=t{end,38:44}';pos=[b.currentPosition';t{:,45:47}];active=t.Waypoint(end);done=t.Completed(end);end
[f,a]=canvas(head,"Panda hand    /    "+done+" of 4 held     •     Active target "+active+"     •     Full arm and enlarged Cartesian path");
a.Position=[.015 .08 .465 .72];armScene(a,c,q);
plot3(a,pos(:,1),pos(:,2),pos(:,3),'-','Color',[.85 .3 .1],'LineWidth',2);
scatter3(a,pos(end,1),pos(end,2),pos(end,3),65,[0 .55 .56],'filled');
scatter3(a,b.waypoints(:,1),b.waypoints(:,2),b.waypoints(:,3),36,[.85 .3 .1],'filled');
ax=axes(f,'Position',[.54 .17 .385 .57]);hold(ax,'on');path3(ax,b,pos,active,done);
publishFig(f,stem,folder)
end

