# frozen_string_literal: true

require "rack"

module Rack
  class Cors
    class CsrfPrevention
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

      class RequestPolicy
        def initialize(required_headers:, detailed_error:)
          @required_headers = APOLLO_CUSTOM_PREFLIGHT_HEADERS + normalize_request_headers(required_headers)
          @detailed_error = detailed_error
        end

        def preflighted?(request)
          content_type_requires_preflight?(request) || recommended_header_provided?(request)
        end

        def response_body
          @detailed_error ? ERROR_MESSAGE : "Bad Request"
        end

        private

        def normalize_request_headers(headers)
          headers.map { |header| header.to_s.upcase.tr("-", "_") }
        end

        def content_type_requires_preflight?(request)
          return false unless request.media_type

          !NON_PREFLIGHTED_CONTENT_TYPES.include?(request.media_type)
        end

        def recommended_header_provided?(request)
          @required_headers.any? { |header| request.has_header?("HTTP_#{header}") }
        end
      end
    end
  end
end
