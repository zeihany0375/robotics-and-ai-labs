function s=envSpecs(c)
s.obs=rlNumericSpec([c.numObservations 1],Name="observation");
s.act=rlNumericSpec([c.numActions 1],LowerLimit=c.actionLowerLimit,UpperLimit=c.actionUpperLimit,Name="action");
end
