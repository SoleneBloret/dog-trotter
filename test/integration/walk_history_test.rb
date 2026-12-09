require "test_helper"

class WalkHistoryTest < ActionDispatch::IntegrationTest
  setup { sign_in users(:alice) }

  test "historique vide : message et bouton Partir en balade" do
    get walks_path
    assert_response :success
    assert_select "h1", "Mes balades"
    assert_select "h2", "Aucune balade pour l'instant"
    assert_select "p", /première sortie avec Rex/
    assert_select "a[href=?]", new_walk_path, text: /Partir en balade/
  end

  test "balades terminées groupées par mois, chacune ouvrant son rapport" do
    travel_to Time.zone.local(2026, 12, 8, 18) do
      december = walks(:morning)
      december.update!(planned_distance: 3120, started_at: 2.hours.ago, ended_at: 75.minutes.ago)
      november = Walk.create!(dog: dogs(:rex), start_lat: 1, start_lng: 1, target_duration: 20, activity: :run,
                              planned_distance: 2500, started_at: 1.month.ago, ended_at: 1.month.ago + 20.minutes)
      Walk.create!(dog: dogs(:rex), start_lat: 1, start_lng: 1, target_duration: 30, activity: :walk,
                   started_at: 10.minutes.ago) # en cours : absente de l'historique

      get walks_path
      assert_equal ["Décembre 2026", "Novembre 2026"], css_select("h2.dashboard__subtitle").map(&:text)
      assert_select "span", "1 balade · 3,1 km"
      assert_select ".walk-history__item", 2
      assert_select "a[href=?]", walk_path(december), text: /Mardi 8 décembre.*3,1 km · 45 min · Marche/m
      assert_select "a[href=?]", walk_path(november), text: /Dimanche 8 novembre.*2,5 km · 20 min · Course/m
    end
  end

  test "les balades d'un autre utilisateur n'apparaissent pas" do
    other_dog = Dog.create!(user: users(:bob), name: "Fifi", sex: :female, size: :small)
    Walk.create!(dog: other_dog, start_lat: 1, start_lng: 1, target_duration: 20, activity: :walk,
                 planned_distance: 1000, started_at: 1.hour.ago, ended_at: 30.minutes.ago)

    get walks_path
    assert_select ".walk-history__item", 0
  end

  test "le tableau de bord mène à l'historique, et le rapport y revient" do
    get root_path
    assert_select "a[href=?]", walks_path, text: /Mes balades/

    walk = walks(:morning)
    walk.update!(planned_distance: 3000, started_at: 1.hour.ago, ended_at: 20.minutes.ago)
    get walk_path(walk)
    assert_select "a[href=?][aria-label=?]", walks_path, "Retour à mes balades"
  end
end
