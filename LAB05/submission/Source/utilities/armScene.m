function armScene(a,c,q)
r=c.homeJointPositions;r(c.armIndices)=q;r(c.fingerIndices)=c.fingerPosition;
show(c.collisionRobot,r,'Parent',a,'Frames','off','PreservePlot',false,'FastUpdate',true);
view(a,130,18);axis(a,'equal');axis(a,'off');hold(a,'on');
xlim(a,[-.28 .58]);ylim(a,[-.38 .38]);zlim(a,[-.03 .85]);
set(findall(a,'Type','patch'),'FaceLighting','gouraud','AmbientStrength',.42,'DiffuseStrength',.72,'SpecularStrength',.15);
camlight(a,'headlight');camlight(a,60,35);
end

