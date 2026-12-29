function checkPlots
files=dir('results/matlab_figures/*.fig');ids=["TD3","SAC"];
assert(numel(files)>=28)
for file=files'
 h=openfig(fullfile(file.folder,file.name),'invisible');
 assert(~isempty(findall(h,'Type','axes')))
 if startsWith(file.name,'T4_03')
  for id=ids
   q=load("results/training_history/"+id+".mat");line=findobj(h,'DisplayName',char(id));
   assert(isscalar(line)&&isequal(line.XData(:),q.E.EndStep)&&max(abs(line.YData(:)-movmean(q.E.Return,[9 0])))<1e-8)
  end
 end
 if startsWith(file.name,'T3_03')||startsWith(file.name,'T3_07')
  a=findobj(h,'Type','axes');curves=findobj(a,'Type','line');assert(numel(curves)==7)
  if contains(file.name,'TD3'),id="TD3";else,id="SAC";end
  q=load("results/task3/"+id+".mat");V=q.t{:,24:30};
  for line=curves',assert(any(max(abs(V-line.YData(:)))<1e-9));end
 end
 close(h);fprintf('FIG verified %s\n',file.name)
end
for v=dir('results/supplementary/*.mp4')'
 reader=VideoReader(fullfile(v.folder,v.name));frame=readFrame(reader);assert(std(double(frame(:)))>5);fprintf('Video %s %.2f s\n',v.name,reader.Duration)
end
end
