function captureLab(root)
m='Lab4Pendulum';
for part=["","/Pendulum dynamics","/Observations"]
    sys=char(m+part);
    print(['-s' sys],fullfile(root,'screenshots',char("Model"+replace(part,"/","_")+".png")),'-dpng','-r180')
end
replayLab4(false)
end
