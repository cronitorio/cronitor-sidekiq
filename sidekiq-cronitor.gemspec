lib = File.expand_path("../lib", __FILE__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require "sidekiq/cronitor/version"

Gem::Specification.new do |spec|
  spec.name          = "sidekiq-cronitor"
  spec.version       = Sidekiq::Cronitor::VERSION
  spec.authors       = ["Zeke Gabrielse", "Samuel Cochran", "Kevin Tom", "August Flanagan"]
  spec.email         = ["zeke@keygen.sh", "sj26@sj26.com", "kevin.tom@gmail.com", "august@cronitor.io"]

  spec.summary       = %q{Deprecated compatibility layer for Cronitor's Sidekiq integration}
  spec.description   = %q{Deprecated: Sidekiq integration now lives in the cronitor gem (Cronitor::Sidekiq) and registers its server middleware automatically. This gem is a thin compatibility layer forwarding Sidekiq::Cronitor constants to Cronitor::Sidekiq.}
  spec.homepage      = "https://github.com/cronitor/sidekiq-cronitor"
  spec.license       = "MIT"

  spec.files         = Dir["README.md", "LICENSE", "lib/**/*.rb"]
  spec.require_paths = ["lib"]

  spec.add_dependency "sidekiq", "< 9"
  spec.add_dependency "cronitor", ">= 6.0", "< 7"

  spec.add_development_dependency "bundler", ">= 2.1"
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency 'bump', '~> 0.1'
end
