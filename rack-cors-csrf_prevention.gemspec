# frozen_string_literal: true

require_relative "lib/rack/cors/csrf_prevention/version"

Gem::Specification.new do |spec|
  spec.name = "rack-cors-csrf_prevention"
  spec.version = Rack::Cors::CsrfPrevention::VERSION
  spec.author = "Digital Classifieds LLC"
  spec.license = "MIT"

  spec.summary = "Rack middleware that protects GraphQL endpoints from CSRF."
  spec.description = <<~HEREDOC
    Guards selected paths (/graphql by default) against cross-site request
    forgery. A request is accepted only if its content type is application/json
    or it carries a designated custom header. Web pages on other origins cannot
    send either one without a CORS preflight, so your CORS policy decides which
    origins may call the endpoint. Any other request gets a 400 response and
    never reaches the application.

    Use it together with a CORS policy, for example one set up with rack-cors.
    Validating the request body is left to the application.
  HEREDOC
  spec.homepage = "https://github.com/digitaz/rack-cors-csrf_prevention"
  spec.required_ruby_version = ">= 2.6.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["rubygems_mfa_required"] = "true"
  spec.metadata["source_code_uri"] = spec.homepage

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (f == __FILE__) || f.match(%r{\A(?:(?:bin|test|spec|features)/|\.(?:git|circleci)|appveyor)})
    end
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "rack", ">= 1"

  spec.add_development_dependency "debug", "~> 1.9", ">= 1.9.1"
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "rubocop", "~> 1.81", ">= 1.81.1"
end
