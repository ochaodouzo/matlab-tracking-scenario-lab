classdef TestCalibration < matlab.unittest.TestCase
    methods (TestClassSetup)
        function usePackage(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src')));
        end
    end

    methods (Test)
        function stationaryExperimentMeetsAllDeclaredTolerances(tc)
            report = ttscenario.checkStatistics();
            t = report.checks;
            tc.verifyEqual(height(t), 13);
            tc.verifyEqual(t.N(1), 5000);
            tc.verifyEqual(report.sigmaMultiplier, 5);
            tc.verifyTrue(all(t.Passed), evalc('disp(t(~t.Passed,:))'));
        end

        function birthAndConditionalSurvivalFrequencies(tc)
            cfg = trackingScenarioConfig("straight");
            n = 1400;
            pb = 0.65;
            ps = 0.7;
            cfg.numSteps = 3;
            cfg.clutterRate = 0;
            cfg.Pd = 0;
            cfg.targets.birthProbability = pb;
            cfg.targets.survivalProbability = ps;
            cfg.targets = repmat(cfg.targets,1,n);
            for j = 1:n
                cfg.targets(j).id = j;
            end
            s = ttscenario.generate(cfg, 731);
            live = cellfun(@numel,s.truth);
            tc.verifyLessThanOrEqual(abs(live(1)/n-pb),5*sqrt(pb*(1-pb)/n));
            for k = 2:3
                previous = [s.truth{k-1}.id];
                current = [s.truth{k}.id];
                tc.verifyTrue(all(ismember(current,previous)));
                tc.verifyLessThanOrEqual(abs(live(k)/live(k-1)-ps), ...
                    5*sqrt(ps*(1-ps)/live(k-1)));
            end
        end

        function perIntervalAccelerationHasSpecifiedScale(tc)
            cfg = trackingScenarioConfig("straight");
            cfg.numSteps = 1700;
            cfg.dt = 0.5;
            cfg.accelStd = [0.4;0.9];
            cfg.clutterRate = 0;
            cfg.Pd = 0;
            s = ttscenario.generate(cfg, 881);
            states = [s.truth{:}];
            x = [states.x];
            a = diff(x(3:4,:),1,2)/cfg.dt;
            n = size(a,2);
            tc.verifyLessThanOrEqual(abs(mean(a,2)),5*cfg.accelStd/sqrt(n));
            tc.verifyLessThanOrEqual(abs(var(a,0,2)-cfg.accelStd.^2), ...
                5*cfg.accelStd.^2*sqrt(2/(n-1)));
            displacement = diff(x(1:2,:),1,2)-cfg.dt*x(3:4,1:end-1);
            tc.verifyEqual(displacement, 0.5*cfg.dt^2*a, 'AbsTol', 2e-12);
        end
    end
end
