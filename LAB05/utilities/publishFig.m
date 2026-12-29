function publishFig(f,stem,folder)
drawnow;
savefig(f,"results/matlab_figures/"+stem+".fig");
p="results/"+folder+"/"+stem;
exportgraphics(f,p+".png",Resolution=300,BackgroundColor='white');
if ~contains(stem,"Robot") && ~contains(stem,"Configuration")
 exportgraphics(f,p+".pdf",ContentType="vector",BackgroundColor="white");
end
try
 frame=getframe(f);imwrite(frame.cdata,"results/screenshots/"+stem+".png");
catch err,disp(err.message);end
close(f)
end
