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

  test "finish! ne termine qu'une balade en cours" do
    walk = walks(:morning)
    assert_not walk.finish!

    walk.update!(started_at: 40.minutes.ago)
    assert walk.finish!
    assert walk.finished?
    assert_not walk.finish!
  end

  test "chiffres du rapport" do
    walk = walks(:morning) # Rex : gabarit moyen, marche
    walk.update!(planned_distance: 3150, started_at: Time.zone.parse("2026-12-08 10:00"),
                 ended_at: Time.zone.parse("2026-12-08 10:45"))

    assert_equal 3150, walk.walked_distance
    assert_equal 45, walk.elapsed_minutes
    assert_equal 4.2, walk.average_speed_kmh
    assert_equal 4200, walk.human_steps # 3150 / 0,75
    assert_equal 18_000, walk.dog_paw_steps # 3150 / 0,7 × 4
  end

  test "rapport d'une balade terminée aussitôt" do
    walk = walks(:morning)
    now = Time.current
    walk.update!(planned_distance: 3000, started_at: now, ended_at: now)

    assert_equal 1, walk.elapsed_minutes
    assert_nil walk.average_speed_kmh
  end

  # ~111 m entre deux points espacés de 0,001° de latitude.
  TRACK = [ [ 2.3522, 48.8566 ], [ 2.3522, 48.8576 ], [ 2.3522, 48.8586 ] ].freeze

  test "record_track! garde le tracé GPS et calcule le km réel" do
    walk = walks(:morning)
    walk.update!(route_geojson: FakeRoundTrip::GEOJSON, planned_distance: 3000, started_at: 10.minutes.ago)

    walk.record_track!(TRACK.first(2))
    assert_in_delta 111, walk.reload.actual_distance, 1
    assert_not walk.detoured?

    walk.record_track!(TRACK + [ [ "x", 1 ], [ 500, 1 ] ], detoured: "true")
    assert_equal TRACK, walk.reload.track, "points déjà reçus et points invalides ignorés"
    assert_in_delta 222, walk.actual_distance, 1
    assert walk.detoured?
    assert_equal walk.actual_distance, walk.walked_distance
  end

  test "record_track! refusé hors balade en cours" do
    assert_not walks(:morning).record_track!(TRACK)
  end

  test "sans tracé GPS, la distance parcourue reste celle de la boucle" do
    walk = build_walk(target_duration: 30, planned_distance: 3000, actual_distance: 0)
    assert_equal 3000, walk.walked_distance
  end

  test "étapes de guidage de la boucle" do
    walk = build_walk(target_duration: 30, route_geojson: FakeRoundTrip::GEOJSON)
    assert_equal([ 11, 0, 10 ], walk.route_steps.map { |step| step["type"] })
    assert_empty build_walk(target_duration: 30).route_steps
  end

  test "balade démarrée puis terminée sans bouger : 0 km, pas la boucle prévue" do
    walk = walks(:morning)
    walk.update!(route_geojson: FakeRoundTrip::GEOJSON, planned_distance: 3500)
    walk.start!
    walk.record_track!([ TRACK.first ]) # une seule position : aucun déplacement
    walk.update!(ended_at: walk.started_at + 1.minute)

    assert walk.tracked?
    assert_equal 0, walk.walked_distance
    assert_equal 0, walk.human_steps
    assert_in_delta 0, walk.average_speed_kmh
  end
end
