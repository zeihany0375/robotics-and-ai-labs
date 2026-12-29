function movieLab(c,id,t,b,label)
% Render actual configurations every 4 simulation steps and the endpoint.
[f,a]=canvas(id+"   /   "+label,"Recorded motion at simulation time    •    5 frames per second    /    End frame includes the last sample");
a.Position=[.02 .1 .46 .69];armScene(a,c,b.q);r=c.homeJointPositions;r(c.fingerIndices)=c.fingerPosition;
ax=axes(f,'Position',[.545 .18 .37 .54]);hold(ax,'on');p=[b.currentPosition';t{:,45:47}];path3(ax,b,p,1,0);
dots=findobj(ax,'Type','scatter');for h=dots',if h.SizeData==72,h.CData=[.25 .32 .4];end,end
target=scatter3(ax,b.waypoints(1,1),b.waypoints(1,2),b.waypoints(1,3),75,[.9 .38 .08],'filled','HandleVisibility','off');
tr=findobj(ax,'DisplayName','Hand path');en=findobj(ax,'DisplayName','End');
clock=annotation(f,'textbox',[.05 .015 .85 .08],'EdgeColor','none','FontSize',13);
v=VideoWriter(char("results/supplementary/"+id+"_"+label+".mp4"),'MPEG-4');v.FrameRate=5;open(v);guard=onCleanup(@()close(v));
for k=unique([0:4:height(t),height(t)])
 if k==0,r(c.armIndices)=b.q;wp=1;else,r(c.armIndices)=t{k,38:44};wp=t.Waypoint(k);end
 show(c.collisionRobot,r,'Parent',a,'FastUpdate',true,'PreservePlot',false,'Frames','off');
 set(tr,'XData',p(1:k+1,1),'YData',p(1:k+1,2),'ZData',p(1:k+1,3));
 set(en,'XData',p(k+1,1),'YData',p(k+1,2),'ZData',p(k+1,3));
 set(target,'XData',b.waypoints(wp,1),'YData',b.waypoints(wp,2),'ZData',b.waypoints(wp,3));
 clock.String=sprintf('t = %.2f s     |     step %d     |     target W%d     |     error %.2f cm',.05*k,k,wp,100*norm(p(k+1,:)-b.waypoints(wp,:)));
 drawnow;writeVideo(v,getframe(f));
end
clear guard;close(f);
end

