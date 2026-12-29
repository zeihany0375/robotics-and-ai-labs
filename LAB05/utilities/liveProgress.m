function fig=liveProgress(fig,id,n,E,ret,len,wp,sec,updates)
if isempty(fig)||~isgraphics(fig)
 fig=figure('Visible','off','Position',[50 50 990 600],'Color','w','Name',char(id+" training"));
end
clf(fig); ax=axes(fig,'Position',[.1 .18 .84 .59]);hold(ax,'on');
plot(ax,E.EndStep,E.Return,'o-','Color',[.65 .72 .8]);plot(ax,E.EndStep,movmean(E.Return,[9 0]),'o-','Color',[0 .41 .48],'LineWidth',2);
xlim(ax,[0 20000]);grid(ax,'on');xlabel(ax,'Environment steps');ylabel(ax,'Episode return');ax.FontSize=12;
if isempty(E),text(ax,.5,.5,'First episode in progress','Units','normalized','HorizontalAlignment','center');else,legend(ax,'Completed episode','Trailing mean (10)','Location','best');end
annotation(fig,'textbox',[.06 .85 .9 .12],'String',sprintf('%s    |    %d / 20,000 steps     |     %d updates',id,n,updates),'EdgeColor','none','FontWeight','bold','FontSize',19);
annotation(fig,'textbox',[.06 .77 .94 .1],'String',sprintf('%d complete   |   %d successes   |   %d safety stops   |   %d timeouts   |   %.1f s elapsed',height(E),sum(E.Success),sum(E.Safety),sum(E.Timeout),sec),'EdgeColor','none','FontSize',12);
annotation(fig,'textbox',[.08 .01 .9 .07],'String',sprintf('Latest episode    /    %d steps      return %.3f      %d waypoints',len,ret,wp),'EdgeColor','none','FontSize',12);
drawnow;
if ismember(n,[100 5000 10000 15000 20000])
 stem="Monitor_"+id+"_"+compose('%05d',n);
 try
  frame=getframe(fig);imwrite(frame.cdata,"results/screenshots/"+stem+".png");
 catch er,disp(er.message);end
 savefig(fig,"results/matlab_figures/"+stem+".fig");exportgraphics(fig,"results/task4/"+stem+".png",Resolution=300);
end
end
