# Remplace openrouteservice dans les tests : aucun appel réseau.
module FakeRoundTrip
  GEOJSON = {
    "type" => "FeatureCollection",
    "features" => [ {
      "type" => "Feature",
      "properties" => {
        "summary" => { "distance" => 3120.4, "duration" => 2246.5 },
        "segments" => [ {
          "steps" => [
            { "type" => 11, "instruction" => "Dirigez-vous vers le nord-est", "way_points" => [ 0, 1 ] },
            { "type" => 0, "instruction" => "Tournez à gauche sur Rue des Lilas", "way_points" => [ 1, 2 ] },
            { "type" => 10, "instruction" => "Arrivée", "way_points" => [ 2, 2 ] }
          ]
        } ]
      },
      "geometry" => { "type" => "LineString", "coordinates" => [ [ 2.3522, 48.8566 ], [ 2.36, 48.86 ], [ 2.3522, 48.8566 ] ] }
    } ]
  }.freeze

  # Client HTTP qui garde la dernière requête et renvoie une réponse fixée.
  class Http
    attr_reader :uri, :body, :headers

    def initialize(code: "200", body: GEOJSON.to_json)
      @code, @response_body = code, body
    end

    def post(uri, body, headers)
      @uri, @body, @headers = uri, JSON.parse(body), headers
      klass = Net::HTTPResponse::CODE_TO_OBJ.fetch(@code)
      klass.new("1.1", @code, "").tap do |response|
        response.instance_variable_set(:@read, true)
        response.instance_variable_set(:@body, @response_body)
      end
    end
  end

  def round_trip_generator(**http_options)
    RoundTripGenerator.new(api_key: "test-key", http: Http.new(**http_options))
  end

  # Pendant le bloc, RoundTripGenerator.new renvoie le générateur donné (minitest 6 n'a plus de stub intégré).
  def with_round_trip_generator(generator)
    RoundTripGenerator.define_singleton_method(:new) { |*| generator }
    yield
  ensure
    RoundTripGenerator.singleton_class.remove_method(:new)
  end
end
