require "test_helper"

# Guidage pendant la balade : écran, positions GPS, km réel au rapport.
class WalkGuidanceTest < ActionDispatch::IntegrationTest
  setup { sign_in users(:alice) }

  test "balade en cours : écran de guidage" do
    walk = walks(:morning)
    walk.update!(route_geojson: FakeRoundTrip::GEOJSON, planned_distance: 3000, started_at: 5.minutes.ago)

    get walk_path(walk)
    assert_select "[data-controller=walk-guidance]"
    assert_select ".turn-banner"
    assert_select "button", /Recentrer/
    assert_select "h2", "Balade en cours"
    assert_select "input[type=hidden][name=track]"
  end

  test "guidage : le navigateur envoie les positions GPS" do
    walk = walks(:morning)
    walk.update!(route_geojson: FakeRoundTrip::GEOJSON, planned_distance: 3000, started_at: 5.minutes.ago)

    points = [ [ 2.3522, 48.8566 ], [ 2.3522, 48.8576 ] ]
    patch track_walk_path(walk), params: { points: points, detoured: true }, as: :json
    assert_response :success
    assert_in_delta 111, response.parsed_body["actual_distance"], 1
    assert walk.reload.detoured?
  end

  test "Terminer avec un détour : le rapport montre la distance prévue et la réelle" do
    walk = walks(:morning)
    walk.update!(route_geojson: FakeRoundTrip::GEOJSON, planned_distance: 3000, started_at: 30.minutes.ago,
                 track: [ [ 2.3522, 48.8566 ] ])
    points = (1..30).map { |i| [ 2.3522, (48.8566 + (i * 0.001)).round(6) ] } # ~3,3 km vers le nord

    patch finish_walk_path(walk), params: { track: { points: points, detoured: true }.to_json }
    assert walk.reload.finished?
    assert_in_delta 3336, walk.actual_distance, 5

    follow_redirect!
    assert_select "h2", "Distance"
    assert_select ".stat-tile--real .stat-tile__value", "3,3 km"
    assert_select ".walk-report__note", /Parcours modifié en route : \+0,3 km/
    assert_select "[data-route-map-track-value]"
  end

  test "Terminer sans avoir bougé : le rapport affiche 0 km réel" do
    walk = walks(:morning)
    walk.update!(route_geojson: FakeRoundTrip::GEOJSON, planned_distance: 3500)
    patch start_walk_path(walk)

    patch finish_walk_path(walk), params: { track: { points: [ [ 2.3522, 48.8566 ] ], detoured: false }.to_json }
    follow_redirect!
    assert_select ".stat-tile--real .stat-tile__value", "0 km"
    assert_select ".walk-report__note", /Aucun déplacement mesuré par le GPS/
    assert_select ".walk-report__count-value", text: "0", count: 2
  end
end
