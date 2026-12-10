# frozen_string_literal: true

RSpec.describe Rack::Cors::CsrfPrevention do
  let(:app) { ->(env) { [200, env, "hello"] } }
  let(:middleware) { described_class.new(app) }
  let(:rack_response) { middleware.call(request) }
  let(:request_headers) { {} }
  let(:simple_request_header) { { "CONTENT_TYPE" => "application/x-www-form-urlencoded" } }
  let(:request) { env_for(path, request_headers) }

  before do |example|
    @status, @headers, @response = rack_response unless example.metadata[:skip_request]
  end

  context "to protected path" do
    let(:path) { "https://example.com/graphql" }

    context "with preflighted request" do
      let(:request_headers) { { "CONTENT_TYPE" => "application/json" } }

      it "pass" do
        expect(@status).to eq(200)
        expect(@response).to eq("hello")
      end

      it "logs", :skip_request do
        expect { rack_response }.to output(/Request is preflighted/).to_stdout
      end

      context "with a charset parameter" do
        let(:request_headers) { { "CONTENT_TYPE" => "application/json; charset=utf-8" } }

        it "passes" do
          expect(@status).to eq(200)
        end
      end

      context "when a preflighted request uses a variant of the default protected path", :skip_request do
        [
          "/graphql/",
          "/graphql//",
          "https://example.com//graphql",
          "/graphql.json",
          "/graphql.anything",
          "/graphql?x",
          "/graphql.json/",
          "/graphql.json%3Fx"
        ].each do |path|
          it "passes for #{path}" do
            expect(middleware.call(env_for(path, request_headers)).first).to eq(200)
          end
        end
      end
    end

    context "with simple request" do
      context "from form" do
        let(:request_headers) { simple_request_header }

        it "rejected" do
          expect(@status).to eq(400)
          expect(@headers).to eq({ "Content-Type" => "text/plain" })
          expect(@response).to eq([<<~HEREDOC])
            This operation has been blocked as a potential Cross-Site Request Forgery (CSRF).

            Please either specify a "Content-Type" header with media type application/json or provide one of the following headers: X-APOLLO-OPERATION-NAME, APOLLO-REQUIRE-PREFLIGHT.
          HEREDOC
        end

        it "logs", :skip_request do
          expect { rack_response }.to output(/Request isn't preflighted/).to_stdout
        end

        context "with detailed_error: false" do
          let(:middleware) { described_class.new(app, detailed_error: false) }

          it "returns generic error message" do
            expect(@status).to eq(400)
            expect(@headers).to eq({ "Content-Type" => "text/plain" })
            expect(@response).to eq(["Bad Request"])
          end
        end
      end

      context "with multipart content type" do
        let(:request_headers) { { "CONTENT_TYPE" => "multipart/form-data; boundary=example" } }

        it "rejects" do
          expect(@status).to eq(400)
        end
      end

      context "with text content type" do
        let(:request_headers) { { "CONTENT_TYPE" => "text/plain" } }

        it "rejects" do
          expect(@status).to eq(400)
        end
      end

      context "with an arbitrary content type" do
        let(:request_headers) { { "CONTENT_TYPE" => "any/any" } }

        [
          "any/any",
          "application/xml",
          "message/rfc822"
        ].each do |content_type|
          it "rejects for #{content_type}" do
            expect(middleware.call(env_for(path, { "CONTENT_TYPE" => content_type })).first).to eq(400)
          end
        end
      end

      context "without content-type header" do
        let(:request_headers) { {} }

        it "rejected" do
          expect(@status).to eq(400)
          expect(@headers).to eq({ "Content-Type" => "text/plain" })
          expect(@response).to eq([<<~HEREDOC])
            This operation has been blocked as a potential Cross-Site Request Forgery (CSRF).

            Please either specify a "Content-Type" header with media type application/json or provide one of the following headers: X-APOLLO-OPERATION-NAME, APOLLO-REQUIRE-PREFLIGHT.
          HEREDOC
        end

        it "logs", :skip_request do
          expect { rack_response }.to output(/Request isn't preflighted/).to_stdout
        end

        context "with detailed_error: false" do
          let(:middleware) { described_class.new(app, detailed_error: false) }

          it "returns generic error message" do
            expect(@status).to eq(400)
            expect(@headers).to eq({ "Content-Type" => "text/plain" })
            expect(@response).to eq(["Bad Request"])
          end
        end
      end

      context "when required header provided" do
        let(:request_headers) do
          simple_request_header.merge!({ "HTTP_X_APOLLO_OPERATION_NAME" => "test" })
        end

        it "pass" do
          expect(@status).to eq(200)
          expect(@response).to eq("hello")
        end

        it "logs", :skip_request do
          expect { rack_response }.to output(/Request is preflighted/).to_stdout
        end

        context "with an arbitrary content type" do
          let(:request_headers) do
            { "HTTP_X_APOLLO_OPERATION_NAME" => "test" }
          end

          [
            "any/any",
            "application/xml",
            "message/rfc822"
          ].each do |content_type|
            it "allows for #{content_type}" do
              headers = request_headers.merge("CONTENT_TYPE" => content_type)

              expect(middleware.call(env_for(path, headers)).first).to eq(200)
            end
          end
        end
      end

      context "when a simple request uses a variant of the default protected path", :skip_request do
        let(:request_headers) { simple_request_header }

        [
          "/graphql/",
          "/graphql//",
          "https://example.com//graphql",
          "/graphql.json",
          "/graphql.anything",
          "/graphql?x",
          "/graphql.json/",
          "/graphql.json%3Fx"
        ].each do |path|
          it "rejects #{path}" do
            expect(middleware.call(env_for(path, request_headers)).first).to eq(400)
          end
        end

        it "passes the different path with a similar name" do
          expect(middleware.call(env_for("/graphqlile", request_headers)).first).to eq(200)
        end

        it "passes a nested path" do
          expect(middleware.call(env_for("/graphql.json/extra", request_headers)).first).to eq(200)
        end

        it "passes an escaped slash" do
          expect(middleware.call(env_for("/graphql%2F", request_headers)).first).to eq(200)
        end

        it "passes dot segments" do
          expect(middleware.call(env_for("/other/../graphql", request_headers)).first).to eq(200)
        end
      end
    end
  end

  context "to unprotected path" do
    let(:path) { "https://example.com/unprotected" }

    it "pass" do
      expect(@status).to eq(200)
      expect(@response).to eq("hello")
    end

    it "doesn't log", :skip_request do
      expect { rack_response }.to_not output.to_stdout
    end
  end

  context "without path normalization", :skip_request do
    let(:middleware) { described_class.new(app, normalize_paths: false) }

    context "with default protected path" do
      it "allows the default path modification" do
        expect(middleware.call(env_for("/graphql.json", simple_request_header)).first).to eq(200)
        expect(middleware.call(env_for("/graphql", simple_request_header)).first).to eq(400)
      end
    end

    context "with configured path" do
      it "passes a configured path modification" do
        middleware = described_class.new(app, path: "/custom/", normalize_paths: false)

        expect(middleware.call(env_for("/custom", simple_request_header)).first).to eq(200)
        expect(middleware.call(env_for("/custom/", simple_request_header)).first).to eq(400)
      end
    end
  end

  context "when initialized with custom paths" do
    context "with nil path options", :skip_request do
      it "uses the default path" do
        middleware = described_class.new(app, path: nil)

        expect(middleware.call(env_for("/graphql", simple_request_header)).first).to eq(400)
        expect(middleware.call(env_for("/another", simple_request_header)).first).to eq(200)
      end

      it "ignores a nil entry in paths" do
        middleware = described_class.new(app, paths: ["/custom", nil])

        expect(middleware.call(env_for("/custom", simple_request_header)).first).to eq(400)
        expect(middleware.call(env_for("/another", simple_request_header)).first).to eq(200)
      end

      it "uses the default path when all entries are nil" do
        middleware = described_class.new(app, paths: [nil])

        expect(middleware.call(env_for("/graphql", simple_request_header)).first).to eq(400)
        expect(middleware.call(env_for("/another", simple_request_header)).first).to eq(200)
      end
    end

    context "with a relative string path", :skip_request do
      let(:middleware) { described_class.new(app, path: "custom") }

      it "rejects" do
        expect(middleware.call(env_for("/custom", simple_request_header)).first).to eq(400)
      end
    end

    context "with string value" do
      let(:middleware) { described_class.new(app, path: "/custom") }

      context "with simple request" do
        let(:request_headers) { simple_request_header }

        context "to protected path" do
          context "/custom" do
            let(:path) { "/custom" }

            it "rejected" do
              expect(@status).to eq(400)
            end
          end
        end

        context "to unprotected path" do
          let(:path) { "/unprotected" }

          it "pass" do
            expect(@status).to eq(200)
          end
        end
      end

      context "when needs normalization", :skip_request do
        let(:middleware) { described_class.new(app, path: "/custom/") }

        it "rejected" do
          expect(middleware.call(env_for("/custom/", simple_request_header)).first).to eq(400)
          expect(middleware.call(env_for("/custom", simple_request_header)).first).to eq(400)
          expect(middleware.call(env_for("/custom.json", simple_request_header)).first).to eq(400)
        end
      end
    end

    context "with array value" do
      let(:middleware) { described_class.new(app, paths: %w[/admin/gql /custom]) }

      context "with simple request" do
        let(:request_headers) { simple_request_header }

        context "to protected path" do
          context "/admin/gql" do
            let(:path) { "/admin/gql" }

            it "rejected" do
              expect(@status).to eq(400)
            end
          end

          context "/admin/gql.json" do
            let(:path) { "/admin/gql.json" }

            it "rejected" do
              expect(@status).to eq(400)
            end
          end

          context "/custom" do
            let(:path) { "/custom" }

            it "rejected" do
              expect(@status).to eq(400)
            end
          end

          context "/custom/" do
            let(:path) { "/custom/" }

            it "rejected" do
              expect(@status).to eq(400)
            end
          end
        end

        context "to unprotected path" do
          let(:path) { "/unprotected" }

          it "pass" do
            expect(@status).to eq(200)
          end
        end

        context "when needs normalization", :skip_request do
          let(:middleware) { described_class.new(app, paths: %w[/admin//gql/ /custom]) }

          it "rejected" do
            expect(middleware.call(env_for("/admin//gql/", simple_request_header)).first).to eq(400)
            expect(middleware.call(env_for("/admin/gql", simple_request_header)).first).to eq(400)
            expect(middleware.call(env_for("/admin/gql.json", simple_request_header)).first).to eq(400)
          end
        end
      end
    end
  end

  context "when initialized with custom required headers" do
    let(:middleware) do
      described_class.new(
        app,
        required_headers: %w[REQUIRED_HEADER SOME_SPECIAL_HEADER]
      )
    end
    let(:path) { "https://example.com/graphql" }

    context "with first required header" do
      let(:request_headers) { simple_request_header.merge!("HTTP_REQUIRED_HEADER" => "test") }

      it "pass" do
        expect(@status).to eq(200)
      end
    end

    context "with second required header" do
      let(:request_headers) { simple_request_header.merge!("HTTP_SOME_SPECIAL_HEADER" => "value") }

      it "pass" do
        expect(@status).to eq(200)
      end
    end

    context "with default apollo header" do
      let(:request_headers) { simple_request_header.merge!("HTTP_APOLLO_REQUIRE_PREFLIGHT" => "true") }

      it "pass" do
        expect(@status).to eq(200)
      end
    end

    context "with a lowercase hyphenated required header" do
      let(:middleware) { described_class.new(app, required_headers: ["custom-header"]) }
      let(:request_headers) { simple_request_header.merge("HTTP_CUSTOM_HEADER" => "present") }

      it "passes" do
        expect(@status).to eq(200)
      end
    end

    context "with non-required header" do
      let(:request_headers) { simple_request_header.merge!("HTTP_OPTIONAL_HEADER" => "test") }

      it "rejected" do
        expect(@status).to eq(400)
      end
    end
  end

  private

  def env_for(url, opts = {})
    Rack::MockRequest.env_for(url, opts)
  end
end
