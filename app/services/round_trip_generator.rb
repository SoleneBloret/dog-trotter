require "net/http"
require "json"

# Génère une boucle à pied avec l'API Directions v2 d'openrouteservice (option round_trip).
# Doc : https://giscience.github.io/openrouteservice/api-reference/endpoints/directions/routing-options
#
#   RoundTripGenerator.new.call(lat: 48.8566, lng: 2.3522, length: 3000, seed: 42)
#   # => #<data Result geojson={...}, distance=3120, duration=2246>
class RoundTripGenerator
  ENDPOINT = URI("https://api.heigit.org/openrouteservice/v2/directions/foot-walking/geojson")
  # Nombre de points posés en cercle autour du départ : plus il y en a, plus la boucle est ronde.
  POINTS = 5

  Result = Data.define(:geojson, :distance, :duration) # distance en mètres, duration en secondes

  class Error < StandardError; end
  # Pas de boucle possible depuis ce point (point non routable, zone sans chemins…).
  class NoRouteFound < Error; end

  def self.random_seed = rand(1..99_999)

  # http : objet qui répond à #post(uri, body, headers) et renvoie une Net::HTTPResponse (remplaçable en test).
  def initialize(api_key: ENV.fetch("ORS_API_KEY", nil), http: NetHttpClient.new)
    @api_key = api_key
    @http = http
  end

  def call(lat:, lng:, length:, seed:)
    raise Error, "ORS_API_KEY manquante" if @api_key.blank?

    response = @http.post(ENDPOINT, request_body(lat, lng, length, seed).to_json, headers)
    handle(response)
  rescue Timeout::Error, SystemCallError, SocketError, OpenSSL::SSL::SSLError => e
    raise Error, "openrouteservice injoignable : #{e.message}"
  end

  private

  def request_body(lat, lng, length, seed)
    {
      coordinates: [[lng.to_f, lat.to_f]], # ORS attend [longitude, latitude]
      options: { round_trip: { length: length.to_i, points: POINTS, seed: seed.to_i } },
      # Guidage : étapes (virages) en français dans properties.segments[].steps du GeoJSON.
      instructions: true,
      language: "fr"
    }
  end

  def headers
    {
      "Authorization" => @api_key,
      "Content-Type" => "application/json",
      "Accept" => "application/geo+json"
    }
  end

  def handle(response)
    body = parse(response.body)
    case response
    when Net::HTTPSuccess
      feature = body.fetch("features").first or raise NoRouteFound, "réponse sans tracé"
      summary = feature.dig("properties", "summary") || {}
      Result.new(geojson: body, distance: summary["distance"].to_f.round, duration: summary["duration"].to_f.round)
    when Net::HTTPNotFound
      raise NoRouteFound, error_message(body, response)
    else
      raise Error, error_message(body, response)
    end
  end

  def parse(raw)
    JSON.parse(raw.to_s)
  rescue JSON::ParserError
    {}
  end

  def error_message(body, response)
    detail = body.dig("error", "message") if body["error"].is_a?(Hash)
    "openrouteservice #{response.code} : #{detail || body['error'] || response.message}"
  end

  class NetHttpClient
    def post(uri, body, headers)
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 15) do |http|
        http.post(uri.path, body, headers)
      end
    end
  end
end
