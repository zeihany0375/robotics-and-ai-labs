function analyseLab(root)
out=fullfile(root,'results');
load(fullfile(out,'runs.mat'))
load(fullfile(out,'demo.mat'))
Steps=zeros(5,1); Return=Steps;
for k=1:5
    ep=episodes{k};
    x=squeeze(ep.Observation.observations.Data);
    t=ep.Observation.observations.Time(:);
    u=ep.Action.torque.Data(:);
    r=ep.Reward.Data(:);
    assert(isequal(size(x),[3 N+1]) && numel(u)==N && numel(r)==N)
    assert(max(abs(t-(0:N)'*Ts))<1e-8 && all(ismember(u,[-2 0 2])))
    assert(max(abs(x(1,:).^2+x(2,:).^2-1))<1e-9)
    ang=atan2d(x(1,:),x(2,:));
    assert(abs(ang(1)-angles(k))<1e-8 && abs(x(3,1))<1e-10)
    expected=2*x(2,:)-.05*x(3,:).^2+.5*(x(2,:)>cosd(5))./(1+x(3,:).^2);
    assert(max(abs(r-expected(2:end)'))<1e-7)
    Steps(k)=numel(u); Return(k)=sum(r);
    data=[t x' ang' [u;NaN] [NaN;r]];
    writetable(array2table(data,'VariableNames',{'Time_s','Sin','Cos','Omega_rad_s','Angle_deg','Torque_Nm','Reward'}),fullfile(out,sprintf('episode%d.csv',k)))
    logs(:,:,k)=data;
end
assert(isequal(demo.Action.torque.Data,episodes{1}.Action.torque.Data))
verifyPlant(root,logs);
summary=table((1:5)',angles,Steps,Return,'VariableNames',{'Episode','Start_deg','Steps','Return'});
disp(summary);writetable(summary,fullfile(out,'summary.csv'))
names={'Reward','Sine of angle','Cosine of angle','Angular velocity','Wrapped angle from atan2','Applied torque'};
units={'Reward (points)','sin(\theta) (1)','cos(\theta) (1)','\omega (rad/s)','\theta (deg)','Torque (N m)'};
cols=[7 2 3 4 5 6];
colors=[0 .31 .61;.86 .32 .06;0 .53 .43;.56 .26 .69;.72 .1 .27];
for j=1:6
    f=figure('Visible','off','Color','w','Position',[30 30 1260 430]);
    if j==6, set(f,'Position',[30 30 1260 610]); tiledlayout(2,1); ax=nexttile; else, ax=axes(f); end; hold(ax,'on')
    for k=1:5
        y=logs(:,cols(j),k);
        if j==6
            % Separate coincident levels visually using different stroke widths.
            stairs(ax,t,[y(1:end-1);y(end-1)],'Color',colors(k,:),'LineWidth',3.6-.58*k);
            ylim([-2.4 2.4]);yticks([-2 0 2])
        else
            plot(ax,t,y,'Color',colors(k,:),'LineWidth',1.25)
        end
    end
    grid on;xlim([0 N*Ts]);xlabel('Time (s)');ylabel(units{j})
    set(ax,'FontSize',13,'Box','off');title(names{j})
    legend(compose('E%d  (%+.2f deg)',(1:5)',angles),'Location','southoutside','NumColumns',5)
    if j==6
        ax=nexttile;hold on
        for k=1:5
            y=logs(:,6,k);
            stairs(t,[y(1:end-1);y(end-1)],'Color',colors(k,:),'LineWidth',5-.85*k)
        end
        xlim([0 1]);ylim([-2.5 2.5]);yticks([-2 0 2]);grid on
        title('First second at the same torque levels');xlabel('Time (s)');ylabel(units{j});set(ax,'FontSize',13)
    end
    file=fullfile(root,'figures',sprintf('%02d',j));
    exportgraphics(f,[file '.png'],'Resolution',155);savefig(f,[file '.fig']);close(f)
end
end

