# frozen_string_literal: true

require "rack"
require_relative "csrf_prevention/logger"
require_relative "csrf_prevention/version"

module Rack
  class Cors
    class CsrfPrevention
      include Rack::Cors::CsrfPrevention::Logger

      APOLLO_CUSTOM_PREFLIGHT_HEADERS = %w[
        X_APOLLO_OPERATION_NAME
        APOLLO_REQUIRE_PREFLIGHT
      ].freeze

      NON_PREFLIGHTED_CONTENT_TYPES = %w[
        application/x-www-form-urlencoded
        multipart/form-data
        text/plain
      ].freeze

      ERROR_MESSAGE = <<~HEREDOC
        This operation has been blocked as a potential Cross-Site Request Forgery (CSRF).

        Please either specify a "Content-Type" header (with a mime-type that is not one of #{NON_PREFLIGHTED_CONTENT_TYPES.join(', ')}) or provide one of the following headers: #{APOLLO_CUSTOM_PREFLIGHT_HEADERS.join(', ').tr('_', '-')}.
      HEREDOC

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
        @paths = configure_paths(path, paths, @normalize_paths)
        @required_headers = APOLLO_CUSTOM_PREFLIGHT_HEADERS + normalize_headers(required_headers)
        @detailed_error = detailed_error
      end

      def call(env)
        request = ::Rack::Request.new(env)

        return @app.call(env) unless protected_path?(request.path)

        if preflighted?(request)
          logger(env).debug { "Request is preflighted" }

          @app.call(env)
        else
          logger(env).debug { "Request isn't preflighted" }

          Rack::Response[400, { "Content-Type" => "text/plain" }, response_body].to_a
        end
      end

      private

      def configure_paths(path, paths, normalize)
        result = [path, *paths].compact
        result = ["/graphql"] if result.empty?
        normalize ? result.map { |value| normalize_path(value) } : result
      end

      def normalize_headers(headers)
        headers.map { |header| header.to_s.upcase.tr("-", "_") }
      end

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

      def preflighted?(request)
        content_type_requires_preflight?(request) || recommended_header_provided?(request)
      end

      def content_type_requires_preflight?(request)
        return false unless request.media_type

        !NON_PREFLIGHTED_CONTENT_TYPES.include?(request.media_type)
      end

      def recommended_header_provided?(request)
        @required_headers.any? { |header| request.has_header?("HTTP_#{header}") }
      end

      def response_body
        @detailed_error ? ERROR_MESSAGE : "Bad Request"
      end
    end
  end
end
