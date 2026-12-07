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
end
