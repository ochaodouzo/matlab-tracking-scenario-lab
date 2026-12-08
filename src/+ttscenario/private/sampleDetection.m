function seen = sampleDetection(states, pd, fov, stream)
% The closed field of view is evaluated in true position coordinates.
inside = states(1,:) >= fov(1) & states(1,:) <= fov(2) & ...
         states(2,:) >= fov(3) & states(2,:) <= fov(4);
seen = inside & (rand(stream,1,size(states,2)) < pd);
end
