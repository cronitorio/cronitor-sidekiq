# frozen_string_literal: true

require 'sidekiq'
require 'cronitor'
require 'sidekiq/cronitor/version'

begin
  require 'cronitor/sidekiq'
rescue LoadError => e
  raise unless e.path == 'cronitor/sidekiq'
end

unless defined?(::Cronitor::Sidekiq::ServerMiddleware)
  raise LoadError,
        'sidekiq-cronitor 4 requires a cronitor gem that includes Cronitor::Sidekiq. ' \
        'Upgrade the cronitor gem (or remove sidekiq-cronitor and use cronitor directly).'
end

module Sidekiq
  module Cronitor
    unless const_defined?(:DEPRECATION_MESSAGE, false)
      DEPRECATION_MESSAGE =
        '[DEPRECATION] sidekiq-cronitor is deprecated: the Sidekiq integration now lives in the cronitor gem ' \
        'and registers its server middleware automatically. You can remove sidekiq-cronitor from your Gemfile.'
    end

    unless const_defined?(:ServerMiddleware, false)
      ServerMiddleware = ::Cronitor::Sidekiq::ServerMiddleware
    end

    if defined?(::SidekiqScheduler)
      require 'cronitor/sidekiq/sidekiq_scheduler'
      SidekiqScheduler = ::Cronitor::Sidekiq::SidekiqScheduler unless const_defined?(:SidekiqScheduler, false)
    end

    if defined?(::Sidekiq::Periodic)
      require 'cronitor/sidekiq/periodic_jobs'
      PeriodicJobs = ::Cronitor::Sidekiq::PeriodicJobs unless const_defined?(:PeriodicJobs, false)
    end

    class << self
      def const_missing(name)
        case name
        when :PeriodicJobs
          if defined?(::Sidekiq::Periodic) || defined?(::Cronitor::Sidekiq::PeriodicJobs)
            require 'cronitor/sidekiq/periodic_jobs'
            return const_get(:PeriodicJobs, false) if const_defined?(:PeriodicJobs, false)

            return const_set(:PeriodicJobs, ::Cronitor::Sidekiq::PeriodicJobs)
          end
        when :SidekiqScheduler
          if defined?(::SidekiqScheduler) || defined?(::Cronitor::Sidekiq::SidekiqScheduler)
            require 'cronitor/sidekiq/sidekiq_scheduler'
            return const_get(:SidekiqScheduler, false) if const_defined?(:SidekiqScheduler, false)

            return const_set(:SidekiqScheduler, ::Cronitor::Sidekiq::SidekiqScheduler)
          end
        end
        super
      end

      def emit_deprecation_warning!
        return if @deprecation_warned

        @deprecation_warned = true
        begin
          Kernel.warn(DEPRECATION_MESSAGE, category: :deprecated)
        rescue ArgumentError
          Kernel.warn(DEPRECATION_MESSAGE)
        end
      rescue StandardError
        nil
      end
    end
  end
end

Sidekiq::Cronitor.emit_deprecation_warning!
