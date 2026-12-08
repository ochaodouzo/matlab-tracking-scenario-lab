classdef TestConfigAndIO < matlab.unittest.TestCase
    properties
        Root
    end

    methods (TestClassSetup)
        function setUpPaths(tc)
            tc.Root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(tc.Root,'src')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(tc.Root,'examples')));
        end
    end

    methods (Test)
        function allFourExamplesAreSelfContained(tc)
            cases = {@example_straight,@example_crossing,@example_maneuver,@example_dense_birth};
            names = ["straight","crossing","maneuver","dense_birth"];
            seeds = [7 42 17 73];
            for j = 1:numel(cases)
                s = cases{j}();
                ttscenario.validateSequence(s);
                tc.verifyEqual(s.meta.config.name, names(j));
                tc.verifyEqual(s.meta.seed, seeds(j));
                tc.verifySize(s.time,[1 80]);
            end
        end

        function bundledMatImports(tc)
            s = ttscenario.loadSequence(fullfile(tc.Root,'assets','demo_sequence.mat'));
            tc.verifyEqual(s.meta.schemaVersion,"1.0");
            tc.verifyEqual(s.meta.generatorVersion,"0.1.0");
            tc.verifyEqual(s.meta.seed,42);
            tc.verifyEqual(s.truth{41}(1).x(1:2), s.truth{41}(2).x(1:2));
        end

        function computedSequenceSurvivesMatRoundTrip(tc)
            s = example_maneuver();
            d = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            file = fullfile(d.Folder,'sequence.mat');
            sequence = s;
            save(file,'sequence','-v7');
            tc.verifyEqual(ttscenario.loadSequence(file),s);
        end

        function minimalPublicSchemaCanBeImported(tc)
            s = example_straight();
            s = rmfield(s,'sensor');
            s.meta = rmfield(s.meta,{'config','generatorVersion','seed','randomStreams','measurementDimension'});
            tc.verifyWarningFree(@() ttscenario.validateSequence(s));
        end

        function rejectsUnknownPresetAndBadVersion(tc)
            tc.verifyError(@() trackingScenarioConfig("unknown"),'ttscenario:UnknownScenario');
            cfg = trackingScenarioConfig();
            cfg.configVersion = "0.2.0";
            tc.verifyError(@() ttscenario.generate(cfg,1),'ttscenario:InvalidConfig');
        end

        function rejectsFractionalCountsAndNonfiniteState(tc)
            cfg = trackingScenarioConfig("straight");
            cfg.numSteps = 3.5;
            tc.verifyError(@() ttscenario.generate(cfg,1),'ttscenario:InvalidConfig');
            cfg.numSteps = 3;
            cfg.targets.x0(4) = NaN;
            tc.verifyError(@() ttscenario.generate(cfg,1),'ttscenario:InvalidConfig');
        end

        function rejectsDuplicateIdAndInvertedLifecycle(tc)
            cfg = trackingScenarioConfig();
            cfg.targets(2).id = cfg.targets(1).id;
            tc.verifyError(@() ttscenario.generate(cfg,1),'ttscenario:InvalidConfig');
            cfg.targets(2).id = 5;
            cfg.targets(2).birthStep = 3;
            cfg.targets(2).deathStep = 1;
            tc.verifyError(@() ttscenario.generate(cfg,1),'ttscenario:InvalidConfig');
        end

        function rejectsInvalidProbabilities(tc)
            cfg = trackingScenarioConfig("straight");
            for field = ["Pd","birthProbability","survivalProbability"]
                bad = cfg;
                bad.targets.(field) = 1.1;
                tc.verifyError(@() ttscenario.generate(bad,2),'ttscenario:InvalidConfig');
            end
            cfg.Pd = -0.01;
            tc.verifyError(@() ttscenario.generate(cfg,2),'ttscenario:InvalidConfig');
        end

        function rejectsIllFormedSensorAndCovariance(tc)
            cfg = trackingScenarioConfig("straight");
            bad = cfg;
            bad.H = zeros(4,2);
            tc.verifyError(@() ttscenario.generate(bad,1),'ttscenario:InvalidConfig');
            for R = {[1 0;1 1],[1 2;2 1],[Inf 0;0 1]}
                bad = cfg;
                bad.R = R{1};
                tc.verifyError(@() ttscenario.generate(bad,1),'ttscenario:InvalidConfig');
            end
        end

        function rejectsInvalidRectangleAndRate(tc)
            cfg = trackingScenarioConfig();
            bad = cfg;
            bad.fov = [1 1 0 2];
            tc.verifyError(@() ttscenario.generate(bad,1),'ttscenario:InvalidConfig');
            bad = cfg;
            bad.clutterBounds = [1 2 3 0];
            tc.verifyError(@() ttscenario.generate(bad,1),'ttscenario:InvalidConfig');
            for rate = [-1 realmax]
                cfg.clutterRate = rate;
                tc.verifyError(@() ttscenario.generate(cfg,1),'ttscenario:InvalidConfig');
            end
        end

        function rejectsUnorderedOrNonfiniteCommand(tc)
            cfg = trackingScenarioConfig("maneuver");
            for command = {[3 0 1;2 1 0],[1 NaN 0],[1.5 1 0],zeros(3,2)}
                cfg.targets.accelerationSchedule = command{1};
                tc.verifyError(@() ttscenario.generate(cfg,1),'ttscenario:InvalidConfig');
            end
        end

        function acceptsSeedEndpointsAndRejectsOutside(tc)
            cfg = trackingScenarioConfig();
            cfg.numSteps = 1;
            s = ttscenario.generate(cfg,2^32-1);
            tc.verifyEqual(s.meta.seed,2^32-1);
            for seed = [-1 1.5 NaN Inf 2^32]
                tc.verifyError(@() ttscenario.generate(cfg,seed),'ttscenario:InvalidSeed');
            end
        end

        function rejectsMalformedImportAndMissingMatVariable(tc)
            s = example_straight();
            bad = s;
            bad.meta.schemaVersion = "2.0";
            tc.verifyError(@() ttscenario.validateSequence(bad),'ttscenario:InvalidSequence');
            bad = s;
            bad.measurements{1} = zeros(0,2);
            tc.verifyError(@() ttscenario.validateSequence(bad),'ttscenario:InvalidSequence');
            bad = s;
            bad.time(2) = bad.time(1);
            tc.verifyError(@() ttscenario.validateSequence(bad),'ttscenario:InvalidSequence');
            d = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            file = fullfile(d.Folder,'wrong.mat');
            save(file,'bad');
            tc.verifyError(@() ttscenario.loadSequence(file),'ttscenario:InputFile');
        end

        function rejectsDuplicateAndUnknownDetectionSources(tc)
            cfg = trackingScenarioConfig("straight");
            cfg.Pd = 1;
            cfg.clutterRate = 0;
            s = ttscenario.generate(cfg, 2);
            s.oracle{1} = 99;
            tc.verifyError(@() ttscenario.validateSequence(s),'ttscenario:InvalidSequence');
            s.oracle{1} = [1 1];
            s.measurements{1} = repmat(s.measurements{1},1,2);
            tc.verifyError(@() ttscenario.validateSequence(s),'ttscenario:InvalidSequence');
        end

        function checksSourceAlignmentAfterRandomPermutation(tc)
            cfg = trackingScenarioConfig("crossing");
            cfg.Pd = 1;
            cfg.R = zeros(2);
            cfg.clutterRate = 6;
            s = ttscenario.generate(cfg, 81);
            foundClutterFirst = false;
            for k = 1:cfg.numSteps
                ids = s.oracle{k};
                foundClutterFirst = foundClutterFirst || ids(1)==0;
                for truth = s.truth{k}
                    tc.assertEqual(nnz(ids==truth.id), 1);
                    tc.verifyEqual(s.measurements{k}(:,ids==truth.id), cfg.H*truth.x);
                end
            end
            tc.verifyTrue(foundClutterFirst);
        end
    end
end
