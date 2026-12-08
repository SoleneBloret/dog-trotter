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

  test "generate_route! garde la boucle, sa distance et le seed" do
    walk = walks(:morning)
    assert walk.generate_route!(seed: 7, generator: round_trip_generator)

    walk.reload
    assert walk.route?
    assert_equal 7, walk.seed
    assert_equal 3120, walk.planned_distance
    assert_equal 42, walk.planned_duration # 3,12 km à 4,5 km/h
  end

  test "generate_route! sans parcours : la balade reste sans tracé" do
    walk = walks(:morning)
    walk.update!(route_geojson: FakeRoundTrip::GEOJSON, planned_distance: 3000)

    assert_not walk.generate_route!(seed: 8, generator: round_trip_generator(code: "404", body: "{}"))
    assert_not walk.reload.route?
    assert_nil walk.planned_distance
  end
end
