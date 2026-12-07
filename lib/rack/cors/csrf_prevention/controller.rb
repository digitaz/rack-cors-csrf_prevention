# frozen_string_literal: true

require_relative "request_policy"

module Rack
  class Cors
    class CsrfPrevention
      module Controller
        private

        def enforce_graphql_csrf_protection(required_headers: [], detailed_error: true)
          policy = CsrfPrevention::RequestPolicy.new(
            required_headers: required_headers,
            detailed_error: detailed_error
          )

          render plain: policy.response_body, status: :bad_request unless policy.preflighted?(request)
        end
      end
    end
  end
end
