# frozen_string_literal: true

require 'sidekiq/cronitor' unless defined?(::Sidekiq::Cronitor::ServerMiddleware)
require 'cronitor/sidekiq/sidekiq_scheduler'

module Sidekiq
  module Cronitor
    SidekiqScheduler = ::Cronitor::Sidekiq::SidekiqScheduler unless const_defined?(:SidekiqScheduler, false)
  end
end
