# frozen_string_literal: true

require 'sidekiq/cronitor' unless defined?(::Sidekiq::Cronitor::ServerMiddleware)
require 'cronitor/sidekiq/periodic_jobs'

module Sidekiq
  module Cronitor
    PeriodicJobs = ::Cronitor::Sidekiq::PeriodicJobs unless const_defined?(:PeriodicJobs, false)
  end
end
