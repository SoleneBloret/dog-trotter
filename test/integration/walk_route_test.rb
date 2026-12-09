require "test_helper"

class WalkRouteTest < ActionDispatch::IntegrationTest
  setup { sign_in users(:alice) }

  test "création d'une balade puis affichage de la boucle" do
    generator = round_trip_generator
    with_round_trip_generator(generator) do
      assert_difference "Walk.count", 1 do
        post walks_path, params: {
          walk: { start_lat: 48.8566, start_lng: 2.3522, target_duration: 30, activity: "walk" }
        }
      end
    end
    walk = Walk.last
    assert_redirected_to walk_path(walk)
    assert walk.route?

    follow_redirect!
    assert_select "h2", "Votre boucle"
    assert_select "[data-controller=route-map]"
  end

  test "Autre parcours : nouvelle boucle avec un autre seed" do
    walk = walks(:morning)
    with_round_trip_generator(round_trip_generator) do
      patch reroute_walk_path(walk)
    end
    assert_redirected_to walk_path(walk)
    assert walk.reload.route?
    assert walk.seed.present?
  end

  test "aucun parcours trouvé" do
    walk = walks(:morning)
    with_round_trip_generator(round_trip_generator(code: "404", body: "{}")) do
      patch reroute_walk_path(walk)
    end
    follow_redirect!
    assert_select "h2", "Pas de boucle cette fois"
    assert_select "[role=alert]", /Le calcul du parcours a échoué/
  end

  test "pas d'accès à la balade d'un autre utilisateur" do
    sign_in users(:bob)
    Dog.create!(user: users(:bob), name: "Médor", sex: :female, size: :large)
    get walk_path(walks(:morning))
    assert_response :not_found
  end

  test "Terminer : la balade en cours affiche son rapport" do
    walk = walks(:morning)
    walk.update!(route_geojson: FakeRoundTrip::GEOJSON, planned_distance: 3000, started_at: 30.minutes.ago)

    get walk_path(walk)
    assert_select "button", /Terminer la balade/

    patch finish_walk_path(walk)
    assert_redirected_to walk_path(walk)
    assert walk.reload.finished?

    follow_redirect!
    assert_select "h1", /Bravo, Rex et vous/
    assert_select ".stat-tile__value", "40 min" # estimé : 3 km à 4,5 km/h
    assert_select ".stat-tile__value", "30 min"
    assert_select ".stat-tile__value", "6 km/h"
    assert_select "a", "Nouvelle balade"
  end

  test "Terminer une balade qui n'a pas démarré" do
    walk = walks(:morning)
    patch finish_walk_path(walk)
    assert_redirected_to walk_path(walk)
    assert_not walk.reload.finished?
  end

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
