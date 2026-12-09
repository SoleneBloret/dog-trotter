import { Controller } from "@hotwired/stimulus"
import * as L from "leaflet"

// Affiche la boucle (GeoJSON renvoyé par openrouteservice) sur un fond OpenStreetMap,
// et le tracé réel de la balade quand il existe.
export default class extends Controller {
  static values = { lat: Number, lng: Number, geojson: Object, track: Array }

  connect() {
    const start = [this.latValue, this.lngValue]
    this.map = L.map(this.element, { zoomControl: false }).setView(start, 15)

    // Politique d'usage des tuiles OSM : attribution obligatoire.
    L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
      maxZoom: 19,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> · openrouteservice'
    }).addTo(this.map)

    if (this.hasGeojsonValue && this.geojsonValue.features) {
      const route = L.geoJSON(this.geojsonValue, { style: { color: "#DD4E28", weight: 6 } }).addTo(this.map)
      this.map.fitBounds(route.getBounds(), { padding: [24, 24] })
    }

    // Rapport : le tracé réel (GPS) en petrol par-dessus la boucle prévue.
    if (this.trackValue.length > 1) {
      L.polyline(this.trackValue.map(([lng, lat]) => [lat, lng]), { color: "#025054", weight: 5, lineJoin: "round" }).addTo(this.map)
    }

    L.circleMarker(start, { radius: 9, color: "#FFFFFF", weight: 4, fillColor: "#DD4E28", fillOpacity: 1 }).addTo(this.map)
  }

  disconnect() {
    this.map?.remove()
  }
}
