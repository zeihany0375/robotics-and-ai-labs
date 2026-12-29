function labTable(head,sub,data,stem,folder)
[f,a]=canvas(head,sub);a.Position=[.05 .058 .90 .76];axis(a,[0 1 0 1]);axis(a,'off');n=size(data,1);
for j=1:n
 y=1-j/n;col=[.935 .96 .974];ink=[.04 .15 .23];
 if mod(j,2)==0,col=[1 1 1];end
 if j==1,col=[.035 .25 .34];ink=[1 1 1];end
 rectangle(a,'Position',[0 y 1 1/n],'FaceColor',col,'EdgeColor','none');
 for i=1:size(data,2)
  x=[.018 .385 .69];text(a,x(i),y+.5/n,data(j,i),'Color',ink,'Interpreter','none','FontSize',12,'FontWeight','bold');
 end
end
publishFig(f,stem,folder)
end
