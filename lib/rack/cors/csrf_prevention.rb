# frozen_string_literal: true

require_relative "csrf_prevention/logger"
require_relative "csrf_prevention/request_policy"
require_relative "csrf_prevention/version"

module Rack
  class Cors
    class CsrfPrevention
      include Rack::Cors::CsrfPrevention::Logger

      def initialize(
        app,
        path: nil,
        paths: [],
        normalize_paths: true,
        required_headers: [],
        detailed_error: true
      )
        @app = app
        @normalize_paths = normalize_paths
        @paths = [path].compact + paths.compact
        @paths = ["/graphql"] if @paths.empty?
        @paths.map! { |configured_path| normalize_path(configured_path) } if normalize_paths
        @request_policy = RequestPolicy.new(required_headers: required_headers, detailed_error: detailed_error)
      end

      def call(env)
        request = ::Rack::Request.new(env)

        return @app.call(env) unless protected_path?(request.path)

        if @request_policy.preflighted?(request)
          logger(env).debug { "Request is preflighted" }

          @app.call(env)
        else
          logger(env).debug { "Request isn't preflighted" }

          Rack::Response[400, { "Content-Type" => "text/plain" }, @request_policy.response_body].to_a
        end
      end

      private

      def protected_path?(path)
        return @paths.include?(path) unless @normalize_paths

        path = normalize_path(path)

        @paths.include?(path) || @paths.include?(path.sub(%r{\.[^/.]+\z}, ""))
      end

      def normalize_path(path)
        return path.dup if path == "/" || (path.start_with?("/") && !path.end_with?("/") && !path.match?(%r{%|//}))

        encoding = path.encoding
        path = +"/#{path}"
        path.squeeze!("/")

        unless path == "/"
          path.delete_suffix!("/")
          path.gsub!(/%[a-f0-9]{2}/i, &:upcase)
        end

        path.force_encoding(encoding)
      end
    end
  end
end
