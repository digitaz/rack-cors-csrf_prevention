# frozen_string_literal: true

require "rack/cors/csrf_prevention/controller"

RSpec.describe Rack::Cors::CsrfPrevention::Controller do
  let(:controller_class) do
    Class.new do
      include Rack::Cors::CsrfPrevention::Controller

      attr_accessor :request
      attr_reader :rendered

      def render(**options)
        @rendered = options
      end
    end
  end

  context "with a default protected path" do
    context "with a form request" do
      let(:controller) do
        controller_for({ "CONTENT_TYPE" => "application/x-www-form-urlencoded" }, path: "/graphql")
      end

      it "renders a bad request with the policy's default message" do
        controller.send(:enforce_graphql_csrf_protection)

        expect(controller.request.path).to eq("/graphql")
        expect(controller.rendered).to eq(plain: Rack::Cors::CsrfPrevention::ERROR_MESSAGE, status: :bad_request)
      end

      it "passes the detailed_error option to the policy" do
        controller.send(:enforce_graphql_csrf_protection, detailed_error: false)

        expect(controller.rendered).to eq(plain: "Bad Request", status: :bad_request)
      end
    end

    context "with a preflighted request" do
      let(:controller) do
        controller_for({ "CONTENT_TYPE" => "application/json" }, path: "/graphql")
      end

      it "allows request" do
        controller.send(:enforce_graphql_csrf_protection)

        expect(controller.request.path).to eq("/graphql")
        expect(controller.rendered).to be_nil
      end
    end
  end

  context "with a configured required header" do
    let(:controller) do
      headers = {
        "CONTENT_TYPE" => "application/x-www-form-urlencoded",
        "HTTP_REQUIRED_HEADER" => "present"
      }

      controller_for(headers)
    end

    it "passes the required_headers option to the policy" do
      controller.send(:enforce_graphql_csrf_protection, required_headers: ["REQUIRED_HEADER"])

      expect(controller.rendered).to be_nil
    end
  end

  private

  def controller_for(headers, path: "/graphql")
    controller_class.new.tap do |controller|
      controller.request = Rack::Request.new(Rack::MockRequest.env_for(path, headers))
    end
  end
end
