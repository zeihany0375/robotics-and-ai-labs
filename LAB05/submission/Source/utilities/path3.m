function path3(ax,b,pos,active,done)
w=b.waypoints;
plot3(ax,w(:,1),w(:,2),w(:,3),':','Color',[.6 .66 .7],'HandleVisibility','off')
for k=1:4
 color=[.24 .31 .45];if k==active,color=[.9 .38 .08];elseif k<=done,color=[.1 .57 .2];end
 scatter3(ax,w(k,1),w(k,2),w(k,3),72,color,'filled','HandleVisibility','off');
 text(ax,w(k,1),w(k,2),w(k,3),"   W"+k,'FontSize',12,'Color',color,'FontWeight','bold')
end
plot3(ax,pos(:,1),pos(:,2),pos(:,3),'-','LineWidth',1.6,'Color',[.03 .46 .52],'DisplayName','Hand path');
scatter3(ax,pos(1,1),pos(1,2),pos(1,3),90,[.08 .22 .4],'s','filled','DisplayName','Start');
if size(pos,1)>1,scatter3(ax,pos(end,1),pos(end,2),pos(end,3),95,[.8 .15 .3],'d','filled','DisplayName','End');end
grid(ax,'on');view(ax,36,23);xlabel(ax,'X (m)');ylabel(ax,'Y (m)');zlabel(ax,'Z (m)');axis(ax,'equal')
v=[pos;w];bounds=[min(v)-.035;max(v)+.035];xlim(ax,bounds(:,1));ylim(ax,bounds(:,2));zlim(ax,bounds(:,3))
legend(ax,'Location','southoutside','Orientation','horizontal','Box','off')
end
