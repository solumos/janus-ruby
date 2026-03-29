Gem::Specification.new do |spec|
  spec.name          = "lex_ledger"
  spec.version       = "0.7.0"
  spec.authors       = ["Lex Financial"]
  spec.email         = ["dev@lexfinancial.co"]

  spec.summary       = "Ruby client for the Lex Ledger service (gRPC + native FFI)"
  spec.description   = "A Ruby client library for interacting with the Lex Ledger double-entry accounting system via gRPC or native FFI."
  spec.homepage      = "https://github.com/solumos/ledger"
  spec.license       = "UNLICENSED"
  spec.required_ruby_version = ">= 3.2.0"

  spec.files = Dir["lib/**/*.rb", "proto/**/*.proto"]
  spec.require_paths = ["lib"]

  spec.add_dependency "ffi", "~> 1.15"
  spec.add_dependency "grpc", "~> 1.60"
  spec.add_dependency "google-protobuf", "~> 4.25"
  spec.add_dependency "grpc-tools", "~> 1.60"

  spec.add_development_dependency "rspec", "~> 3.12"
end
