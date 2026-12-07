require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "prénom et nom sont obligatoires" do
    user = User.new(email: "new@example.com", password: "secret1")
    assert_not user.valid?
    assert_includes user.errors.attribute_names, :first_name
    assert_includes user.errors.attribute_names, :last_name
  end

  test "un compte complet est valide" do
    user = User.new(first_name: "Léa", last_name: "Petit", email: "lea@example.com", password: "secret1")
    assert user.valid?
  end

  test "mot de passe de 6 caractères minimum" do
    user = User.new(first_name: "Léa", last_name: "Petit", email: "lea@example.com", password: "12345")
    assert_not user.valid?
    assert_includes user.errors.attribute_names, :password
  end

  test "supprimer l'utilisateur supprime son chien et ses balades" do
    assert_difference [ "Dog.count", "Walk.count" ], -1 do
      users(:alice).destroy
    end
  end
end
