function [f,ax]=canvas(head,sub)
f=figure('Color','w','Visible','off','Position',[50 50 1100 680],'Name',char(head),'DefaultAxesFontName','Arial','DefaultAxesFontSize',13);
annotation(f,'textbox',[.047 .885 .92 .09],'String',head,'Interpreter','none','EdgeColor','none','FontSize',21,'FontWeight','bold','Color',[.07 .17 .29]);
annotation(f,'textbox',[.05 .825 .93 .07],'String',sub,'Interpreter','none','EdgeColor','none','FontSize',12,'Color',[.2 .36 .44]);
ax=axes(f,'Position',[.108 .13 .835 .66]);hold(ax,'on');grid(ax,'on');ax.GridAlpha=.13;ax.Box='off';
colororder(ax,[.02 .4 .56;.85 .30 .12;.10 .57 .33;.48 .25 .72;.76 .51 .02;.65 .13 .36;.15 .18 .22]);
end
