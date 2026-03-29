Gem::Specification.new do |spec|
  spec.name          = "janus-ledger"
  spec.version       = "0.8.0"
  spec.authors       = ["Solumos"]
  spec.email         = ["dev@solumos.com"]

  spec.summary       = "Ruby gRPC client for Janus"
  spec.description   = "A Ruby gRPC client library for the Janus double-entry accounting engine."
  spec.homepage      = "https://github.com/solumos/janus"
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 3.2.0"

  spec.files = Dir["lib/**/*.rb", "proto/**/*.proto"]
  spec.require_paths = ["lib"]

  spec.add_dependency "grpc", "~> 1.60"
  spec.add_dependency "google-protobuf", "~> 4.25"
  spec.add_development_dependency "grpc-tools", "~> 1.60"
  spec.add_development_dependency "rspec", "~> 3.12"
end
