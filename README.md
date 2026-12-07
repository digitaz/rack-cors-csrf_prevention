# Rack::Cors::CsrfPrevention

Ruby implementation of [CSRF prevention from the Apollo Router](https://www.apollographql.com/docs/router/configuration/csrf/).

## Installation

Install the gem and add to the application's Gemfile by executing:

```shell
bundle add rack-cors-csrf_prevention
```

If bundler is not being used to manage dependencies, install the gem by executing:

```shell
gem install rack-cors-csrf_prevention
```

## Configuration

### Rails Configuration

```ruby
# config/initializers/cors.rb

Rails.application.config.middleware.use Rack::Cors::CsrfPrevention
```

#### Paths

By default, the gem protects only `/graphql` path.

You can set your path using `path` argument:

```ruby
config.middleware.use Rack::Cors::CsrfPrevention, path: "/gql"
```

Also, you can configure multiple paths via `paths` argument.

Nil entries within `paths` are ignored. If no paths remain, the default `/graphql` path is protected.

By default, the middleware matches Rails-style path variants and optional request format suffixes. To retain exact path matching, disable normalization:

```ruby
config.middleware.use Rack::Cors::CsrfPrevention, normalize_paths: false
```

#### Headers

By default, gem allows only `X-Apollo-Operation-Name` or `Apollo-Require-Preflight` header for non-preflighted content types.

You can add additional headers for CSRF prevention:

```ruby
config.middleware.use Rack::Cors::CsrfPrevention,
                      required_headers: %w[SOME_SPECIAL_HEADER]
```

#### Error message

By default, gem returns detailed error message that can help API clients in development.

You can hide detailed error message in a production environment:

```ruby
config.middleware.use Rack::Cors::CsrfPrevention, detailed_error: !Rails.env.production?
```

#### Rails controller actions

To protect a GraphQL action, add the controller `enforce_graphql_csrf_protection` callback:

```ruby
require "rack/cors/csrf_prevention/controller"

class GraphQLController < ApplicationController
  include Rack::Cors::CsrfPrevention::Controller

  prepend_before_action :enforce_graphql_csrf_protection, only: :execute
end
```

The callback applies the same checks as the middleware. It returns HTTP 400 for a request that does not meet that check. Like the middleware, it returns a detailed error by default. You can pass custom `required_headers:` or `detailed_error:` like on the example below:

```ruby
prepend_before_action(only: :execute) do
  enforce_graphql_csrf_protection required_headers: ["SOME_SPECIAL_HEADER"], detailed_error: false
end
```

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run
`bin/rake spec` to run the tests. You can also run `bin/console` for an
interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bin/rake install`.
To release a new version, update the version number in `version.rb`, and then
run `bin/rake release`, which will create a git tag for the version,
push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/digitaz/rack-cors-csrf_prevention.
