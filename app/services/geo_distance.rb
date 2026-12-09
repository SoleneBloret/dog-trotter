# Distances sur la Terre (formule de haversine), en mètres.
module GeoDistance
  EARTH_RADIUS_M = 6_371_000.0

  module_function

  # a, b : [lng, lat] en degrés.
  def between(a, b)
    lng1, lat1 = a.map { |deg| deg * Math::PI / 180 }
    lng2, lat2 = b.map { |deg| deg * Math::PI / 180 }
    h = (Math.sin((lat2 - lat1) / 2)**2) + (Math.cos(lat1) * Math.cos(lat2) * (Math.sin((lng2 - lng1) / 2)**2))
    2 * EARTH_RADIUS_M * Math.asin(Math.sqrt(h))
  end

  # Longueur d'une ligne [[lng, lat], …].
  def path_length(points)
    points.each_cons(2).sum { |a, b| between(a, b) }
  end
end
