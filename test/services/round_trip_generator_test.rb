require "test_helper"

class RoundTripGeneratorTest < ActiveSupport::TestCase
  test "envoie une demande de boucle à pied avec longueur et seed" do
    http = FakeRoundTrip::Http.new
    result = RoundTripGenerator.new(api_key: "k", http: http).call(lat: 48.8566, lng: 2.3522, length: 3000, seed: 42)

    assert_equal "/openrouteservice/v2/directions/foot-walking/geojson", http.uri.path
    assert_equal "k", http.headers["Authorization"]
    assert_equal [ [ 2.3522, 48.8566 ] ], http.body["coordinates"], "ORS attend [lng, lat]"
    assert_equal({ "length" => 3000, "points" => 5, "seed" => 42 }, http.body.dig("options", "round_trip"))
    assert http.body["instructions"], "étapes de guidage demandées"
    assert_equal "fr", http.body["language"]

    assert_equal 3120, result.distance
    assert_equal 2247, result.duration
    assert_equal "FeatureCollection", result.geojson["type"]
  end

  test "404 : aucun parcours trouvé" do
    body = { error: { code: 2009, message: "Route could not be found" } }.to_json
    error = assert_raises(RoundTripGenerator::NoRouteFound) do
      round_trip_generator(code: "404", body: body).call(lat: 1, lng: 2, length: 1000, seed: 1)
    end
    assert_match "Route could not be found", error.message
  end

  test "autre erreur HTTP" do
    assert_raises(RoundTripGenerator::Error) do
      round_trip_generator(code: "500", body: "oops").call(lat: 1, lng: 2, length: 1000, seed: 1)
    end
  end

  test "sans clé d'API" do
    assert_raises(RoundTripGenerator::Error) do
      RoundTripGenerator.new(api_key: nil, http: FakeRoundTrip::Http.new).call(lat: 1, lng: 2, length: 1000, seed: 1)
    end
  end
end
