require "test_helper"

class SignUpAndDogTest < ActionDispatch::IntegrationTest
  test "inscription avec prénom et nom puis redirection vers la création du chien" do
    post user_registration_path, params: { user: {
      first_name: "Léa", last_name: "Petit", email: "lea@example.com",
      password: "secret1", password_confirmation: "secret1"
    } }
    user = User.find_by!(email: "lea@example.com")
    assert_equal [ "Léa", "Petit" ], [ user.first_name, user.last_name ]

    get root_path
    assert_redirected_to new_dog_path
  end

  test "mise à jour du prénom et du nom depuis Mon compte" do
    sign_in users(:alice)
    put user_registration_path, params: { user: { first_name: "Alicia", last_name: "Martin", current_password: "password" } }
    assert_equal "Alicia", users(:alice).reload.first_name
  end

  test "création du profil du chien" do
    sign_in users(:bob)
    get new_dog_path
    assert_response :success

    assert_difference "Dog.count", 1 do
      post dog_path, params: { dog: { name: "Médor", breed: "", sex: "female", size: "large" } }
    end
    assert_redirected_to root_path
    assert users(:bob).reload.dog.large?
  end

  test "formulaire invalide réaffiché" do
    sign_in users(:bob)
    post dog_path, params: { dog: { name: "", sex: "female", size: "large" } }
    assert_response :unprocessable_content
  end

  test "un utilisateur qui a déjà un chien est renvoyé vers la modification" do
    sign_in users(:alice)
    get new_dog_path
    assert_redirected_to edit_dog_path
  end

  test "modification du chien" do
    sign_in users(:alice)
    get edit_dog_path
    assert_response :success

    patch dog_path, params: { dog: { name: "Rex II", size: "large" } }
    assert_redirected_to root_path
    assert_equal "Rex II", dogs(:rex).reload.name
  end

  test "utilisateur avec chien : accueil accessible" do
    sign_in users(:alice)
    get root_path
    assert_response :success
  end

  test "visiteur non connecté" do
    get root_path
    assert_response :success

    get new_dog_path
    assert_redirected_to new_user_session_path
  end
end
