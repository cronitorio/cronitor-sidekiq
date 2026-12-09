RSpec.describe Sidekiq::Cronitor::ServerMiddleware do
  it "has a version number" do
    expect(Sidekiq::Cronitor::VERSION).not_to be nil
  end

  it "aliases Sidekiq::Cronitor::ServerMiddleware to Cronitor::Sidekiq::ServerMiddleware" do
    expect(Sidekiq::Cronitor::ServerMiddleware.equal?(Cronitor::Sidekiq::ServerMiddleware)).to be true
  end

  let(:job_payload) do
    {
      "class" => "DummyWorker",
      "queue" => "default",
      "args" => [],
      "jid" => "1a3d0acfaf74d3657dece500",
      "created_at" => 1725992760.565256,
      "enqueued_at" => 1725992760.565299
    }.merge(job_options)
  end

  let(:job_options) { {} }

  describe "#cronitor" do
    it 'should return a Cronitor Monitor' do
      expect(subject.send(:cronitor, job_payload)).to be_a Cronitor::Monitor
    end
  end

  describe "#cronitor_disabled?" do
    context "no option is set" do
      it "should return false" do
        expect(subject.send(:cronitor_disabled?, job_payload)).to be false
      end
    end

    context "option is set with deprecated method" do
      context "option is set to false" do
        let(:job_options) { { "cronitor" => { "disabled" => false } } }
        it "should return false" do
          expect(subject.send(:cronitor_disabled?, job_payload)).to be false
        end
      end
      context "option is set to true" do
        let(:job_options) { { "cronitor" => { "disabled" => true } } }
        it "should return true" do
          expect(subject.send(:cronitor_disabled?, job_payload)).to be true
        end
      end
    end

    context "top level option supercedes deprecated method" do
      context "when true" do
        let(:job_options) { { "cronitor" => { "disabled" => false }, "cronitor_disabled" => true } }
        it "should return true" do
          expect(subject.send(:cronitor_disabled?, job_payload)).to be true
        end
      end
      context "when false" do
        let(:job_options) { { "cronitor" => { "disabled" => true }, "cronitor_disabled" => false } }
        it "should return false" do
          expect(subject.send(:cronitor_disabled?, job_payload)).to be false
        end
      end
    end

    context "option is set to false" do
      let(:job_options) { { "cronitor_disabled" => false } }
      it "should return false" do
        expect(subject.send(:cronitor_disabled?, job_payload)).to be false
      end
    end

    context "option is set to true" do
      let(:job_options) { { "cronitor_disabled" => true } }
      it "should return true" do
        expect(subject.send(:cronitor_disabled?, job_payload)).to be true
      end
    end

    context "cronitor_enabled is set to true" do
      let(:job_options) { { "cronitor_enabled" => true } }
      it "should return false" do
        expect(subject.send(:cronitor_disabled?, job_payload)).to be false
      end
    end

    context "Cronitor.auto_discover_sidekiq is set to false" do
      it "should return true" do
        Cronitor.auto_discover_sidekiq = false
        expect(subject.send(:cronitor_disabled?, job_payload)).to be true
        Cronitor.auto_discover_sidekiq = true # reset to default
      end
    end
  end

  describe "#job_key" do
    context "with no explicit key defined" do
      it "should use the class name as the key" do
        expect(subject.send(:job_key, job_payload)).to eq job_payload["class"]
      end
    end

    context "with an explicit key defined" do
      context "with deprecated options" do
        let(:job_options) { { "cronitor" => { "key" => "explicit_key_name" } } }
        it "should use the key as the job_key" do
          expect(subject.send(:job_key, job_payload)).to eq "explicit_key_name"
        end
      end

      context "with both options set" do
        let(:job_options) { { "cronitor" => { "key" => "explicit_key_name" }, "cronitor_key" => "other_name" } }
        it "should supercede deprecated method" do
          expect(subject.send(:job_key, job_payload)).to eq "other_name"
        end
      end

      context "with top level key set" do
        let(:job_options) { { "cronitor_key" => "explicit_key_name2" } }
        it "should use the key as the job_key" do
          expect(subject.send(:job_key, job_payload)).to eq "explicit_key_name2"
        end
      end
    end
  end

  describe "#should_ping?" do
    context "without an api key" do
      it "should be false" do
        expect(subject.send(:cronitor, job_payload).api_key).to be_nil
        expect(subject.send(:should_ping?, job_payload)).to be false
      end
    end

    context "with an api key" do
      before(:all) do
        Cronitor.api_key = "fake_key"
      end

      context "with the disable option not set" do
        it "should be true" do
          expect(subject.send(:should_ping?, job_payload)).to be true
        end
      end

      context "with the disable option set to true" do
        let(:job_options) { { "cronitor_disabled" => true } }
        it "should return false" do
          expect(subject.send(:should_ping?, job_payload)).to be false
        end
      end

      context "with the disable option set to false" do
        let(:job_options) { { "cronitor_disabled" => false } }
        it "should return true" do
          expect(subject.send(:should_ping?, job_payload)).to be true
        end
      end
    end
  end

  describe "#call" do
    let(:error) { RuntimeError.new("card declined") }
    let(:capture) do
      double(
        "Cronitor::Capture",
        bind_job: :previous_job,
        unbind_job: nil,
        captured?: false,
        _capture_exception: nil
      )
    end

    before do
      Cronitor.api_key = "fake_key"
      Cronitor.ingest_key = "fake_ingest_key"
      allow_any_instance_of(Cronitor::Monitor).to receive(:ping)
      stub_const("Cronitor::Capture", capture)
    end

    after do
      Cronitor.ingest_key = nil
    end

    it "captures the error of a failed job for the job's monitor and re-raises it" do
      expect { subject.call(nil, job_payload, "default") { raise error } }.to raise_error(error)

      expect(capture).to have_received(:bind_job).with("DummyWorker", a_kind_of(Float), anything)
      expect(capture).to have_received(:_capture_exception).with(error, mechanism: "sidekiq", handled: false)
    end

    it "binds captures made inside the job to the job's monitor" do
      expect(subject.call(nil, job_payload, "default") { :done }).to eq :done

      expect(capture).to have_received(:bind_job).with("DummyWorker", a_kind_of(Float), anything)
      expect(capture).to have_received(:unbind_job).with(:previous_job)
    end

    context "when Cronitor is disabled for the job" do
      let(:job_options) { { "cronitor_disabled" => true } }

      it "does not bind the job monitor or send pings" do
        expect_any_instance_of(Cronitor::Monitor).not_to receive(:ping)
        expect { subject.call(nil, job_payload, "default") { raise error } }.to raise_error(error)

        expect(capture).not_to have_received(:bind_job)
      end
    end
  end
end

RSpec.describe Sidekiq::Cronitor do
  describe ".emit_deprecation_warning!" do
    before do
      @previous_warned = described_class.instance_variable_get(:@deprecation_warned)
      described_class.instance_variable_set(:@deprecation_warned, false)
    end

    after do
      described_class.instance_variable_set(:@deprecation_warned, @previous_warned)
    end

    it "emits one deprecation warning per process" do
      expect(Kernel).to receive(:warn)
        .with(described_class::DEPRECATION_MESSAGE, category: :deprecated)
        .once

      described_class.emit_deprecation_warning!
      described_class.emit_deprecation_warning!
    end

    it "falls back to plain warn when category: is not supported" do
      allow(Kernel).to receive(:warn).with(described_class::DEPRECATION_MESSAGE, category: :deprecated)
                                     .and_raise(ArgumentError, "unknown keyword: :category")
      expect(Kernel).to receive(:warn).with(described_class::DEPRECATION_MESSAGE).once

      described_class.emit_deprecation_warning!
    end

    it "never raises from the warning" do
      allow(Kernel).to receive(:warn).and_raise(IOError, "closed stream")

      expect { described_class.emit_deprecation_warning! }.not_to raise_error
    end
  end

  describe "forwarded constants" do
    it "aliases PeriodicJobs to Cronitor::Sidekiq::PeriodicJobs" do
      require "sidekiq/cronitor/periodic_jobs"
      expect(Sidekiq::Cronitor::PeriodicJobs.equal?(Cronitor::Sidekiq::PeriodicJobs)).to be true
    end

    it "aliases SidekiqScheduler to Cronitor::Sidekiq::SidekiqScheduler" do
      require "sidekiq/cronitor/sidekiq_scheduler"
      expect(Sidekiq::Cronitor::SidekiqScheduler.equal?(Cronitor::Sidekiq::SidekiqScheduler)).to be true
    end

    it "resolves PeriodicJobs lazily via const_missing when Sidekiq::Periodic is defined" do
      was_defined = described_class.const_defined?(:PeriodicJobs, false)
      described_class.send(:remove_const, :PeriodicJobs) if was_defined
      stub_const("Sidekiq::Periodic", Module.new)

      expect(Sidekiq::Cronitor::PeriodicJobs.equal?(Cronitor::Sidekiq::PeriodicJobs)).to be true
    ensure
      if was_defined && !described_class.const_defined?(:PeriodicJobs, false)
        described_class.const_set(:PeriodicJobs, Cronitor::Sidekiq::PeriodicJobs)
      end
    end

    it "resolves SidekiqScheduler lazily via const_missing when SidekiqScheduler is defined" do
      was_defined = described_class.const_defined?(:SidekiqScheduler, false)
      described_class.send(:remove_const, :SidekiqScheduler) if was_defined
      stub_const("SidekiqScheduler", Module.new)

      expect(Sidekiq::Cronitor::SidekiqScheduler.equal?(Cronitor::Sidekiq::SidekiqScheduler)).to be true
    ensure
      if was_defined && !described_class.const_defined?(:SidekiqScheduler, false)
        described_class.const_set(:SidekiqScheduler, Cronitor::Sidekiq::SidekiqScheduler)
      end
    end
  end

  describe "older cronitor gem guard" do
    it "raises a helpful LoadError when Cronitor::Sidekiq::ServerMiddleware is not defined" do
      require "open3"
      require "tmpdir"

      Dir.mktmpdir do |dir|
        File.write(File.join(dir, "sidekiq.rb"), "module Sidekiq; end\n")
        File.write(File.join(dir, "cronitor.rb"), "module Cronitor; end\n")

        lib_dir = File.expand_path("../../lib", __dir__)
        stdout, stderr, status = Open3.capture3(
          { "RUBYOPT" => nil, "BUNDLE_GEMFILE" => nil },
          RbConfig.ruby, "--disable-gems", "-I#{dir}", "-I#{lib_dir}", "-e",
          "begin; require 'sidekiq/cronitor'; rescue LoadError => e; puts e.message; exit 0; end; exit 1"
        )

        expect(status.exitstatus).to eq(0), "stderr: #{stderr}"
        expect(stdout).to include("sidekiq-cronitor 4")
        expect(stdout).to include("Cronitor::Sidekiq")
      end
    end
  end
end
