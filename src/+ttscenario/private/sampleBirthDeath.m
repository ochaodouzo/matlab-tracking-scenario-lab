function [alive, newborn] = sampleBirthDeath(targets, previous, k, stream)
% A candidate gets a single birth opportunity. A live target must survive
% each transition up to and including the last allowed live scan.
alive = false(size(previous));
newborn = false(size(previous));
for j = 1:numel(targets)
    t = targets(j);
    if k == t.birthStep
        newborn(j) = rand(stream) < t.birthProbability;
        alive(j) = newborn(j);
    elseif previous(j) && (isempty(t.deathStep) || k <= t.deathStep)
        alive(j) = rand(stream) < t.survivalProbability;
    end
end
end
