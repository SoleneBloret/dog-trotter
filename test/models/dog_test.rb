require "test_helper"

class DogTest < ActiveSupport::TestCase
  test "nom, sexe et gabarit sont obligatoires, la race est facultative" do
    dog = Dog.new(user: users(:bob))
    assert_not dog.valid?
    assert_equal %i[name sex size].sort, (dog.errors.attribute_names & %i[name sex size breed]).sort
  end

  test "une valeur d'enum inconnue donne une erreur de validation" do
    dog = Dog.new(user: users(:bob), name: "Médor", sex: "autre", size: "geant")
    assert_not dog.valid?
    assert_includes dog.errors.attribute_names, :sex
    assert_includes dog.errors.attribute_names, :size
  end

  test "un seul chien par utilisateur" do
    dog = Dog.new(user: users(:alice), name: "Bis", sex: :female, size: :small)
    assert_not dog.valid?
    assert_includes dog.errors.attribute_names, :user_id
  end

  test "le gabarit se lit avec les helpers d'enum" do
    assert dogs(:rex).medium?
    assert dogs(:rex).male?
  end
end
