classdef TestGeneration < matlab.unittest.TestCase
    methods (TestClassSetup)
        function usePackage(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src')));
        end
    end

    methods (Test)
        function sameSeedReplaysAllFields(tc)
            cfg = trackingScenarioConfig("dense_birth");
            a = ttscenario.generate(cfg, 73);
            tc.verifyEqual(ttscenario.generate(a.meta.config,a.meta.seed), a);
            tc.verifyEqual(a.meta.randomStreams.generator, "mrg32k3a");
            tc.verifyEqual(a.meta.randomStreams.normalTransform, "Inversion");
            tc.verifyEqual(a.meta.randomStreams.substreams, struct('lifecycle',1, ...
                'motion',2,'detection',3,'measurement',4,'clutter',5,'permutation',6));
        end

        function differentSeedChangesObservations(tc)
            cfg = trackingScenarioConfig("straight");
            a = ttscenario.generate(cfg, 6);
            b = ttscenario.generate(cfg, 7);
            tc.verifyEqual(a.truth, b.truth);
            tc.verifyNotEqual(a.measurements, b.measurements);
        end

        function globalRandomStateIsPreserved(tc)
            cfg = trackingScenarioConfig("dense_birth");
            before = rng;
            ttscenario.generate(cfg, 19);
            tc.verifyEqual(rng, before);
        end

        function horizonExtensionPreservesThePrefix(tc)
            cfg = trackingScenarioConfig("dense_birth");
            full = ttscenario.generate(cfg, 29);
            cfg.numSteps = 23;
            short = ttscenario.generate(cfg, 29);
            tc.verifyEqual(short.time, full.time(1:23));
            tc.verifyEqual(short.truth, full.truth(1:23));
            tc.verifyEqual(short.measurements, full.measurements(1:23));
            tc.verifyEqual(short.oracle, full.oracle(1:23));
        end

        function analyticConstantVelocityAtFractionalDt(tc)
            cfg = trackingScenarioConfig("straight");
            cfg.dt = 0.25;
            s = ttscenario.generate(cfg, 0);
            actual = [s.truth{:}];
            x0 = cfg.targets.x0;
            expected = [x0(1:2)+x0(3:4)*s.time; repmat(x0(3:4),1,cfg.numSteps)];
            tc.verifyEqual([actual.x], expected, 'AbsTol', 1e-12);
            tc.verifyEqual(s.time, 0:0.25:19.75);
        end

        function anisotropicProcessCovariance(tc)
            m = ttscenario.makeMotionModelCV(2, [2;3]);
            tc.verifyEqual(m.F(1:2,3:4), 2*eye(2));
            tc.verifyEqual(m.G, [2*eye(2); 2*eye(2)]);
            tc.verifyEqual(m.Q, [16 0 16 0;0 36 0 36;16 0 16 0;0 36 0 36]);
        end

        function twoCrossingTruthsKeepDistinctIds(tc)
            s = ttscenario.generate(trackingScenarioConfig("crossing"), 42);
            atCrossing = s.truth{41};
            tc.verifyEqual([atCrossing.id], [1 2]);
            tc.verifyEqual(atCrossing(1).x(1:2), [300;200]);
            tc.verifyEqual(atCrossing(2).x(1:2), [300;200]);
            tc.verifyEqual(atCrossing(1).x(3:4), [6;3]);
            tc.verifyEqual(atCrossing(2).x(3:4), [-6;3]);
        end

        function birthAndDeathScansAreBothInclusive(tc)
            cfg = trackingScenarioConfig("crossing");
            cfg.targets(1).birthStep = 2;
            cfg.targets(1).deathStep = 3;
            cfg.targets(2).birthStep = 3;
            cfg.targets(2).deathStep = 3;
            cfg.numSteps = 4;
            s = ttscenario.generate(cfg, 7);
            tc.verifyEqual(cellfun(@numel,s.truth), [0 1 2 0]);
            tc.verifyEqual(s.truth{2}.x, cfg.targets(1).x0);
            tc.verifyEqual(s.truth{3}(2).x, cfg.targets(2).x0);
        end

        function failedBirthAndSurvivalDoNotRetry(tc)
            cfg = trackingScenarioConfig("crossing");
            cfg.targets(1).birthProbability = 0;
            cfg.targets(2).survivalProbability = 0;
            cfg.numSteps = 5;
            s = ttscenario.generate(cfg, 9);
            tc.verifyEqual([s.truth{1}.id], 2);
            tc.verifyEqual(cellfun(@numel,s.truth), [1 0 0 0 0]);
        end

        function commandTakesEffectOnItsOutgoingInterval(tc)
            cfg = trackingScenarioConfig("straight");
            cfg.numSteps = 5;
            cfg.targets.x0 = [10;10;1;0];
            cfg.targets.accelerationSchedule = [2 2 0; 4 0 0];
            s = ttscenario.generate(cfg, 44);
            truth = [s.truth{:}];
            x = [truth.x];
            tc.verifyEqual(x(1,:), [10 11 13 17 22]);
            tc.verifyEqual(x(3,:), [1 1 3 5 5]);
        end

        function emptyScanUsesProtocolShapes(tc)
            cfg = trackingScenarioConfig("straight");
            cfg.targets = struct([]);
            cfg.clutterRate = 0;
            cfg.numSteps = 1;
            s = ttscenario.generate(cfg, 0);
            tc.verifySize(s.measurements{1}, [2 0]);
            tc.verifySize(s.oracle{1}, [1 0]);
            tc.verifySize(s.truth{1}, [1 0]);
            tc.verifyEqual(fieldnames(s.truth{1}), {'id';'x'});
            tc.verifyEqual(s.time, 0);
            ttscenario.validateSequence(s);
        end

        function detectionOverrideAndCustomH(tc)
            cfg = trackingScenarioConfig("crossing");
            cfg.Pd = 0;
            cfg.targets(2).Pd = 1;
            cfg.H = [0 1 0 0; 1 0 0.5 0];
            cfg.R = zeros(2);
            cfg.clutterRate = 0;
            s = ttscenario.generate(cfg, 123);
            for k = 1:cfg.numSteps
                tc.assertEqual(s.oracle{k}, 2);
                tc.verifyEqual(s.measurements{k}, cfg.H*s.truth{k}(2).x);
            end
        end

        function fovIncludesEdgesAndExcludesOutside(tc)
            cfg = trackingScenarioConfig("straight");
            cfg.fov = [0 2 0 2];
            cfg.targets.x0 = [-1;2;1;0];
            cfg.numSteps = 5;
            cfg.clutterRate = 0;
            cfg.Pd = 1;
            s = ttscenario.generate(cfg, 8);
            tc.verifyEqual(cellfun(@numel,s.oracle), [0 1 1 1 0]);
            tc.verifyEqual(cellfun(@numel,s.truth), ones(1,5));
        end

        function detectionNoiseIsNotClippedAtFov(tc)
            cfg = trackingScenarioConfig("straight");
            cfg.fov = [-0.001 0.001 -0.001 0.001];
            cfg.targets.x0 = zeros(4,1);
            cfg.numSteps = 20;
            cfg.Pd = 1;
            cfg.clutterRate = 0;
            s = ttscenario.generate(cfg, 5);
            z = [s.measurements{:}];
            tc.verifySize(z,[2 20]);
            tc.verifyGreaterThan(max(abs(z(:))), 0.001);
        end

        function rankOneNoiseRespectsItsSupport(tc)
            cfg = trackingScenarioConfig("straight");
            cfg.R = [1 2;2 4];
            cfg.Pd = 1;
            cfg.clutterRate = 0;
            s = ttscenario.generate(cfg, 1);
            truth = [s.truth{:}];
            residual = [s.measurements{:}] - cfg.H*[truth.x];
            tc.verifyEqual(residual(2,:),2*residual(1,:),'AbsTol',5e-13);
            tc.verifyGreaterThan(std(residual(1,:)),0.2);
        end

        function clutterDoesNotPerturbTargetsOrTheirMeasurements(tc)
            cfg = trackingScenarioConfig("dense_birth");
            cfg.clutterRate = 0;
            a = ttscenario.generate(cfg, 73);
            cfg.clutterRate = 27;
            b = ttscenario.generate(cfg, 73);
            tc.verifyEqual(a.truth, b.truth);
            for k = 1:cfg.numSteps
                [idA, iA] = sort(a.oracle{k});
                [idB, iB] = sort(b.oracle{k});
                tc.assertEqual(idA, idB(idB>0));
                tc.verifyEqual(a.measurements{k}(:,iA), b.measurements{k}(:,iB(idB>0)));
            end
        end

        function changingDetectionLeavesClutterAndTruthFixed(tc)
            cfg = trackingScenarioConfig("maneuver");
            cfg.Pd = 0;
            a = ttscenario.generate(cfg, 31);
            cfg.Pd = 1;
            b = ttscenario.generate(cfg, 31);
            tc.verifyEqual(a.truth,b.truth);
            for k = 1:cfg.numSteps
                c = b.measurements{k}(:,b.oracle{k}==0);
                tc.verifyEqual(sortrows(a.measurements{k}.'), sortrows(c.'));
            end
        end

        function rectangularPppHasTheDeclaredSupportAndIntensity(tc)
            cfg = trackingScenarioConfig("straight");
            cfg.targets = cfg.targets([]);
            cfg.clutterBounds = [-8 2 20 60];
            cfg.clutterRate = 8;
            s = ttscenario.generate(cfg, 3);
            z = [s.measurements{:}];
            tc.assertNotEmpty(z);
            tc.verifyTrue(all(z(1,:)>=-8 & z(1,:)<=2 & z(2,:)>=20 & z(2,:)<=60));
            tc.verifyEqual(s.sensor.clutterIntensity,8/400);
            tc.verifyTrue(all([s.oracle{:}]==0));
        end

        function largePoissonRatesAvoidProbabilityUnderflow(tc)
            cfg = trackingScenarioConfig("straight");
            cfg.targets = struct([]);
            cfg.clutterRate = 1100;
            cfg.numSteps = 100;
            s = ttscenario.generate(cfg, 102);
            observed = mean(cellfun(@numel,s.oracle));
            tc.verifyLessThanOrEqual(abs(observed-1100),5*sqrt(1100/100));
        end
    end
end
