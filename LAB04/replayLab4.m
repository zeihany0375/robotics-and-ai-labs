function replayLab4(live)
% Replay the actual Task 1 states. Select a frame on the first fall.
if nargin<1,live=true;end
root=fileparts(mfilename('fullpath'));
load(fullfile(root,'results','demo.mat'))
obs=demo.Observation.observations;
x=squeeze(obs.Data);
idx=find(x(2,:)<.65,1);
if isempty(idx),idx=1;end
f=figure('Name','Lab 4 | Task 1 replay','Color','w','Position',[80 80 580 540]);
axis equal;axis([-1.25 1.25 -1.16 1.25]);axis off;hold on
p=linspace(0,2*pi,301);
plot(sin(p),cos(p),'Color',[.8 .85 .88])
plot([0 0],[0 1],'--','Color',[.3 .49 .55])
text(0,1.09,'Upright','HorizontalAlignment','center')
rod=plot([0 0],[0 1],'LineWidth',5,'Color',[.07 .2 .33]);
plot(0,0,'ko','MarkerSize',11,'MarkerFaceColor','w')
bob=plot(0,1,'o','MarkerSize',24,'MarkerFaceColor',[.88 .32 .12],'MarkerEdgeColor','none');
frames=1:numel(obs.Time);
if ~live,frames=1:idx;end
for i=frames
    if ~isgraphics(f),return,end
    set(rod,'XData',[0 x(1,i)],'YData',[0 x(2,i)])
    set(bob,'XData',x(1,i),'YData',x(2,i))
    title(sprintf('t = %.2f s    |    %+.1f deg    |    %+.2f rad/s',obs.Time(i),atan2d(x(1,i),x(2,i)),x(3,i)))
    drawnow
    if i==idx,exportgraphics(f,fullfile(root,'screenshots','Replay.png'),'Resolution',160);end
    if live,pause(.05);end
end
if ~live,close(f);end
end
