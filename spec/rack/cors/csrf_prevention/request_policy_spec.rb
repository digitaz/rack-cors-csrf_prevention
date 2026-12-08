# frozen_string_literal: true

require "rack/cors/csrf_prevention/request_policy"

RSpec.describe Rack::Cors::CsrfPrevention::RequestPolicy do
  let(:policy) { described_class.new(required_headers: [], detailed_error: true) }
  let(:request_headers) { {} }
  let(:request) { request_for(request_headers) }

  describe "#preflighted?" do
    context "with a content type that requires preflight" do
      it "allows JSON" do
        request = request_for({ "CONTENT_TYPE" => "application/json" })

        expect(policy.preflighted?(request)).to be(true)
      end

      it "allows an arbitrary media type" do
        request = request_for({ "CONTENT_TYPE" => "any/any" })

        expect(policy.preflighted?(request)).to be(true)
      end
    end

    context "with a safelisted content type" do
      let(:request_headers) { { "CONTENT_TYPE" => "application/x-www-form-urlencoded" } }

      context "without a required header" do
        it "rejects a form request" do
          expect(policy.preflighted?(request)).to be(false)
        end

        it "rejects a multipart request" do
          request = request_for({ "CONTENT_TYPE" => "multipart/form-data; boundary=example" })

          expect(policy.preflighted?(request)).to be(false)
        end

        it "rejects a text request" do
          request = request_for({ "CONTENT_TYPE" => "text/plain" })

          expect(policy.preflighted?(request)).to be(false)
        end
      end

      context "with default headers" do
        it "allows X-Apollo-Operation-Name" do
          request = request_for(request_headers.merge("HTTP_X_APOLLO_OPERATION_NAME" => "Query"))

          expect(policy.preflighted?(request)).to be(true)
        end

        it "allows Apollo-Require-Preflight" do
          request = request_for(request_headers.merge("HTTP_APOLLO_REQUIRE_PREFLIGHT" => "true"))

          expect(policy.preflighted?(request)).to be(true)
        end
      end

      context "with specified required headers" do
        let(:policy) do
          described_class.new(required_headers: %w[REQUIRED_HEADER SOME_SPECIAL_HEADER], detailed_error: true)
        end

        it "allows the first specified header" do
          request = request_for(request_headers.merge("HTTP_REQUIRED_HEADER" => "present"))

          expect(policy.preflighted?(request)).to be(true)
        end

        it "allows the second specified header" do
          request = request_for(request_headers.merge("HTTP_SOME_SPECIAL_HEADER" => "present"))

          expect(policy.preflighted?(request)).to be(true)
        end

        it "allows the default header" do
          request = request_for(request_headers.merge("HTTP_APOLLO_REQUIRE_PREFLIGHT" => "true"))

          expect(policy.preflighted?(request)).to be(true)
        end

        it "rejects an unrelated header" do
          request = request_for(request_headers.merge("HTTP_OPTIONAL_HEADER" => "present"))

          expect(policy.preflighted?(request)).to be(false)
        end

        context "when the header option is in a hyphenated lowercase" do
          let(:policy) { described_class.new(required_headers: ["custom-header"], detailed_error: true) }

          it "allows the matching request header" do
            request = request_for(request_headers.merge("HTTP_CUSTOM_HEADER" => "true"))

            expect(policy.preflighted?(request)).to be(true)
          end
        end
      end
    end

    context "without a content type" do
      it "rejects a request without a required header" do
        expect(policy.preflighted?(request)).to be(false)
      end

      it "allows a request with a built-in Apollo header" do
        request = request_for({ "HTTP_X_APOLLO_OPERATION_NAME" => "Query" })

        expect(policy.preflighted?(request)).to be(true)
      end
    end
  end

  describe "#response_body" do
    context "with detailed errors enabled" do
      it "returns the detailed message" do
        expect(policy.response_body).to eq(<<~MESSAGE)
          This operation has been blocked as a potential Cross-Site Request Forgery (CSRF).

          Please either specify a "Content-Type" header (with a mime-type that is not one of application/x-www-form-urlencoded, multipart/form-data, text/plain) or provide one of the following headers: X-APOLLO-OPERATION-NAME, APOLLO-REQUIRE-PREFLIGHT.
        MESSAGE
      end
    end

    context "with detailed errors disabled" do
      let(:policy) { described_class.new(required_headers: [], detailed_error: false) }

      it "returns a generic message" do
        expect(policy.response_body).to eq("Bad Request")
      end
    end
  end

  private

  def request_for(headers, path: "/graphql")
    Rack::Request.new(Rack::MockRequest.env_for(path, headers))
  end
end
