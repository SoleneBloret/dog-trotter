require "test_helper"

class WalkCriteriaTest < ActionDispatch::IntegrationTest
  setup { sign_in users(:alice) }

  test "formulaire des critères : durée par défaut, distances et activités" do
    get new_walk_path
    assert_response :success
    assert_select "input[name=mode][value=duration][checked]"
    assert_select "input[name='walk[target_duration]']", Walk::DURATIONS.size
    assert_select "input[name='walk[target_duration]'][value='45'][checked]"
    assert_select "input[name='walk[target_distance]']", Walk::DISTANCES.size
    assert_select "fieldset[data-walk-criteria-target=distancePanel][disabled]"
    assert_select ".estimate", /Distance estimée : ≈ 3,4 km\s+à pied/
    assert_select "button[type=submit]", /Je pars !/
  end

  test "Modifier les critères : formulaire prérempli en mode distance" do
    get new_walk_path(walk: { target_distance: 3000, activity: "run" })
    assert_select "input[name=mode][value=distance][checked]"
    assert_select "input[name='walk[target_distance]'][value='3000'][checked]"
    assert_select "input[name='walk[activity]'][value=run][checked]"
    assert_select ".estimate", /Durée estimée : ≈ 23 min\s+en courant/
  end

  test "mode distance : seule la distance est gardée" do
    with_round_trip_generator(round_trip_generator) do
      post walks_path, params: {
        mode: "distance",
        walk: { start_lat: 48.85, start_lng: 2.35, target_duration: 45, target_distance: 5000, activity: "run" }
      }
    end
    walk = Walk.last
    assert_redirected_to walk_path(walk)
    assert_nil walk.target_duration
    assert_equal 5000, walk.target_distance
    assert walk.run?
  end

  test "sans position : le formulaire revient avec l'erreur" do
    assert_no_difference "Walk.count" do
      post walks_path, params: { mode: "duration", walk: { target_duration: 30, activity: "walk" } }
    end
    assert_response :unprocessable_content
    assert_select "[role=alert]", /Votre position de départ est introuvable/
  end

  test "Démarrer : la balade passe en cours" do
    walk = walks(:morning)
    walk.update!(route_geojson: FakeRoundTrip::GEOJSON, planned_distance: 3120)

    get walk_path(walk)
    assert_select "button", /Démarrer la balade/

    patch start_walk_path(walk)
    assert_redirected_to walk_path(walk)
    assert walk.reload.in_progress?

    follow_redirect!
    assert_select "h2", "Balade en cours"
    assert_select "[data-controller=stopwatch]"
  end

  test "Démarrer est refusé sans boucle" do
    patch start_walk_path(walks(:morning))
    assert_not walks(:morning).reload.in_progress?
  end
end
