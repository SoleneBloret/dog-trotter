require "test_helper"

class HomeTest < ActionDispatch::IntegrationTest
  test "visiteur : présentation de l'app et boutons d'inscription" do
    get root_path
    assert_response :success
    assert_select "h1", "Chaque balade, un nouveau chemin."
    assert_select "a[href=?]", new_user_registration_path, text: "Créer mon compte"
    assert_select "a[href=?]", new_user_session_path, text: "Se connecter"
  end

  test "premier passage : tableau de bord vide et bouton Partir en balade" do
    sign_in users(:alice)
    get root_path
    assert_select "h1", "Bienvenue, Alice !"
    assert_select "p", /Rex est prêt pour sa première balade/
    assert_select "a[href=?]", new_walk_path, text: /Partir en balade/
    assert_select ".stat-tile__value", "0"
  end

  test "les 3 chiffres du mois" do
    travel_to Time.zone.local(2026, 12, 8, 18) do
      walks(:morning).update!(planned_distance: 3120, started_at: 2.hours.ago, ended_at: 75.minutes.ago)
      Walk.create!(dog: dogs(:rex), start_lat: 1, start_lng: 1, target_duration: 20, activity: :walk,
                   planned_distance: 9999, started_at: 1.month.ago, ended_at: 1.month.ago + 20.minutes)

      sign_in users(:alice)
      get root_path
      assert_select "h2", "Une nouvelle boucle vous attend"
      assert_select "span", "Décembre 2026"
      assert_select ".stat-tile__value", "1"
      assert_select ".stat-tile__value", "3,1 km"
      assert_select ".stat-tile__value", "45 min"
    end
  end
end
