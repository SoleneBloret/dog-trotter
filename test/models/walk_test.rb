require "test_helper"

class WalkTest < ActiveSupport::TestCase
  def build_walk(**attrs)
    Walk.new({ dog: dogs(:rex), start_lat: 48.85, start_lng: 2.35, activity: :walk }.merge(attrs))
  end

  test "il faut une durée ou une distance" do
    walk = build_walk
    assert_not walk.valid?
    assert walk.errors[:base].any?

    assert build_walk(target_duration: 30).valid?
    assert build_walk(target_distance: 2000).valid?
  end

  test "l'état se déduit des dates" do
    walk = walks(:morning)
    assert walk.generated?

    walk.started_at = Time.current
    assert walk.in_progress?

    walk.ended_at = Time.current
    assert walk.finished?
  end

  test "estimations selon la vitesse de référence" do
    assert_equal 2250, build_walk(target_duration: 30).estimated_distance
    assert_equal 4000, build_walk(target_duration: 30, activity: :run).estimated_distance
    assert_equal 40, build_walk(target_distance: 3000).estimated_duration
  end
end
