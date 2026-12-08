function z = samplePoissonClutter(rate, bounds, stream)
% Count arrivals of a unit-rate Poisson process through time rate. Drawing
% short batches avoids exp(-rate) underflow and caps temporary storage.
remaining = rate;
count = 0;
while remaining > 0
    batch = min(4096, ceil(remaining) + 1);
    arrivals = cumsum(-log1p(-rand(stream,1,batch)));
    inside = sum(arrivals <= remaining);
    count = count + inside;
    if inside < batch
        break
    end
    remaining = remaining - arrivals(end);
end
origin = bounds([1 3]).';
width = bounds([2 4]).' - origin;
z = origin + width .* rand(stream,2,count);
end
